/* Lonk Engine — Core: fichiers, navigation, formulaires données */
"use strict";

const Core = {
  projectDir: null,
  dataDir: null,
  files: {},
  dirty: {},
  timers: {},
  view: "welcome",
  dataFile: null,
  dataEntry: null,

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
    "creatures.json": { g: () => ({ nom:L(), description:L(), type:"OCEAN", sprite:"spr_sandbag_idle_sd", scale:2, stats:{hp:100,attaque:50,defense:50,attaque_spe:10,defense_spe:10,vitesse:50}, moves:[], talent:"none", taux_capture:0.4 }) },
    "moves.json": { g: () => ({ nom:L(), description:L(), type:"OCEAN", categorie:"PHYSIQUE", attaque:40, pp_max:3, priorite:0, range:"solo" }) },
    "dresseurs.json": { g: () => ({ nom:L(), description:L(), type:"OCEAN", sprite:"spr_lucien_iddle_d", scale:2, stats:{hp:100,attaque:50,defense:50,attaque_spe:10,defense_spe:10,vitesse:50}, moves:[], talent:"none" }) },
    "talents.json": { g: () => ({ nom:L(), description:L(), effets:[] }) },
    "combats.json": { g: () => ({ type:"dresseur", nom:L(), joueur:{dresseur:"dresseur_test",equipe:[]}, ennemi:{dresseur:"",equipe:[],creature:""} }) },
    "dialogues.json": { g: () => ({ should_pause:true, box:{x:50,y:400,w:700,h:120}, casting:[], lignes:[] }) },
    "cinematiques.json": { g: () => ({ nom:L(), etapes:[] }) },
  },
};

function L() { return { fr:"", eng:"", jap:"" }; }

Core.markDirty = function(name) {
  this.dirty[name] = true;
  UI.setStatus("Enregistrement…");
  clearTimeout(this.timers[name]);
  this.timers[name] = setTimeout(() => this.save(name), 600);
};

Core.save = async function(name) {
  if (!this.dataDir || !this.files[name]) return;
  try {
    const fh = await this.dataDir.getFileHandle(name, { create: true });
    const w = await fh.createWritable();
    await w.write(JSON.stringify(this.files[name].data, null, 2) + "\n");
    await w.close();
    this.dirty[name] = false;
    UI.setStatus("✓ " + name + " enregistré", true);
  } catch (e) { UI.setStatus("Erreur : " + e.message); }
};

Core.openProject = async function() {
  if (!window.showDirectoryPicker) { alert("Utilise Chrome ou Edge."); return; }
  try {
    this.projectDir = await window.showDirectoryPicker({ mode: "readwrite" });
    this.dataDir = await this.projectDir.getDirectoryHandle("datafiles").then(d => d.getDirectoryHandle("data"));
  } catch { return; }
  await Assets.scanProject(this.projectDir);
  for (const f of this.DATA_FILES) {
    let data = {};
    try {
      const fh = await this.dataDir.getFileHandle(f);
      data = JSON.parse(await (await fh.getFile()).text());
    } catch { /* nouveau fichier */ }
    this.files[f] = { data };
  }
  // Assurer une entrée par room GM
  const zones = this.files["zones.json"].data;
  for (const rn of Assets.manifest.rooms || []) {
    if (!zones[rn]) zones[rn] = { nom: L(), ost: "", fond: "", mobs: [], dresseurs: [], pnj_ennemis: [] };
  }
  UI.hideWelcome();
  UI.renderNav();
  UI.showView("rooms");
};

Core.renderDataForm = function() {
  const file = this.dataFile, key = this.dataEntry, data = this.files[file]?.data;
  const panel = document.getElementById("form-panel");
  if (!key || !data?.[key]) { panel.innerHTML = `<p class="vide">Sélectionne une entrée</p>`; return; }
  const ent = data[key];
  panel.innerHTML = `
    <div class="titre-row">
      <h2>${key}</h2>
      <button class="sec mini" onclick="Core.duplicateEntry()">Dupliquer</button>
      <button class="danger mini" onclick="Core.deleteEntry()">Supprimer</button>
      <button class="sec mini" onclick="Core.toggleRaw()">JSON brut</button>
    </div>
    <div id="form-fields"></div>`;
  Forms.render(document.getElementById("form-fields"), file, ent, () => Core.markDirty(file));
};

Core.toggleRaw = function() {
  const file = this.dataFile, key = this.dataEntry, ent = this.files[file].data[key];
  const ff = document.getElementById("form-fields");
  if (ff.querySelector("textarea")) {
    Core.renderDataForm(); return;
  }
  ff.innerHTML = `<textarea style="width:100%;min-height:400px;background:#0e1019;color:#cfe3ff;border:1px solid var(--border);border-radius:8px;padding:12px;font-family:monospace">${JSON.stringify(ent, null, 2)}</textarea>`;
  ff.querySelector("textarea").oninput = e => {
    try { this.files[file].data[key] = JSON.parse(e.target.value); Core.markDirty(file); } catch {}
  };
};

Core.duplicateEntry = function() {
  const n = prompt("Id copie:", this.dataEntry + "_copie");
  if (!n || this.files[this.dataFile].data[n]) return;
  this.files[this.dataFile].data[n] = JSON.parse(JSON.stringify(this.files[this.dataFile].data[this.dataEntry]));
  this.dataEntry = n; Core.markDirty(this.dataFile); UI.renderEntryList(); Core.renderDataForm();
};

Core.deleteEntry = function() {
  if (!confirm("Supprimer " + this.dataEntry + " ?")) return;
  delete this.files[this.dataFile].data[this.dataEntry];
  this.dataEntry = Object.keys(this.files[this.dataFile].data)[0];
  Core.markDirty(this.dataFile); UI.renderEntryList(); Core.renderDataForm();
};

Core.newEntry = function() {
  const n = prompt("Nouvel id:");
  if (!n || this.files[this.dataFile].data[n]) return;
  this.files[this.dataFile].data[n] = (this.SCHEMAS[this.dataFile]?.g || (() => ({})))();
  this.dataEntry = n; Core.markDirty(this.dataFile); UI.renderEntryList(); Core.renderDataForm();
};

const Forms = {
  render(el, file, ent, onChange) {
    el.innerHTML = "";
    const add = (label, node) => { const d = document.createElement("div"); d.className = "champ"; d.innerHTML = `<label>${label}</label>`; d.appendChild(node); el.appendChild(d); };

    if (ent.nom) {
      const g = document.createElement("div"); g.className = "lang-g";
      for (const l of ["fr","eng","jap"]) {
        g.appendChild(document.createElement("em")).textContent = l;
        const inp = document.createElement("input"); inp.value = ent.nom[l] || "";
        inp.oninput = () => { ent.nom[l] = inp.value; onChange(); };
        g.appendChild(inp);
      }
      add("Nom", g);
    }
    if (ent.sprite !== undefined) {
      const inp = document.createElement("input"); inp.value = ent.sprite;
      inp.oninput = () => { ent.sprite = inp.value; onChange(); };
      Assets.mountAutocomplete(inp, "sprites", onChange);
      add("Sprite", inp);
    }
    if (ent.type !== undefined) {
      const sel = mkSelect(Assets.manifest.types || ["OCEAN"], ent.type, v => { ent.type = v; onChange(); });
      add("Type", sel);
    }
    if (ent.taux_capture !== undefined) {
      const inp = document.createElement("input"); inp.type = "number"; inp.step = "0.05"; inp.value = ent.taux_capture;
      inp.oninput = () => { ent.taux_capture = +inp.value; onChange(); };
      add("Taux capture", inp);
    }
    if (ent.stats) {
      const g = document.createElement("div"); g.className = "stats-g";
      for (const s of ["hp","attaque","defense","attaque_spe","defense_spe","vitesse"]) {
        const w = document.createElement("div");
        w.innerHTML = `<label style="font-size:10px;color:var(--mut)">${s}</label>`;
        const inp = document.createElement("input"); inp.type = "number"; inp.value = ent.stats[s];
        inp.oninput = () => { ent.stats[s] = +inp.value; onChange(); };
        w.appendChild(inp); g.appendChild(w);
      }
      add("Stats", g);
    }
    if (ent.moves !== undefined) add("Attaques", Forms.refList(ent, "moves", "moves.json", onChange));
    if (ent.talent !== undefined) add("Talent", Forms.refSelect(ent, "talent", "talents.json", onChange, true));
    if (file === "combats.json") {
      add("Type combat", mkSelect(["dresseur","sauvage"], ent.type, v => { ent.type = v; onChange(); }));
      if (ent.joueur) add("Dresseur joueur", Forms.nestedRef(ent.joueur, "dresseur", "dresseurs.json", onChange));
    }
    if (file === "talents.json" && ent.effets) {
      add("Effets", Forms.effectList(ent, onChange));
    }
    if (file === "cinematiques.json" && ent.etapes) {
      add("Étapes", Forms.stepList(ent, onChange));
    }
  },

  refList(ent, key, refFile, onChange) {
    const w = document.createElement("div"); w.className = "chips";
    const refresh = () => {
      w.querySelectorAll(".chip").forEach(c => c.remove());
      ent[key].forEach((id, i) => {
        const c = document.createElement("span"); c.className = "chip";
        c.innerHTML = `${id} <b>×</b>`;
        c.querySelector("b").onclick = () => { ent[key].splice(i, 1); onChange(); refresh(); };
        w.insertBefore(c, w.querySelector("select"));
      });
    };
    const sel = document.createElement("select");
    sel.innerHTML = `<option value="">+ ajouter</option>` + Object.keys(Core.files[refFile]?.data || {}).map(k => `<option>${k}</option>`).join("");
    sel.onchange = () => { if (sel.value) { ent[key].push(sel.value); onChange(); refresh(); sel.value = ""; } };
    w.appendChild(sel); refresh();
    return w;
  },

  refSelect(ent, key, refFile, onChange, none) {
    const opts = Object.keys(Core.files[refFile]?.data || {});
    if (none) opts.unshift("none");
    return mkSelect(opts, ent[key], v => { ent[key] = v; onChange(); });
  },

  nestedRef(obj, key, refFile, onChange) {
    return Forms.refSelect(obj, key, refFile, onChange, false);
  },

  effectList(ent, onChange) {
    const w = document.createElement("div");
    const draw = () => {
      w.innerHTML = "";
      ent.effets.forEach((ef, i) => {
        const b = document.createElement("div"); b.className = "sous";
        b.innerHTML = `<button class="danger mini x">×</button>`;
        b.querySelector(".x").onclick = () => { ent.effets.splice(i, 1); onChange(); draw(); };
        b.appendChild(mkSelect(Assets.manifest.hooks || [], ef.hook, v => { ef.hook = v; onChange(); }));
        b.appendChild(mkSelect(["boost_stat","reduction_degats","multiplicateur_stat"], ef.action, v => { ef.action = v; onChange(); }));
        w.appendChild(b);
      });
      const btn = document.createElement("button"); btn.className = "sec mini"; btn.textContent = "+ Effet";
      btn.onclick = () => { ent.effets.push({ hook:"ON_TURN_START", action:"boost_stat", stat:"vitesse", valeur:1 }); onChange(); draw(); };
      w.appendChild(btn);
    };
    draw(); return w;
  },

  stepList(ent, onChange) {
    const w = document.createElement("div");
    const draw = () => {
      w.innerHTML = "";
      ent.etapes.forEach((st, i) => {
        const b = document.createElement("div"); b.className = "sous";
        b.innerHTML = `<button class="danger mini x">×</button> <b>${st.action}</b> — ${st.id || ""}`;
        b.querySelector(".x").onclick = () => { ent.etapes.splice(i, 1); onChange(); draw(); };
        w.appendChild(b);
      });
      const btn = document.createElement("button"); btn.className = "sec mini"; btn.textContent = "+ Étape dialogue";
      btn.onclick = () => { ent.etapes.push({ action:"dialogue", id:"" }); onChange(); draw(); };
      w.appendChild(btn);
    };
    draw(); return w;
  },
};

function mkSelect(opts, val, cb) {
  const s = document.createElement("select");
  s.innerHTML = opts.map(o => `<option ${o === val ? "selected" : ""}>${o}</option>`).join("");
  s.onchange = () => cb(s.value);
  return s;
}

const UI = {
  setStatus(t, ok) {
    const s = document.getElementById("statut");
    s.textContent = t; s.className = ok ? "ok" : "";
  },
  hideWelcome() {
    document.getElementById("welcome").classList.add("hidden");
    document.getElementById("shell").classList.remove("hidden");
  },
  renderNav() {
    const nav = document.getElementById("nav"); nav.innerHTML = "";
    for (const g of Core.NAV) {
      nav.appendChild(Object.assign(document.createElement("div"), { className: "nav-grp", textContent: g.grp }));
      for (const it of g.items) {
        const d = document.createElement("div"); d.className = "nav-item";
        d.innerHTML = `${it.icon || ""} ${it.label}`;
        d.onclick = () => { document.querySelectorAll(".nav-item").forEach(n => n.classList.remove("on")); d.classList.add("on"); UI.showView(it.id); };
        nav.appendChild(d);
      }
    }
  },
  showView(id) {
    document.getElementById("view-rooms").classList.toggle("hidden", id !== "rooms");
    document.getElementById("view-data").classList.toggle("hidden", id === "rooms" || id === "welcome");
    if (id === "rooms") { UI.renderRoomList(); return; }
    Core.dataFile = id; Core.dataEntry = Object.keys(Core.files[id]?.data || {})[0];
    UI.renderEntryList(); Core.renderDataForm();
  },
  renderEntryList() {
    const list = document.getElementById("entry-list");
    const data = Core.files[Core.dataFile]?.data || {};
    list.innerHTML = `<input placeholder="Rechercher…" id="entry-search"><button onclick="Core.newEntry()">+ Nouveau</button>`;
    const q = document.getElementById("entry-search");
    const render = () => {
      list.querySelectorAll(".entry").forEach(e => e.remove());
      Object.keys(data).filter(k => k.includes(q?.value || "")).forEach(k => {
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
    for (const rn of Assets.manifest.rooms || Object.keys(zones)) {
      const z = zones[rn] || {};
      const card = document.createElement("div"); card.className = "room-card";
      card.innerHTML = `<b>${rn}</b><span>${(z.mobs?.length||0)} mobs · ${(z.dresseurs?.length||0)} dr · ${(z.pnj_ennemis?.length||0)} pnj</span>`;
      card.onclick = () => {
        document.querySelectorAll(".room-card").forEach(c => c.classList.remove("on"));
        card.classList.add("on");
        if (!zones[rn]) zones[rn] = { nom: L(), mobs: [], dresseurs: [], pnj_ennemis: [] };
        RoomEditor.loadRoom(rn, zones[rn]);
        document.getElementById("room-title").textContent = rn;
      };
      list.appendChild(card);
    }
    list.querySelector(".room-card")?.click();
  },
};

document.addEventListener("DOMContentLoaded", async () => {
  await Assets.loadManifestFallback();
  document.getElementById("btn-open").onclick = () => Core.openProject();
  PropsPanel.mount(document.getElementById("props-panel"));
  RoomEditor.init(document.getElementById("room-canvas"));
  document.querySelectorAll(".tool-btn").forEach(b => b.onclick = () => RoomEditor.setTool(b.dataset.tool));
  document.getElementById("sim-toggle").onchange = e => { RoomEditor.simMode = e.target.checked; RoomEditor.draw(); };
  document.getElementById("btn-new-room")?.addEventListener("click", () => {
    const n = prompt("Nom de room (= nom GameMaker exact):");
    if (!n) return;
    Core.files["zones.json"].data[n] = { nom: L(), fond: "", mobs: [], dresseurs: [], pnj_ennemis: [] };
    if (!Assets.manifest.rooms.includes(n)) Assets.manifest.rooms.push(n);
    Core.markDirty("zones.json"); UI.renderRoomList();
  });
  Assets.renderBrowser(document.getElementById("asset-grid"), document.getElementById("asset-search"), name => {
    if (RoomEditor.selected?.data) { RoomEditor.selected.data.sprite = name; Core.markDirty("zones.json"); RoomEditor.draw(); PropsPanel.render(RoomEditor.selected, RoomEditor.zone, () => Core.markDirty("zones.json")); }
    else if (RoomEditor.zone) { RoomEditor.zone.fond = name; Core.markDirty("zones.json"); RoomEditor.loadRoom(RoomEditor.roomName, RoomEditor.zone); }
  });
});
