/* Lonk Engine — Room / Level editor */
"use strict";

const RoomEditor = {
  roomName: null, zone: null, tool: "select", selected: null, drag: null,
  simMode: false, scale: 0.55, canvas: null, ctx: null, bgImg: null,

  init(canvas) {
    this.canvas = canvas; this.ctx = canvas.getContext("2d");
    canvas.onmousedown = e => this.onDown(e);
    canvas.onmousemove = e => this.onMove(e);
    canvas.onmouseup = () => { this.drag = null; };
    canvas.onwheel = e => { e.preventDefault(); this.scale = Math.max(0.2, Math.min(1.2, this.scale + (e.deltaY > 0 ? -0.05 : 0.05))); this.resize(); this.draw(); };
  },

  loadRoom(name, zone) {
    this.roomName = name; this.zone = zone; this.selected = null; this.bgImg = null;
    zone.largeur = zone.largeur || Assets.manifest?.roomsMeta?.[name]?.w || 1366;
    zone.hauteur = zone.hauteur || Assets.manifest?.roomsMeta?.[name]?.h || 768;
    zone.mobs = zone.mobs || []; zone.dresseurs = zone.dresseurs || [];
    zone.pnj_ennemis = zone.pnj_ennemis || [];
    zone.spawn_joueur = zone.spawn_joueur || { x: 200, y: 400 };
    zone.nom = zone.nom || { fr: name, eng: name, jap: "" };
    if (zone.fond) Assets.getSpriteUrl(zone.fond).then(url => {
      if (!url) return; const img = new Image(); img.onload = () => { this.bgImg = img; this.draw(); }; img.src = url;
    });
    this.resize(); this.draw();
    PropsPanel.render(null, zone, this._changed.bind(this));
  },

  _changed() { Core.markDirty("zones.json"); this.draw(); },

  resize() {
    const z = this.zone; if (!z) return;
    this.canvas.width = z.largeur; this.canvas.height = z.hauteur;
    this.canvas.style.width = Math.round(z.largeur * this.scale) + "px";
    this.canvas.style.height = Math.round(z.hauteur * this.scale) + "px";
  },

  worldPos(e) {
    const r = this.canvas.getBoundingClientRect();
    return { x: Math.round((e.clientX - r.left) / this.scale), y: Math.round((e.clientY - r.top) / this.scale) };
  },

  hitTest(wx, wy) {
    if (this.zone.spawn_joueur && Math.hypot(wx - this.zone.spawn_joueur.x, wy - this.zone.spawn_joueur.y) < 20)
      return { type: "spawn", array: null, index: -1, data: this.zone.spawn_joueur };
    for (const [arr, type] of [["dresseurs", "dresseur"], ["pnj_ennemis", "pnj"], ["mobs", "mob"]]) {
      for (let i = 0; i < this.zone[arr].length; i++) {
        const e = this.zone[arr][i];
        if (Math.hypot(wx - e.x, wy - e.y) < 28) return { type, array: arr, index: i, data: e };
      }
    }
    return null;
  },

  onDown(e) {
    const p = this.worldPos(e);
    if (this.tool === "select") {
      this.selected = this.hitTest(p.x, p.y);
      if (this.selected?.array) this.drag = { data: this.selected.data, ...p };
      PropsPanel.render(this.selected, this.zone, this._changed.bind(this));
      this.draw(); return;
    }
    if (this.tool === "spawn") { this.zone.spawn_joueur = { x: p.x, y: p.y }; this._changed(); return; }
    const add = {
      mob: () => ({ id: "mob_" + Date.now().toString(36).slice(-4), creature: Object.keys(Core.files["creatures.json"]?.data || {})[0] || "zouglou", x: p.x, y: p.y }),
      dresseur: () => ({ id: "dr_" + Date.now().toString(36).slice(-4), dresseur: "dresseur_test", combat: "test_sauvage", portee: 80, x: p.x, y: p.y }),
      pnj_dem: () => ({ id: "pnj_" + Date.now().toString(36).slice(-4), sprite: "spr_ennemie_testD1", comportement: "demander", combat_type: "tb", combat: "test_sauvage", portee: 100, x: p.x, y: p.y }),
      pnj_for: () => ({ id: "pnj_" + Date.now().toString(36).slice(-4), sprite: "spr_chien_ennemie", comportement: "forcer", combat_type: "rt", creature: "basilic", portee: 120, x: p.x, y: p.y }),
    };
    const arrMap = { mob: "mobs", dresseur: "dresseurs", pnj_dem: "pnj_ennemis", pnj_for: "pnj_ennemis" };
    const ent = add[this.tool]?.(); if (!ent) return;
    const arr = arrMap[this.tool];
    this.zone[arr].push(ent);
    this.selected = { type: this.tool, array: arr, index: this.zone[arr].length - 1, data: ent };
    PropsPanel.render(this.selected, this.zone, this._changed.bind(this));
    this._changed();
  },

  onMove(e) {
    if (!this.drag) return;
    const p = this.worldPos(e);
    this.drag.data.x = p.x; this.drag.data.y = p.y;
    this._changed();
  },

  deleteSelected() {
    if (!this.selected?.array) return;
    this.zone[this.selected.array].splice(this.selected.index, 1);
    this.selected = null;
    PropsPanel.render(null, this.zone, this._changed.bind(this));
    this._changed();
  },

  setTool(t) { this.tool = t; document.querySelectorAll(".tool-btn").forEach(b => b.classList.toggle("on", b.dataset.tool === t)); },

  async drawEntity(ctx, ent, type, sel) {
    const x = ent.x, y = ent.y;
    let spr = ent.sprite;
    if (type === "mob") spr = Core.files["creatures.json"]?.data?.[ent.creature]?.sprite || spr;
    if (type === "dresseur") spr = Core.files["dresseurs.json"]?.data?.[ent.dresseur]?.sprite || spr;
    const url = spr ? await Assets.getSpriteUrl(spr) : null;
    const r = sel ? 30 : 22;
    if (url) {
      const img = await new Promise(res => { const i = new Image(); i.onload = () => res(i); i.onerror = () => res(null); i.src = url; });
      if (img) ctx.drawImage(img, x - r, y - r, r * 2, r * 2);
    } else {
      ctx.fillStyle = { mob: "#5bc0eb", dresseur: "#ffd166", pnj: ent.comportement === "forcer" ? "#ff6b6b" : "#9b7bff" }[type] || "#888";
      ctx.beginPath(); ctx.arc(x, y, 14, 0, Math.PI * 2); ctx.fill();
    }
    if (this.simMode || sel) {
      const portee = ent.portee || 80;
      ctx.strokeStyle = ent.comportement === "forcer" ? "rgba(255,80,80,.4)" : "rgba(150,120,255,.35)";
      ctx.beginPath(); ctx.arc(x, y, portee, 0, Math.PI * 2); ctx.stroke();
    }
    ctx.fillStyle = "#fff"; ctx.font = "10px sans-serif"; ctx.textAlign = "center";
    ctx.fillText(ent.id || ent.creature || "?", x, y + 34); ctx.textAlign = "left";
  },

  draw() {
    const ctx = this.ctx, z = this.zone; if (!z) return;
    ctx.fillStyle = "#141824"; ctx.fillRect(0, 0, z.largeur, z.hauteur);
    if (this.bgImg) ctx.drawImage(this.bgImg, 0, 0, z.largeur, z.hauteur);
    else {
      ctx.strokeStyle = "#252b40";
      for (let x = 0; x < z.largeur; x += 32) { ctx.beginPath(); ctx.moveTo(x, 0); ctx.lineTo(x, z.hauteur); ctx.stroke(); }
      for (let y = 0; y < z.hauteur; y += 32) { ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(z.largeur, y); ctx.stroke(); }
    }
    const sp = z.spawn_joueur;
    if (sp) { ctx.fillStyle = "#3ecf8e"; ctx.beginPath(); ctx.arc(sp.x, sp.y, 8, 0, Math.PI * 2); ctx.fill(); }
    (async () => {
      for (let i = 0; i < z.mobs.length; i++) await this.drawEntity(ctx, z.mobs[i], "mob", this.selected?.array === "mobs" && this.selected.index === i);
      for (let i = 0; i < z.dresseurs.length; i++) await this.drawEntity(ctx, z.dresseurs[i], "dresseur", this.selected?.array === "dresseurs" && this.selected.index === i);
      for (let i = 0; i < z.pnj_ennemis.length; i++) await this.drawEntity(ctx, z.pnj_ennemis[i], "pnj", this.selected?.array === "pnj_ennemis" && this.selected.index === i);
    })();
  },
};

const PropsPanel = {
  el: null,
  mount(el) { this.el = el; },

  bind(el, zone, onChange) {
    el.querySelectorAll("[data-f]").forEach(inp => {
      inp.oninput = inp.onchange = () => {
        const path = inp.dataset.f.split(".");
        let o = path.length > 1 && path[0] === "zone" ? zone : (RoomEditor.selected?.data);
        if (!o) return;
        for (let i = (path[0] === "zone" ? 1 : 0); i < path.length - 1; i++) o = o[path[i]] = o[path[i]] || {};
        const last = path[path.length - 1];
        o[last] = inp.type === "number" ? Number(inp.value) : inp.value;
        if (path.includes("fond")) { RoomEditor.bgImg = null; RoomEditor.loadRoom(RoomEditor.roomName, zone); }
        if (path.includes("largeur") || path.includes("hauteur")) RoomEditor.resize();
        onChange();
      };
    });
    el.querySelectorAll("[data-ac]").forEach(inp => Assets.mountAutocomplete(inp, inp.dataset.ac, () => inp.dispatchEvent(new Event("input"))));
    el.querySelector("#btn-del")?.addEventListener("click", () => RoomEditor.deleteSelected());
  },

  render(sel, zone, onChange) {
    if (!this.el) return;
    if (!sel?.data) {
      this.el.innerHTML = `
        <h3>Zone : ${RoomEditor.roomName}</h3>
        <div class="prop"><label>Nom FR</label><input data-f="zone.nom.fr" value="${zone.nom?.fr || ""}"></div>
        <div class="prop"><label>Fond (sprite room)</label><input data-ac="sprites" data-f="zone.fond" value="${zone.fond || ""}"></div>
        <div class="prop"><label>OST</label><input data-ac="sounds" data-f="zone.ost" value="${zone.ost || ""}"></div>
        <div class="prop"><label>Largeur</label><input type="number" data-f="zone.largeur" value="${zone.largeur}"></div>
        <div class="prop"><label>Hauteur</label><input type="number" data-f="zone.hauteur" value="${zone.hauteur}"></div>
        <p style="font-size:11px;color:var(--mut);margin-top:12px;line-height:1.5">
          <b style="color:var(--mob)">● Mob</b> capturable &nbsp;
          <b style="color:var(--dresseur)">● Dresseur</b> demande combat &nbsp;
          <b style="color:var(--pnj-dem)">● PNJ</b> demande &nbsp;
          <b style="color:var(--pnj-for)">● PNJ</b> force
        </p>`;
      this.bind(this.el, zone, onChange); return;
    }
    const e = sel.data;
    this.el.innerHTML = `
      <h3>${sel.type} — ${e.id || "?"}</h3>
      <div class="prop"><label>Id unique</label><input data-f="id" value="${e.id || ""}"></div>
      <div class="prop"><label>X</label><input type="number" data-f="x" value="${e.x}"></div>
      <div class="prop"><label>Y</label><input type="number" data-f="y" value="${e.y}"></div>
      ${sel.array === "mobs" ? `<div class="prop"><label>Créature</label><select data-f="creature">${Object.keys(Core.files["creatures.json"]?.data||{}).map(c=>`<option ${c===e.creature?"selected":""}>${c}</option>`).join("")}</select></div>` : ""}
      ${sel.array === "dresseurs" ? `
        <div class="prop"><label>Dresseur</label><select data-f="dresseur">${opts(Core.files["dresseurs.json"]?.data,e.dresseur)}</select></div>
        <div class="prop"><label>Combat</label><select data-f="combat">${opts(Core.files["combats.json"]?.data,e.combat,true)}</select></div>
        <div class="prop"><label>Cinématique</label><select data-f="cinematique">${opts(Core.files["cinematiques.json"]?.data,e.cinematique,true)}</select></div>
        <div class="prop"><label>Portée</label><input type="number" data-f="portee" value="${e.portee||80}"></div>` : ""}
      ${sel.array === "pnj_ennemis" ? `
        <div class="prop"><label>Sprite</label><input data-ac="sprites" data-f="sprite" value="${e.sprite||""}"></div>
        <div class="prop"><label>Comportement</label><select data-f="comportement"><option ${e.comportement==="demander"?"selected":""}>demander</option><option ${e.comportement==="forcer"?"selected":""}>forcer</option></select></div>
        <div class="prop"><label>Combat type</label><select data-f="combat_type"><option ${e.combat_type==="tb"?"selected":""}>tb</option><option ${e.combat_type==="rt"?"selected":""}>rt</option></select></div>
        <div class="prop"><label>Combat TB</label><select data-f="combat">${opts(Core.files["combats.json"]?.data,e.combat,true)}</select></div>
        <div class="prop"><label>Créature RT</label><select data-f="creature">${opts(Core.files["creatures.json"]?.data,e.creature,true)}</select></div>
        <div class="prop"><label>Portée zone</label><input type="number" data-f="portee" value="${e.portee||100}"></div>` : ""}
      <button class="danger mini" id="btn-del" style="margin-top:10px">Supprimer</button>`;
    this.bind(this.el, zone, onChange);
  },
};

function opts(data, cur, empty) {
  const keys = Object.keys(data || {});
  if (empty) keys.unshift("");
  return keys.map(k => `<option value="${k}" ${k === cur ? "selected" : ""}>${k || "(aucun)"}</option>`).join("");
}
