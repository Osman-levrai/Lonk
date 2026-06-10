/* Lonk Engine — Core */
"use strict";

const Core = {
  projectDir: null, dataDir: null, files: {}, dirty: {}, timers: {},
  dataFile: null, dataEntry: null,

  DATA_FILES: [
    "creatures.json", "moves.json", "dresseurs.json", "talents.json",
    "combats.json", "dialogues.json", "cinematiques.json", "zones.json",
  ],

  NAV: [
    { grp: "Niveaux", items: [{ id: "rooms", label: "Éditeur de rooms", icon: "🗺" }] },
    { grp: "Données", items: [
      { id: "creatures.json", label: "Créatures" },
      { id: "moves.json", label: "Attaques" },
      { id: "dresseurs.json", label: "Dresseurs" },
      { id: "talents.json", label: "Talents" },
      { id: "combats.json", label: "Combats" },
    ]},
    { grp: "Narration", items: [
      { id: "dialogues.json", label: "Dialogues" },
      { id: "cinematiques.json", label: "Cinématiques" },
    ]},
  ],

  SCHEMAS: {
    "creatures.json": () => ({ nom:L(), description:L(), type:"OCEAN", sprite:"spr_sandbag_idle_sd", scale:2, stats:{hp:100,attaque:50,defense:50,attaque_spe:10,defense_spe:10,vitesse:50}, moves:[], talent:"none", taux_capture:0.4 }),
    "moves.json": () => ({ nom:L(), description:L(), type:"OCEAN", categorie:"PHYSIQUE", attaque:40, pp_max:3, priorite:0, range:"solo" }),
    "dresseurs.json": () => ({ nom:L(), description:L(), type:"OCEAN", sprite:"spr_lucien_iddle_d", scale:2, stats:{hp:100,attaque:50,defense:50,attaque_spe:10,defense_spe:10,vitesse:50}, moves:[], talent:"none" }),
    "talents.json": () => ({ nom:L(), description:L(), effets:[] }),
    "combats.json": () => ({ type:"dresseur", nom:L(), joueur:{dresseur:"dresseur_test",equipe:[]}, ennemi:{dresseur:"",equipe:[],creature:""} }),
    "dialogues.json": () => ({ should_pause:true, box:{x:50,y:400,w:700,h:120}, casting:[], lignes:[] }),
    "cinematiques.json": () => ({ nom:L(), etapes:[] }),
  },
};

function L() { return { fr:"", eng:"", jap:"" }; }

Core.markDirty = function(name) {
  this.dirty[name] = true;
  UI.setStatus("Enregistrement…");
  clearTimeout(this.timers[name]);
  this.timers[name] = setTimeout(() => this.save(name), 500);
};

Core.save = async function(name) {
  if (!this.dataDir || !this.files[name]) return;
  try {
    const fh = await this.dataDir.getFileHandle(name, { create: true });
    const w = await fh.createWritable();
    await w.write(JSON.stringify(this.files[name].data, null, 2) + "\n");
    await w.close();
    UI.setStatus("✓ " + name + " — " + new Date().toLocaleTimeString(), true);
  } catch (e) { UI.setStatus("Erreur : " + e.message); }
};

Core.openProject = async function() {
  if (!window.showDirectoryPicker) { alert("Chrome ou Edge requis."); return; }
  try {
    this.projectDir = await window.showDirectoryPicker({ mode: "readwrite" });
    this.dataDir = await this.projectDir.getDirectoryHandle("datafiles").then(d => d.getDirectoryHandle("data"));
  } catch { return; }
  await Assets.scanProject(this.projectDir);
  for (const f of this.DATA_FILES) {
    let data = {};
    try { data = JSON.parse(await (await (await this.dataDir.getFileHandle(f)).getFile()).text()); } catch {}
    this.files[f] = { data };
  }
  const zones = this.files["zones.json"].data;
  for (const rn of Assets.manifest.rooms || []) {
    if (!zones[rn]) zones[rn] = { nom: L(), ost: "", fond: "", largeur: 1366, hauteur: 768, mobs: [], dresseurs: [], pnj_ennemis: [] };
  }
  UI.hideWelcome();
  UI.renderNav();
  UI.showView("rooms");
};

Core.renderDataForm = function() {
  const file = this.dataFile, key = this.dataEntry, data = this.files[file]?.data;
  const panel = document.getElementById("form-panel");
  if (!key || !data?.[key]) { panel.innerHTML = `<p class="vide">Sélectionne ou crée une entrée</p>`; return; }
  panel.innerHTML = `
    <div class="titre-row">
      <h2>${key}</h2>
      <button class="sec mini" id="btn-dup">Dupliquer</button>
      <button class="danger mini" id="btn-del-entry">Supprimer</button>
      <button class="sec mini" id="btn-raw">JSON brut</button>
    </div>
    <div id="data-inspector"></div>`;
  document.getElementById("btn-dup").onclick = () => Core.duplicateEntry();
  document.getElementById("btn-del-entry").onclick = () => Core.deleteEntry();
  document.getElementById("btn-raw").onclick = () => Core.toggleRaw();
  const inspEl = document.getElementById("data-inspector");
  Inspector._el = inspEl;
  Inspector.show(data[key], file, "data", () => Core.markDirty(file));
};

Core.toggleRaw = function() {
  const file = this.dataFile, key = this.dataEntry;
  const ent = this.files[file].data[key];
  const el = document.getElementById("data-inspector");
  if (el.querySelector("textarea")) { Core.renderDataForm(); return; }
  el.innerHTML = `<textarea class="raw-json">${JSON.stringify(ent, null, 2)}</textarea>`;
  el.querySelector("textarea").oninput = e => {
    try { this.files[file].data[key] = JSON.parse(e.target.value); Core.markDirty(file); } catch {}
  };
};

Core.duplicateEntry = function() {
  const n = prompt("Id de la copie:", this.dataEntry + "_copie");
  if (!n || this.files[this.dataFile].data[n]) return;
  this.files[this.dataFile].data[n] = JSON.parse(JSON.stringify(this.files[this.dataFile].data[this.dataEntry]));
  this.dataEntry = n; Core.markDirty(this.dataFile); UI.renderEntryList(); Core.renderDataForm();
};

Core.deleteEntry = function() {
  if (!confirm("Supprimer « " + this.dataEntry + " » ?")) return;
  delete this.files[this.dataFile].data[this.dataEntry];
  this.dataEntry = Object.keys(this.files[this.dataFile].data)[0];
  Core.markDirty(this.dataFile); UI.renderEntryList(); Core.renderDataForm();
};

Core.newEntry = function() {
  const n = prompt("Nouvel id (identifiant unique):");
  if (!n || this.files[this.dataFile].data[n]) return;
  this.files[this.dataFile].data[n] = (this.SCHEMAS[this.dataFile] || (() => ({})))();
  this.dataEntry = n; Core.markDirty(this.dataFile); UI.renderEntryList(); Core.renderDataForm();
};

const UI = {
  setStatus(t, ok) { const s = document.getElementById("statut"); s.textContent = t; s.className = ok ? "ok" : ""; },
  hideWelcome() { document.getElementById("welcome").classList.add("hidden"); document.getElementById("shell").classList.remove("hidden"); },
  renderNav() {
    const nav = document.getElementById("nav"); nav.innerHTML = "";
    for (const g of Core.NAV) {
      nav.appendChild(Object.assign(document.createElement("div"), { className: "nav-grp", textContent: g.grp }));
      for (const it of g.items) {
        const d = document.createElement("div"); d.className = "nav-item";
        d.textContent = (it.icon ? it.icon + " " : "") + it.label;
        d.onclick = () => { document.querySelectorAll(".nav-item").forEach(n => n.classList.remove("on")); d.classList.add("on"); UI.showView(it.id); };
        nav.appendChild(d);
      }
    }
    nav.querySelector(".nav-item")?.classList.add("on");
  },
  showView(id) {
    document.getElementById("view-rooms").classList.toggle("hidden", id !== "rooms");
    document.getElementById("view-data").classList.toggle("hidden", id === "rooms");
    if (id === "rooms") {
      Inspector.mount(document.getElementById("inspector-panel"));
      UI.renderRoomList();
      return;
    }
    Core.dataFile = id;
    Core.dataEntry = Object.keys(Core.files[id]?.data || {})[0];
    UI.renderEntryList();
    Core.renderDataForm();
  },
  renderEntryList() {
    const list = document.getElementById("entry-list");
    const data = Core.files[Core.dataFile]?.data || {};
    list.innerHTML = `<input placeholder="Filtrer…" id="entry-q"><button class="sec" style="width:100%;margin-top:4px" id="entry-new">+ Nouvelle entrée</button>`;
    document.getElementById("entry-new").onclick = () => Core.newEntry();
    const q = document.getElementById("entry-q");
    const render = () => {
      list.querySelectorAll(".entry").forEach(e => e.remove());
      Object.keys(data).filter(k => !q.value || k.toLowerCase().includes(q.value.toLowerCase())).forEach(k => {
        const d = document.createElement("div"); d.className = "entry" + (k === Core.dataEntry ? " on" : "");
        d.textContent = k;
        d.onclick = () => { Core.dataEntry = k; UI.renderEntryList(); Core.renderDataForm(); };
        list.appendChild(d);
      });
    };
    q.oninput = render; render();
  },
  renderRoomList() {
    const list = document.getElementById("room-list"); list.innerHTML = "";
    const zones = Core.files["zones.json"].data;
    const rooms = [...new Set([...(Assets.manifest.rooms || []), ...Object.keys(zones)])].sort();
    for (const rn of rooms) {
      const z = zones[rn] || {};
      const card = document.createElement("div"); card.className = "room-card";
      const n = (z.mobs?.length||0) + (z.dresseurs?.length||0) + (z.pnj_ennemis?.length||0);
      card.innerHTML = `<b>${rn}</b><span>${n} instance${n>1?"s":""} · ${z.largeur||"?"}×${z.hauteur||"?"}</span>`;
      card.onclick = () => {
        document.querySelectorAll(".room-card").forEach(c => c.classList.remove("on"));
        card.classList.add("on");
        if (!zones[rn]) zones[rn] = { nom: L(), fond: "", largeur: Assets.manifest.roomsMeta?.[rn]?.w || 1366, hauteur: Assets.manifest.roomsMeta?.[rn]?.h || 768, mobs: [], dresseurs: [], pnj_ennemis: [] };
        RoomEditor.loadRoom(rn, zones[rn]);
        document.getElementById("room-title").textContent = rn;
      };
      list.appendChild(card);
    }
    const active = document.querySelector(".room-card.on") || list.querySelector(".room-card");
    active?.click();
  },
};

document.addEventListener("DOMContentLoaded", async () => {
  await Assets.loadManifestFallback();
  document.getElementById("btn-open").onclick = () => Core.openProject();
  document.getElementById("btn-open2")?.addEventListener("click", () => Core.openProject());
  Inspector.mount(document.getElementById("inspector-panel"));
  RoomEditor.init(document.getElementById("room-canvas"));
  document.querySelectorAll(".tool-btn").forEach(b => b.onclick = () => RoomEditor.setTool(b.dataset.tool));
  document.getElementById("sim-toggle").checked = true;
  document.getElementById("sim-toggle").onchange = e => { RoomEditor.simMode = e.target.checked; RoomEditor.draw(); };
  document.getElementById("btn-new-room").onclick = () => {
    const n = prompt("Nom exact de la room GameMaker:");
    if (!n) return;
    Core.files["zones.json"].data[n] = { nom: L(), fond: "", largeur: 1366, hauteur: 768, mobs: [], dresseurs: [], pnj_ennemis: [] };
    if (!Assets.manifest.rooms.includes(n)) Assets.manifest.rooms.push(n);
    Core.markDirty("zones.json"); UI.renderRoomList();
  };
  document.getElementById("btn-del-inst")?.addEventListener("click", () => RoomEditor.deleteSelected());
  Assets.renderBrowser(document.getElementById("asset-grid"), document.getElementById("asset-search"), name => {
    if (RoomEditor.selected?.data) {
      if (RoomEditor.selected.type === "mob") return;
      if ("sprite" in RoomEditor.selected.data) RoomEditor.selected.data.sprite = name;
      Core.markDirty("zones.json");
      RoomEditor.imgCache.delete(name);
      RoomEditor.loadImg(name);
      RoomEditor.showInspector();
      RoomEditor.changed();
    } else if (RoomEditor.zone) {
      RoomEditor.zone.fond = name;
      Core.markDirty("zones.json");
      RoomEditor.reloadBackground();
      RoomEditor.showInspector();
    }
  });
});
