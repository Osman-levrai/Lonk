/* Lonk Engine — Inspecteur universel (style GameMaker, data-driven) */
"use strict";

const Inspector = {
  /** Schémas des entités de zone */
  ENTITY: {
    zone: {
      title: z => `Zone — ${RoomEditor.roomName}`,
      sections: [
        { label: "Identité", fields: [
          { key: "nom.fr", type: "text", label: "Nom (FR)", path: ["nom","fr"] },
          { key: "nom.eng", type: "text", label: "Nom (EN)", path: ["nom","eng"] },
        ]},
        { label: "Apparence", fields: [
          { key: "fond", type: "sprite", label: "Sprite de fond" },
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
      color: "#5bc0eb",
      sections: [
        { label: "Identité", fields: [
          { key: "id", type: "text", label: "Id unique (mémoire capture)" },
          { key: "creature", type: "ref", ref: "creatures.json", label: "Créature", preview: true },
        ]},
        { label: "Position", fields: [
          { key: "x", type: "number", label: "X" },
          { key: "y", type: "number", label: "Y" },
        ]},
      ],
    },
    dresseur: {
      title: e => `Dresseur — ${e.id || "?"}`,
      color: "#ffd166",
      sections: [
        { label: "Identité", fields: [
          { key: "id", type: "text", label: "Id unique (mémoire victoire)" },
          { key: "dresseur", type: "ref", ref: "dresseurs.json", label: "Profil dresseur", preview: true },
        ]},
        { label: "Combat", fields: [
          { key: "combat", type: "ref", ref: "combats.json", label: "Combat TB", empty: true },
          { key: "cinematique", type: "ref", ref: "cinematiques.json", label: "Cinématique", empty: true },
          { key: "portee", type: "number", label: "Portée interaction (px)", min: 20, max: 500 },
        ]},
        { label: "Position", fields: [
          { key: "x", type: "number", label: "X" },
          { key: "y", type: "number", label: "Y" },
        ]},
      ],
    },
    pnj: {
      title: e => `PNJ ennemi — ${e.id || "?"}`,
      color: e => e.comportement === "forcer" ? "#ff6b6b" : "#9b7bff",
      sections: [
        { label: "Identité", fields: [
          { key: "id", type: "text", label: "Id unique" },
          { key: "nom.fr", type: "text", label: "Nom affiché (FR)", path: ["nom","fr"] },
          { key: "sprite", type: "sprite", label: "Sprite overworld", preview: true },
        ]},
        { label: "Comportement", fields: [
          { key: "comportement", type: "enum", label: "Mode", options: [
            { v: "demander", l: "Demander (ESPACE pour combattre)" },
            { v: "forcer", l: "Forcer (combat auto en zone)" },
          ]},
          { key: "portee", type: "number", label: "Rayon zone (px)", min: 20, max: 500 },
        ]},
        { label: "Combat", fields: [
          { key: "combat_type", type: "enum", label: "Système", options: [
            { v: "tb", l: "Tour par tour" },
            { v: "rt", l: "Temps réel (tactical)" },
          ]},
          { key: "combat", type: "ref", ref: "combats.json", label: "Combat TB", empty: true },
          { key: "creature", type: "ref", ref: "creatures.json", label: "Créature RT / capture", empty: true },
          { key: "dialogue_avant", type: "ref", ref: "dialogues.json", label: "Dialogue avant combat", empty: true },
          { key: "cinematique", type: "ref", ref: "cinematiques.json", label: "Cinématique", empty: true },
        ]},
        { label: "Position", fields: [
          { key: "x", type: "number", label: "X" },
          { key: "y", type: "number", label: "Y" },
        ]},
      ],
    },
  },

  /** Schémas fichiers JSON */
  DATA: {
    "creatures.json": {
      sections: [
        { label: "Identité", fields: [
          { key: "nom", type: "lang", label: "Nom" },
          { key: "description", type: "lang", label: "Description" },
          { key: "type", type: "enum", label: "Type", optionsFrom: "types" },
          { key: "sprite", type: "sprite", label: "Sprite" },
          { key: "scale", type: "number", label: "Échelle", step: 0.5, min: 0.5, max: 8 },
        ]},
        { label: "Combat", fields: [
          { key: "stats", type: "stats", label: "Statistiques" },
          { key: "moves", type: "reflist", ref: "moves.json", label: "Attaques" },
          { key: "talent", type: "ref", ref: "talents.json", label: "Talent", empty: true, emptyVal: "none" },
          { key: "taux_capture", type: "number", label: "Taux capture", step: 0.05, min: 0, max: 1 },
        ]},
      ],
    },
    "moves.json": {
      sections: [
        { label: "Identité", fields: [
          { key: "nom", type: "lang", label: "Nom" },
          { key: "description", type: "lang", label: "Description" },
          { key: "type", type: "enum", label: "Type élément", optionsFrom: "types" },
          { key: "categorie", type: "enum", label: "Catégorie", options: ["PHYSIQUE","SPECIAL","STATS"] },
        ]},
        { label: "Paramètres", fields: [
          { key: "attaque", type: "number", label: "Puissance" },
          { key: "pp_max", type: "number", label: "PP max" },
          { key: "priorite", type: "number", label: "Priorité" },
          { key: "range", type: "enum", label: "Portée", options: ["solo","double","zone","double_colle","ennemies","all"] },
          { key: "radius", type: "number", label: "Rayon (optionnel)", optional: true },
        ]},
      ],
    },
    "dresseurs.json": {
      sections: [
        { label: "Identité", fields: [
          { key: "nom", type: "lang", label: "Nom" },
          { key: "description", type: "lang", label: "Description" },
          { key: "type", type: "enum", label: "Type", optionsFrom: "types" },
          { key: "sprite", type: "sprite", label: "Sprite" },
          { key: "scale", type: "number", label: "Échelle", step: 0.5 },
        ]},
        { label: "Combat", fields: [
          { key: "stats", type: "stats", label: "Stats" },
          { key: "moves", type: "reflist", ref: "moves.json", label: "Attaques" },
          { key: "talent", type: "ref", ref: "talents.json", label: "Talent", empty: true, emptyVal: "none" },
        ]},
      ],
    },
    "combats.json": {
      sections: [
        { label: "Général", fields: [
          { key: "type", type: "enum", label: "Type", options: ["dresseur","sauvage"] },
          { key: "nom", type: "lang", label: "Nom" },
        ]},
        { label: "Camp joueur", fields: [
          { key: "joueur.dresseur", type: "ref", ref: "dresseurs.json", label: "Dresseur", path: ["joueur","dresseur"] },
          { key: "joueur.equipe", type: "reflist", ref: "creatures.json", label: "Équipe", path: ["joueur","equipe"] },
        ]},
        { label: "Camp ennemi", fields: [
          { key: "ennemi.dresseur", type: "ref", ref: "dresseurs.json", label: "Dresseur ennemi", path: ["ennemi","dresseur"], empty: true },
          { key: "ennemi.equipe", type: "reflist", ref: "creatures.json", label: "Équipe ennemi", path: ["ennemi","equipe"] },
          { key: "ennemi.creature", type: "ref", ref: "creatures.json", label: "Créature sauvage", path: ["ennemi","creature"], empty: true },
        ]},
      ],
    },
    "talents.json": {
      sections: [
        { label: "Identité", fields: [
          { key: "nom", type: "lang", label: "Nom" },
          { key: "description", type: "lang", label: "Description" },
        ]},
        { label: "Effets", fields: [
          { key: "effets", type: "talent_effects", label: "Effets déclaratifs" },
        ]},
      ],
    },
    "dialogues.json": {
      sections: [
        { label: "Options", fields: [
          { key: "should_pause", type: "bool", label: "Pause le jeu" },
          { key: "is_cinematic", type: "bool", label: "Mode cinématique" },
        ]},
        { label: "Boîte", fields: [
          { key: "box.x", type: "number", label: "X", path: ["box","x"] },
          { key: "box.y", type: "number", label: "Y", path: ["box","y"] },
          { key: "box.w", type: "number", label: "Largeur", path: ["box","w"] },
          { key: "box.h", type: "number", label: "Hauteur", path: ["box","h"] },
        ]},
        { label: "Contenu", fields: [
          { key: "lignes", type: "dialogue_lines", label: "Répliques" },
        ]},
      ],
    },
    "cinematiques.json": {
      sections: [
        { label: "Identité", fields: [{ key: "nom", type: "lang", label: "Nom" }] },
        { label: "Script", fields: [{ key: "etapes", type: "cine_steps", label: "Étapes" }] },
      ],
    },
  },

  _target: null,
  _schema: null,
  _onChange: null,
  _el: null,
  _inputs: {},

  mount(el) { this._el = el; },

  /** Affiche l'inspecteur pour un objet + schéma */
  show(target, schemaKey, kind, onChange) {
    this._target = target;
    this._schema = kind === "entity" ? this.ENTITY[schemaKey] : this.DATA[schemaKey];
    this._onChange = onChange;
    this._inputs = {};
    if (!this._el || !this._schema) return;
    this._render();
  },

  /** Met à jour les champs numériques sans rebuild (pendant drag) */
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
    return obj[field.key.split(".")[0]]?.[field.key.split(".")[1]] ?? obj[field.key];
  },

  _set(obj, field, val) {
    if (field.path) {
      let o = obj;
      for (let i = 0; i < field.path.length - 1; i++) {
        const p = field.path[i];
        if (!o[p] || typeof o[p] !== "object") o[p] = {};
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
    this._set(this._target, field, val);
    if (extra?.reloadBg) RoomEditor.reloadBackground();
    if (extra?.resize) RoomEditor.resize();
    this._onChange?.(field, val);
  },

  _render() {
    const s = this._schema, t = this._target;
    const title = typeof s.title === "function" ? s.title(t) : s.title;
    this._el.innerHTML = "";
    const head = document.createElement("div");
    head.className = "insp-head";
    head.innerHTML = `<h3>${title || "Inspecteur"}</h3>`;
    this._el.appendChild(head);

    for (const sec of s.sections || []) {
      const box = document.createElement("div");
      box.className = "insp-section";
      box.innerHTML = `<div class="insp-section-title">${sec.label}</div>`;
      for (const f of sec.fields) box.appendChild(this._field(f));
      this._el.appendChild(box);
    }

    // Preview sprite
    const spr = this._resolvePreview(t, s);
    if (spr) {
      const prev = document.createElement("div");
      prev.className = "insp-preview";
      prev.innerHTML = `<div class="insp-section-title">Aperçu</div><img id="insp-preview-img" alt="">`;
      this._el.appendChild(prev);
      Assets.getSpriteUrl(spr).then(url => { if (url) prev.querySelector("img").src = url; });
    }
  },

  _resolvePreview(obj, schema) {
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
        if (f.step) inp.step = f.step;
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
        const opts = f.optionsFrom ? (Assets.manifest[f.optionsFrom] || []) : (f.options || []).map(o => typeof o === "string" ? { v: o, l: o } : o);
        inp.innerHTML = opts.map(o => `<option value="${o.v ?? o}" ${(o.v ?? o) === val ? "selected" : ""}>${o.l ?? o}</option>`).join("");
        inp.onchange = () => this._emit(f, inp.value);
        break;
      }
      case "sprite":
      case "sound": {
        inp = document.createElement("input");
        inp.type = "text"; inp.value = val ?? "";
        inp.oninput = () => this._emit(f, inp.value, { reloadBg: f.key === "fond" });
        Assets.mountAutocomplete(inp, f.type === "sound" ? "sounds" : "sprites", () => this._emit(f, inp.value, { reloadBg: f.key === "fond" }));
        break;
      }
      case "ref": {
        inp = document.createElement("select");
        const keys = Object.keys(Core.files[f.ref]?.data || {});
        if (f.empty) keys.unshift(f.emptyVal ?? "");
        inp.innerHTML = keys.map(k => `<option value="${k}" ${k === (val ?? "") ? "selected" : ""}>${k || "(aucun)"}</option>`).join("");
        inp.onchange = () => { this._emit(f, inp.value); this._render(); };
        break;
      }
      case "lang": {
        const g = document.createElement("div"); g.className = "lang-g";
        if (!this._target[f.key]) this._target[f.key] = { fr:"", eng:"", jap:"" };
        for (const l of ["fr","eng","jap"]) {
          g.appendChild(Object.assign(document.createElement("em"), { textContent: l }));
          const li = document.createElement("input");
          li.value = this._target[f.key][l] || "";
          li.oninput = () => { this._target[f.key][l] = li.value; this._onChange?.(f); };
          g.appendChild(li);
        }
        wrap.appendChild(g); return wrap;
      }
      case "stats": {
        if (!this._target.stats) this._target.stats = { hp:100, attaque:50, defense:50, attaque_spe:10, defense_spe:10, vitesse:50 };
        const g = document.createElement("div"); g.className = "stats-g";
        for (const s of ["hp","attaque","defense","attaque_spe","defense_spe","vitesse"]) {
          const c = document.createElement("div");
          c.innerHTML = `<label>${s}</label>`;
          const ni = document.createElement("input"); ni.type = "number"; ni.value = this._target.stats[s];
          ni.oninput = () => { this._target.stats[s] = +ni.value; this._onChange?.(); };
          c.appendChild(ni); g.appendChild(c);
        }
        wrap.appendChild(g); return wrap;
      }
      case "reflist":
        wrap.appendChild(this._refList(f)); return wrap;
      case "talent_effects":
        wrap.appendChild(this._effectList()); return wrap;
      case "dialogue_lines":
        wrap.appendChild(this._dialogueLines()); return wrap;
      case "cine_steps":
        wrap.appendChild(this._cineSteps()); return wrap;
      default:
        inp = document.createElement("input"); inp.value = String(val ?? "");
        inp.oninput = () => this._emit(f, inp.value);
    }
    if (inp) wrap.appendChild(inp);
    if (f.aide) { const a = document.createElement("div"); a.className = "aide"; a.textContent = f.aide; wrap.appendChild(a); }
    return wrap;
  },

  _refList(f) {
    const path = f.path || [f.key];
    let arr = this._target;
    for (const p of path) arr = arr[p] = arr[p] || [];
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
    sel.onchange = () => { if (sel.value) { arr.push(sel.value); this._onChange?.(); refresh(); sel.value = ""; } };
    w.appendChild(sel); refresh();
    return w;
  },

  _effectList() {
    if (!this._target.effets) this._target.effets = [];
    const w = document.createElement("div");
    const draw = () => {
      w.innerHTML = "";
      this._target.effets.forEach((ef, i) => {
        const b = document.createElement("div"); b.className = "sous";
        b.innerHTML = `<button class="danger mini x">×</button>`;
        b.querySelector(".x").onclick = () => { this._target.effets.splice(i, 1); this._onChange?.(); draw(); };
        const h = document.createElement("select");
        h.innerHTML = (Assets.manifest.hooks || []).map(x => `<option ${x===ef.hook?"selected":""}>${x}</option>`).join("");
        h.onchange = () => { ef.hook = h.value; this._onChange?.(); };
        const a = document.createElement("select");
        a.innerHTML = ["boost_stat","reduction_degats","multiplicateur_stat"].map(x => `<option ${x===ef.action?"selected":""}>${x}</option>`).join("");
        a.onchange = () => { ef.action = a.value; this._onChange?.(); };
        b.append(h, a); w.appendChild(b);
      });
      const btn = document.createElement("button"); btn.className = "sec mini"; btn.textContent = "+ Effet";
      btn.onclick = () => { this._target.effets.push({ hook:"ON_TURN_START", action:"boost_stat", stat:"vitesse", valeur:1 }); this._onChange?.(); draw(); };
      w.appendChild(btn);
    };
    draw(); return w;
  },

  _dialogueLines() {
    if (!this._target.lignes) this._target.lignes = [];
    const w = document.createElement("div");
    const draw = () => {
      w.innerHTML = "";
      this._target.lignes.forEach((ln, i) => {
        const b = document.createElement("div"); b.className = "sous";
        b.innerHTML = `<button class="danger mini x">×</button>`;
        b.querySelector(".x").onclick = () => { this._target.lignes.splice(i, 1); this._onChange?.(); draw(); };
        if (!ln.texte) ln.texte = { fr:"", eng:"", jap:"" };
        const ta = document.createElement("textarea");
        ta.rows = 2; ta.value = ln.texte.fr || "";
        ta.placeholder = "Texte FR…";
        ta.oninput = () => { ln.texte.fr = ta.value; this._onChange?.(); };
        b.appendChild(ta); w.appendChild(b);
      });
      const btn = document.createElement("button"); btn.className = "sec mini"; btn.textContent = "+ Réplique";
      btn.onclick = () => { this._target.lignes.push({ id:0, texte:{ fr:"", eng:"", jap:"" } }); this._onChange?.(); draw(); };
      w.appendChild(btn);
    };
    draw(); return w;
  },

  _cineSteps() {
    if (!this._target.etapes) this._target.etapes = [];
    const w = document.createElement("div");
    const draw = () => {
      w.innerHTML = "";
      this._target.etapes.forEach((st, i) => {
        const b = document.createElement("div"); b.className = "sous";
        b.innerHTML = `<button class="danger mini x">×</button>`;
        b.querySelector(".x").onclick = () => { this._target.etapes.splice(i, 1); this._onChange?.(); draw(); };
        const sel = document.createElement("select");
        sel.innerHTML = ["dialogue","combat","message","attendre","ost"].map(a => `<option ${a===st.action?"selected":""}>${a}</option>`).join("");
        sel.onchange = () => { st.action = sel.value; this._onChange?.(); };
        const id = document.createElement("input"); id.placeholder = "id / son"; id.value = st.id || st.son || "";
        id.oninput = () => { if (st.action === "ost") st.son = id.value; else st.id = id.value; this._onChange?.(); };
        b.append(sel, id); w.appendChild(b);
      });
      const btn = document.createElement("button"); btn.className = "sec mini"; btn.textContent = "+ Étape";
      btn.onclick = () => { this._target.etapes.push({ action:"dialogue", id:"" }); this._onChange?.(); draw(); };
      w.appendChild(btn);
    };
    draw(); return w;
  },
};
