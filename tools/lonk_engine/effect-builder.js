/* Lonk Engine — Constructeur d'effets (langage d'effets, docs/14-effets.md)
 * Piloté par datafiles/data/effects_registry.json : ajouter une condition / action
 * au registre (et son handler dans scr_effects.gml) suffit à l'exposer ici. */
"use strict";

const EffectBuilder = {
  MECANIQUES: [
    { key: "talents", label: "Talents" },
    { key: "statuts", label: "Statuts" },
    { key: "terrain", label: "Cases terrain" },
    { key: "triggers", label: "Triggers de moves" },
    { key: "types", label: "Types & efficacité" },
    { key: "deplacement", label: "Déplacement grille" },
    { key: "capture", label: "Capture" },
    { key: "priorite_report_vitesse", label: "Report priorité → vitesse" },
    { key: "points_action", label: "Points d'action (Lien)" },
    { key: "read", label: "Read du dresseur" },
    { key: "points_action_partages", label: "Points d'action partagés (camp)" },
  ],

  isDsl(e) { return !!e && typeof e === "object" && Array.isArray(e.actions); },

  registry() { return Core.files["effects_registry.json"]?.data || {}; },

  _types() {
    return Assets.manifest?.types?.length ? Assets.manifest.types : (Assets.DEFAULT_TYPES || ["OCEAN"]);
  },

  _defaultHook(porteur) { return porteur === "move" ? "ON_HIT_DEALT" : "ON_TURN_START"; },

  newEntry(porteur) {
    return {
      hook: this._defaultHook(porteur),
      conditions: [],
      cibles: porteur === "move" ? "cible" : "owner",
      actions: [{ type: "boost_stat", stat: "attaque", valeur: 1 }],
    };
  },

  _fillParams(item, def) {
    for (const [k, p] of Object.entries(def?.params || {})) {
      if (item[k] === undefined && p.defaut !== undefined) item[k] = p.defaut;
    }
  },

  _fmt(tpl, item) {
    const reg = this.registry();
    return String(tpl || item.type).replace(/\{(\w+)\}/g, (_, k) => {
      const v = item[k];
      if (k === "qui") return reg.qui?.[v] || v || "le porteur";
      if (k === "signe") {
        if (v === "negatif") return "négatifs";
        if (v === "tous") return "positifs et négatifs";
        return "positifs";
      }
      if (k === "tours" && (v === -1 || v === "-1")) return "∞";
      if (k === "stat" && v === "plus_haut") return "le plus haut palier positif";
      if (k === "stat" && (v === undefined || v === "" || v === "toutes")) return "toutes les stats";
      return v === undefined || v === "" ? "?" : String(v);
    });
  },

  /** Phrase lisible : « Quand … · si … · alors … » */
  phrase(e) {
    const reg = this.registry();
    const parts = [];
    parts.push(reg.hooks?.[e.hook]?.label || ("Hook " + (e.hook || "?")));
    const conds = (e.conditions || []).map(c => {
      const s = this._fmt(reg.conditions?.[c.type]?.phrase, c);
      return c.non ? "NON(" + s + ")" : s;
    });
    if (conds.length) parts.push(conds.join(" et "));
    const acts = (e.actions || []).map(a => this._fmt(reg.actions?.[a.type]?.phrase, a));
    const cib = reg.cibles?.[e.cibles]?.label || e.cibles || "le porteur";
    parts.push("alors " + cib + " : " + (acts.join(", ") || "rien"));
    const lim = [];
    if (e.limites?.par_tour >= 0) lim.push(e.limites.par_tour + "×/tour");
    if (e.limites?.par_combat >= 0) lim.push(e.limites.par_combat + "×/combat");
    if (lim.length) parts.push("(" + lim.join(", ") + ")");
    return parts.join(" · ");
  },

  /** Problèmes d'une entrée (mêmes règles que effects_validate_entry côté GML). */
  validate(e) {
    const reg = this.registry();
    const pb = [];
    if (!reg.hooks?.[e.hook]) pb.push("hook inconnu « " + e.hook + " »");
    if (reg.cibles && !reg.cibles[e.cibles || "owner"]) pb.push("cibles inconnues « " + e.cibles + " »");
    const check = (list, cat, label) => {
      for (const it of list || []) {
        const def = cat?.[it.type];
        if (!def) { pb.push(label + " inconnue « " + it.type + " »"); continue; }
        for (const [k, p] of Object.entries(def.params || {})) {
          if (p.requis && (it[k] === undefined || it[k] === "")) pb.push(label + " « " + it.type + " » : « " + k + " » manquant");
          if (p.type === "ref" && it[k] && !Core.files[p.ref]?.data?.[it[k]]) pb.push(label + " « " + it.type + " » : « " + it[k] + " » absent de " + p.ref);
        }
      }
    };
    check(e.conditions, reg.conditions, "condition");
    check(e.actions, reg.actions, "action");
    if (!e.actions?.length) pb.push("aucune action");
    return pb;
  },

  _sel(options, value, onchange) {
    const s = document.createElement("select");
    s.innerHTML = options.map(o => {
      const v = typeof o === "string" ? o : o.v;
      const l = typeof o === "string" ? o : o.l;
      return `<option value="${v}" ${v === value ? "selected" : ""}>${l}</option>`;
    }).join("");
    s.onchange = () => onchange(s.value);
    return s;
  },

  _paramInput(p, value, set) {
    const reg = this.registry();
    switch (p.type) {
      case "number": {
        const i = document.createElement("input");
        i.type = "number"; i.step = "any"; i.value = value ?? ""; i.style.width = "70px";
        i.oninput = () => set(i.value === "" ? undefined : +i.value);
        return i;
      }
      case "qui":
        return this._sel(Object.entries(reg.qui || {}).map(([v, l]) => ({ v, l })), value, set);
      case "enum":
        return this._sel(p.options || [], value, set);
      case "stat":
        return this._sel(reg.stats || ["attaque"], value, set);
      case "stat_toute":
        return this._sel([{ v: "toutes", l: "toutes" }, ...(reg.stats || []).map(s => ({ v: s, l: s }))], value || "toutes", set);
      case "stat_vol":
        return this._sel([{ v: "plus_haut", l: "le plus haut" }, ...(reg.stats || []).map(s => ({ v: s, l: s }))], value || "plus_haut", set);
      case "type":
        return this._sel(["", ...this._types()], value, set);
      case "ref":
        return this._sel(["", ...Object.keys(Core.files[p.ref]?.data || {})], value, set);
      default: {
        const i = document.createElement("input");
        i.value = value ?? ""; i.style.width = "140px";
        i.oninput = () => set(i.value);
        return i;
      }
    }
  },

  _itemList(title, list, cat, onChange, refreshPhrase, allowNot) {
    const box = document.createElement("div");
    box.className = "eb-list";
    const draw = () => {
      box.innerHTML = `<div class="eb-lab">${title}</div>`;
      list.forEach((it, i) => {
        const row = document.createElement("div");
        row.className = "eb-row";
        const typeSel = this._sel(Object.entries(cat || {}).map(([v, d]) => ({ v, l: d.label || v })), it.type, v => {
          for (const k of Object.keys(it)) if (k !== "type" && k !== "non") delete it[k];
          it.type = v;
          this._fillParams(it, cat[v]);
          onChange(); draw(); refreshPhrase();
        });
        row.appendChild(typeSel);
        for (const [k, p] of Object.entries(cat?.[it.type]?.params || {})) {
          const lab = document.createElement("span");
          lab.className = "eb-plab"; lab.textContent = k;
          row.append(lab, this._paramInput(p, it[k], v => {
            if (v === undefined) delete it[k]; else it[k] = v;
            onChange(); refreshPhrase();
          }));
        }
        if (allowNot) {
          const nl = document.createElement("label"); nl.className = "eb-plab";
          const nc = document.createElement("input"); nc.type = "checkbox"; nc.checked = !!it.non; nc.style.width = "auto";
          nc.onchange = () => { if (nc.checked) it.non = true; else delete it.non; onChange(); refreshPhrase(); };
          nl.append(nc, document.createTextNode(" inverser"));
          row.appendChild(nl);
        }
        const x = document.createElement("button");
        x.type = "button"; x.className = "danger mini"; x.textContent = "×";
        x.onclick = () => { list.splice(i, 1); onChange(); draw(); refreshPhrase(); };
        row.appendChild(x);
        box.appendChild(row);
      });
      const add = document.createElement("button");
      add.type = "button"; add.className = "ghost mini"; add.textContent = "+ " + title.toLowerCase();
      add.onclick = () => {
        const first = Object.keys(cat || {})[0];
        if (!first) return;
        const it = { type: first };
        this._fillParams(it, cat[first]);
        list.push(it);
        onChange(); draw(); refreshPhrase();
      };
      box.appendChild(add);
    };
    draw();
    return box;
  },

  _card(e, arr, onChange, redrawAll, porteur) {
    const reg = this.registry();
    if (!Array.isArray(e.conditions)) e.conditions = [];
    const card = document.createElement("div");
    card.className = "sous eb-card";

    const head = document.createElement("div");
    head.className = "eb-phrase";
    const issues = document.createElement("div");
    issues.className = "eb-issues";
    const refreshPhrase = () => {
      head.textContent = this.phrase(e);
      const pb = this.validate(e);
      issues.textContent = pb.length ? "⚠ " + pb.join(" · ") : "";
    };

    const tools = document.createElement("div");
    tools.className = "eb-tools";
    const dup = document.createElement("button");
    dup.type = "button"; dup.className = "ghost mini"; dup.textContent = "Dupliquer";
    dup.onclick = () => { arr.splice(arr.indexOf(e) + 1, 0, JSON.parse(JSON.stringify(e))); onChange(); redrawAll(); };
    const del = document.createElement("button");
    del.type = "button"; del.className = "danger mini"; del.textContent = "Supprimer";
    del.onclick = () => { arr.splice(arr.indexOf(e), 1); onChange(); redrawAll(); };
    tools.append(dup, del);

    const hookRow = document.createElement("div");
    hookRow.className = "eb-row";
    hookRow.append(
      Object.assign(document.createElement("span"), { className: "eb-lab", textContent: "QUAND" }),
      this._sel(Object.entries(reg.hooks || {}).map(([v, d]) => ({ v, l: d.label + " (" + v + ")" })), e.hook, v => { e.hook = v; onChange(); refreshPhrase(); }),
    );

    const cibRow = document.createElement("div");
    cibRow.className = "eb-row";
    cibRow.append(
      Object.assign(document.createElement("span"), { className: "eb-lab", textContent: "CIBLES" }),
      this._sel(Object.entries(reg.cibles || {}).map(([v, d]) => ({ v, l: d.label })), e.cibles || "owner", v => { e.cibles = v; onChange(); refreshPhrase(); }),
    );

    const limRow = document.createElement("div");
    limRow.className = "eb-row";
    limRow.appendChild(Object.assign(document.createElement("span"), { className: "eb-lab", textContent: "LIMITES" }));
    for (const [k, l] of [["par_tour", "par tour"], ["par_combat", "par combat"], ["chaine_max", "chaîne max"]]) {
      const i = document.createElement("input");
      i.type = "number"; i.min = 0; i.placeholder = "∞"; i.style.width = "60px";
      i.value = e.limites?.[k] ?? "";
      i.oninput = () => {
        if (!e.limites) e.limites = {};
        if (i.value === "") delete e.limites[k]; else e.limites[k] = +i.value;
        if (!Object.keys(e.limites).length) delete e.limites;
        onChange(); refreshPhrase();
      };
      limRow.append(Object.assign(document.createElement("span"), { className: "eb-plab", textContent: l }), i);
    }

    const fbRow = document.createElement("div");
    fbRow.className = "eb-row";
    const fb = document.createElement("input");
    fb.placeholder = "Texte affiché (FR) au déclenchement — optionnel";
    fb.style.flex = "1";
    fb.value = typeof e.feedback?.popup === "object" ? (e.feedback.popup.fr || "") : (e.feedback?.popup || "");
    fb.oninput = () => {
      if (!fb.value) { delete e.feedback; }
      else e.feedback = { popup: { fr: fb.value, eng: e.feedback?.popup?.eng || "", jap: e.feedback?.popup?.jap || "" } };
      onChange();
    };
    fbRow.append(Object.assign(document.createElement("span"), { className: "eb-lab", textContent: "MESSAGE" }), fb);

    card.append(
      tools, head, issues, hookRow,
      this._itemList("Condition", e.conditions, reg.conditions, onChange, refreshPhrase, true),
      cibRow,
      this._itemList("Action", e.actions, reg.actions, onChange, refreshPhrase, false),
      limRow, fbRow,
    );
    refreshPhrase();
    return card;
  },

  /** Monte l'éditeur sur un tableau d'effets partagé (les entrées non-DSL sont ignorées). */
  mount(host, arr, onChange, opts = {}) {
    const porteur = opts.porteur || "talent";
    const draw = () => {
      host.innerHTML = "";
      if (!Object.keys(this.registry()).length) {
        host.innerHTML = `<p class="hint">effects_registry.json introuvable dans datafiles/data — le constructeur d'effets est désactivé.</p>`;
        return;
      }
      for (const e of arr) {
        if (this.isDsl(e)) host.appendChild(this._card(e, arr, onChange, draw, porteur));
      }
      const add = document.createElement("button");
      add.type = "button"; add.className = "sec mini"; add.textContent = "+ Effet avancé";
      add.onclick = () => { arr.push(this.newEntry(porteur)); onChange(); draw(); };
      host.appendChild(add);
    };
    draw();
  },
};
