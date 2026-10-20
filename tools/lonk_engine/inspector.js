/* Lonk Engine — Inspecteur universel */
"use strict";

const Inspector = {
  ENTITY: {
    zone: {
      title: () => `Zone — ${RoomEditor.roomName || "?"}`,
      sections: [
        { label: "Identité", fields: [
          { key: "nom.fr", type: "text", label: "Nom (FR)", path: ["nom", "fr"] },
          { key: "nom.eng", type: "text", label: "Nom (EN)", path: ["nom", "eng"] },
        ]},
        { label: "Apparence", fields: [
          { key: "fond", type: "sprite", label: "Sprite de fond", preview: true },
          { key: "ost", type: "sound", label: "Musique (OST)" },
        ]},
        { label: "Dimensions", fields: [
          { key: "largeur", type: "number", label: "Largeur", min: 320, max: 4096 },
          { key: "hauteur", type: "number", label: "Hauteur", min: 240, max: 4096 },
        ]},
      ],
    },
    spawn: {
      title: () => "Point de spawn joueur",
      sections: [{ label: "Position", fields: [
        { key: "x", type: "number", label: "X" },
        { key: "y", type: "number", label: "Y" },
      ]}],
    },
    mob: {
      title: e => `Mob — ${e.id || "?"}`,
      sections: [
        { label: "Identité", fields: [
          { key: "id", type: "text", label: "Id unique (capture)" },
          { key: "creature", type: "ref", ref: "creatures.json", label: "Créature", preview: true },
          { key: "_creature_link", type: "creature_link", label: "Édition créature" },
        ]},
        { label: "Overworld", fields: [
          { key: "_mob_overworld", type: "mob_overworld", label: "Comportement & stats zone" },
        ]},
        { label: "Position", fields: [
          { key: "x", type: "number", label: "X" },
          { key: "y", type: "number", label: "Y" },
        ]},
      ],
    },
    dresseur: {
      title: e => `Dresseur — ${e.id || "?"}`,
      sections: [
        { label: "Identité", fields: [
          { key: "id", type: "text", label: "Id unique (victoire)" },
          { key: "dresseur", type: "ref", ref: "dresseurs.json", label: "Profil", preview: true },
        ]},
        { label: "Combat", fields: [
          { key: "combat", type: "ref", ref: "combats.json", label: "Combat TB", empty: true },
          { key: "cinematique", type: "ref", ref: "cinematiques.json", label: "Cinématique", empty: true },
          { key: "portee", type: "number", label: "Portée (px)", min: 20, max: 500 },
        ]},
        { label: "Position", fields: [
          { key: "x", type: "number", label: "X" },
          { key: "y", type: "number", label: "Y" },
        ]},
      ],
    },
    pnj: {
      title: e => `PNJ — ${e.id || "?"}`,
      sections: [
        { label: "Identité", fields: [
          { key: "id", type: "text", label: "Id unique" },
          { key: "nom.fr", type: "text", label: "Nom (FR)", path: ["nom", "fr"] },
          { key: "nom.eng", type: "text", label: "Nom (EN)", path: ["nom", "eng"] },
          { key: "sprite", type: "sprite", label: "Sprite OW", preview: true },
        ]},
        { label: "Comportement", fields: [
          { key: "comportement", type: "enum", label: "Mode", options: [
            { v: "demander", l: "Demander (ESPACE)" },
            { v: "forcer", l: "Forcer (auto)" },
          ]},
          { key: "portee", type: "number", label: "Rayon zone (px)", min: 20, max: 500 },
        ]},
        { label: "Combat", fields: [
          { key: "combat_type", type: "enum", label: "Système", options: [
            { v: "tb", l: "Tour par tour" },
            { v: "rt", l: "Temps réel" },
          ]},
          { key: "combat", type: "ref", ref: "combats.json", label: "Combat TB", empty: true },
          { key: "creature", type: "ref", ref: "creatures.json", label: "Créature RT", empty: true },
          { key: "dialogue_avant", type: "ref", ref: "dialogues.json", label: "Dialogue avant", empty: true },
          { key: "cinematique", type: "ref", ref: "cinematiques.json", label: "Cinématique", empty: true },
        ]},
        { label: "Position", fields: [
          { key: "x", type: "number", label: "X" },
          { key: "y", type: "number", label: "Y" },
        ]},
      ],
    },
  },

  DATA: {
    "creatures.json": {
      sections: [
        { label: "Identité", fields: [
          { key: "nom", type: "lang", label: "Nom" },
          { key: "description", type: "lang", label: "Description" },
          { key: "types", type: "creature_types", label: "Types (1–2)" },
          { key: "sprite", type: "sprite", label: "Sprite combat", preview: true },
          { key: "scale", type: "number", label: "Échelle", step: 0.5, min: 0.5, max: 8 },
        ]},
        { label: "Combat", fields: [
          { key: "stats", type: "stats", label: "Statistiques" },
          { key: "moves", type: "reflist", ref: "moves.json", label: "Attaques" },
          { key: "talent", type: "ref", ref: "talents.json", label: "Talent", empty: true, emptyVal: "none" },
          { key: "taux_capture", type: "number", label: "Taux capture", step: 0.05, min: 0, max: 1 },
        ]},
        { label: "Overworld", fields: [
          { key: "_sprites_ow", type: "sprites_ow", label: "Sprites directionnels" },
          { key: "_ow_attack", type: "ow_attack", label: "Attaque overworld" },
        ]},
        { label: "Animations tour par tour", fields: [
          { key: "_sprites_combat", type: "sprites_combat", label: "Sprites combat TB" },
        ]},
      ],
    },
    "moves.json": {
      sections: [
        { label: "Identité", fields: [
          { key: "nom", type: "lang", label: "Nom" },
          { key: "description", type: "lang", label: "Description" },
          { key: "type", type: "enum", label: "Type élément", optionsFrom: "types" },
          { key: "categorie", type: "enum", label: "Catégorie", options: ["PHYSIQUE", "SPECIAL", "STATS", "NON_OFFENSIF", "TERRAIN"] },
        ]},
        { label: "Paramètres", fields: [
          { key: "attaque", type: "number", label: "Puissance", min: 0, max: 300 },
          { key: "pp_max", type: "number", label: "PP max", min: 1, max: 40 },
          { key: "priorite", type: "number", label: "Priorité", min: -7, max: 7 },
          { key: "range", type: "enum", label: "Portée", options: ["solo", "soi", "double", "zone", "double_colle", "ennemies", "all"] },
          { key: "radius", type: "number", label: "Rayon (zone)", min: 0, max: 5, optional: true },
        ]},
        { label: "Effets sur cible", fields: [
          { key: "effets_stats", type: "move_stat_effects", label: "Paliers de stats (cumulables)" },
          { key: "effets_statuts", type: "move_status_effects", label: "Statuts" },
          { key: "vampirisme_pct", type: "number", label: "Vampirisme %", min: 0, max: 1, step: 0.05, optional: true },
          { key: "effets_dispel", type: "move_dispel", label: "Dispel", optional: true },
        ]},
        { label: "Effets sur soi", fields: [
          { key: "effets_self_stats", type: "move_stat_effects", label: "Paliers (soi)" },
          { key: "effets_self_statuts", type: "move_status_effects", label: "Statuts (soi)" },
        ]},
        { label: "Trigger (marqueur de l'attaque)", fields: [
          { key: "effets_triggers", type: "move_triggers", label: "Pose + activation sur même cible" },
        ]},
        { label: "Terrain", fields: [
          { key: "terrain", type: "move_terrain", label: "Patch terrain", optional: true },
        ]},
        { label: "Contre", fields: [
          { key: "contre", type: "move_contre", label: "Attaque prioritaire qui renvoie une part des dégâts reçus", optional: true },
        ]},
        { label: "Forçage", fields: [
          { key: "forcage", type: "move_forcage", label: "Pousse ou tire la cible d'un nombre de cases", optional: true },
        ]},
        { label: "Effets avancés (langage d'effets)", fields: [
          { key: "effets", type: "effects_dsl", porteur: "move", label: "Quand / si / alors — le porteur est le lanceur (docs/14-effets.md)" },
        ]},
      ],
    },
    "terrain.json": {
      sections: [
        { label: "Identité", fields: [
          { key: "nom", type: "lang", label: "Nom" },
          { key: "description", type: "lang", label: "Description" },
          { key: "effet", type: "enum", label: "Effet historique", options: [
            { v: "", l: "aucun — voir les règles" },
            { v: "swap_atk_def", l: "Inverse att/att.spé et déf/déf.spé" },
            { v: "ocean_resist", l: "Résistance océan (20 %)" },
          ]},
          { key: "resist_reduction", type: "number", label: "Réduction océan (lue sur l'id ocean)", step: 0.01, min: 0, max: 1 },
        ]},
        { label: "Règles", fields: [
          { key: "regles", type: "terrain_regles", label: "Ce que la zone fait aux créatures qui sont dessus" },
        ]},
        { label: "Apparence", fields: [
          { key: "fill_color", type: "json", label: "Remplissage [r, g, b]" },
          { key: "border_color", type: "json", label: "Bordure [r, g, b]" },
          { key: "alpha", type: "number", label: "Alpha", step: 0.01, min: 0, max: 1 },
          { key: "sprite", type: "sprite", label: "Sprite" },
        ]},
      ],
    },
    "scenarios.json": {
      sections: [
        { label: "Identité", fields: [
          { key: "nom", type: "lang", label: "Nom" },
          { key: "objectif", type: "lang", label: "Objectif (ce qu'on vérifie)" },
        ]},
        { label: "Camp joueur", fields: [
          { key: "joueur.dresseur", type: "ref", ref: "dresseurs.json", label: "Dresseur", path: ["joueur", "dresseur"] },
          { key: "joueur.equipe", type: "equipe", ref: "creatures.json", label: "Équipe (6 max)", path: ["joueur", "equipe"], max: 6 },
        ]},
        { label: "Camp ennemi", fields: [
          { key: "ennemi.dresseur", type: "ref", ref: "dresseurs.json", label: "Dresseur", path: ["ennemi", "dresseur"] },
          { key: "ennemi.equipe", type: "equipe", ref: "creatures.json", label: "Équipe (6 max)", path: ["ennemi", "equipe"], max: 6 },
        ]},
        { label: "Réglages", fields: [
          { key: "mode", type: "enum", label: "Mode", options: [
            { v: "p1_ia", l: "P1 vs IA" }, { v: "ia_p1", l: "IA vs P1" }, { v: "p1_p2", l: "Joueur vs joueur" },
          ]},
          { key: "ia_type", type: "enum", label: "IA", options: ["aleatoire", "agressive", "defensive", "optimal"] },
          { key: "ordre_equipes", type: "enum", label: "Ordre", options: ["statique", "dynamique"] },
          { key: "graine", type: "number", label: "Graine aléatoire (-1 = au hasard)", min: -1, aide: "Même graine = mêmes jets (chance, IA) à chaque lancement." },
          { key: "debug_combat", type: "bool", label: "Debug combat (F8) actif" },
        ]},
        { label: "Mécaniques (surcharge)", fields: [
          { key: "_mecaniques", type: "scenario_mecaniques", label: "Laisser « défaut » = valeur du combat libre" },
        ]},
        { label: "État initial", fields: [
          { key: "etat_initial", type: "json", rows: 10, defaut: [],
            label: "Liste d'états à appliquer au début",
            aide: "[{ \"camp\": \"joueur\"|\"ennemi\", \"slot\": 0 | \"dresseur\", \"talent\": \"id\", \"hp_pct\": 50, \"statuts\": [{\"id\":\"brulure\",\"tours\":3}], \"boosts\": {\"attaque\": 2} }]" },
        ]},
      ],
    },
    "dresseurs.json": {
      sections: [
        { label: "Identité", fields: [
          { key: "nom", type: "lang", label: "Nom" },
          { key: "description", type: "lang", label: "Description" },
          { key: "type", type: "enum", label: "Type", optionsFrom: "types" },
          { key: "sprite", type: "sprite", label: "Sprite", preview: true },
          { key: "scale", type: "number", label: "Échelle", step: 0.5, min: 0.5, max: 8 },
        ]},
        { label: "Combat", fields: [
          { key: "stats", type: "stats", label: "Stats" },
          { key: "moves", type: "reflist", ref: "moves.json", label: "Attaques" },
          { key: "talent", type: "ref", ref: "talents.json", label: "Talent", empty: true, emptyVal: "none" },
          { key: "niveau", type: "number", label: "Niveau de départ", min: 1, max: 100, step: 1 },
          { key: "courbe_xp", type: "enum", label: "Courbe d'XP", options: [
            { v: "rapide", l: "Rapide" },
            { v: "moyenne_rapide", l: "Moyenne rapide" },
            { v: "moyenne_lente", l: "Moyenne lente" },
            { v: "lente", l: "Lente" },
            { v: "erratique", l: "Erratique" },
            { v: "fluctuante", l: "Fluctuante" },
          ]},
        ]},
        { label: "Animations tour par tour", fields: [
          { key: "_sprites_combat", type: "sprites_combat", label: "Sprites combat TB" },
        ]},
      ],
    },
    "combats.json": {
      sections: [
        { label: "Général", fields: [
          { key: "type", type: "enum", label: "Type", options: ["dresseur", "sauvage"] },
          { key: "nom", type: "lang", label: "Nom affiché" },
        ]},
        { label: "Camp joueur", fields: [
          { key: "joueur.dresseur", type: "ref", ref: "dresseurs.json", label: "Dresseur", path: ["joueur", "dresseur"] },
          { key: "joueur.equipe", type: "equipe", ref: "creatures.json", label: "Équipe (3 max)", path: ["joueur", "equipe"], max: 3 },
        ]},
        { label: "Camp ennemi", fields: [
          { key: "ennemi.dresseur", type: "ref", ref: "dresseurs.json", label: "Dresseur ennemi", path: ["ennemi", "dresseur"], empty: true },
          { key: "ennemi.equipe", type: "equipe", ref: "creatures.json", label: "Équipe ennemi", path: ["ennemi", "equipe"], max: 3 },
          { key: "ennemi.creature", type: "ref", ref: "creatures.json", label: "Créature sauvage", path: ["ennemi", "creature"], empty: true },
        ]},
      ],
    },
    "talents.json": {
      sections: [
        { label: "Identité", fields: [
          { key: "nom", type: "lang", label: "Nom" },
          { key: "description", type: "lang", label: "Description" },
        ]},
        { label: "Effets déclaratifs", fields: [
          { key: "effets", type: "talent_effects", label: "Effets (paliers = boost_stat, situationnel = multiplicateur_stat + hook)" },
        ]},
      ],
    },
    "dialogues.json": { studio: true },
    "acteurs.json": { studio: true, studioKey: "acteurs.json" },
    "cinematiques.json": {
      sections: [
        { label: "Identité", fields: [{ key: "nom", type: "lang", label: "Nom" }] },
        { label: "Script", fields: [{ key: "etapes", type: "cine_steps", label: "Étapes" }] },
      ],
    },
  },

  _target: null,
  _schemaKey: null,
  _kind: null,
  _onChange: null,
  _el: null,
  _inputs: {},
  _histRecorded: false,
  _histTimer: null,

  mount(el) { this._el = el; },

  _historyTick() {
    const file = History.activeFile();
    if (!this._histRecorded) {
      History.record(file);
      this._histRecorded = true;
    }
    clearTimeout(this._histTimer);
    this._histTimer = setTimeout(() => { this._histRecorded = false; }, 700);
  },

  _terrainRegles() {
    const host = document.createElement("div");
    const rulesOf = () => (Array.isArray(this._target.regles) ? this._target.regles : []);
    const types = () => (Assets.manifest?.types?.length ? Assets.manifest.types : (Assets.DEFAULT_TYPES || []));
    const kinds = [
      { v: "poser_si_type", l: "Poser si ce type entre" },
      { v: "degats_type_move", l: "Dégâts des coups de ces types" },
      { v: "degats_attaquant_type", l: "Dégâts si l'attaquant a ce type" },
      { v: "stat", l: "Multiplie une stat" },
      { v: "fin_tour_soin_pct", l: "Soin % PV max en fin de tour" },
      { v: "fin_tour_soin_plat", l: "Soin plat en fin de tour" },
      { v: "soigne_poison", l: "Soigne le poison" },
      { v: "empoisonne", l: "Empoisonne" },
      { v: "annule_faiblesses", l: "Annule les faiblesses" },
      { v: "annule_immunites", l: "Annule les immunités" },
      { v: "immunite_types", l: "Immunise contre des types" },
    ];
    const stats = ["attaque", "defense", "attaque_spe", "defense_spe", "vitesse"];
    const sel = (options, value, on) => {
      const s = document.createElement("select");
      s.innerHTML = options.map(o => {
        const v = typeof o === "string" ? o : o.v;
        const l = typeof o === "string" ? o : o.l;
        return `<option value="${v}" ${v === value ? "selected" : ""}>${l}</option>`;
      }).join("");
      s.onchange = () => on(s.value);
      return s;
    };
    const num = (value, on) => {
      const i = document.createElement("input");
      i.type = "number"; i.step = "any"; i.style.width = "72px";
      i.value = value ?? "";
      i.oninput = () => on(i.value === "" ? undefined : +i.value);
      return i;
    };
    const text = (value, on, ph) => {
      const i = document.createElement("input");
      i.value = value ?? ""; i.placeholder = ph || ""; i.style.width = "180px";
      i.oninput = () => on(i.value);
      return i;
    };
    const typesOf = (r) => Array.isArray(r.types) ? r.types.join(", ") : "";
    const setTypes = (r, raw) => {
      const arr = raw.split(",").map(s => s.trim()).filter(Boolean);
      if (arr.length) r.types = arr; else delete r.types;
    };
    const lab = (txt) => {
      const s = document.createElement("span");
      s.className = "eb-plab";
      s.textContent = txt;
      return s;
    };
    const draw = () => {
      host.innerHTML = "";
      const rules = rulesOf();
      rules.forEach((r, i) => {
        const row = document.createElement("div");
        row.className = "eb-row";
        row.appendChild(sel(kinds, r.type || kinds[0].v, v => {
          r.type = v;
          this._historyTick(); this._onChange?.(); draw();
        }));
        const t = r.type;
        if (t === "poser_si_type") {
          row.appendChild(lab("type"));
          row.appendChild(sel(["", ...types()], r.type_creature || "", v => { r.type_creature = v; this._onChange?.(); }));
          row.appendChild(lab("larg."));
          row.appendChild(num(r.w, v => { r.w = v; this._onChange?.(); }));
          row.appendChild(lab("haut"));
          row.appendChild(num(r.h, v => { r.h = v; this._onChange?.(); }));
          row.appendChild(lab("tours"));
          row.appendChild(num(r.tours, v => { r.tours = v; this._onChange?.(); }));
        }
        if (t === "degats_type_move" || t === "degats_attaquant_type" || t === "immunite_types") {
          row.appendChild(lab("types"));
          row.appendChild(text(typesOf(r), v => { setTypes(r, v); this._onChange?.(); }, "ENFER, ARCANE"));
        }
        if (t === "degats_type_move" || t === "degats_attaquant_type" || t === "stat") {
          row.appendChild(lab("×"));
          row.appendChild(num(r.mult, v => { r.mult = v; this._onChange?.(); }));
        }
        if (t === "degats_type_move") {
          row.appendChild(lab("÷"));
          row.appendChild(num(r.div, v => { r.div = v; this._onChange?.(); }));
        }
        if (t === "stat") {
          row.appendChild(sel(stats, r.stat || "vitesse", v => { r.stat = v; this._onChange?.(); }));
        }
        if (t === "fin_tour_soin_pct") row.appendChild(num(r.pct, v => { r.pct = v; this._onChange?.(); }));
        if (t === "fin_tour_soin_plat") row.appendChild(num(r.plat, v => { r.plat = v; this._onChange?.(); }));
        if (t === "stat" || t === "fin_tour_soin_pct" || t === "fin_tour_soin_plat" || t === "annule_faiblesses" || t === "immunite_types") {
          row.appendChild(sel([{ v: "", l: "si type…" }, ...types().map(x => ({ v: x, l: "si " + x }))], r.si_type || "", v => { r.si_type = v; this._onChange?.(); }));
          if (t !== "annule_faiblesses" && t !== "immunite_types") {
            row.appendChild(sel([{ v: "", l: "sauf type…" }, ...types().map(x => ({ v: x, l: "sauf " + x }))], r.sauf_type || "", v => { r.sauf_type = v; this._onChange?.(); }));
          }
        }
        const del = document.createElement("button");
        del.type = "button"; del.className = "ghost mini"; del.textContent = "×";
        del.onclick = () => { rules.splice(i, 1); this._historyTick(); this._onChange?.(); draw(); };
        row.appendChild(del);
        host.appendChild(row);
      });
      const add = document.createElement("button");
      add.type = "button"; add.className = "sec"; add.textContent = "+ Règle";
      add.onclick = () => {
        if (!Array.isArray(this._target.regles)) this._target.regles = [];
        this._target.regles.push({ type: "degats_type_move", types: [], mult: 1 });
        this._historyTick(); this._onChange?.(); draw();
      };
      host.appendChild(add);
    };
    draw();
    return host;
  },

  show(target, schemaKey, kind, onChange) {
    this._target = target;
    this._schemaKey = schemaKey;
    this._kind = kind;
    this._onChange = onChange;
    this._inputs = {};
    this._histRecorded = false;
    if (!this._el) return;

    const schema = kind === "entity" ? this.ENTITY[schemaKey] : this.DATA[schemaKey];
    if (!schema && kind === "data") {
      this._el.innerHTML = `<div class="insp-head"><h3>${schemaKey}</h3></div>
        <p class="hint">Pas de formulaire dédié : édition JSON directe (sauvegarde auto si le JSON est valide).</p>
        <textarea class="raw-json" style="min-height:420px"></textarea><div class="aide" id="raw-err"></div>`;
      const ta = this._el.querySelector("textarea");
      const err = this._el.querySelector("#raw-err");
      ta.value = JSON.stringify(target, null, 2);
      ta.oninput = () => {
        try {
          const v = JSON.parse(ta.value);
          this._historyTick();
          if (target && typeof target === "object" && !Array.isArray(target) && v && typeof v === "object" && !Array.isArray(v)) {
            for (const k of Object.keys(target)) delete target[k];
            Object.assign(target, v);
          } else if (Array.isArray(target) && Array.isArray(v)) {
            target.length = 0;
            target.push(...v);
          }
          err.textContent = "";
          onChange();
        } catch (e) { err.textContent = "JSON invalide : " + e.message; }
      };
      return;
    }
    if (!schema) {
      this._el.innerHTML = `<p class="vide">Schéma inconnu : ${schemaKey}</p>`;
      return;
    }

    if (schema.studio && schemaKey === "dialogues.json") {
      this._el.innerHTML = `<div class="insp-head"><h3>💬 Dialogue Studio</h3></div><div id="dlg-studio-root"></div>`;
      DialogueEditor.render(document.getElementById("dlg-studio-root"), target, () => { this._historyTick(); onChange(); });
      return;
    }

    if (schema.studio && schemaKey === "acteurs.json") {
      this._el.innerHTML = `<div class="insp-head"><h3>🎭 Acteur Studio</h3></div><div id="acteur-studio-root"></div>`;
      ActeurEditor.render(document.getElementById("acteur-studio-root"), target, () => { this._historyTick(); onChange(); });
      return;
    }

    if (schemaKey === "creatures.json" && target) this._normalizeCreature(target);

    this._render(schema);
  },

  _normalizeCreature(ent) {
    const opts = Assets.manifest?.types?.length ? Assets.manifest.types : (Assets.DEFAULT_TYPES || ["OCEAN"]);
    if (!ent.stats || typeof ent.stats !== "object" || Array.isArray(ent.stats)) {
      ent.stats = { hp: 100, attaque: 50, defense: 50, attaque_spe: 10, defense_spe: 10, vitesse: 50 };
    }
    for (const k of ["hp", "attaque", "defense", "attaque_spe", "defense_spe", "vitesse"]) {
      if (ent.stats[k] === undefined || ent.stats[k] === null) {
        ent.stats[k] = (k === "hp") ? 100 : (k === "attaque_spe" || k === "defense_spe") ? 10 : 50;
      }
    }
    if (!Array.isArray(ent.types)) {
      if (typeof ent.type === "string" && ent.type) ent.types = [ent.type];
      else if (Array.isArray(ent.type)) ent.types = ent.type.slice(0, 2);
      else ent.types = [opts[0] || "OCEAN"];
    }
    ent.types = ent.types.filter(t => typeof t === "string" && t).slice(0, 2);
    if (ent.types.length === 0) ent.types = [opts[0] || "OCEAN"];
    ent.type = ent.types[0];
  },

  syncPosition(x, y) {
    if (this._inputs.x) this._inputs.x.value = x;
    if (this._inputs.y) this._inputs.y.value = y;
  },

  _get(obj, field) {
    if (field.path) {
      let o = obj;
      for (const p of field.path) o = o?.[p];
      return o;
    }
    const parts = field.key.split(".");
    if (parts.length === 2) return obj[parts[0]]?.[parts[1]];
    return obj[field.key];
  },

  _set(obj, field, val) {
    if (field.path) {
      let o = obj;
      for (let i = 0; i < field.path.length - 1; i++) {
        const p = field.path[i];
        if (!o[p] || typeof o[p] !== "object" || Array.isArray(o[p])) o[p] = {};
        o = o[p];
      }
      o[field.path[field.path.length - 1]] = val;
      return;
    }
    const parts = field.key.split(".");
    if (parts.length === 2) {
      if (!obj[parts[0]]) obj[parts[0]] = {};
      obj[parts[0]][parts[1]] = val;
    } else {
      obj[field.key] = val;
    }
  },

  _emit(field, val, extra) {
    this._historyTick();
    this._set(this._target, field, val);
    if (extra?.reloadBg) RoomEditor.reloadBackground();
    if (extra?.resize) RoomEditor.resize();
    if (extra?.rerender) this.show(this._target, this._schemaKey, this._kind, this._onChange);
    this._onChange?.(field, val);
  },

  _render(s) {
    const t = this._target;
    const title = typeof s.title === "function" ? s.title(t) : (s.title || this._schemaKey);
    this._el.innerHTML = "";
    const head = document.createElement("div");
    head.className = "insp-head";
    head.innerHTML = `<h3>${title}</h3>`;
    this._el.appendChild(head);

    for (const sec of s.sections || []) {
      const box = document.createElement("div");
      box.className = "insp-section";
      box.innerHTML = `<div class="insp-section-title">${sec.label}</div>`;
      for (const f of sec.fields) {
        if (f.optional && this._get(t, f) === undefined) {
          const opt = document.createElement("button");
          opt.type = "button"; opt.className = "ghost mini";
          opt.textContent = `+ ${f.label}`;
          opt.onclick = () => { this._emit(f, f.key === "radius" ? 1 : 0, { rerender: true }); };
          box.appendChild(opt);
        } else {
          box.appendChild(this._field(f));
        }
      }
      this._el.appendChild(box);
    }

    const spr = this._resolvePreview(t);
    if (spr) {
      const prev = document.createElement("div");
      prev.className = "insp-preview";
      prev.innerHTML = `<div class="insp-section-title">Aperçu sprite</div><img alt="">`;
      this._el.appendChild(prev);
      Assets.getSpriteUrl(spr).then(url => { if (url && prev.querySelector("img")) prev.querySelector("img").src = url; });
    }
  },

  _resolvePreview(obj) {
    if (obj.sprite) return obj.sprite;
    if (obj.fond) return obj.fond;
    if (obj.creature) return Core.files["creatures.json"]?.data?.[obj.creature]?.sprite;
    if (obj.dresseur) return Core.files["dresseurs.json"]?.data?.[obj.dresseur]?.sprite;
    return null;
  },

  _field(f) {
    const wrap = document.createElement("div");
    wrap.className = "prop";
    const lbl = document.createElement("label");
    lbl.textContent = f.label;
    wrap.appendChild(lbl);
    const val = this._get(this._target, f);
    let inp;

    switch (f.type) {
      case "text":
        inp = document.createElement("input");
        inp.type = "text"; inp.value = val ?? "";
        inp.oninput = () => this._emit(f, inp.value);
        break;
      case "number":
        inp = document.createElement("input");
        inp.type = "number"; inp.value = val ?? 0;
        if (f.step != null) inp.step = f.step;
        if (f.min != null) inp.min = f.min;
        if (f.max != null) inp.max = f.max;
        inp.oninput = () => this._emit(f, Number(inp.value), { resize: f.key === "largeur" || f.key === "hauteur" });
        this._inputs[f.key] = inp;
        break;
      case "bool":
        inp = document.createElement("input");
        inp.type = "checkbox"; inp.checked = !!val; inp.style.width = "auto";
        inp.onchange = () => this._emit(f, inp.checked);
        break;
      case "enum": {
        inp = document.createElement("select");
        const raw = f.optionsFrom ? (Assets.manifest[f.optionsFrom] || []) : (f.options || []);
        const opts = raw.map(o => typeof o === "string" ? { v: o, l: o } : o);
        inp.innerHTML = opts.map(o => `<option value="${o.v}" ${o.v === val ? "selected" : ""}>${o.l}</option>`).join("");
        inp.onchange = () => this._emit(f, inp.value);
        break;
      }
      case "sprite":
      case "sound": {
        inp = document.createElement("input");
        inp.type = "text"; inp.value = val ?? "";
        const _pick = () => this._emit(f, inp.value, { reloadBg: f.key === "fond", rerender: f.preview });
        inp.oninput = _pick;
        wrap.appendChild(inp);
        Assets.mountAutocomplete(inp, f.type === "sound" ? "sounds" : "sprites", _pick);
        if (f.type === "sprite") {
          wrap.appendChild(Assets.mountSpriteBrowseButton(inp, _pick));
        }
        return wrap;
      }
      case "ref": {
        inp = document.createElement("select");
        const keys = Object.keys(Core.files[f.ref]?.data || {});
        if (f.empty) keys.unshift(f.emptyVal ?? "");
        inp.innerHTML = keys.map(k => `<option value="${k}" ${k === (val ?? "") ? "selected" : ""}>${k || "(aucun)"}</option>`).join("");
        inp.onchange = () => this._emit(f, inp.value, { rerender: true });
        break;
      }
      case "lang": {
        const g = document.createElement("div"); g.className = "lang-g";
        if (!this._target[f.key]) this._target[f.key] = { fr: "", eng: "", jap: "" };
        for (const l of ["fr", "eng", "jap"]) {
          g.appendChild(Object.assign(document.createElement("em"), { textContent: l }));
          const li = document.createElement("input");
          li.value = this._target[f.key][l] || "";
          li.oninput = () => { this._historyTick(); this._target[f.key][l] = li.value; this._onChange?.(); };
          g.appendChild(li);
        }
        wrap.appendChild(g);
        return wrap;
      }
      case "creature_types": {
        if (this._schemaKey === "creatures.json") this._normalizeCreature(this._target);
        const opts = Assets.manifest?.types?.length ? Assets.manifest.types : (Assets.DEFAULT_TYPES || ["OCEAN"]);
        if (!Array.isArray(this._target.types)) this._target.types = [opts[0] || "OCEAN"];
        const host = document.createElement("div");
        host.className = "creature-types-g";
        const syncLegacy = () => {
          this._target.type = this._target.types[0] || "";
          this._historyTick();
          this._onChange?.();
        };
        const draw = () => {
          host.innerHTML = "";
          const arr = this._target.types;
          for (let i = 0; i < arr.length; i++) {
            const row = document.createElement("div");
            row.className = "creature-type-row";
            const lab = document.createElement("span");
            lab.className = "creature-type-lab";
            lab.textContent = "Type " + (i + 1);
            const sel = document.createElement("select");
            sel.innerHTML = opts.map(t => `<option value="${t}" ${t === arr[i] ? "selected" : ""}>${t}</option>`).join("");
            sel.onchange = () => { arr[i] = sel.value; syncLegacy(); };
            row.append(lab, sel);
            if (arr.length > 1) {
              const rm = document.createElement("button");
              rm.type = "button";
              rm.className = "ghost mini";
              rm.textContent = "Retirer";
              rm.onclick = () => {
                arr.splice(i, 1);
                if (arr.length === 0) arr.push(opts[0] || "OCEAN");
                this._historyTick();
                this._onChange?.();
                draw();
              };
              row.appendChild(rm);
            }
            host.appendChild(row);
          }
          if (arr.length < 2) {
            const add = document.createElement("button");
            add.type = "button";
            add.className = "ghost mini";
            add.textContent = "+ Ajouter un 2e type";
            add.onclick = () => {
              const next = opts.find(t => !arr.includes(t)) || opts[0] || "OCEAN";
              arr.push(next);
              syncLegacy();
              draw();
            };
            host.appendChild(add);
          }
        };
        draw();
        wrap.appendChild(host);
        return wrap;
      }
      case "stats": {
        if (!this._target.stats || typeof this._target.stats !== "object") {
          this._target.stats = { hp: 100, attaque: 50, defense: 50, attaque_spe: 10, defense_spe: 10, vitesse: 50 };
        }
        const g = document.createElement("div"); g.className = "stats-g";
        const statLabels = {
          hp: "PV", attaque: "Attaque", defense: "Défense",
          attaque_spe: "Att. spé.", defense_spe: "Déf. spé.", vitesse: "Vitesse",
        };
        for (const st of ["hp", "attaque", "defense", "attaque_spe", "defense_spe", "vitesse"]) {
          const c = document.createElement("div");
          c.innerHTML = `<label>${statLabels[st] || st}</label>`;
          const ni = document.createElement("input");
          ni.type = "number"; ni.value = this._target.stats[st] ?? 50;
          ni.oninput = () => { this._historyTick(); this._target.stats[st] = +ni.value; this._onChange?.(); };
          c.appendChild(ni); g.appendChild(c);
        }
        wrap.appendChild(g);
        return wrap;
      }
      case "reflist":
        wrap.appendChild(this._refList(f));
        return wrap;
      case "equipe":
        wrap.appendChild(this._equipeEditor(f));
        return wrap;
      case "talent_effects":
        wrap.appendChild(this._effectList());
        return wrap;
      case "terrain_regles":
        wrap.appendChild(this._terrainRegles());
        return wrap;
      case "effects_dsl": {
        const arr = this._getArray(f);
        const host = document.createElement("div");
        EffectBuilder.mount(host, arr, () => { this._historyTick(); this._onChange?.(); }, { porteur: f.porteur || "move" });
        wrap.appendChild(host);
        return wrap;
      }
      case "json": {
        const ta = document.createElement("textarea");
        ta.className = "raw-json";
        ta.style.minHeight = (f.rows || 8) * 18 + "px";
        ta.value = JSON.stringify(this._get(this._target, f) ?? f.defaut ?? null, null, 2);
        const err = document.createElement("div"); err.className = "aide";
        ta.oninput = () => {
          try {
            const v = JSON.parse(ta.value);
            this._historyTick();
            this._set(this._target, f, v);
            this._onChange?.();
            err.textContent = "";
          } catch (e) { err.textContent = "JSON invalide : " + e.message; }
        };
        wrap.append(ta, err);
        if (f.aide) wrap.appendChild(Object.assign(document.createElement("div"), { className: "aide", textContent: f.aide }));
        return wrap;
      }
      case "scenario_mecaniques": {
        if (!this._target.mecaniques || typeof this._target.mecaniques !== "object") this._target.mecaniques = {};
        const m = this._target.mecaniques;
        const g = document.createElement("div");
        for (const it of EffectBuilder.MECANIQUES) {
          const row = document.createElement("label");
          row.style.cssText = "display:flex;gap:8px;align-items:center;font-size:12px;margin:2px 0";
          const sel = document.createElement("select");
          const cur = m[it.key] === undefined ? "" : String(m[it.key]);
          sel.innerHTML = [["", "défaut"], ["true", "activée"], ["false", "désactivée"]]
            .map(([v, l]) => `<option value="${v}" ${v === cur ? "selected" : ""}>${l}</option>`).join("");
          sel.onchange = () => {
            this._historyTick();
            if (sel.value === "") delete m[it.key]; else m[it.key] = sel.value === "true";
            this._onChange?.();
          };
          row.append(sel, document.createTextNode(it.label));
          g.appendChild(row);
        }
        wrap.appendChild(g);
        return wrap;
      }
      case "move_stat_effects":
        wrap.appendChild(this._moveStatEffects(f));
        return wrap;
      case "move_status_effects":
        wrap.appendChild(this._moveStatusEffects(f));
        return wrap;
      case "move_triggers":
        wrap.appendChild(this._moveTriggers(f));
        return wrap;
      case "move_dispel":
        wrap.appendChild(this._moveDispel(f));
        return wrap;
      case "move_terrain":
        wrap.appendChild(this._moveTerrain(f));
        return wrap;
      case "move_contre":
        wrap.appendChild(this._moveContre(f));
        return wrap;
      case "move_forcage":
        wrap.appendChild(this._moveForcage(f));
        return wrap;
      case "trigger_activation":
        wrap.appendChild(this._triggerActivation(f));
        return wrap;
      case "cine_steps":
        wrap.appendChild(this._cineSteps());
        return wrap;
      case "sprites_ow":
        wrap.appendChild(SpriteEditors.mountOw(this._target, () => {
          this._historyTick();
          this._onChange?.();
        }));
        return wrap;
      case "ow_attack":
        wrap.appendChild(SpriteEditors.mountOwAttack(this._target, () => {
          this._historyTick();
          this._onChange?.();
        }, { hint: "Configuration attaque overworld par défaut de cette créature." }));
        return wrap;
      case "sprites_combat":
        wrap.appendChild(SpriteEditors.mountCombat(this._target, () => {
          this._historyTick();
          this._onChange?.();
        }));
        return wrap;
      case "mob_overworld":
        wrap.appendChild(SpriteEditors.mountMobOverworld(this._target, () => {
          this._historyTick();
          this._onChange?.();
        }));
        return wrap;
      case "creature_link":
        wrap.appendChild(SpriteEditors.mountCreatureLink(this._target.creature, cid => {
          if (!cid || !Core.files["creatures.json"]?.data?.[cid]) return;
          UI.openDataEntry("creatures.json", cid);
        }));
        return wrap;
      default:
        inp = document.createElement("input");
        inp.value = String(val ?? "");
        inp.oninput = () => this._emit(f, inp.value);
    }
    if (inp) wrap.appendChild(inp);
    if (f.aide) {
      const a = document.createElement("div"); a.className = "aide"; a.textContent = f.aide;
      wrap.appendChild(a);
    }
    return wrap;
  },

  _getArray(f) {
    const path = f.path || [f.key];
    let parent = this._target;
    for (let i = 0; i < path.length - 1; i++) {
      if (!parent[path[i]] || typeof parent[path[i]] !== "object" || Array.isArray(parent[path[i]]))
        parent[path[i]] = {};
      parent = parent[path[i]];
    }
    const last = path[path.length - 1];
    if (!Array.isArray(parent[last])) parent[last] = [];
    return parent[last];
  },

  _refList(f) {
    const arr = this._getArray(f);
    const w = document.createElement("div"); w.className = "chips";
    const refresh = () => {
      w.querySelectorAll(".chip").forEach(c => c.remove());
      arr.forEach((id, i) => {
        const c = document.createElement("span"); c.className = "chip";
        c.innerHTML = `${id} <b>×</b>`;
        c.querySelector("b").onclick = () => { arr.splice(i, 1); this._onChange?.(); refresh(); };
        w.insertBefore(c, w.querySelector("select"));
      });
    };
    const sel = document.createElement("select");
    sel.innerHTML = `<option value="">+ ajouter…</option>` + Object.keys(Core.files[f.ref]?.data || {}).map(k => `<option>${k}</option>`).join("");
    sel.onchange = () => { if (sel.value && !arr.includes(sel.value)) { arr.push(sel.value); this._onChange?.(); refresh(); sel.value = ""; } };
    w.appendChild(sel); refresh();
    return w;
  },

  _equipeEditor(f) {
    const arr = this._getArray(f);
    const max = f.max || 6;
    const w = document.createElement("div");
    w.className = "equipe-editor";

    const ensureSlots = () => {
      while (arr.length < max) arr.push("");
      while (arr.length > max) arr.pop();
    };
    ensureSlots();

    const draw = () => {
      w.innerHTML = "";
      const creatures = Object.keys(Core.files[f.ref]?.data || {});
      arr.forEach((id, i) => {
        const slot = document.createElement("div");
        slot.className = "equipe-slot";
        slot.innerHTML = `<span class="slot-num">${i + 1}</span>`;
        const sel = document.createElement("select");
        sel.innerHTML = `<option value="">— vide —</option>` + creatures.map(k => `<option value="${k}" ${k === id ? "selected" : ""}>${k}</option>`).join("");
        sel.onchange = () => { arr[i] = sel.value; this._onChange?.(); draw(); };
        slot.appendChild(sel);
        if (id) {
          const spr = Core.files[f.ref]?.data?.[id]?.sprite;
          if (spr) {
            const img = document.createElement("img");
            Assets.getSpriteUrl(spr).then(url => { if (url) img.src = url; });
            slot.appendChild(img);
          }
        }
        const up = document.createElement("button");
        up.type = "button"; up.className = "ghost mini"; up.textContent = "↑";
        up.disabled = i === 0;
        up.onclick = () => { [arr[i - 1], arr[i]] = [arr[i], arr[i - 1]]; this._onChange?.(); draw(); };
        const dn = document.createElement("button");
        dn.type = "button"; dn.className = "ghost mini"; dn.textContent = "↓";
        dn.disabled = i === arr.length - 1;
        dn.onclick = () => { [arr[i + 1], arr[i]] = [arr[i], arr[i + 1]]; this._onChange?.(); draw(); };
        slot.append(up, dn);
        w.appendChild(slot);
      });
    };
    draw();
    return w;
  },

  _effectList() {
    if (!this._target.effets) this._target.effets = [];
    const w = document.createElement("div");
    const stats = ["hp", "attaque", "defense", "attaque_spe", "defense_spe", "vitesse"];
    const actions = [
      { v: "boost_stat", l: "Palier de stat (cumulable)" },
      { v: "multiplicateur_stat", l: "Boost situationnel (×)" },
      { v: "reduction_degats", l: "Réduction dégâts" },
      { v: "poser_terrain", l: "Poser terrain" },
    ];
    const hooks = Assets.manifest.hooks || [];

    const legacyHost = document.createElement("div");
    const dslHost = document.createElement("div");
    w.append(
      Object.assign(document.createElement("div"), { className: "aide", textContent: "Effets simples (ancien format)" }),
      legacyHost,
      Object.assign(document.createElement("div"), { className: "aide", textContent: "Effets avancés — conditions / cibles / actions (docs/14-effets.md)", style: "margin-top:12px" }),
      dslHost,
    );
    EffectBuilder.mount(dslHost, this._target.effets, () => { this._historyTick(); this._onChange?.(); }, { porteur: "talent" });

    const draw = () => {
      legacyHost.innerHTML = "";
      this._target.effets.forEach((ef, i) => {
        if (EffectBuilder.isDsl(ef)) return;
        const b = document.createElement("div"); b.className = "sous";
        b.innerHTML = `<button type="button" class="danger mini x">×</button>`;

        const h = document.createElement("select");
        h.innerHTML = hooks.map(x => `<option ${x === ef.hook ? "selected" : ""}>${x}</option>`).join("");
        h.onchange = () => { ef.hook = h.value; this._onChange?.(); draw(); };

        const a = document.createElement("select");
        a.innerHTML = actions.map(x => `<option value="${x.v}" ${x.v === ef.action ? "selected" : ""}>${x.l}</option>`).join("");
        a.onchange = () => { ef.action = a.value; this._onChange?.(); draw(); };

        const st = document.createElement("select");
        st.innerHTML = stats.map(x => `<option ${x === ef.stat ? "selected" : ""}>${x}</option>`).join("");
        st.onchange = () => { ef.stat = st.value; this._onChange?.(); };

        const v = document.createElement("input");
        v.type = "number"; v.step = "0.1"; v.value = ef.valeur ?? 1; v.style.width = "70px";
        v.oninput = () => { ef.valeur = +v.value; this._onChange?.(); };

        b.append(
          Object.assign(document.createElement("label"), { textContent: "Hook", style: "font-size:10px;display:block" }), h,
          Object.assign(document.createElement("label"), { textContent: "Action", style: "font-size:10px;display:block;margin-top:6px" }), a,
        );
        if (ef.action !== "reduction_degats" && ef.action !== "poser_terrain") {
          b.append(
            Object.assign(document.createElement("label"), { textContent: "Stat", style: "font-size:10px;display:block;margin-top:6px" }), st,
          );
        }
        b.append(
          Object.assign(document.createElement("label"), { textContent: "Valeur", style: "font-size:10px;display:block;margin-top:6px" }), v,
        );

        if (["IN_TERRAIN", "ENTER_TERRAIN", "LEAVE_TERRAIN"].includes(ef.hook) || ef.action === "poser_terrain") {
          const ts = document.createElement("select");
          const tids = Object.keys(Core.files["terrain.json"]?.data || {});
          ts.innerHTML = `<option value=""></option>` + tids.map(tid => `<option value="${tid}" ${tid === ef.terrain_id ? "selected" : ""}>${tid}</option>`).join("");
          ts.onchange = () => { ef.terrain_id = ts.value; this._onChange?.(); };
          b.append(Object.assign(document.createElement("label"), { textContent: "Terrain", style: "font-size:10px;display:block;margin-top:6px" }), ts);
        }

        if (ef.hook === "HAS_STATUT" || ef.hook === "GET_STATUT") {
          const ss = document.createElement("select");
          const sids = Object.keys(Core.files["status.json"]?.data || {});
          ss.innerHTML = `<option value=""></option>` + sids.map(sid => `<option value="${sid}" ${sid === ef.statut_id ? "selected" : ""}>${sid}</option>`).join("");
          ss.onchange = () => { ef.statut_id = ss.value; this._onChange?.(); };
          b.append(Object.assign(document.createElement("label"), { textContent: "Statut", style: "font-size:10px;display:block;margin-top:6px" }), ss);
        }

        b.querySelector(".x").onclick = () => { this._target.effets.splice(i, 1); this._onChange?.(); draw(); };
        legacyHost.appendChild(b);
      });

      const btn = document.createElement("button");
      btn.type = "button"; btn.className = "sec mini"; btn.textContent = "+ Effet simple";
      btn.onclick = () => {
        this._target.effets.push({ hook: "IN_TERRAIN", action: "multiplicateur_stat", stat: "vitesse", valeur: 1.5, terrain_id: "" });
        this._onChange?.(); draw();
      };
      legacyHost.appendChild(btn);
    };
    draw();
    return w;
  },

  _moveStatEffects(f) {
    const arr = this._getArray(f);
    const stats = ["attaque", "defense", "attaque_spe", "defense_spe", "vitesse"];
    const w = document.createElement("div");
    const draw = () => {
      w.innerHTML = "";
      arr.forEach((ef, i) => {
        const b = document.createElement("div"); b.className = "sous";
        b.innerHTML = `<button type="button" class="danger mini x">×</button>`;
        const st = document.createElement("select");
        st.innerHTML = stats.map(x => `<option ${x === ef.stat ? "selected" : ""}>${x}</option>`).join("");
        st.onchange = () => { ef.stat = st.value; this._onChange?.(); };
        const d = document.createElement("input");
        d.type = "number"; d.step = "1"; d.value = ef.delta ?? 1; d.style.width = "60px";
        d.oninput = () => { ef.delta = +d.value; this._onChange?.(); };
        const ch = document.createElement("input");
        ch.type = "number"; ch.step = "0.05"; ch.min = "0"; ch.max = "1"; ch.value = ef.chance ?? 1;
        ch.style.width = "60px";
        ch.oninput = () => { ef.chance = +ch.value; this._onChange?.(); };
        b.append(
          Object.assign(document.createElement("label"), { textContent: "Stat", style: "font-size:10px;display:block" }), st,
          Object.assign(document.createElement("label"), { textContent: "Palier Δ", style: "font-size:10px;display:block;margin-top:4px" }), d,
          Object.assign(document.createElement("label"), { textContent: "Chance", style: "font-size:10px;display:block;margin-top:4px" }), ch,
        );
        b.querySelector(".x").onclick = () => { arr.splice(i, 1); this._onChange?.(); draw(); };
        w.appendChild(b);
      });
      const btn = document.createElement("button");
      btn.type = "button"; btn.className = "sec mini"; btn.textContent = "+ Palier";
      btn.onclick = () => { arr.push({ stat: "attaque", delta: 1, chance: 1 }); this._onChange?.(); draw(); };
      w.appendChild(btn);
    };
    draw();
    return w;
  },

  _moveTriggers(f) {
    const arr = this._getArray(f);
    const portees = [
      { v: "global_unique_par_lanceur", l: "Unique par lanceur" },
      { v: "par_cible", l: "Par cible + lanceur" },
      { v: "par_cible_globale", l: "Par cible (global)" },
      { v: "limite_n", l: "Limite N" },
    ];
    const w = document.createElement("div");
    const drawActivation = (ef) => {
      if (!ef.activation) ef.activation = { flinch: false, annule_degats: false, priorite_bonus: 0, consomme: false };
      const act = ef.activation;
      const box = document.createElement("div");
      box.style.marginTop = "8px";
      box.style.paddingTop = "8px";
      box.style.borderTop = "1px solid var(--border)";
      const mkCheck = (label, key) => {
        const lb = document.createElement("label"); lb.style.display = "block"; lb.style.marginTop = "4px"; lb.style.fontSize = "10px";
        const cb = document.createElement("input"); cb.type = "checkbox"; cb.checked = !!act[key];
        cb.onchange = () => { act[key] = cb.checked; this._onChange?.(); };
        lb.append(cb, " ", label);
        return lb;
      };
      const prio = document.createElement("input");
      prio.type = "number"; prio.step = "1"; prio.value = act.priorite_bonus ?? 0; prio.style.width = "60px";
      prio.oninput = () => { act.priorite_bonus = +prio.value; this._onChange?.(); };
      box.append(
        Object.assign(document.createElement("div"), { textContent: "Activation (réattaque même cible)", style: "font-size:10px;font-weight:600;margin-bottom:4px" }),
        mkCheck("Flinch", "flinch"),
        mkCheck("Annule dégâts", "annule_degats"),
        mkCheck("Consomme après activation", "consomme"),
        Object.assign(document.createElement("label"), { textContent: "Bonus priorité", style: "font-size:10px;display:block;margin-top:4px" }),
        prio,
      );
      return box;
    };
    const draw = () => {
      w.innerHTML = "";
      arr.forEach((ef, i) => {
        const b = document.createElement("div"); b.className = "sous";
        b.innerHTML = `<button type="button" class="danger mini x">×</button>`;
        const ps = document.createElement("select");
        ps.innerHTML = portees.map(p => `<option value="${p.v}" ${p.v === (ef.portee || "par_cible") ? "selected" : ""}>${p.l}</option>`).join("");
        ps.onchange = () => { ef.portee = ps.value; this._onChange?.(); };
        const lim = document.createElement("input");
        lim.type = "number"; lim.min = "1"; lim.max = "12"; lim.value = ef.limite ?? 1; lim.style.width = "50px";
        lim.oninput = () => { ef.limite = +lim.value; this._onChange?.(); };
        const ch = document.createElement("input");
        ch.type = "number"; ch.step = "0.05"; ch.min = "0"; ch.max = "1"; ch.value = ef.chance ?? 1;
        ch.style.width = "60px";
        ch.oninput = () => { ef.chance = +ch.value; this._onChange?.(); };
        b.append(
          Object.assign(document.createElement("label"), { textContent: "Portée", style: "font-size:10px;display:block" }), ps,
          Object.assign(document.createElement("label"), { textContent: "Limite N", style: "font-size:10px;display:block;margin-top:4px" }), lim,
          Object.assign(document.createElement("label"), { textContent: "Chance pose", style: "font-size:10px;display:block;margin-top:4px" }), ch,
          drawActivation(ef),
        );
        b.querySelector(".x").onclick = () => { arr.splice(i, 1); this._onChange?.(); draw(); };
        w.appendChild(b);
      });
      const btn = document.createElement("button");
      btn.type = "button"; btn.className = "sec mini"; btn.textContent = "+ Trigger (sur cette attaque)";
      btn.onclick = () => {
        arr.push({
          chance: 1,
          portee: "global_unique_par_lanceur",
          limite: 1,
          activation: { flinch: false, annule_degats: false, priorite_bonus: 0, consomme: false },
        });
        this._onChange?.(); draw();
      };
      w.appendChild(btn);
    };
    draw();
    return w;
  },

  _moveStatusEffects(f) {
    const arr = this._getArray(f);
    const sids = Object.keys(Core.files["status.json"]?.data || {});
    const w = document.createElement("div");
    const draw = () => {
      w.innerHTML = "";
      arr.forEach((ef, i) => {
        const b = document.createElement("div"); b.className = "sous";
        b.innerHTML = `<button type="button" class="danger mini x">×</button>`;
        const ss = document.createElement("select");
        ss.innerHTML = sids.map(s => `<option value="${s}" ${s === ef.statut ? "selected" : ""}>${s}</option>`).join("");
        ss.onchange = () => { ef.statut = ss.value; this._onChange?.(); };
        const tours = document.createElement("input");
        tours.type = "number"; tours.step = "1"; tours.value = ef.tours ?? 3; tours.style.width = "60px";
        tours.oninput = () => { ef.tours = +tours.value; this._onChange?.(); };
        const ch = document.createElement("input");
        ch.type = "number"; ch.step = "0.05"; ch.min = "0"; ch.max = "1"; ch.value = ef.chance ?? 1;
        ch.style.width = "60px";
        ch.oninput = () => { ef.chance = +ch.value; this._onChange?.(); };
        b.append(
          Object.assign(document.createElement("label"), { textContent: "Statut", style: "font-size:10px;display:block" }), ss,
          Object.assign(document.createElement("label"), { textContent: "Tours (-1 = ∞)", style: "font-size:10px;display:block;margin-top:4px" }), tours,
          Object.assign(document.createElement("label"), { textContent: "Chance", style: "font-size:10px;display:block;margin-top:4px" }), ch,
        );
        b.querySelector(".x").onclick = () => { arr.splice(i, 1); this._onChange?.(); draw(); };
        w.appendChild(b);
      });
      const btn = document.createElement("button");
      btn.type = "button"; btn.className = "sec mini"; btn.textContent = "+ Statut";
      btn.onclick = () => { arr.push({ statut: sids[0] || "", tours: 3, chance: 1 }); this._onChange?.(); draw(); };
      w.appendChild(btn);
    };
    draw();
    return w;
  },

  _moveDispel(f) {
    const w = document.createElement("div");
    if (!this._target.effets_dispel) this._target.effets_dispel = { chance: 0.5 };
    const inp = document.createElement("input");
    inp.type = "number"; inp.step = "0.05"; inp.min = "0"; inp.max = "1";
    inp.value = this._target.effets_dispel.chance ?? 0.5;
    inp.oninput = () => { this._target.effets_dispel.chance = +inp.value; this._onChange?.(); };
    w.append(Object.assign(document.createElement("label"), { textContent: "Chance dispel", style: "font-size:10px;display:block" }), inp);
    return w;
  },

  _moveContre() {
    const w = document.createElement("div");
    const on = !!(this._target.contre && typeof this._target.contre === "object");
    const cb = document.createElement("input");
    cb.type = "checkbox";
    cb.checked = on;
    const lb = document.createElement("label");
    lb.style.display = "block";
    lb.append(cb, " Activer le contre");
    const body = document.createElement("div");
    const draw = () => {
      body.innerHTML = "";
      if (!this._target.contre || typeof this._target.contre !== "object") return;
      const c = this._target.contre;
      if (!Array.isArray(c.categories) || c.categories.length === 0) c.categories = ["PHYSIQUE", "SPECIAL"];
      const pct = document.createElement("input");
      pct.type = "number"; pct.step = "0.05"; pct.min = "0"; pct.max = "4";
      pct.value = c.pct ?? 1; pct.style.width = "80px";
      pct.oninput = () => { c.pct = +pct.value; this._onChange?.(); };
      const tours = document.createElement("input");
      tours.type = "number"; tours.step = "1"; tours.min = "1"; tours.max = "8";
      tours.value = c.tours ?? 1; tours.style.width = "80px";
      tours.oninput = () => { c.tours = +tours.value; this._onChange?.(); };
      const cats = document.createElement("div");
      for (const nom of ["PHYSIQUE", "SPECIAL"]) {
        const row = document.createElement("label");
        row.style.cssText = "display:block;margin-top:4px";
        const box = document.createElement("input");
        box.type = "checkbox";
        box.checked = c.categories.includes(nom);
        box.onchange = () => {
          const set = new Set(c.categories);
          if (box.checked) set.add(nom); else set.delete(nom);
          c.categories = [...set];
          this._onChange?.();
        };
        row.append(box, " ", nom === "PHYSIQUE" ? "Physique" : "Spécial");
        cats.appendChild(row);
      }
      const lab = (t) => Object.assign(document.createElement("label"), { textContent: t, style: "font-size:10px;display:block;margin-top:6px" });
      body.append(lab("Part renvoyée (1 = 100 %)"), pct, lab("Tours"), tours, lab("Catégories reçues"), cats);
    };
    cb.onchange = () => {
      this._historyTick();
      if (cb.checked) this._target.contre = { pct: 1, tours: 1, categories: ["PHYSIQUE", "SPECIAL"] };
      else delete this._target.contre;
      this._onChange?.();
      draw();
    };
    draw();
    w.append(lb, body);
    return w;
  },

  _moveForcage() {
    const w = document.createElement("div");
    const on = !!(this._target.forcage && typeof this._target.forcage === "object");
    const cb = document.createElement("input");
    cb.type = "checkbox";
    cb.checked = on;
    const lb = document.createElement("label");
    lb.style.display = "block";
    lb.append(cb, " Forcer le déplacement");
    const body = document.createElement("div");
    const draw = () => {
      body.innerHTML = "";
      if (!this._target.forcage || typeof this._target.forcage !== "object") return;
      const f = this._target.forcage;
      const sel = document.createElement("select");
      const sens = f.sens === "pull" ? "pull" : "push";
      sel.innerHTML = `<option value="push" ${sens === "push" ? "selected" : ""}>Pousser</option><option value="pull" ${sens === "pull" ? "selected" : ""}>Tirer</option>`;
      sel.onchange = () => { f.sens = sel.value; this._onChange?.(); };
      const n = document.createElement("input");
      n.type = "number"; n.min = "1"; n.max = "5"; n.step = "1";
      n.value = f.blocs ?? 1; n.style.width = "80px";
      n.oninput = () => { f.blocs = Math.max(1, Math.min(5, Math.floor(+n.value || 1))); this._onChange?.(); };
      const lab = (t) => Object.assign(document.createElement("label"), { textContent: t, style: "font-size:10px;display:block;margin-top:6px" });
      body.append(lab("Sens"), sel, lab("Cases"), n);
    };
    cb.onchange = () => {
      this._historyTick();
      if (cb.checked) this._target.forcage = { sens: "push", blocs: 1 };
      else delete this._target.forcage;
      this._onChange?.();
      draw();
    };
    draw();
    w.append(lb, body);
    return w;
  },

  _moveTerrain(f) {
    if (!this._target.terrain) this._target.terrain = { id: "", w: 1, h: 1, tours: 3 };
    const t = this._target.terrain;
    const w = document.createElement("div");
    const tids = Object.keys(Core.files["terrain.json"]?.data || {});
    const sel = document.createElement("select");
    sel.innerHTML = `<option value=""></option>` + tids.map(tid => `<option value="${tid}" ${tid === t.id ? "selected" : ""}>${tid}</option>`).join("");
    sel.onchange = () => { t.id = sel.value; this._onChange?.(); };
    const mkN = (label, key) => {
      const inp = document.createElement("input");
      inp.type = "number"; inp.min = "1"; inp.value = t[key] ?? 1; inp.style.width = "60px";
      inp.oninput = () => { t[key] = +inp.value; this._onChange?.(); };
      return [Object.assign(document.createElement("label"), { textContent: label, style: "font-size:10px;display:block;margin-top:4px" }), inp];
    };
    w.append(
      Object.assign(document.createElement("label"), { textContent: "Terrain", style: "font-size:10px;display:block" }), sel,
      ...mkN("Largeur", "w"), ...mkN("Hauteur", "h"), ...mkN("Tours", "tours"),
    );
    return w;
  },

  _triggerActivation(f) {
    if (!this._target.activation) this._target.activation = {};
    const act = this._target.activation;
    const w = document.createElement("div");
    const mkCheck = (label, key) => {
      const lb = document.createElement("label"); lb.style.display = "block"; lb.style.marginTop = "6px";
      const cb = document.createElement("input"); cb.type = "checkbox"; cb.checked = !!act[key];
      cb.onchange = () => { act[key] = cb.checked; this._onChange?.(); };
      lb.append(cb, " ", label);
      return lb;
    };
    const mkNum = (label, key, step = "1") => {
      const lb = document.createElement("label"); lb.style.display = "block"; lb.style.marginTop = "6px"; lb.textContent = label;
      const inp = document.createElement("input"); inp.type = "number"; inp.step = step;
      inp.value = act[key] ?? 0; inp.style.width = "80px";
      inp.oninput = () => { act[key] = +inp.value; this._onChange?.(); };
      const wrap = document.createElement("div");
      wrap.append(lb, inp);
      return wrap;
    };
    const mids = Object.keys(Core.files["moves.json"]?.data || {});
    const mv = document.createElement("select");
    mv.innerHTML = `<option value="">— même attaque —</option>` + mids.map(m => `<option value="${m}" ${m === act.move_id ? "selected" : ""}>${m}</option>`).join("");
    mv.onchange = () => { act.move_id = mv.value; this._onChange?.(); };
    w.append(
      mkCheck("Flinch (annule le tour de la cible)", "flinch"),
      mkCheck("Annule les dégâts", "annule_degats"),
      mkCheck("Consomme le trigger après activation", "consomme"),
      mkNum("Bonus priorité", "priorite_bonus"),
      mkNum("Priorité absolue (remplace)", "priorite"),
      Object.assign(document.createElement("label"), { textContent: "Attaque de remplacement", style: "display:block;margin-top:8px;font-size:10px" }),
      mv,
    );
    return w;
  },

  _cineSteps() {
    if (!this._target.etapes) this._target.etapes = [];
    const w = document.createElement("div");
    const actions = ["dialogue", "combat", "message", "attendre", "ost"];

    const draw = () => {
      w.innerHTML = "";
      this._target.etapes.forEach((st, i) => {
        const b = document.createElement("div"); b.className = "sous";
        b.innerHTML = `<button type="button" class="danger mini x">×</button><div style="font-size:11px;color:var(--mut);margin-bottom:6px">Étape ${i + 1}</div>`;

        const sel = document.createElement("select");
        sel.innerHTML = actions.map(a => `<option ${a === st.action ? "selected" : ""}>${a}</option>`).join("");
        sel.onchange = () => { st.action = sel.value; this._onChange?.(); draw(); };

        const fields = document.createElement("div");
        fields.style.marginTop = "8px";

        if (st.action === "dialogue" || st.action === "combat") {
          const id = document.createElement("input");
          id.placeholder = "id " + st.action;
          id.value = st.id || "";
          id.oninput = () => { st.id = id.value; this._onChange?.(); };
          fields.appendChild(Object.assign(document.createElement("label"), { textContent: "Référence", style: "font-size:10px;display:block" }));
          fields.appendChild(id);
        } else if (st.action === "message") {
          const ta = document.createElement("textarea");
          ta.rows = 2; ta.value = st.texte || "";
          ta.oninput = () => { st.texte = ta.value; this._onChange?.(); };
          fields.appendChild(ta);
        } else if (st.action === "attendre") {
          const n = document.createElement("input");
          n.type = "number"; n.value = st.duree ?? 60;
          n.oninput = () => { st.duree = +n.value; this._onChange?.(); };
          fields.appendChild(Object.assign(document.createElement("label"), { textContent: "Durée (frames)", style: "font-size:10px;display:block" }));
          fields.appendChild(n);
        } else if (st.action === "ost") {
          const s = document.createElement("input");
          s.value = st.son || "";
          s.oninput = () => { st.son = s.value; this._onChange?.(); };
          Assets.mountAutocomplete(s, "sounds", () => { st.son = s.value; this._onChange?.(); });
          fields.appendChild(Object.assign(document.createElement("label"), { textContent: "Son", style: "font-size:10px;display:block" }));
          fields.appendChild(s);
        }

        b.querySelector(".x").onclick = () => { this._target.etapes.splice(i, 1); this._onChange?.(); draw(); };
        b.append(sel, fields);
        w.appendChild(b);
      });

      const btn = document.createElement("button");
      btn.type = "button"; btn.className = "sec mini"; btn.textContent = "+ Étape";
      btn.onclick = () => { this._target.etapes.push({ action: "dialogue", id: "" }); this._onChange?.(); draw(); };
      w.appendChild(btn);
    };
    draw();
    return w;
  },
};
