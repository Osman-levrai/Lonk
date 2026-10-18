/* Lonk Engine — Core */
"use strict";

const Core = {
  projectDir: null, dataDir: null, files: {}, dirty: {}, timers: {},
  dataFile: null, dataEntry: null, _recording: false,
  _openingProject: false,
  virtualMode: false,
  virtualFiles: null,

  DATA_FILES: [
    "creatures.json", "moves.json", "dresseurs.json", "talents.json", "status.json",
    "terrain.json", "types.json",
    "combats.json", "dialogues.json", "cinematiques.json", "acteurs.json", "zones.json",
    "regles.json", "effects_registry.json", "scenarios.json", "aventure.json",
  ],

  NAV: [
    { grp: "Niveaux", items: [{ id: "rooms", label: "Room Studio", icon: "🗺" }] },
    { grp: "Combat", items: [
      { id: "creatures.json", label: "Créatures", icon: "🐾" },
      { id: "evolution", label: "Évolution", icon: "✦" },
      { id: "moves.json", label: "Attaques", icon: "⚡" },
      { id: "formule", label: "Formule", icon: "∑" },
      { id: "dresseurs.json", label: "Dresseurs", icon: "🎭" },
      { id: "talents.json", label: "Talents", icon: "✨" },
      { id: "status.json", label: "Statuts", icon: "🩹" },
      { id: "terrain.json", label: "Terrain", icon: "🗺" },
      { id: "types.json", label: "Table types", icon: "📊" },
      { id: "types", label: "Types (liste)", icon: "🔮" },
      { id: "combats.json", label: "Combats", icon: "⚔" },
    ]},
    { grp: "Narration", items: [
      { id: "acteurs.json", label: "Acteurs", icon: "🎭" },
      { id: "dialogues.json", label: "Dialogues", icon: "💬" },
      { id: "cinematiques.json", label: "Cinématiques", icon: "🎬" },
    ]},
    { grp: "Labo", items: [
      { id: "scenarios.json", label: "Scénarios de test", icon: "🧪" },
      { id: "validator", label: "Validateur", icon: "✅" },
      { id: "regles.json", label: "Règles", icon: "📐" },
      { id: "effects_registry.json", label: "Registre d'effets", icon: "📚" },
    ]},
    { grp: "Aventure", items: [
      { id: "registre", label: "Registre", icon: "📒" },
    ]},
  ],

  SCHEMAS: {
    "creatures.json": () => ({
      nom: L(), description: L(), types: ["OCEAN"], sprite: "spr_sandbag_idle_sd", scale: 2,
      scale_ow: 1,
      sprites_ow: {},
      ow_attack: { ...SpriteEditors?.OW_ATTACK_DEFAULTS || { damage: 10, portee: 52, hit_frame: 1, anim_speed: 0.3 } },
      sprites_combat: { bg: { sprite: "", anchor: "acteur", x: 0, y: -30, scale: 2.4, alpha: 0.45 }, camera: { zoom: 1.32, zoom_impact: 1.52 }, hurt_sprites: [] },
      stats: { hp: 100, attaque: 50, defense: 50, attaque_spe: 10, defense_spe: 10, vitesse: 50 },
      moves: [], talent: "none", taux_capture: 0.4,
      courbe_xp: "moyenne_rapide", xp_base: 64,
    }),
    "moves.json": () => ({ nom: L(), description: L(), type: "OCEAN", categorie: "PHYSIQUE", attaque: 40, pp_max: 3, priorite: 0, range: "solo" }),
    "status.json": () => ({
      nom: L(),
      description: L(),
      stat_mods: {},
    }),
    "terrain.json": () => ({
      nom: L(),
      description: L(),
      effet: "",
      regles: [],
      fill_color: [72, 28, 96],
      border_color: [220, 120, 255],
      alpha: 0.42,
      sprite: "",
    }),
    "types.json": () => ({
      matrix: [
        [1,1,0.5,2,0.5,1,0.5,2,1,0.5,0.5,2],
        [1,1,0.5,1,0.5,2,1,2,2,1,1,1],
        [2,2,0,2,0.5,0.5,1,2,1,0.5,1,1],
        [0.5,1,1,1,2,0.5,0.5,2,1,2,1,0.5],
        [2,2,2,1,0.5,1,0.5,2,1,0,0.5,0.5],
        [0.5,0.5,2,2,1,1,1,2,2,1,1,1],
        [1,1,1,1,2,1,1,2,0.5,0.5,2,2],
        [0,2,2,2,2,2,2,1,2,2,2,2],
        [1,0.5,1,0.5,1,0.5,2,2,1,1,2,2],
        [2,1,0,0.5,2,0.5,2,2,1,1,0.5,0.5],
        [1,1,1,1,2,0.5,2,2,0.5,0.5,1,2],
        [0.5,1,1,2,2,1,0.5,2,0.5,2,1,0.5],
      ],
    }),
    "dresseurs.json": () => ({
      nom: L(), description: L(), types: ["OCEAN"], sprite: "spr_lucien_iddle_d", scale: 2,
      sprites_combat: { bg: { sprite: "", anchor: "acteur", x: 0, y: -30, scale: 2.4, alpha: 0.45 }, camera: { zoom: 1.32, zoom_impact: 1.52 }, hurt_sprites: [] },
      stats: { hp: 100, attaque: 50, defense: 50, attaque_spe: 10, defense_spe: 10, vitesse: 50 },
      moves: [], talent: "none", courbe_xp: "moyenne_rapide", niveau: 1,
    }),
    "talents.json": () => ({ nom: L(), description: L(), effets: [] }),
    "combats.json": () => ({ type: "dresseur", nom: L(), joueur: { dresseur: "dresseur_test", equipe: [] }, ennemi: { dresseur: "", equipe: [], creature: "" } }),
    "dialogues.json": () => ({ should_pause: true, is_cinematic: false, box: { x: 50, y: 400, w: 700, h: 120, sprite: "spr_box" }, casting: [], lignes: [] }),
    "acteurs.json": () => ({
      nom: "", sprite_dialogue: "", sprite_idle: "", son_defaut: "",
      sons: [], sprites: [],
    }),
    "cinematiques.json": () => ({ nom: L(), etapes: [] }),
    "scenarios.json": () => ({
      nom: L(), objectif: L(),
      joueur: { dresseur: "dresseur_test", equipe: ["zouglou", "basilic"] },
      ennemi: { dresseur: "hades", equipe: ["octolus", "pegase"] },
      mode: "p1_ia", ia_type: "aleatoire", ordre_equipes: "statique",
      graine: 1, debug_combat: true, mecaniques: {}, etat_initial: [],
    }),
  },
};

function L() { return { fr: "", eng: "", jap: "" }; }

Core.touch = function(file) {
  this.markDirty(file);
};

Core.markDirty = function(name) {
  this.dirty[name] = true;
  UI.setDirty(true);
  UI.setStatus("Modification en cours…");
  clearTimeout(this.timers[name]);
  this.timers[name] = setTimeout(() => this.save(name), 800);
};

Core.save = async function(name) {
  if (!this.dataDir) {
    if (this.virtualMode) {
      const ok = await this.ensureWriteAccess();
      if (!ok) {
        UI.toast("Sauvegarde annulée — autorise l'accès au dossier du projet.", "err");
        return;
      }
    } else return;
  }
  if (!this.files[name]) return;
  try {
    const fh = await this.dataDir.getFileHandle(name, { create: true });
    const w = await fh.createWritable();
    await w.write(JSON.stringify(this.files[name].data, null, 2) + "\n");
    await w.close();
    delete this.dirty[name];
    const anyDirty = Object.keys(this.dirty).length > 0;
    UI.setDirty(anyDirty);
    UI.setStatus("✓ " + name + " sauvegardé — " + new Date().toLocaleTimeString(), true);
    UI.toast(name + " sauvegardé", "ok");
    History.seed(name);
  } catch (e) {
    UI.setStatus("Erreur : " + e.message);
    UI.toast("Erreur sauvegarde : " + e.message, "err");
  }
};

Core.saveAll = async function() {
  const files = [...new Set([...Object.keys(this.dirty), History.activeFile()])];
  for (const f of files) {
    if (this.files[f]) await this.save(f);
  }
  if (this.dirty["lonk_manifest.json"]) await Assets.saveManifest();
};

Core.saveManifest = async function() {
  try {
    await Assets.saveManifest();
    delete this.dirty["lonk_manifest.json"];
    UI.setDirty(Object.keys(this.dirty).length > 0);
    UI.toast("lonk_manifest.json sauvegardé", "ok");
  } catch (e) {
    UI.toast("Erreur manifest : " + e.message, "err");
  }
};

Core.touchManifest = function() {
  this.dirty["lonk_manifest.json"] = true;
  UI.setDirty(true);
};

Core.refreshAfterHistory = function(file) {
  if (file === "zones.json" && UI.currentView === "rooms") {
    const rn = RoomEditor.roomName;
    const z = Core.files["zones.json"].data[rn];
    if (z) RoomEditor.loadRoom(rn, z, true);
    return;
  }
  if (UI.currentView === "formule" && (file === "moves.json" || file === "regles.json")) {
    FormuleStudio.render();
    return;
  }
  if (UI.currentView === "registre" && (file === "aventure.json" || file === "creatures.json")) {
    RegistreStudio.render();
    return;
  }
  if (UI.currentView === "evolution" && (file === "creatures.json" || file === "regles.json")) {
    EvolutionStudio.render();
    return;
  }
  if (file === Core.dataFile && UI.currentView !== "rooms") {
    UI.renderEntryList();
    Core.renderDataForm();
  }
};

Core.ensureWriteAccess = async function() {
  if (this.dataDir) return true;
  if (!window.showDirectoryPicker) return false;
  try {
    UI.setStatus("Choisis le dossier Lonk pour enregistrer…");
    this.projectDir = await window.showDirectoryPicker({ mode: "readwrite", id: "lonk-game-project" });
    const datafilesDir = await this.projectDir.getDirectoryHandle("datafiles");
    this.dataDir = await datafilesDir.getDirectoryHandle("data");
    this.virtualMode = false;
    this.virtualFiles = null;
    Assets.projectDir = this.projectDir;
    Assets.virtualSpriteCache = new Map();
    return true;
  } catch (e) {
    if (e?.name !== "AbortError") UI.toast(e?.message || String(e), "err");
    return false;
  }
};

Core.loadProjectFromFileList = async function(fileList) {
  const files = [...fileList];
  if (!files.length) return;

  const hasData = this.DATA_FILES.some(f =>
    files.some(file => {
      const p = file.webkitRelativePath || "";
      return p.endsWith(`/data/${f}`) || p.endsWith(`datafiles/data/${f}`);
    })
  );
  if (!hasData) {
    throw new Error("Aucun datafiles/data/*.json dans ce dossier. Sélectionne la racine Lonk (avec test.yyp).");
  }

  this.virtualMode = true;
  this.virtualFiles = files;
  this.projectDir = null;
  this.dataDir = null;
  Assets.projectDir = null;

  for (const f of this.DATA_FILES) {
    let data = {};
    const match = files.find(file => {
      const p = file.webkitRelativePath || "";
      return p.endsWith(`/data/${f}`) || p.endsWith(`datafiles/data/${f}`);
    });
    if (match) {
      try { data = JSON.parse(await match.text()); } catch { /* vide */ }
    }
    this.files[f] = { data };
  }

  await Assets.scanVirtualFiles(files);

  const man = files.find(file => (file.webkitRelativePath || "").includes("lonk_manifest.json"));
  if (man) {
    try {
      const parsed = JSON.parse(await man.text());
      Assets.manifest = { ...(Assets.manifest || {}), ...parsed };
    } catch { /* ignore */ }
  }

  const zones = this.files["zones.json"].data;
  for (const rn of Assets.manifest?.rooms || []) {
    if (!zones[rn]) zones[rn] = { note: "", ost: "", fond: "", largeur: 1366, hauteur: 768, sprites: [], mobs: [], dresseurs: [], pnj_ennemis: [], spawn_joueur: { x: 336, y: 279 } };
  }

  History.seedAll();
  const rootLabel = (files[0].webkitRelativePath || "Projet").split("/")[0];
  document.getElementById("project-name").textContent = rootLabel + " (classique)";
  document.getElementById("btn-save").disabled = false;
  UI.hideWelcome();
  UI.renderNav();
  UI.showView("rooms");
  UI.setStatus("✓ Projet chargé (méthode classique) — " + rootLabel, true);
  UI.toast("Projet ouvert. La sauvegarde demandera le dossier une fois.", "ok");
};

Core.openProjectFromFolderInput = function() {
  const input = document.getElementById("proj-folder-fallback");
  if (!input) return;
  input.value = "";
  try {
    input.click();
  } catch (e) {
    UI.toast("Clique sur « méthode classique » ou « Classique » dans l'en-tête.", "info");
  }
};

Core.bindFolderInput = function() {
  const input = document.getElementById("proj-folder-fallback");
  if (!input || input.dataset.bound) return;
  input.dataset.bound = "1";
  input.addEventListener("change", async () => {
    if (!input.files?.length) return;
    try {
      UI.setStatus("Lecture du dossier…");
      await Core.loadProjectFromFileList(input.files);
    } catch (e) {
      console.error(e);
      UI.toast(e.message || String(e), "err");
      UI.setStatus("Échec : " + (e.message || e));
    } finally {
      input.value = "";
    }
  });
};

Core.openProject = async function() {
  if (Core._openingProject) {
    UI.toast("Le sélecteur de dossier est déjà ouvert — termine ou annule-le.", "info");
    return;
  }
  if (!window.isSecureContext) {
    UI.showSecureContextHelp();
    return;
  }
  if (!window.showDirectoryPicker) {
    UI.toast("Sélecteur moderne indisponible — clique « méthode classique ».", "info");
    return;
  }

  Core._openingProject = true;
  try {
    UI.setStatus("Sélectionne le dossier racine du projet GameMaker…");
    this.projectDir = await window.showDirectoryPicker({
      mode: "readwrite",
      id: "lonk-game-project",
    });
    this.virtualMode = false;
    this.virtualFiles = null;
    Assets.projectDir = this.projectDir;
    Assets.virtualSpriteCache = new Map();
    UI.setStatus("Lecture de datafiles/data…");

    let datafilesDir;
    try {
      datafilesDir = await this.projectDir.getDirectoryHandle("datafiles");
    } catch {
      throw new Error("Dossier « datafiles » introuvable. Sélectionne la racine du projet Lonk (là où se trouve test.yyp).");
    }
    try {
      this.dataDir = await datafilesDir.getDirectoryHandle("data");
    } catch {
      throw new Error("Dossier « datafiles/data » introuvable.");
    }
  } catch (e) {
    if (e?.name === "AbortError") {
      UI.setStatus("Ouverture annulée");
      return;
    }
    const _msg = e?.message || String(e);
    if (_msg.includes("File picker already active")) {
      UI.toast("Sélecteur bloqué — utilise « Ouvrir dossier (méthode classique) ».", "info");
      UI.setStatus("Sélecteur occupé — essaie la méthode classique");
      return;
    }
    console.error("openProject", e);
    UI.toast(_msg, "err");
    UI.setStatus("Échec : " + _msg);
    return;
  } finally {
    Core._openingProject = false;
  }

  try {
    await Assets.scanProject(this.projectDir);

    for (const f of this.DATA_FILES) {
      let data = {};
      try {
        data = JSON.parse(await (await (await this.dataDir.getFileHandle(f)).getFile()).text());
      } catch { /* fichier vide ou absent */ }
      this.files[f] = { data };
    }

    const zones = this.files["zones.json"].data;
    for (const rn of Assets.manifest.rooms || []) {
      if (!zones[rn]) zones[rn] = { note: "", ost: "", fond: "", largeur: 1366, hauteur: 768, sprites: [], mobs: [], dresseurs: [], pnj_ennemis: [], spawn_joueur: { x: 336, y: 279 } };
    }

    History.seedAll();
    const pname = this.projectDir.name || "Projet";
    document.getElementById("project-name").textContent = pname;
    document.getElementById("btn-save").disabled = false;
    UI.hideWelcome();
    UI.renderNav();
    UI.showView("rooms");
    UI.setStatus("✓ Projet ouvert — " + pname, true);
    UI.toast("Projet chargé : " + pname, "ok");
  } catch (e) {
    console.error("openProject load", e);
    UI.toast("Erreur chargement : " + e.message, "err");
    UI.setStatus("Erreur : " + e.message);
  }
};

Core.renderDataForm = function() {
  const file = this.dataFile, key = this.dataEntry, data = this.files[file]?.data;
  const panel = document.getElementById("form-panel");
  if (!key || !data?.[key]) {
    panel.innerHTML = `<p class="vide">Sélectionne ou crée une entrée dans la liste</p>`;
    return;
  }

  const nom = data[key].nom?.fr || data[key].nom || key;
  panel.innerHTML = `
    <div class="titre-row">
      <label style="font-size:11px;color:var(--mut);display:block;margin-bottom:4px">Identifiant (clé JSON)</label>
      <input id="entry-id" type="text" value="${key}" style="font-family:var(--font-display);font-size:15px;font-weight:600;width:100%;max-width:320px;margin-bottom:8px">
      <p class="hint" style="margin:0 0 10px">Renommer met à jour les références dans les autres fichiers JSON.</p>
      <div style="flex:1"></div>
      <button type="button" class="ghost mini" id="btn-dup">Dupliquer</button>
      <button type="button" class="danger mini" id="btn-del-entry">Supprimer</button>
      <button type="button" class="ghost mini" id="btn-raw">JSON brut</button>
      ${file === "scenarios.json" ? `<button type="button" class="primary mini" id="btn-test-scenario">▶ Tester dans le jeu</button>` : ""}
    </div>
    <div id="data-inspector"></div>`;
  document.getElementById("btn-test-scenario")?.addEventListener("click", () => Core.launchScenario(key));

  const idInp = document.getElementById("entry-id");
  idInp.onchange = () => {
    const nv = idInp.value.trim();
    if (nv && nv !== key) Core.renameEntry(nv);
    else idInp.value = key;
  };
  idInp.onkeydown = (e) => { if (e.key === "Enter") idInp.blur(); };

  document.getElementById("btn-dup").onclick = () => Core.duplicateEntry();
  document.getElementById("btn-del-entry").onclick = () => Core.deleteEntry();
  document.getElementById("btn-raw").onclick = () => Core.toggleRaw();

  const inspEl = document.getElementById("data-inspector");
  Inspector.mount(inspEl);
  Inspector.show(data[key], file, "data", () => Core.touch(file));
};

/** Écrit datafiles/_launch.json : le jeu (lancé depuis l'IDE, sandbox off) le lit au hub ou en combat
 *  dans la demi-seconde, recharge les données et lance le scénario. Voir docs/14-effets.md. */
Core.launchScenario = async function(id) {
  if (!(await this.ensureWriteAccess())) return;
  for (const name of Object.keys(this.dirty)) {
    clearTimeout(this.timers[name]);
    await this.save(name);
  }
  const pb = Validator.run().filter(r => r.level === "err" && r.file === "scenarios.json" && r.key === id);
  if (pb.length) UI.toast("Scénario lancé avec " + pb.length + " erreur(s) — voir Validateur", "err");
  try {
    const datafiles = await this.projectDir.getDirectoryHandle("datafiles");
    const fh = await datafiles.getFileHandle("_launch.json", { create: true });
    const w = await fh.createWritable();
    await w.write(JSON.stringify({ scenario: id, t: Date.now() }) + "\n");
    await w.close();
    UI.toast("▶ " + id + " envoyé au jeu (doit tourner depuis GameMaker)", "ok");
  } catch (e) {
    UI.toast("Lancement impossible : " + e.message, "err");
  }
};

Core.toggleRaw = function() {
  const file = this.dataFile, key = this.dataEntry;
  const ent = this.files[file].data[key];
  const el = document.getElementById("data-inspector");
  if (el.querySelector("textarea.raw-json")) { Core.renderDataForm(); return; }
  el.innerHTML = `<textarea class="raw-json">${JSON.stringify(ent, null, 2)}</textarea>`;
  el.querySelector("textarea").oninput = e => {
    try {
      History.record(file);
      this.files[file].data[key] = JSON.parse(e.target.value);
      Core.touch(file);
    } catch { /* JSON invalide */ }
  };
};

Core.duplicateEntry = function() {
  const n = prompt("Id de la copie:", this.dataEntry + "_copie");
  if (!n || this.files[this.dataFile].data[n]) return;
  History.record(this.dataFile);
  this.files[this.dataFile].data[n] = JSON.parse(JSON.stringify(this.files[this.dataFile].data[this.dataEntry]));
  this.dataEntry = n;
  Core.touch(this.dataFile);
  UI.renderEntryList();
  Core.renderDataForm();
  UI.toast("Entrée dupliquée : " + n, "info");
};

Core.deleteEntry = function() {
  if (!confirm("Supprimer « " + this.dataEntry + " » ?")) return;
  History.record(this.dataFile);
  delete this.files[this.dataFile].data[this.dataEntry];
  this.dataEntry = Object.keys(this.files[this.dataFile].data)[0];
  Core.touch(this.dataFile);
  UI.renderEntryList();
  Core.renderDataForm();
};

Core.renameEntry = function(newId) {
  const file = this.dataFile;
  const oldId = this.dataEntry;
  if (!file || !oldId || !newId) return false;
  newId = newId.trim().replace(/\s+/g, "_");
  if (!newId || newId === oldId) return false;
  const data = this.files[file]?.data;
  if (!data?.[oldId]) return false;
  if (data[newId]) {
    UI.toast("L'id « " + newId + " » existe déjà", "err");
    return false;
  }

  History.record(file);
  data[newId] = data[oldId];
  delete data[oldId];
  this.dataEntry = newId;
  if (data[newId].nom && typeof data[newId].nom === "object") {
    data[newId].nom.fr = newId;
  }

  const replaceRefs = (val) => {
    if (val === oldId) return newId;
    if (Array.isArray(val)) return val.map(replaceRefs);
    if (val && typeof val === "object") {
      for (const k of Object.keys(val)) val[k] = replaceRefs(val[k]);
    }
    return val;
  };

  for (const f of this.DATA_FILES) {
    if (f === file) continue;
    const d = this.files[f]?.data;
    if (!d) continue;
    replaceRefs(d);
    Core.touch(f);
  }

  Core.touch(file);
  UI.renderEntryList();
  Core.renderDataForm();
  UI.toast("Renommé : " + oldId + " → " + newId, "ok");
  return true;
};

Core.syncEntryNomFromId = function() {
  const ent = this.files[this.dataFile]?.data?.[this.dataEntry];
  if (!ent) return;
  if (!ent.nom || typeof ent.nom !== "object") ent.nom = { fr: "", eng: "", jap: "" };
  ent.nom.fr = this.dataEntry;
};

Core.newEntry = function() {
  const n = prompt("Nouvel id (identifiant unique) :");
  if (!n || this.files[this.dataFile].data[n]) return;
  History.record(this.dataFile);
  this.files[this.dataFile].data[n] = (this.SCHEMAS[this.dataFile] || (() => ({})))();
  this.dataEntry = n;
  Core.syncEntryNomFromId();
  Core.touch(this.dataFile);
  UI.renderEntryList();
  Core.renderDataForm();
};

const UI = {
  currentView: "rooms",
  paletteIndex: 0,
  _paletteItems: [],

  CATALOG: [
    "creatures.json", "moves.json", "dresseurs.json", "talents.json", "status.json",
    "terrain.json", "combats.json", "dialogues.json", "cinematiques.json", "acteurs.json",
    "zones.json", "scenarios.json",
  ],

  LIST_MODES: {
    "creatures.json": [
      { id: "type", label: "Type" },
      { id: "alpha", label: "A–Z" },
    ],
    "moves.json": [
      { id: "categorie", label: "Genre" },
      { id: "type", label: "Type" },
      { id: "alpha", label: "A–Z" },
    ],
    "talents.json": [
      { id: "hook", label: "Déclencheur" },
      { id: "alpha", label: "A–Z" },
    ],
    "dresseurs.json": [
      { id: "type", label: "Type" },
      { id: "alpha", label: "A–Z" },
    ],
    "status.json": [{ id: "alpha", label: "A–Z" }],
    "terrain.json": [{ id: "alpha", label: "A–Z" }],
    "combats.json": [{ id: "alpha", label: "A–Z" }],
    "dialogues.json": [{ id: "alpha", label: "A–Z" }],
    "cinematiques.json": [{ id: "alpha", label: "A–Z" }],
    "acteurs.json": [{ id: "alpha", label: "A–Z" }],
    "zones.json": [{ id: "alpha", label: "A–Z" }],
    "scenarios.json": [{ id: "alpha", label: "A–Z" }],
  },

  GENRES: [
    ["PHYSIQUE", "Physique"],
    ["SPECIAL", "Spécial"],
    ["STATS", "Stats"],
    ["NON_OFFENSIF", "Non offensif"],
    ["TERRAIN", "Terrain"],
  ],

  closedGroups: new Set(),
  _jumpEntry: false,

  listModesFor(file) {
    return this.LIST_MODES[file] || [{ id: "alpha", label: "A–Z" }];
  },

  _readListModes() {
    if (!this._listModesMem) {
      try { this._listModesMem = JSON.parse(localStorage.getItem("lonk-entry-modes") || "{}") || {}; }
      catch { this._listModesMem = {}; }
    }
    return this._listModesMem;
  },

  listMode(file) {
    const modes = this.listModesFor(file);
    const saved = this._readListModes()[file];
    if (modes.some(m => m.id === saved)) return saved;
    return modes[0].id;
  },

  setListMode(file, mode) {
    const all = this._readListModes();
    all[file] = mode;
    this._listModesMem = all;
    try { localStorage.setItem("lonk-entry-modes", JSON.stringify(all)); } catch { /* navigation privée */ }
    this._jumpEntry = true;
  },

  foldText(s) {
    return String(s || "").normalize("NFD").replace(/\p{M}/gu, "").toLowerCase();
  },

  entryType(ent) {
    if (!ent || typeof ent !== "object") return "";
    if (typeof ent.type === "string" && ent.type) return ent.type;
    if (Array.isArray(ent.types) && ent.types[0]) return String(ent.types[0]);
    return "";
  },

  entryHook(ent) {
    const effets = ent?.effets;
    if (!Array.isArray(effets)) return "";
    for (const e of effets) {
      if (e && e.hook) return String(e.hook);
    }
    return "";
  },

  genreLabel(id) {
    const hit = this.GENRES.find(g => g[0] === id);
    return hit ? hit[1] : (id || "Autre");
  },

  hookLabel(id) {
    if (!id) return "Sans déclencheur";
    return EffectBuilder?.registry?.()?.hooks?.[id]?.label || id;
  },

  entryBadge(file, ent, mode) {
    const type = this.entryType(ent);
    const cat = typeof ent?.categorie === "string" ? ent.categorie : "";
    const hook = this.entryHook(ent);
    if (file === "moves.json") {
      if (mode === "categorie") return type;
      if (mode === "type") return cat ? this.genreLabel(cat) : "";
      return [type, cat ? this.genreLabel(cat) : ""].filter(Boolean).join(" · ");
    }
    if ((file === "creatures.json" || file === "dresseurs.json") && mode !== "type") return type;
    if (file === "talents.json" && mode !== "hook" && hook) return this.hookLabel(hook);
    return "";
  },

  entryHay(file, key, ent) {
    const bits = [key, this.entryLabel(ent, key), this.entryType(ent)];
    if (ent?.categorie) bits.push(ent.categorie, this.genreLabel(ent.categorie));
    const hook = this.entryHook(ent);
    if (hook) bits.push(hook, this.hookLabel(hook));
    return this.foldText(bits.join(" "));
  },

  groupEntries(file, mode, keys, data) {
    const buckets = new Map();
    const add = (id, label, key) => {
      if (!buckets.has(id)) buckets.set(id, { id, label, keys: [] });
      buckets.get(id).keys.push(key);
    };
    for (const k of keys) {
      const ent = data[k];
      const label = this.entryLabel(ent, k);
      if (mode === "type") {
        const t = this.entryType(ent);
        add(t || "_none", t || "Sans type", k);
      } else if (mode === "categorie") {
        const c = String(ent?.categorie || "");
        add(c || "_autre", c ? this.genreLabel(c) : "Autre", k);
      } else if (mode === "hook") {
        const h = this.entryHook(ent);
        add(h || "_none", this.hookLabel(h), k);
      } else {
        const letter = this.foldText(label).charAt(0).toUpperCase();
        const id = /[A-Z]/.test(letter) ? letter : "#";
        add(id, id, k);
      }
    }
    const typeOrder = (Assets.DEFAULT_TYPES || []).slice();
    const genreOrder = this.GENRES.map(g => g[0]);
    const hookOrder = Object.keys(EffectBuilder?.registry?.()?.hooks || {});
    const rank = (id) => {
      if (mode === "type") {
        if (id === "_none") return 10000;
        const i = typeOrder.indexOf(id);
        return i < 0 ? 5000 : i;
      }
      if (mode === "categorie") {
        if (id === "_autre") return 10000;
        const i = genreOrder.indexOf(id);
        return i < 0 ? 5000 : i;
      }
      if (mode === "hook") {
        if (id === "_none") return 10000;
        const i = hookOrder.indexOf(id);
        return i < 0 ? 5000 : i;
      }
      if (id === "#") return 10000;
      return id.charCodeAt(0);
    };
    const groups = [...buckets.values()].sort((a, b) => rank(a.id) - rank(b.id) || this.foldText(a.label).localeCompare(this.foldText(b.label), "fr"));
    for (const g of groups) {
      g.keys.sort((a, b) => {
        const la = this.foldText(this.entryLabel(data[a], a));
        const lb = this.foldText(this.entryLabel(data[b], b));
        return la.localeCompare(lb, "fr") || a.localeCompare(b);
      });
    }
    return groups;
  },

  setStatus(t, ok) {
    const s = document.getElementById("statut");
    s.textContent = t;
    s.className = ok ? "ok" : "";
  },

  setDirty(on) {
    document.getElementById("dirty-pill").classList.toggle("hidden", !on);
    this.updateHistoryUI();
  },

  updateHistoryUI() {
    const f = History.activeFile();
    document.getElementById("btn-undo").disabled = !History.canUndo(f);
    document.getElementById("btn-redo").disabled = !History.canRedo(f);
  },

  toast(msg, type = "info") {
    const stack = document.getElementById("toast-stack");
    const t = document.createElement("div");
    t.className = "toast " + type;
    t.textContent = msg;
    stack.appendChild(t);
    setTimeout(() => t.remove(), 2800);
  },

  hideWelcome() {
    document.body.classList.add("project-open");
    document.getElementById("welcome").classList.add("hidden");
    document.getElementById("shell").classList.remove("hidden");
  },

  showSecureContextHelp() {
    const box = document.getElementById("secure-help");
    if (box) box.classList.remove("hidden");
    UI.toast("Ouvre l'engine via localhost (pas en double-clic file://)", "err");
    UI.setStatus("⚠ Contexte non sécurisé — utilise le serveur local ci-dessous");
  },

  setPickerBusy(_busy) {
    /* ne pas désactiver les boutons — évite blocage si le sélecteur plante */
  },

  findNav(id) {
    for (const g of Core.NAV) {
      for (const it of g.items) {
        if (it.id === id) return { grp: g.grp, ...it };
      }
    }
    return null;
  },

  entryLabel(ent, key) {
    if (!ent || typeof ent !== "object") return key;
    if (typeof ent.nom === "string" && ent.nom) return ent.nom;
    if (ent.nom && typeof ent.nom === "object") return ent.nom.fr || ent.nom.eng || key;
    return key;
  },

  navCount(id) {
    if (!this.CATALOG.includes(id)) return "";
    const data = Core.files[id]?.data;
    if (!data || typeof data !== "object") return "";
    const n = Object.keys(data).length;
    return n ? String(n) : "";
  },

  setPlace(id, extra) {
    this.currentView = id;
    document.querySelectorAll(".nav-item").forEach(n => n.classList.toggle("on", n.dataset.id === id));
    const found = this.findNav(id);
    const crumb = document.getElementById("crumb");
    if (!crumb) return;
    const bits = [];
    if (found) bits.push(found.grp, found.label);
    else bits.push(id);
    if (extra) bits.push(extra);
    const esc = (s) => String(s).replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
    crumb.innerHTML = bits.map((b, i) => (i === bits.length - 1 ? `<b>${esc(b)}</b>` : esc(b))).join("  /  ");
  },

  openDataEntry(file, key) {
    if (!file || !key || !Core.files[file]?.data?.[key]) return;
    const label = this.entryLabel(Core.files[file].data[key], key);
    this.setPlace(file, label);
    document.getElementById("view-rooms").classList.add("hidden");
    document.getElementById("view-formule")?.classList.add("hidden");
    document.getElementById("view-registre")?.classList.add("hidden");
    document.getElementById("view-evolution")?.classList.add("hidden");
    document.getElementById("view-data").classList.remove("hidden");
    Core.dataFile = file;
    Core.dataEntry = key;
    UI.renderEntryList();
    Core.renderDataForm();
    this.updateHistoryUI();
  },

  renderNav() {
    const nav = document.getElementById("nav");
    const q = (document.getElementById("nav-q")?.value || "").trim().toLowerCase();
    nav.innerHTML = "";
    let n = 0;
    for (const g of Core.NAV) {
      const items = g.items.filter(it => {
        if (!q) return true;
        return (it.label + " " + it.id + " " + g.grp).toLowerCase().includes(q);
      });
      if (!items.length) continue;
      nav.appendChild(Object.assign(document.createElement("div"), { className: "nav-grp", textContent: g.grp }));
      for (const it of items) {
        const d = document.createElement("button");
        d.type = "button";
        d.className = "nav-item" + (it.id === this.currentView ? " on" : "");
        d.dataset.id = it.id;
        const count = this.navCount(it.id);
        const esc = (s) => String(s).replace(/[&<>]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;" }[c]));
        d.innerHTML = `<span class="nav-label">${esc((it.icon ? it.icon + " " : "") + it.label)}</span>${count ? `<span class="nav-count">${count}</span>` : ""}`;
        d.onclick = () => UI.showView(it.id);
        nav.appendChild(d);
        n++;
      }
    }
    if (!n) {
      const empty = document.createElement("p");
      empty.className = "nav-empty";
      empty.textContent = "Aucune page";
      nav.appendChild(empty);
    }
  },

  collectPalette(q) {
    const out = [];
    const query = q.trim().toLowerCase();
    const folded = this.foldText(query);
    for (const g of Core.NAV) {
      for (const it of g.items) {
        const hay = this.foldText(g.grp + " " + it.label + " " + it.id);
        if (folded && !hay.includes(folded)) continue;
        out.push({ kind: "view", id: it.id, label: (it.icon ? it.icon + " " : "") + it.label, hint: g.grp });
      }
    }
    if (!query) return out;
    for (const file of this.CATALOG) {
      const data = Core.files[file]?.data;
      if (!data || typeof data !== "object") continue;
      for (const key of Object.keys(data)) {
        const ent = data[key];
        if (!ent || typeof ent !== "object") continue;
        const nom = this.entryLabel(ent, key);
        const meta = this.entryBadge(file, ent, "alpha");
        if (!this.entryHay(file, key, ent).includes(folded)) continue;
        out.push({
          kind: "entry", file, id: key, label: nom,
          hint: file.replace(".json", "") + (meta ? " · " + meta : "") + (nom !== key ? " · " + key : ""),
        });
        if (out.length >= 60) return out;
      }
    }
    return out;
  },

  renderPalette() {
    const q = document.getElementById("palette-q");
    const list = document.getElementById("palette-list");
    this._paletteItems = this.collectPalette(q?.value || "");
    if (this.paletteIndex >= this._paletteItems.length) this.paletteIndex = 0;
    list.innerHTML = "";
    if (!this._paletteItems.length) {
      list.innerHTML = `<p class="nav-empty">Rien pour cette recherche</p>`;
      return;
    }
    this._paletteItems.forEach((it, i) => {
      const b = document.createElement("button");
      b.type = "button";
      b.className = "pal-item" + (i === this.paletteIndex ? " on" : "");
      b.setAttribute("role", "option");
      const esc = (s) => String(s).replace(/[&<>]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;" }[c]));
      b.innerHTML = `<b>${esc(it.label)}</b><span>${esc(it.hint)}</span>`;
      b.onmouseenter = () => { this.paletteIndex = i; this.paintPalette(); };
      b.onclick = () => this.activatePalette(it);
      list.appendChild(b);
    });
    list.querySelector(".pal-item.on")?.scrollIntoView({ block: "nearest" });
  },

  paintPalette() {
    document.querySelectorAll("#palette-list .pal-item").forEach((el, i) => {
      el.classList.toggle("on", i === this.paletteIndex);
    });
    document.querySelector("#palette-list .pal-item.on")?.scrollIntoView({ block: "nearest" });
  },

  openPalette() {
    document.getElementById("help-modal")?.classList.add("hidden");
    const el = document.getElementById("palette");
    if (!el || document.getElementById("shell")?.classList.contains("hidden")) {
      this.toast("Ouvre d'abord un projet.", "info");
      return;
    }
    el.classList.remove("hidden");
    const q = document.getElementById("palette-q");
    q.value = "";
    this.paletteIndex = 0;
    this.renderPalette();
    q.focus();
  },

  closePalette() {
    document.getElementById("palette")?.classList.add("hidden");
  },

  paletteOpen() {
    const el = document.getElementById("palette");
    return !!el && !el.classList.contains("hidden");
  },

  activatePalette(item) {
    if (!item) return;
    this.closePalette();
    if (item.kind === "entry") this.openDataEntry(item.file, item.id);
    else this.showView(item.id);
  },

  toggleHelp() {
    const el = document.getElementById("help-modal");
    if (!el) return;
    this.closePalette();
    el.classList.toggle("hidden");
  },

  showView(id) {
    this.setPlace(id);
    const formule = id === "formule";
    const registre = id === "registre";
    const evolution = id === "evolution";
    document.getElementById("view-rooms").classList.toggle("hidden", id !== "rooms");
    document.getElementById("view-formule")?.classList.toggle("hidden", !formule);
    document.getElementById("view-registre")?.classList.toggle("hidden", !registre);
    document.getElementById("view-evolution")?.classList.toggle("hidden", !evolution);
    document.getElementById("view-data").classList.toggle("hidden", id === "rooms" || formule || registre || evolution);

    if (formule) {
      FormuleStudio.render();
      this.updateHistoryUI();
      return;
    }

    if (registre) {
      RegistreStudio.render();
      this.updateHistoryUI();
      return;
    }

    if (evolution) {
      EvolutionStudio.render();
      this.updateHistoryUI();
      return;
    }

    if (id === "rooms") {
      Inspector.mount(document.getElementById("inspector-panel"));
      UI.renderRoomList();
      this.updateHistoryUI();
      return;
    }

    if (id === "types") {
      UI.renderTypesEditor();
      this.updateHistoryUI();
      return;
    }

    if (id === "types.json") {
      UI.renderTypesMatrixEditor();
      this.updateHistoryUI();
      return;
    }

    if (id === "validator") {
      Validator.render();
      return;
    }

    Core.dataFile = id;
    const keys = Object.keys(Core.files[id]?.data || {});
    if (!keys.includes(Core.dataEntry)) Core.dataEntry = keys[0];
    this._jumpEntry = true;
    const ent = Core.files[id]?.data?.[Core.dataEntry];
    if (ent) this.setPlace(id, this.entryLabel(ent, Core.dataEntry));
    UI.renderEntryList();
    Core.renderDataForm();
    this.updateHistoryUI();
  },

  renderEntryList() {
    const list = document.getElementById("entry-list");
    const file = Core.dataFile;
    const data = Core.files[file]?.data || {};
    const prev = document.getElementById("entry-q");
    const keep = document.activeElement === prev;
    const qv = prev?.value || "";
    const jump = this._jumpEntry;
    this._jumpEntry = false;
    const scrollY = list.scrollTop;
    const esc = (s) => String(s).replace(/[&<>]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;" }[c]));
    const modes = this.listModesFor(file);
    const ph = modes.length > 1 ? "Nom, id, type, genre…" : "Filtrer la liste";
    list.innerHTML = `<div class="entry-tools"><input placeholder="${ph}" id="entry-q" autocomplete="off" spellcheck="false"><span class="nav-count" id="entry-count"></span><div class="entry-modes" id="entry-modes"></div></div><button type="button" class="sec block" id="entry-new">+ Nouvelle entrée</button>`;
    document.getElementById("entry-new").onclick = () => Core.newEntry();
    const q = document.getElementById("entry-q");
    q.value = qv;
    const modeBox = document.getElementById("entry-modes");
    if (modes.length > 1) {
      for (const m of modes) {
        const b = document.createElement("button");
        b.type = "button";
        b.className = "entry-mode" + (m.id === this.listMode(file) ? " on" : "");
        b.textContent = m.label;
        b.onclick = () => {
          this.setListMode(file, m.id);
          this.renderEntryList();
        };
        modeBox.appendChild(b);
      }
    }
    const render = () => {
      list.querySelectorAll(".entry, .entry-grp, .nav-empty").forEach(e => e.remove());
      const query = q.value || "";
      const filtering = this.foldText(query) !== "";
      const keys = Object.keys(data).filter(k => !filtering || this.entryHay(file, k, data[k]).includes(this.foldText(query)));
      const count = document.getElementById("entry-count");
      if (count) count.textContent = keys.length + "/" + Object.keys(data).length;
      if (!keys.length) {
        const empty = document.createElement("p");
        empty.className = "nav-empty";
        empty.textContent = "Aucune entrée";
        list.appendChild(empty);
        return;
      }
      const mode = this.listMode(file);
      const groups = this.groupEntries(file, mode, keys, data);
      for (const g of groups) {
        const gkey = file + "|" + mode + "|" + g.id;
        const shut = !filtering && this.closedGroups.has(gkey);
        const head = document.createElement("button");
        head.type = "button";
        head.className = "entry-grp" + (shut ? " shut" : "");
        head.innerHTML = `<span>${shut ? "▸" : "▾"} ${esc(g.label)}</span><span>${g.keys.length}</span>`;
        head.onclick = () => {
          if (this.closedGroups.has(gkey)) this.closedGroups.delete(gkey);
          else this.closedGroups.add(gkey);
          render();
        };
        list.appendChild(head);
        if (shut) continue;
        for (const k of g.keys) {
          const ent = data[k];
          const d = document.createElement("div");
          d.className = "entry" + (k === Core.dataEntry ? " on" : "");
          const label = this.entryLabel(ent, k);
          const sub = (label !== k) ? k : "";
          const badge = this.entryBadge(file, ent, mode);
          d.innerHTML = `<b>${esc(label)}</b>${badge ? `<span class="entry-badge">${esc(badge)}</span>` : ""}${sub ? `<small>${esc(sub)}</small>` : ""}`;
          d.onclick = () => {
            Core.dataEntry = k;
            UI.setPlace(file, label);
            UI.renderEntryList();
            Core.renderDataForm();
          };
          list.appendChild(d);
        }
      }
      const tools = list.querySelector(".entry-tools");
      const top = tools ? Math.max(0, tools.offsetHeight - 10) : 0;
      list.querySelectorAll(".entry-grp").forEach(h => { h.style.top = top + "px"; });
    };
    q.oninput = render;
    q.onkeydown = (e) => {
      if (e.key !== "ArrowDown" && e.key !== "ArrowUp") return;
      const all = [...list.querySelectorAll(".entry")];
      if (!all.length) return;
      e.preventDefault();
      let i = all.findIndex(el => el.classList.contains("on"));
      if (i < 0) i = 0;
      else i = e.key === "ArrowDown" ? Math.min(all.length - 1, i + 1) : Math.max(0, i - 1);
      all[i].click();
    };
    render();
    if (jump || keep) list.querySelector(".entry.on")?.scrollIntoView({ block: "nearest" });
    else list.scrollTop = scrollY;
    if (keep) {
      q.focus();
      const len = q.value.length;
      try { q.setSelectionRange(len, len); } catch { /* type=search */ }
    }
  },

  renderRoomList() {
    const list = document.getElementById("room-list");
    list.innerHTML = "";
    const zones = Core.files["zones.json"].data;
    const rooms = [...new Set([...(Assets.manifest.rooms || []), ...Object.keys(zones)])].sort();
    for (const rn of rooms) {
      const z = zones[rn] || {};
      const n = (z.sprites?.length || 0) + (z.mobs?.length || 0) + (z.dresseurs?.length || 0) + (z.pnj_ennemis?.length || 0);
      const card = document.createElement("div");
      card.className = "room-card" + (RoomEditor.roomName === rn ? " on" : "");
      card.innerHTML = `<b>${rn}</b><span>${n} entité${n > 1 ? "s" : ""} · ${z.largeur || "?"}×${z.hauteur || "?"}</span>`;
      card.onclick = () => {
        document.querySelectorAll(".room-card").forEach(c => c.classList.remove("on"));
        card.classList.add("on");
        if (!zones[rn]) zones[rn] = { note: "", fond: "", ost: "", largeur: Assets.manifest.roomsMeta?.[rn]?.w || 1366, hauteur: Assets.manifest.roomsMeta?.[rn]?.h || 768, sprites: [], mobs: [], dresseurs: [], pnj_ennemis: [], spawn_joueur: { x: 336, y: 279 } };
        RoomEditor.loadRoom(rn, zones[rn]);
        document.getElementById("room-title").textContent = rn;
      };
      list.appendChild(card);
    }
    if (!RoomEditor.roomName) {
      const active = list.querySelector(".room-card");
      active?.click();
    }
  },

  renderTypesEditor() {
    const panel = document.getElementById("form-panel");
    const list = document.getElementById("entry-list");
    list.innerHTML = `<p class="hint" style="padding:8px 12px;font-size:12px;color:var(--mut)">Types partagés par créatures, dresseurs et attaques. NOTHING est réservé au moteur.</p>`;
    if (!Assets.manifest.types) Assets.manifest.types = [...Assets.DEFAULT_TYPES];
    const types = Assets.manifest.types;

    panel.innerHTML = `
      <div class="titre-row"><h2>Types élémentaires</h2></div>
      <p class="hint">Les attaques utilisent aussi ces types (+ une catégorie Physique / Spécial / Stats).</p>
      <div id="types-editor" class="types-editor"></div>
      <div class="types-add-row">
        <input id="type-new" placeholder="NOUVEAU_TYPE" maxlength="24">
        <button type="button" class="sec" id="type-add">+ Ajouter</button>
        <button type="button" class="ghost mini" id="type-reset">Réinitialiser liste</button>
      </div>`;

    const root = document.getElementById("types-editor");
    const render = () => {
      root.innerHTML = "";
      types.forEach((t, i) => {
        const row = document.createElement("div");
        row.className = "type-row";
        const inp = document.createElement("input");
        inp.type = "text";
        inp.value = t;
        inp.onchange = () => {
          const nv = inp.value.trim().toUpperCase().replace(/\s+/g, "_");
          if (!nv || types.includes(nv)) { inp.value = t; return; }
          types[i] = nv;
          Core.touchManifest();
          render();
        };
        const del = document.createElement("button");
        del.type = "button";
        del.className = "ghost mini";
        del.textContent = "✕";
        del.onclick = () => {
          types.splice(i, 1);
          Core.touchManifest();
          render();
        };
        row.appendChild(inp);
        row.appendChild(del);
        root.appendChild(row);
      });
    };
    render();

    document.getElementById("type-add").onclick = () => {
      const inp = document.getElementById("type-new");
      const nv = (inp.value || "").trim().toUpperCase().replace(/\s+/g, "_");
      if (!nv) return;
      if (nv === "NOTHING") { UI.toast("NOTHING est réservé au moteur de jeu", "err"); return; }
      if (types.includes(nv)) { UI.toast("Type déjà présent", "err"); return; }
      types.push(nv);
      inp.value = "";
      Core.touchManifest();
      render();
    };

    document.getElementById("type-reset").onclick = () => {
      if (!confirm("Réinitialiser la liste des types ?")) return;
      Assets.manifest.types = [...Assets.DEFAULT_TYPES];
      Core.touchManifest();
      render();
    };
  },

  renderTypesMatrixEditor() {
    const panel = document.getElementById("form-panel");
    const list = document.getElementById("entry-list");
    list.innerHTML = `<p class="hint" style="padding:8px 12px;font-size:12px;color:var(--mut)">Lignes = type attaquant · Colonnes = type défenseur. 2 = super efficace, 0.5 = peu efficace, 0 = immunité.</p>`;

    if (!Core.files["types.json"]?.data?.matrix) {
      Core.files["types.json"] = { data: Core.SCHEMAS["types.json"]() };
    }
    const matrix = Core.files["types.json"].data.matrix;
    const types = Assets.manifest.types || Assets.DEFAULT_TYPES;

    while (matrix.length < types.length) {
      matrix.push(Array(types.length).fill(1));
    }
    for (let r = 0; r < matrix.length; r++) {
      while (matrix[r].length < types.length) matrix[r].push(1);
      matrix[r].length = types.length;
    }
    matrix.length = types.length;

    panel.innerHTML = `<div class="titre-row"><h2>Table d'affinités des types</h2></div><div id="type-matrix-wrap"></div>`;
    const wrap = document.getElementById("type-matrix-wrap");
    const table = document.createElement("table");
    table.className = "type-matrix-table";
    table.style.cssText = "border-collapse:collapse;font-size:11px;width:100%;max-width:900px";

    const head = document.createElement("tr");
    head.innerHTML = `<th style="padding:4px;border:1px solid var(--border)">Atk \\ Def</th>`
      + types.map(t => `<th style="padding:4px;border:1px solid var(--border);font-size:9px">${t}</th>`).join("");
    table.appendChild(head);

    types.forEach((atk, ri) => {
      const row = document.createElement("tr");
      const lab = document.createElement("th");
      lab.textContent = atk;
      lab.style.cssText = "padding:4px;border:1px solid var(--border);text-align:left;font-size:9px";
      row.appendChild(lab);
      for (let ci = 0; ci < types.length; ci++) {
        const td = document.createElement("td");
        td.style.padding = "2px";
        td.style.border = "1px solid var(--border)";
        const inp = document.createElement("input");
        inp.type = "number";
        inp.step = "0.5";
        inp.min = "0";
        inp.max = "3";
        inp.style.width = "42px";
        inp.value = matrix[ri]?.[ci] ?? 1;
        inp.oninput = () => {
          History.record("types.json");
          matrix[ri][ci] = +inp.value;
          Core.touch("types.json");
        };
        td.appendChild(inp);
        row.appendChild(td);
      }
      table.appendChild(row);
    });
    wrap.appendChild(table);
  },
};

document.addEventListener("DOMContentLoaded", async () => {
  try {
    await Assets.loadManifestFallback();
  } catch (e) {
    console.warn("manifest", e);
  }

  const bindOpen = () => {
    if (Core._openingProject) return;
    void Core.openProject();
  };
  document.getElementById("btn-open").onclick = bindOpen;
  document.getElementById("btn-open2")?.addEventListener("click", bindOpen);
  Core.bindFolderInput();

  Assets.initSpritePicker();

  if (!window.isSecureContext) {
    UI.showSecureContextHelp();
  } else {
    UI.setStatus("Prêt — clique « Ouvrir projet » et sélectionne la racine Lonk");
  }

  const serveCmd = document.getElementById("serve-cmd");
  const serveUrl = document.getElementById("serve-url");
  if (serveCmd && serveUrl) {
    const rootGuess = window.location.pathname.includes("/tools/")
      ? window.location.pathname.split("/tools/")[0] || ""
      : "";
    serveCmd.textContent = `cd tools && ./start_engine.sh`;
    serveUrl.href = "http://localhost:8765/tools/lonk_engine/index.html";
    serveUrl.textContent = serveUrl.href;
  }
  document.getElementById("btn-save").onclick = () => Core.saveAll();
  document.getElementById("btn-undo").onclick = () => History.undo(History.activeFile());
  document.getElementById("btn-redo").onclick = () => History.redo(History.activeFile());
  document.getElementById("btn-palette").onclick = () => UI.openPalette();
  document.getElementById("btn-help").onclick = () => UI.toggleHelp();
  document.getElementById("help-close").onclick = () => document.getElementById("help-modal").classList.add("hidden");
  document.querySelectorAll(".overlay-backdrop").forEach(el => {
    el.onclick = () => el.parentElement?.classList.add("hidden");
  });
  const paletteQ = document.getElementById("palette-q");
  paletteQ?.addEventListener("input", () => { UI.paletteIndex = 0; UI.renderPalette(); });
  paletteQ?.addEventListener("keydown", e => {
    const items = UI._paletteItems || [];
    if (e.key === "ArrowDown") { e.preventDefault(); UI.paletteIndex = Math.min(items.length - 1, UI.paletteIndex + 1); UI.paintPalette(); }
    else if (e.key === "ArrowUp") { e.preventDefault(); UI.paletteIndex = Math.max(0, UI.paletteIndex - 1); UI.paintPalette(); }
    else if (e.key === "Enter") { e.preventDefault(); UI.activatePalette(items[UI.paletteIndex]); }
    else if (e.key === "Escape") { e.preventDefault(); UI.closePalette(); }
  });
  const navQ = document.getElementById("nav-q");
  navQ?.addEventListener("input", () => UI.renderNav());
  navQ?.addEventListener("keydown", e => {
    if (e.key === "Escape") { navQ.value = ""; UI.renderNav(); }
    if (e.key === "Enter") document.querySelector("#nav .nav-item")?.click();
  });

  document.addEventListener("keydown", e => {
    const mod = e.ctrlKey || e.metaKey;
    const typing = e.target.tagName === "INPUT" || e.target.tagName === "TEXTAREA" || e.target.tagName === "SELECT";
    if (mod && e.key.toLowerCase() === "k") {
      e.preventDefault();
      if (UI.paletteOpen()) UI.closePalette();
      else UI.openPalette();
      return;
    }
    if (e.key === "Escape") {
      if (UI.paletteOpen()) { e.preventDefault(); UI.closePalette(); return; }
      const help = document.getElementById("help-modal");
      if (help && !help.classList.contains("hidden")) { help.classList.add("hidden"); e.preventDefault(); return; }
    }
    if (mod && e.key.toLowerCase() === "s") { e.preventDefault(); Core.saveAll(); return; }
    if (typing) return;
    if (mod && e.key === "z" && !e.shiftKey) { e.preventDefault(); History.undo(History.activeFile()); }
    if (mod && (e.key === "Z" || (e.key === "z" && e.shiftKey))) { e.preventDefault(); History.redo(History.activeFile()); }
    if (mod && e.key.toLowerCase() === "b") {
      e.preventDefault();
      document.getElementById("side")?.classList.toggle("collapsed");
    }
    if (e.key === "?") { e.preventDefault(); UI.toggleHelp(); }
  });

  Inspector.mount(document.getElementById("inspector-panel"));
  RoomEditor.init(document.getElementById("room-canvas"));

  document.querySelectorAll(".tool-btn").forEach(b => b.onclick = () => RoomEditor.setTool(b.dataset.tool));
  document.getElementById("sim-toggle").onchange = e => { RoomEditor.simMode = e.target.checked; RoomEditor.draw(); };
  document.getElementById("snap-toggle").onchange = e => { RoomEditor.snapGrid = e.target.checked; };
  document.getElementById("zoom-in").onclick = () => RoomEditor.setZoom(RoomEditor.scale + 0.1);
  document.getElementById("zoom-out").onclick = () => RoomEditor.setZoom(RoomEditor.scale - 0.1);
  document.getElementById("zoom-reset").onclick = () => RoomEditor.setZoom(1);

  document.getElementById("btn-new-room").onclick = () => {
    const n = prompt("Nom exact de la room GameMaker:");
    if (!n) return;
    History.record("zones.json");
    Core.files["zones.json"].data[n] = { note: "", fond: "", ost: "", largeur: 1366, hauteur: 768, sprites: [], mobs: [], dresseurs: [], pnj_ennemis: [], spawn_joueur: { x: 336, y: 279 } };
    if (!Assets.manifest.rooms.includes(n)) Assets.manifest.rooms.push(n);
    Core.touch("zones.json");
    UI.renderRoomList();
  };

  document.getElementById("btn-del-inst")?.addEventListener("click", () => RoomEditor.deleteSelected());
  document.getElementById("btn-dup-inst")?.addEventListener("click", () => RoomEditor.duplicateSelected());

  Assets.renderBrowser(document.getElementById("asset-grid"), document.getElementById("asset-search"), name => {
    if (RoomEditor.selected?.data) {
      if (RoomEditor.selected.type === "mob") return;
      History.record("zones.json");
      if (RoomEditor.selected.type === "decor") RoomEditor.selected.data.sprite = name;
      else if ("sprite" in RoomEditor.selected.data) RoomEditor.selected.data.sprite = name;
      Core.touch("zones.json");
      RoomEditor.imgCache.delete(name);
      RoomEditor.loadImg(name);
      RoomEditor.showInspector();
      RoomEditor.changed(false);
    } else if (RoomEditor.zone) {
      History.record("zones.json");
      RoomEditor.zone.fond = name;
      Core.touch("zones.json");
      RoomEditor.reloadBackground();
      RoomEditor.showInspector();
    }
  });
});
