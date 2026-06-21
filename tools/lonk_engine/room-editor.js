/* Lonk Engine — Room Studio */
"use strict";

const RoomEditor = {
  roomName: null, zone: null, tool: "select",
  selected: null, drag: null, maskDrag: null, activeMaskIndex: 0, pan: { x: 0, y: 0 }, panning: false,
  simMode: true, snapGrid: true, scale: 0.55,
  canvas: null, ctx: null, bgImg: null,
  imgCache: new Map(),
  failedSprites: new Set(),
  _redrawScheduled: false,

  init(canvas) {
    this.canvas = canvas;
    this.ctx = canvas.getContext("2d");
    canvas.addEventListener("mousedown", e => this.onDown(e));
    canvas.addEventListener("mousemove", e => this.onHover(e));
    window.addEventListener("mousemove", e => this.onMove(e));
    window.addEventListener("mouseup", e => this.onUp(e));
    canvas.addEventListener("wheel", e => {
      e.preventDefault();
      this.setZoom(this.scale + (e.deltaY > 0 ? -0.05 : 0.05));
    }, { passive: false });
    window.addEventListener("keydown", e => this.onKey(e));
    this.updateZoomLabel();
  },

  setZoom(s) {
    this.scale = Math.max(0.2, Math.min(2, s));
    this.applyCanvasSize();
    this.draw();
    this.updateZoomLabel();
  },

  updateZoomLabel() {
    const el = document.getElementById("zoom-label");
    if (el) el.textContent = Math.round(this.scale * 100) + "%";
  },

  snap(v) {
    return this.snapGrid ? Math.round(v / 32) * 32 : v;
  },

  loadRoom(name, zone, keepSelection) {
    this.roomName = name;
    this.zone = zone;
    if (!keepSelection) this.selected = null;
    zone.largeur = zone.largeur || Assets.manifest?.roomsMeta?.[name]?.w || 1366;
    zone.hauteur = zone.hauteur || Assets.manifest?.roomsMeta?.[name]?.h || 768;
    zone.mobs = zone.mobs || [];
    zone.dresseurs = zone.dresseurs || [];
    zone.pnj_ennemis = zone.pnj_ennemis || [];
    zone.spawn_joueur = zone.spawn_joueur || { x: 336, y: 279 };
    zone.sprites = zone.sprites || [];
    zone.note = zone.note ?? "";
    for (const s of zone.sprites) this.syncDepth(s);
    this.reloadBackground();
    this.applyCanvasSize();
    this.draw();
    InstanceList.render();
    this.showInspector();
    this.updateInstCount();
  },

  reloadBackground() {
    this.bgImg = null;
    if (!this.zone?.fond) { this.draw(); return; }
    this.loadImg(this.zone.fond).then(img => { this.bgImg = img; this.draw(); });
  },

  async loadImg(spriteName) {
    if (!spriteName) return null;
    if (this.imgCache.has(spriteName)) return this.imgCache.get(spriteName);
    const url = await Assets.getSpriteUrl(spriteName);
    if (!url) { this.failedSprites.add(spriteName); return null; }
    const img = await new Promise(res => {
      const i = new Image();
      i.onload = () => res(i);
      i.onerror = () => res(null);
      i.src = url;
    });
    if (img) {
      this.imgCache.set(spriteName, img);
      if (img.naturalWidth && img.naturalHeight) Assets.patchSpriteSize(spriteName, img.naturalWidth, img.naturalHeight);
    }
    return img;
  },

  spriteDims(ent) {
    const spr = ent.sprite;
    const sx = ent.scale_x ?? 1, sy = ent.scale_y ?? 1;
    const img = spr ? this.imgCache.get(spr) : null;
    const meta = Assets.spriteMeta(spr);
    const rawW = img?.naturalWidth || meta.w || 32;
    const rawH = img?.naturalHeight || meta.h || 32;
    return { w: rawW * sx, h: rawH * sy, rawW, rawH, sx, sy };
  },

  ensureMaskBoxes(ent) {
    if (ent.mask_boxes?.length) return ent.mask_boxes;
    if (ent.mask_box) {
      ent.mask_boxes = [{ ...ent.mask_box }];
      return ent.mask_boxes;
    }
    const meta = Assets.spriteMeta(ent.sprite);
    ent.mask_boxes = [{ l: meta.bbox.l, t: meta.bbox.t, r: meta.bbox.r, b: meta.bbox.b }];
    return ent.mask_boxes;
  },

  getMaskBox(ent, idx = this.activeMaskIndex) {
    const boxes = this.ensureMaskBoxes(ent);
    const i = Math.min(Math.max(0, idx), boxes.length - 1);
    return { ...boxes[i] };
  },

  maskRectScreen(ent, idx = this.activeMaskIndex) {
    const { sx, sy } = this.spriteDims(ent);
    const boxes = this.ensureMaskBoxes(ent);
    const i = Math.min(Math.max(0, idx), boxes.length - 1);
    const b = boxes[i];
    return {
      x: ent.x + b.l * sx,
      y: ent.y + b.t * sy,
      w: (b.r - b.l + 1) * sx,
      h: (b.b - b.t + 1) * sy,
      box: b,
      boxIndex: i,
    };
  },

  maskHandleHit(wx, wy, ent) {
    const m = ent.masque;
    if (!m || m === "aucun" || m === "custom") return null;
    const boxes = this.ensureMaskBoxes(ent);
    const hs = 7;
    for (let bi = boxes.length - 1; bi >= 0; bi--) {
      const r = this.maskRectScreen(ent, bi);
      const corners = [
        { id: "tl", x: r.x, y: r.y },
        { id: "tr", x: r.x + r.w, y: r.y },
        { id: "bl", x: r.x, y: r.y + r.h },
        { id: "br", x: r.x + r.w, y: r.y + r.h },
      ];
      for (const c of corners) {
        if (Math.abs(wx - c.x) <= hs && Math.abs(wy - c.y) <= hs) return { boxIndex: bi, handle: c.id };
      }
      if (wx >= r.x && wx <= r.x + r.w && wy >= r.y && wy <= r.y + r.h) return { boxIndex: bi, handle: "move" };
    }
    return null;
  },

  applyCanvasSize() {
    const z = this.zone; if (!z) return;
    this.canvas.width = z.largeur;
    this.canvas.height = z.hauteur;
    this.canvas.style.width = Math.round(z.largeur * this.scale) + "px";
    this.canvas.style.height = Math.round(z.hauteur * this.scale) + "px";
  },

  resize() { this.applyCanvasSize(); this.draw(); },

  worldPos(e) {
    const r = this.canvas.getBoundingClientRect();
    return {
      x: clamp(this.snap(Math.round((e.clientX - r.left) / this.scale)), 0, this.zone.largeur),
      y: clamp(this.snap(Math.round((e.clientY - r.top) / this.scale)), 0, this.zone.hauteur),
    };
  },

  allInstances() {
    const list = [];
    if (this.zone.spawn_joueur) list.push({ type: "spawn", array: null, index: -1, data: this.zone.spawn_joueur, label: "Spawn joueur" });
    (this.zone.sprites || []).forEach((e, i) => list.push({ type: "decor", array: "sprites", index: i, data: e, label: (e.sprite || e.id || `spr ${i}`) + ` d${this.computeDepth(e, "decor")}` }));
    this.zone.mobs.forEach((e, i) => list.push({ type: "mob", array: "mobs", index: i, data: e, label: e.id || e.creature || `mob ${i}` }));
    this.zone.dresseurs.forEach((e, i) => list.push({ type: "dresseur", array: "dresseurs", index: i, data: e, label: e.id || e.dresseur || `dr ${i}` }));
    this.zone.pnj_ennemis.forEach((e, i) => list.push({ type: "pnj", array: "pnj_ennemis", index: i, data: e, label: e.id || `pnj ${i}` }));
    return list;
  },

  computeDepth(ent, type = "decor") {
    if (type === "decor") {
      const { sy } = this.spriteDims(ent);
      const b = Assets.spriteMeta(ent.sprite).bbox.b;
      return -Math.round(ent.y + b * sy);
    }
    const spr = this.spriteFor(ent, type);
    const meta = Assets.spriteMeta(spr || "");
    const img = spr ? this.imgCache.get(spr) : null;
    const h = img?.naturalHeight || meta.h || 48;
    return -Math.round(ent.y + h * 0.5);
  },

  syncDepth(ent, type = "decor") {
    ent.depth = this.computeDepth(ent, type);
  },

  sortedDrawables() {
    const items = [];
    (this.zone.sprites || []).forEach((e, i) => {
      items.push({ z: this.computeDepth(e, "decor"), draw: () => this.drawDecor(this.ctx, e, this.selected?.array === "sprites" && this.selected.index === i) });
    });
    if (this.zone.spawn_joueur) {
      const e = this.zone.spawn_joueur;
      items.push({ z: -Math.round(e.y), draw: () => this.drawEntitySync(this.ctx, e, "spawn", this.selected?.type === "spawn") });
    }
    this.zone.mobs.forEach((e, i) => {
      items.push({ z: this.computeDepth(e, "mob"), draw: () => this.drawEntitySync(this.ctx, e, "mob", this.selected?.array === "mobs" && this.selected.index === i) });
    });
    this.zone.dresseurs.forEach((e, i) => {
      items.push({ z: this.computeDepth(e, "dresseur"), draw: () => this.drawEntitySync(this.ctx, e, "dresseur", this.selected?.array === "dresseurs" && this.selected.index === i) });
    });
    this.zone.pnj_ennemis.forEach((e, i) => {
      items.push({ z: this.computeDepth(e, "pnj"), draw: () => this.drawEntitySync(this.ctx, e, "pnj", this.selected?.array === "pnj_ennemis" && this.selected.index === i) });
    });
    items.sort((a, b) => a.z - b.z);
    return items;
  },

  spriteHit(wx, wy, ent) {
    const { w, h } = this.spriteDims(ent);
    return wx >= ent.x && wx <= ent.x + w && wy >= ent.y && wy <= ent.y + h;
  },

  updateInstCount() {
    const el = document.getElementById("inst-count");
    if (!el || !this.zone) return;
    const n = (this.zone.sprites?.length || 0) + (this.zone.mobs?.length || 0) + (this.zone.dresseurs?.length || 0) + (this.zone.pnj_ennemis?.length || 0) + 1;
    el.textContent = String(n);
  },

  select(sel) {
    this.selected = sel;
    this.tool = "select";
    this.setToolUI("select");
    InstanceList.render();
    this.showInspector();
    this.draw();
  },

  showInspector() {
    const onChange = () => this.changed();
    if (!this.selected) {
      Inspector.show(this.zone, "zone", "entity", onChange);
      return;
    }
    Inspector.show(this.selected.data, this.selected.type, "entity", onChange);
  },

  hitTest(wx, wy) {
    for (let i = this.zone.sprites.length - 1; i >= 0; i--) {
      const e = this.zone.sprites[i];
      if (this.spriteHit(wx, wy, e)) return { type: "decor", array: "sprites", index: i, data: e };
    }
    const lists = [
      { arr: null, type: "spawn", data: this.zone.spawn_joueur, r: 18 },
      { arr: "pnj_ennemis", type: "pnj" },
      { arr: "dresseurs", type: "dresseur" },
      { arr: "mobs", type: "mob" },
    ];
    for (const L of lists) {
      if (L.data) {
        if (Math.hypot(wx - L.data.x, wy - L.data.y) < (L.r || 26))
          return { type: L.type, array: L.arr, index: -1, data: L.data };
        continue;
      }
      for (let i = this.zone[L.arr].length - 1; i >= 0; i--) {
        const e = this.zone[L.arr][i];
        if (Math.hypot(wx - e.x, wy - e.y) < 26)
          return { type: L.type, array: L.arr, index: i, data: e };
      }
    }
    return null;
  },

  recordIfNeeded() { History.record("zones.json"); },

  onDown(e) {
    if (e.button === 1 || (e.button === 0 && e.altKey)) { this.panning = true; return; }
    const p = this.worldPos(e);
    if (this.tool === "select") {
      if (this.selected?.type === "decor" && this.selected.data.masque && this.selected.data.masque !== "aucun" && this.selected.data.masque !== "custom") {
        const hit = this.maskHandleHit(p.x, p.y, this.selected.data);
        if (hit) {
          this.recordIfNeeded();
          const ent = this.selected.data;
          this.ensureMaskBoxes(ent);
          this.activeMaskIndex = hit.boxIndex;
          const box = ent.mask_boxes[hit.boxIndex];
          const { rawW, rawH, sx, sy } = this.spriteDims(ent);
          this.maskDrag = { boxIndex: hit.boxIndex, handle: hit.handle, ent, rawW, rawH, sx, sy, start: { ...box }, ox: p.x, oy: p.y };
          return;
        }
      }
      const hit = this.hitTest(p.x, p.y);
      if (hit) {
        this.select(hit);
        this.drag = { ox: p.x - hit.data.x, oy: p.y - hit.data.y, data: hit.data, moved: false };
      } else {
        this.selected = null;
        this.showInspector();
        InstanceList.render();
        this.draw();
      }
      return;
    }

    this.recordIfNeeded();

    if (this.tool === "spawn") {
      this.zone.spawn_joueur = { x: p.x, y: p.y };
      this.select({ type: "spawn", array: null, index: -1, data: this.zone.spawn_joueur });
      this.changed(false);
      return;
    }

    if (this.tool === "decor") {
      const spr = firstSprite() || "spr_proto_plat";
      const meta = Assets.spriteMeta(spr);
      const ent = {
        id: "spr_" + uid(), sprite: spr, x: p.x, y: p.y, scale_x: 1, scale_y: 1,
        masque: "auto", mask_sprite: "",
        mask_boxes: [{ l: meta.bbox.l, t: meta.bbox.t, r: meta.bbox.r, b: meta.bbox.b }],
      };
      this.syncDepth(ent);
      this.zone.sprites.push(ent);
      this.select({ type: "decor", array: "sprites", index: this.zone.sprites.length - 1, data: ent });
      this.changed(false);
      return;
    }

    const templates = {
      mob: () => ({ id: "mob_" + uid(), creature: firstKey("creatures.json") || "zouglou", x: p.x, y: p.y }),
      dresseur: () => ({ id: "dr_" + uid(), dresseur: firstKey("dresseurs.json") || "dresseur_test", combat: firstKey("combats.json") || "", portee: 80, x: p.x, y: p.y }),
      pnj_dem: () => ({ id: "pnj_" + uid(), sprite: "spr_ennemie_testD1", comportement: "demander", combat_type: "tb", combat: "", portee: 100, x: p.x, y: p.y }),
      pnj_for: () => ({ id: "pnj_" + uid(), sprite: "spr_chien_ennemie", comportement: "forcer", combat_type: "rt", creature: "", portee: 120, x: p.x, y: p.y }),
    };
    const arrMap = { mob: "mobs", dresseur: "dresseurs", pnj_dem: "pnj_ennemis", pnj_for: "pnj_ennemis" };
    const typeMap = { mob: "mob", dresseur: "dresseur", pnj_dem: "pnj", pnj_for: "pnj" };
    const ent = templates[this.tool]?.();
    if (!ent) return;
    const arr = arrMap[this.tool];
    this.zone[arr].push(ent);
    this.select({ type: typeMap[this.tool], array: arr, index: this.zone[arr].length - 1, data: ent });
    this.changed(false);
  },

  onHover(e) {
    const p = this.worldPos(e);
    const el = document.getElementById("cursor-pos");
    if (el) el.textContent = `${p.x}, ${p.y}`;
  },

  onMove(e) {
    if (this.panning) return;
    const p = this.worldPos(e);
    if (this.maskDrag) {
      const { boxIndex, handle, ent, rawW, rawH, sx, sy, start, ox, oy } = this.maskDrag;
      const boxes = this.ensureMaskBoxes(ent);
      const box = boxes[boxIndex];
      const dx = Math.round((p.x - ox) / sx);
      const dy = Math.round((p.y - oy) / sy);
      if (handle === "move") {
        const bw = start.r - start.l + 1, bh = start.b - start.t + 1;
        let nl = start.l + dx, nt = start.t + dy;
        nl = clamp(nl, 0, rawW - bw);
        nt = clamp(nt, 0, rawH - bh);
        box.l = nl; box.t = nt;
        box.r = nl + bw - 1; box.b = nt + bh - 1;
      } else {
        if (handle.includes("l")) box.l = clamp(start.l + dx, 0, box.r);
        if (handle.includes("r")) box.r = clamp(start.r + dx, box.l, rawW - 1);
        if (handle.includes("t")) box.t = clamp(start.t + dy, 0, box.b);
        if (handle.includes("b")) box.b = clamp(start.b + dy, box.t, rawH - 1);
      }
      delete ent.mask_box;
      Inspector.syncMaskBox(box, boxIndex);
      this.draw();
      return;
    }
    if (!this.drag) return;
    if (!this.drag.moved) { this.recordIfNeeded(); this.drag.moved = true; }
    this.drag.data.x = clamp(this.snap(p.x - this.drag.ox), 0, this.zone.largeur);
    this.drag.data.y = clamp(this.snap(p.y - this.drag.oy), 0, this.zone.hauteur);
    if (this.selected?.type === "decor") {
      this.syncDepth(this.drag.data);
      Inspector.syncDepthDisplay(this.drag.data.depth);
    } else if (this.selected?.type) this.syncDepth(this.drag.data, this.selected.type);
    Inspector.syncPosition(this.drag.data.x, this.drag.data.y);
    this.draw();
  },

  onUp() {
    if (this.maskDrag) {
      this.maskDrag = null;
      this.changed(false);
      return;
    }
    this.drag = null;
    this.panning = false;
  },

  onKey(e) {
    if (e.target.tagName === "INPUT" || e.target.tagName === "TEXTAREA" || e.target.tagName === "SELECT") return;

    if ((e.ctrlKey || e.metaKey) && e.key === "d" && this.selected?.array) {
      e.preventDefault();
      this.duplicateSelected();
      return;
    }

    if ((e.key === "Delete" || e.key === "Backspace") && this.selected?.array) {
      e.preventDefault();
      this.deleteSelected();
    }

    if (!this.selected?.data) return;
    const step = e.shiftKey ? 32 : (this.snapGrid ? 32 : 1);
    let moved = false;
    if (e.key === "ArrowLeft") { this.selected.data.x -= step; moved = true; }
    if (e.key === "ArrowRight") { this.selected.data.x += step; moved = true; }
    if (e.key === "ArrowUp") { this.selected.data.y -= step; moved = true; }
    if (e.key === "ArrowDown") { this.selected.data.y += step; moved = true; }
    if (moved) {
      this.recordIfNeeded();
      this.selected.data.x = clamp(this.selected.data.x, 0, this.zone.largeur);
      this.selected.data.y = clamp(this.selected.data.y, 0, this.zone.hauteur);
      if (this.selected.type === "decor") {
        this.syncDepth(this.selected.data);
        Inspector.syncDepthDisplay(this.selected.data.depth);
      } else this.syncDepth(this.selected.data, this.selected.type);
      this.changed(false);
      Inspector.syncPosition(this.selected.data.x, this.selected.data.y);
    }
  },

  duplicateSelected() {
    if (!this.selected?.array) return;
    this.recordIfNeeded();
    const copy = JSON.parse(JSON.stringify(this.selected.data));
    if (copy.id) copy.id = copy.id.replace(/_copie\d*$/, "") + "_copie" + uid().slice(-3);
    copy.x = clamp(copy.x + 32, 0, this.zone.largeur);
    copy.y = clamp(copy.y + 32, 0, this.zone.hauteur);
    this.zone[this.selected.array].push(copy);
    const idx = this.zone[this.selected.array].length - 1;
    this.select({ type: this.selected.type, array: this.selected.array, index: idx, data: copy });
    this.changed(false);
    UI.toast("Instance dupliquée", "info");
  },

  deleteSelected() {
    if (!this.selected?.array) return;
    this.recordIfNeeded();
    this.zone[this.selected.array].splice(this.selected.index, 1);
    this.selected = null;
    this.showInspector();
    InstanceList.render();
    this.changed(false);
  },

  changed(record = true) {
    if (record) this.recordIfNeeded();
    Core.touch("zones.json");
    this.draw();
    InstanceList.render();
    this.updateInstCount();
  },

  setTool(t) { this.tool = t; this.setToolUI(t); },
  setToolUI(t) { document.querySelectorAll(".tool-btn").forEach(b => b.classList.toggle("on", b.dataset.tool === t)); },

  spriteFor(ent, type) {
    if (ent.sprite) return ent.sprite;
    if (type === "mob" && ent.creature) return Core.files["creatures.json"]?.data?.[ent.creature]?.sprite;
    if (type === "dresseur" && ent.dresseur) return Core.files["dresseurs.json"]?.data?.[ent.dresseur]?.sprite;
    return null;
  },

  drawEntitySync(ctx, ent, type, isSel) {
    const x = ent.x, y = ent.y;
    const spr = this.spriteFor(ent, type);
    const img = spr ? this.imgCache.get(spr) : null;
    const r = isSel ? 32 : 24;

    if (this.simMode && (ent.portee || type !== "spawn")) {
      const portee = ent.portee || 80;
      ctx.fillStyle = ent.comportement === "forcer" ? "rgba(255,80,80,.08)" : "rgba(155,123,255,.08)";
      ctx.beginPath(); ctx.arc(x, y, portee, 0, Math.PI * 2); ctx.fill();
      ctx.strokeStyle = ent.comportement === "forcer" ? "rgba(255,100,100,.45)" : "rgba(155,123,255,.4)";
      ctx.lineWidth = isSel ? 2 : 1;
      ctx.setLineDash(isSel ? [] : [4, 4]);
      ctx.beginPath(); ctx.arc(x, y, portee, 0, Math.PI * 2); ctx.stroke();
      ctx.setLineDash([]);
    }

    if (img) ctx.drawImage(img, x - r, y - r, r * 2, r * 2);
    else {
      ctx.fillStyle = { mob: "#5bc0eb", dresseur: "#ffd166", pnj: ent.comportement === "forcer" ? "#ff6b6b" : "#9b7bff", spawn: "#45e0a0" }[type] || "#888";
      ctx.beginPath(); ctx.arc(x, y, 14, 0, Math.PI * 2); ctx.fill();
    }

    if (isSel) {
      ctx.strokeStyle = "#7b9fff"; ctx.lineWidth = 2;
      ctx.strokeRect(x - r - 4, y - r - 4, (r + 4) * 2, (r + 4) * 2);
    }

    ctx.fillStyle = "#fff"; ctx.font = "bold 10px system-ui"; ctx.textAlign = "center";
    const label = ent.id || ent.creature || ent.dresseur || type;
    ctx.fillText(label, x, y + r + 14);
    ctx.textAlign = "left";
  },

  drawDecor(ctx, ent, isSel) {
    const spr = ent.sprite;
    const img = spr ? this.imgCache.get(spr) : null;
    const { w, h, sx, sy, rawW, rawH } = this.spriteDims(ent);
    const x = ent.x, y = ent.y;

    if (img) ctx.drawImage(img, 0, 0, rawW, rawH, x, y, w, h);
    else {
      ctx.fillStyle = "rgba(120,140,200,.35)";
      ctx.fillRect(x, y, w, h);
      ctx.fillStyle = "rgba(180,190,220,.5)";
      ctx.font = "11px system-ui";
      ctx.fillText(`${rawW}×${rawH}`, x + 4, y + 14);
    }

    if (ent.masque && ent.masque !== "aucun" && ent.masque !== "custom") {
      const boxes = this.ensureMaskBoxes(ent);
      boxes.forEach((_, bi) => {
        const mr = this.maskRectScreen(ent, bi);
        const isActive = isSel && bi === this.activeMaskIndex;
        ctx.fillStyle = isActive ? "rgba(255,80,80,.18)" : "rgba(255,80,80,.08)";
        ctx.fillRect(mr.x, mr.y, mr.w, mr.h);
        ctx.strokeStyle = isActive ? "rgba(255,120,120,.95)" : "rgba(255,100,100,.45)";
        ctx.lineWidth = isActive ? 2 : 1;
        ctx.setLineDash(isActive ? [] : [3, 3]);
        ctx.strokeRect(mr.x, mr.y, mr.w, mr.h);
        ctx.setLineDash([]);
        if (isSel) {
          ctx.fillStyle = isActive ? "#ff8a8a" : "#cc6666";
          for (const c of [[mr.x, mr.y], [mr.x + mr.w, mr.y], [mr.x, mr.y + mr.h], [mr.x + mr.w, mr.y + mr.h]]) {
            ctx.fillRect(c[0] - 4, c[1] - 4, 8, 8);
          }
          if (isActive) {
            ctx.fillStyle = "#ffd166";
            ctx.font = "10px system-ui";
            ctx.fillText(`zone ${bi + 1}`, mr.x + 2, mr.y - 4);
          }
        }
      });
    }

    if (isSel) {
      ctx.strokeStyle = "#7b9fff"; ctx.lineWidth = 2;
      ctx.strokeRect(x - 2, y - 2, w + 4, h + 4);
      ctx.fillStyle = "#ffd166"; ctx.font = "10px system-ui";
      ctx.fillText(`depth ${this.computeDepth(ent)} · ${ent.masque || "auto"} · ${Math.round(w)}×${Math.round(h)}`, x, y - 6);
    }
  },

  draw() {
    const ctx = this.ctx, z = this.zone;
    if (!z) return;
    ctx.clearRect(0, 0, z.largeur, z.hauteur);
    ctx.fillStyle = "#0e1018";
    ctx.fillRect(0, 0, z.largeur, z.hauteur);

    if (this.bgImg) ctx.drawImage(this.bgImg, 0, 0, z.largeur, z.hauteur);
    else {
      ctx.strokeStyle = "#1e2438"; ctx.lineWidth = 1;
      for (let x = 0; x < z.largeur; x += 32) { ctx.beginPath(); ctx.moveTo(x, 0); ctx.lineTo(x, z.hauteur); ctx.stroke(); }
      for (let y = 0; y < z.hauteur; y += 32) { ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(z.largeur, y); ctx.stroke(); }
    }

    const toLoad = [];
    if (z.fond && !this.imgCache.has(z.fond) && !this.failedSprites.has(z.fond))
      toLoad.push(this.loadImg(z.fond).then(img => { if (img) this.bgImg = img; }));
    for (const inst of this.allInstances()) {
      const s = inst.type === "decor" ? inst.data.sprite : this.spriteFor(inst.data, inst.type);
      if (s && !this.imgCache.has(s) && !this.failedSprites.has(s)) toLoad.push(this.loadImg(s));
    }
    for (const ent of this.zone.sprites || []) {
      if (ent.sprite && !this.imgCache.has(ent.sprite) && !this.failedSprites.has(ent.sprite)) toLoad.push(this.loadImg(ent.sprite));
    }
    if (toLoad.length && !this._redrawScheduled) {
      this._redrawScheduled = true;
      Promise.all(toLoad).finally(() => { this._redrawScheduled = false; this.draw(); });
    }

    for (const item of this.sortedDrawables()) item.draw();
  },
};

const InstanceList = {
  render() {
    const el = document.getElementById("instance-list");
    if (!el || !RoomEditor.zone) return;
    el.innerHTML = "";
    const groups = [
      { title: "Spawn", items: [{ type: "spawn", array: null, index: -1, data: RoomEditor.zone.spawn_joueur, label: "Joueur" }] },
      { title: "Sprites room", items: (RoomEditor.zone.sprites || []).map((e, i) => ({ type: "decor", array: "sprites", index: i, data: e, label: `${e.sprite || e.id} · d${RoomEditor.computeDepth(e, "decor")}` })) },
      { title: "Mobs", items: RoomEditor.zone.mobs.map((e, i) => ({ type: "mob", array: "mobs", index: i, data: e, label: e.id || e.creature })) },
      { title: "Dresseurs", items: RoomEditor.zone.dresseurs.map((e, i) => ({ type: "dresseur", array: "dresseurs", index: i, data: e, label: e.id || e.dresseur })) },
      { title: "PNJ ennemis", items: RoomEditor.zone.pnj_ennemis.map((e, i) => ({ type: "pnj", array: "pnj_ennemis", index: i, data: e, label: (e.comportement === "forcer" ? "!! " : "? ") + (e.id || i) })) },
    ];
    for (const g of groups) {
      if (!g.items.length && g.title !== "Spawn") continue;
      el.appendChild(Object.assign(document.createElement("div"), { className: "inst-grp", textContent: g.title }));
      for (const it of g.items) {
        const d = document.createElement("div");
        d.className = "inst-item" + (RoomEditor.selected?.data === it.data ? " on" : "");
        d.innerHTML = `<span class="dot dot-${it.type}"></span><span>${it.label}</span>`;
        d.onclick = () => RoomEditor.select(it);
        el.appendChild(d);
      }
    }
  },
};

function uid() { return Date.now().toString(36).slice(-5); }
function firstKey(file) { return Object.keys(Core.files[file]?.data || {})[0]; }
function firstSprite() { return (Assets.manifest?.sprites || [])[0]; }
function clamp(v, a, b) { return Math.max(a, Math.min(b, v)); }
