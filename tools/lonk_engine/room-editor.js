/* Lonk Engine — Room editor (canvas GM-like) */
"use strict";

const RoomEditor = {
  roomName: null, zone: null, tool: "select",
  selected: null, drag: null, pan: { x: 0, y: 0 }, panning: false,
  simMode: true, scale: 0.55,
  canvas: null, ctx: null, bgImg: null,
  imgCache: new Map(),
  failedSprites: new Set(),
  _redrawScheduled: false,

  init(canvas) {
    this.canvas = canvas;
    this.ctx = canvas.getContext("2d");
    canvas.addEventListener("mousedown", e => this.onDown(e));
    window.addEventListener("mousemove", e => this.onMove(e));
    window.addEventListener("mouseup", e => this.onUp(e));
    canvas.addEventListener("wheel", e => {
      e.preventDefault();
      this.scale = Math.max(0.25, Math.min(1.5, this.scale + (e.deltaY > 0 ? -0.05 : 0.05)));
      this.applyCanvasSize();
      this.draw();
    }, { passive: false });
    window.addEventListener("keydown", e => this.onKey(e));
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
    zone.nom = zone.nom || { fr: name, eng: name, jap: "" };
    this.reloadBackground();
    this.applyCanvasSize();
    this.draw();
    InstanceList.render();
    this.showInspector();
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
    const img = await new Promise((res, rej) => {
      const i = new Image();
      i.onload = () => res(i);
      i.onerror = () => res(null);
      i.src = url;
    });
    if (img) this.imgCache.set(spriteName, img);
    return img;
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
      x: clamp(Math.round((e.clientX - r.left) / this.scale), 0, this.zone.largeur),
      y: clamp(Math.round((e.clientY - r.top) / this.scale), 0, this.zone.hauteur),
    };
  },

  allInstances() {
    const list = [];
    if (this.zone.spawn_joueur) list.push({ type: "spawn", array: null, index: -1, data: this.zone.spawn_joueur, label: "Spawn joueur" });
    this.zone.mobs.forEach((e, i) => list.push({ type: "mob", array: "mobs", index: i, data: e, label: e.id || e.creature || `mob ${i}` }));
    this.zone.dresseurs.forEach((e, i) => list.push({ type: "dresseur", array: "dresseurs", index: i, data: e, label: e.id || e.dresseur || `dr ${i}` }));
    this.zone.pnj_ennemis.forEach((e, i) => list.push({ type: "pnj", array: "pnj_ennemis", index: i, data: e, label: e.id || `pnj ${i}` }));
    return list;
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
    const onChange = () => { Core.markDirty("zones.json"); this.draw(); InstanceList.render(); };
    if (!this.selected) {
      Inspector.show(this.zone, "zone", "entity", onChange);
      return;
    }
    Inspector.show(this.selected.data, this.selected.type, "entity", onChange);
  },

  hitTest(wx, wy) {
    const lists = [
      { arr: null, type: "spawn", data: this.zone.spawn_joueur, r: 18 },
      { arr: "pnj_ennemis", type: "pnj" },
      { arr: "dresseurs", type: "dresseur" },
      { arr: "mobs", type: "mob" },
    ];
    for (const L of lists) {
      if (L.data) {
        if (Math.hypot(wx - L.data.x, wy - L.data.y) < (L.r || 26)) {
          return { type: L.type, array: L.arr, index: -1, data: L.data };
        }
        continue;
      }
      for (let i = this.zone[L.arr].length - 1; i >= 0; i--) {
        const e = this.zone[L.arr][i];
        if (Math.hypot(wx - e.x, wy - e.y) < 26) {
          return { type: L.type, array: L.arr, index: i, data: e };
        }
      }
    }
    return null;
  },

  onDown(e) {
    if (e.button === 1 || (e.button === 0 && e.altKey)) {
      this.panning = true; return;
    }
    const p = this.worldPos(e);
    if (this.tool === "select") {
      const hit = this.hitTest(p.x, p.y);
      if (hit) { this.select(hit); this.drag = { ox: p.x - hit.data.x, oy: p.y - hit.data.y, data: hit.data }; }
      else { this.selected = null; this.showInspector(); InstanceList.render(); this.draw(); }
      return;
    }
    if (this.tool === "spawn") {
      this.zone.spawn_joueur = { x: p.x, y: p.y };
      this.select({ type: "spawn", array: null, index: -1, data: this.zone.spawn_joueur });
      this.changed(); return;
    }
    const templates = {
      mob: () => ({ id: "mob_" + uid(), creature: firstKey("creatures.json") || "zouglou", x: p.x, y: p.y }),
      dresseur: () => ({ id: "dr_" + uid(), dresseur: firstKey("dresseurs.json") || "dresseur_test", combat: firstKey("combats.json") || "", portee: 80, x: p.x, y: p.y }),
      pnj_dem: () => ({ id: "pnj_" + uid(), nom: { fr:"PNJ", eng:"NPC", jap:"" }, sprite: "spr_ennemie_testD1", comportement: "demander", combat_type: "tb", combat: "", portee: 100, x: p.x, y: p.y }),
      pnj_for: () => ({ id: "pnj_" + uid(), nom: { fr:"Aggressif", eng:"Aggro", jap:"" }, sprite: "spr_chien_ennemie", comportement: "forcer", combat_type: "rt", creature: "", portee: 120, x: p.x, y: p.y }),
    };
    const arrMap = { mob: "mobs", dresseur: "dresseurs", pnj_dem: "pnj_ennemis", pnj_for: "pnj_ennemis" };
    const typeMap = { mob: "mob", dresseur: "dresseur", pnj_dem: "pnj", pnj_for: "pnj" };
    const ent = templates[this.tool]?.();
    if (!ent) return;
    const arr = arrMap[this.tool];
    this.zone[arr].push(ent);
    this.select({ type: typeMap[this.tool], array: arr, index: this.zone[arr].length - 1, data: ent });
    this.changed();
  },

  onMove(e) {
    if (this.panning) return;
    if (!this.drag) return;
    const p = this.worldPos(e);
    this.drag.data.x = clamp(p.x - this.drag.ox, 0, this.zone.largeur);
    this.drag.data.y = clamp(p.y - this.drag.oy, 0, this.zone.hauteur);
    Inspector.syncPosition(this.drag.data.x, this.drag.data.y);
    this.draw();
  },

  onUp() { this.drag = null; this.panning = false; },

  onKey(e) {
    if (e.target.tagName === "INPUT" || e.target.tagName === "TEXTAREA" || e.target.tagName === "SELECT") return;
    if ((e.key === "Delete" || e.key === "Backspace") && this.selected?.array) {
      e.preventDefault();
      this.deleteSelected();
    }
    if (!this.selected?.data) return;
    const step = e.shiftKey ? 10 : 1;
    if (e.key === "ArrowLeft") { this.selected.data.x -= step; this.changed(); Inspector.syncPosition(this.selected.data.x, this.selected.data.y); }
    if (e.key === "ArrowRight") { this.selected.data.x += step; this.changed(); Inspector.syncPosition(this.selected.data.x, this.selected.data.y); }
    if (e.key === "ArrowUp") { this.selected.data.y -= step; this.changed(); Inspector.syncPosition(this.selected.data.x, this.selected.data.y); }
    if (e.key === "ArrowDown") { this.selected.data.y += step; this.changed(); Inspector.syncPosition(this.selected.data.x, this.selected.data.y); }
  },

  deleteSelected() {
    if (!this.selected?.array) return;
    this.zone[this.selected.array].splice(this.selected.index, 1);
    this.selected = null;
    this.showInspector();
    InstanceList.render();
    this.changed();
  },

  changed() { Core.markDirty("zones.json"); this.draw(); InstanceList.render(); },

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

    if (this.simMode || isSel) {
      const portee = ent.portee || ent.portee_interaction || 80;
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
      ctx.fillStyle = { mob: "#5bc0eb", dresseur: "#ffd166", pnj: ent.comportement === "forcer" ? "#ff6b6b" : "#9b7bff", spawn: "#3ecf8e" }[type] || "#888";
      ctx.beginPath(); ctx.arc(x, y, 14, 0, Math.PI * 2); ctx.fill();
    }

    if (isSel) {
      ctx.strokeStyle = "#6c9cff"; ctx.lineWidth = 2;
      ctx.strokeRect(x - r - 4, y - r - 4, (r + 4) * 2, (r + 4) * 2);
    }

    ctx.fillStyle = "#fff"; ctx.font = "bold 10px system-ui"; ctx.textAlign = "center";
    ctx.fillText(ent.id || ent.creature || type, x, y + r + 14);
    ctx.textAlign = "left";
  },

  draw() {
    const ctx = this.ctx, z = this.zone;
    if (!z) return;
    ctx.clearRect(0, 0, z.largeur, z.hauteur);
    ctx.fillStyle = "#12141d";
    ctx.fillRect(0, 0, z.largeur, z.hauteur);

    if (this.bgImg) ctx.drawImage(this.bgImg, 0, 0, z.largeur, z.hauteur);
    else {
      ctx.strokeStyle = "#252b40"; ctx.lineWidth = 1;
      for (let x = 0; x < z.largeur; x += 32) { ctx.beginPath(); ctx.moveTo(x, 0); ctx.lineTo(x, z.hauteur); ctx.stroke(); }
      for (let y = 0; y < z.hauteur; y += 32) { ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(z.largeur, y); ctx.stroke(); }
    }

    const toLoad = [];
    if (z.fond && !this.imgCache.has(z.fond) && !this.failedSprites.has(z.fond))
      toLoad.push(this.loadImg(z.fond).then(img => { if (img) this.bgImg = img; }));
    for (const inst of this.allInstances()) {
      const s = this.spriteFor(inst.data, inst.type);
      if (s && !this.imgCache.has(s) && !this.failedSprites.has(s)) toLoad.push(this.loadImg(s));
    }
    if (toLoad.length && !this._redrawScheduled) {
      this._redrawScheduled = true;
      Promise.all(toLoad).finally(() => { this._redrawScheduled = false; this.draw(); });
    }

    if (z.spawn_joueur) this.drawEntitySync(ctx, z.spawn_joueur, "spawn", this.selected?.type === "spawn");
    z.mobs.forEach((e, i) => this.drawEntitySync(ctx, e, "mob", this.selected?.array === "mobs" && this.selected.index === i));
    z.dresseurs.forEach((e, i) => this.drawEntitySync(ctx, e, "dresseur", this.selected?.array === "dresseurs" && this.selected.index === i));
    z.pnj_ennemis.forEach((e, i) => this.drawEntitySync(ctx, e, "pnj", this.selected?.array === "pnj_ennemis" && this.selected.index === i));
  },
};

const InstanceList = {
  render() {
    const el = document.getElementById("instance-list");
    if (!el || !RoomEditor.zone) return;
    el.innerHTML = "";
    const groups = [
      { title: "Spawn", items: [{ type: "spawn", array: null, index: -1, data: RoomEditor.zone.spawn_joueur, label: "Joueur" }] },
      { title: "Mobs", items: RoomEditor.zone.mobs.map((e, i) => ({ type: "mob", array: "mobs", index: i, data: e, label: e.id || e.creature })) },
      { title: "Dresseurs", items: RoomEditor.zone.dresseurs.map((e, i) => ({ type: "dresseur", array: "dresseurs", index: i, data: e, label: e.id || e.dresseur })) },
      { title: "PNJ ennemis", items: RoomEditor.zone.pnj_ennemis.map((e, i) => ({ type: "pnj", array: "pnj_ennemis", index: i, data: e, label: (e.comportement === "forcer" ? "!! " : "? ") + (e.id || i) })) },
    ];
    for (const g of groups) {
      if (!g.items.length && g.title !== "Spawn") continue;
      el.appendChild(Object.assign(document.createElement("div"), { className: "inst-grp", textContent: g.title }));
      for (const it of g.items) {
        const d = document.createElement("div");
        const sel = RoomEditor.selected?.data === it.data;
        d.className = "inst-item" + (sel ? " on" : "");
        d.innerHTML = `<span class="dot dot-${it.type}"></span>${it.label}`;
        d.onclick = () => RoomEditor.select(it);
        el.appendChild(d);
      }
    }
  },
};

function uid() { return Date.now().toString(36).slice(-5); }
function firstKey(file) { return Object.keys(Core.files[file]?.data || {})[0]; }
function clamp(v, a, b) { return Math.max(a, Math.min(b, v)); }
