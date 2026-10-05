/* Lonk Engine — Formule éditable
   Même langage que le combat (docs/16-formule.md).
   regles.json → formule.expr. Le jeu relit au F5.
   Lancer ce fichier avec node exécute le vecteur de test. */
"use strict";

const FORMULE_EXPR = {
  PHYSIQUE: "(lanceur.attaque * puissance * lanceur.zone.attaque * affinite) / (diviseur * receveur.defense * receveur.zone.defense)",
  SPECIAL: "(lanceur.attaque_spe * puissance * lanceur.zone.attaque_spe * affinite) / (diviseur * receveur.defense_spe * receveur.zone.defense_spe)",
};

const FORMULE_STATS = [
  { id: "attaque", label: "Attaque" },
  { id: "defense", label: "Défense" },
  { id: "attaque_spe", label: "Attaque spéciale" },
  { id: "defense_spe", label: "Défense spéciale" },
  { id: "vitesse", label: "Vitesse" },
  { id: "hp", label: "PV" },
];

const FORMULE_ZONES = [
  { id: "attaque", label: "Zone attaque" },
  { id: "defense", label: "Zone défense" },
  { id: "attaque_spe", label: "Zone att. spéciale" },
  { id: "defense_spe", label: "Zone déf. spéciale" },
];

function formuleEval(expr, ctx) {
  const src = String(expr ?? "");
  const st = { src, i: 0, err: "" };
  if (!src.trim()) return { ok: false, value: 0, err: "formule vide" };
  const v = parseSomme(st, ctx);
  skip(st);
  if (st.err) return { ok: false, value: 0, err: st.err };
  if (st.i < src.length) return { ok: false, value: 0, err: "reste illisible" };
  return { ok: true, value: v, err: "" };
}

function skip(st) {
  while (st.i < st.src.length && /\s/.test(st.src[st.i])) st.i++;
}

function parseSomme(st, ctx) {
  let v = parseProduit(st, ctx);
  if (st.err) return 0;
  while (true) {
    skip(st);
    const c = st.src[st.i];
    if (c !== "+" && c !== "-") break;
    st.i++;
    const d = parseProduit(st, ctx);
    if (st.err) return 0;
    v = c === "+" ? v + d : v - d;
  }
  return v;
}

function parseProduit(st, ctx) {
  let v = parseUnaire(st, ctx);
  if (st.err) return 0;
  while (true) {
    skip(st);
    const c = st.src[st.i];
    if (c !== "*" && c !== "/") break;
    st.i++;
    const d = parseUnaire(st, ctx);
    if (st.err) return 0;
    if (c === "*") v *= d;
    else if (d === 0) { st.err = "division par zéro"; return 0; }
    else v /= d;
  }
  return v;
}

function parseUnaire(st, ctx) {
  skip(st);
  const c = st.src[st.i];
  if (c === "-") { st.i++; return -parseUnaire(st, ctx); }
  if (c === "+") { st.i++; return parseUnaire(st, ctx); }
  return parsePrimaire(st, ctx);
}

function parsePrimaire(st, ctx) {
  skip(st);
  const c = st.src[st.i];
  if (!c) { st.err = "formule incomplète"; return 0; }
  if (c === "(") {
    st.i++;
    const v = parseSomme(st, ctx);
    skip(st);
    if (st.src[st.i] !== ")") { st.err = "parenthèse manquante"; return 0; }
    st.i++;
    return v;
  }
  if ((c >= "0" && c <= "9") || c === ".") return lireNombre(st);
  if (estLettre(c)) return lireNom(st, ctx);
  st.err = "caractère inattendu";
  return 0;
}

function lireNombre(st) {
  let s = "";
  let dot = false;
  while (st.i < st.src.length) {
    const c = st.src[st.i];
    if (c >= "0" && c <= "9") { s += c; st.i++; }
    else if (c === "." && !dot) { dot = true; s += c; st.i++; }
    else break;
  }
  if (!s || s === ".") { st.err = "nombre invalide"; return 0; }
  return Number(s);
}

function lireNom(st, ctx) {
  let s = "";
  while (st.i < st.src.length && estNom(st.src[st.i])) { s += st.src[st.i]; st.i++; }
  if (s.includes("..") || s.endsWith(".")) { st.err = "nom invalide"; return 0; }
  if (!ctx || !Object.prototype.hasOwnProperty.call(ctx, s)) { st.err = "inconnu : " + s; return 0; }
  return ctx[s];
}

function estLettre(c) {
  return (c >= "a" && c <= "z") || (c >= "A" && c <= "Z") || c === "_";
}

function estNom(c) {
  return !!c && (estLettre(c) || (c >= "0" && c <= "9") || c === "_" || c === ".");
}

function formuleContexteEssai(essai, diviseur) {
  const ctx = { puissance: essai.puissance, affinite: essai.affinite, diviseur };
  for (const qui of ["lanceur", "receveur"]) {
    for (const s of FORMULE_STATS) ctx[`${qui}.${s.id}`] = Number(essai[qui][s.id]) || 0;
    for (const z of FORMULE_ZONES) ctx[`${qui}.zone.${z.id}`] = Number(essai.zone[qui][z.id]) || 0;
  }
  return ctx;
}

const FormuleStudio = {
  lastFile: "regles.json",
  _hist: false,
  focusEl: null,
  essai: {
    puissance: 40,
    affinite: 1,
    lanceur: { hp: 100, attaque: 50, defense: 50, attaque_spe: 50, defense_spe: 50, vitesse: 50 },
    receveur: { hp: 100, attaque: 50, defense: 50, attaque_spe: 50, defense_spe: 50, vitesse: 50 },
    zone: {
      lanceur: { attaque: 1, defense: 1, attaque_spe: 1, defense_spe: 1 },
      receveur: { attaque: 1, defense: 1, attaque_spe: 1, defense_spe: 1 },
    },
  },

  regles() {
    return Core.files["regles.json"]?.data || null;
  },

  diviseur() {
    const d = Number(this.regles()?.formule?.diviseur);
    return d > 0 ? d : 3;
  },

  expr(cat) {
    const e = this.regles()?.formule?.expr?.[cat];
    return typeof e === "string" && e.trim() ? e : FORMULE_EXPR[cat];
  },

  _tick() {
    this.lastFile = "regles.json";
    if (!this._hist) {
      History.record("regles.json");
      this._hist = true;
    }
    clearTimeout(this._histTimer);
    this._histTimer = setTimeout(() => { this._hist = false; }, 700);
  },

  setExpr(cat, value) {
    const r = this.regles();
    if (!r) return;
    this._tick();
    if (!r.formule || typeof r.formule !== "object") r.formule = {};
    if (!r.formule.expr || typeof r.formule.expr !== "object") r.formule.expr = {};
    r.formule.expr[cat] = value;
    Core.touch("regles.json");
    this.paintResult(cat);
  },

  insert(token) {
    const el = this.focusEl || document.querySelector(".fq-expr");
    if (!el) return;
    const a = el.selectionStart ?? el.value.length;
    const b = el.selectionEnd ?? a;
    const next = el.value.slice(0, a) + token + el.value.slice(b);
    el.value = next;
    const p = a + token.length;
    el.focus();
    el.setSelectionRange(p, p);
    this.focusEl = el;
    this.setExpr(el.dataset.cat, next);
  },

  render() {
    const root = document.getElementById("view-formule");
    if (!root) return;
    if (!this.regles()) {
      root.innerHTML = `<section class="fq-simple"><p class="fq-empty">Ouvre le projet pour lire regles.json.</p></section>`;
      return;
    }
    const chips = (titre, boutons) => `
      <div class="fq-chip-block">
        <span class="fq-chip-lab">${esc(titre)}</span>
        <div class="fq-chips">${boutons}</div>
      </div>`;
    const statBtns = (qui) => FORMULE_STATS.map(s =>
      `<button type="button" data-token="${qui}.${s.id}">${esc(s.label)}</button>`
    ).join("");
    const zoneBtns = (qui) => FORMULE_ZONES.map(z =>
      `<button type="button" data-token="${qui}.zone.${z.id}">${esc(z.label)}</button>`
    ).join("");
    const essaiStats = (qui) => FORMULE_STATS.map(s => `
      <label>${esc(s.label)}
        <input type="number" data-qui="${qui}" data-stat="${s.id}" value="${this.essai[qui][s.id]}">
      </label>`).join("");

    root.innerHTML = `
      <section class="fq-simple">
        <header>
          <span class="fq-kicker">Formule</span>
          <h2>Dégâts reçus</h2>
          <p class="fq-lead">Écris le calcul. Les stats du lanceur et du receveur s'insèrent d'un clic. Physique et spécial ont chacun leur formule. Le jeu fait le plafond, puis le STAB et les multi-attaques.</p>
        </header>
        ${chips("Lanceur", statBtns("lanceur"))}
        ${chips("Receveur", statBtns("receveur"))}
        ${chips("Zones du lanceur", zoneBtns("lanceur"))}
        ${chips("Zones du receveur", zoneBtns("receveur"))}
        ${chips("Coup", `
          <button type="button" data-token="puissance">Puissance</button>
          <button type="button" data-token="affinite">Affinité</button>
          <button type="button" data-token="diviseur">Diviseur</button>
          <button type="button" data-token=" + ">+</button>
          <button type="button" data-token=" - ">−</button>
          <button type="button" data-token=" * ">×</button>
          <button type="button" data-token=" / ">÷</button>
          <button type="button" data-token="(">(</button>
          <button type="button" data-token=")">)</button>
        `)}
        <article class="fq-block">
          <h3>Physique</h3>
          <textarea class="fq-expr" id="fq-phys" data-cat="PHYSIQUE" spellcheck="false"></textarea>
          <p class="fq-out" id="fq-out-phys"></p>
        </article>
        <article class="fq-block">
          <h3>Spécial</h3>
          <textarea class="fq-expr" id="fq-spec" data-cat="SPECIAL" spellcheck="false"></textarea>
          <p class="fq-out" id="fq-out-spec"></p>
        </article>
        <details class="fq-essai-wrap">
          <summary>Nombres d'essai (non enregistrés)</summary>
          <div class="fq-essai">
            <div><h4>Lanceur</h4>${essaiStats("lanceur")}</div>
            <div><h4>Receveur</h4>${essaiStats("receveur")}</div>
          </div>
          <label class="fq-field">Puissance d'essai
            <input id="fq-puiss" type="number" value="${this.essai.puissance}">
          </label>
        </details>
        <p class="fq-hint">regles.json → formule.expr. F5 recharge. Une formule illisible inflige 0. Le diviseur, le STAB et la décroissance restent dans Règles.</p>
      </section>
    `;
    document.getElementById("fq-phys").value = this.expr("PHYSIQUE");
    document.getElementById("fq-spec").value = this.expr("SPECIAL");
    root.querySelectorAll("[data-token]").forEach(b => {
      b.onclick = () => this.insert(b.dataset.token);
    });
    root.querySelectorAll(".fq-expr").forEach(el => {
      el.onfocus = () => { this.focusEl = el; };
      el.oninput = () => this.setExpr(el.dataset.cat, el.value);
    });
    root.querySelectorAll("[data-stat]").forEach(el => {
      el.oninput = () => {
        this.essai[el.dataset.qui][el.dataset.stat] = Number(el.value);
        this.paintResult("PHYSIQUE");
        this.paintResult("SPECIAL");
      };
    });
    const pu = document.getElementById("fq-puiss");
    pu.oninput = () => {
      this.essai.puissance = Number(pu.value);
      this.paintResult("PHYSIQUE");
      this.paintResult("SPECIAL");
    };
    this.focusEl = document.getElementById("fq-phys");
    this.paintResult("PHYSIQUE");
    this.paintResult("SPECIAL");
  },

  paintResult(cat) {
    const id = cat === "PHYSIQUE" ? "fq-out-phys" : "fq-out-spec";
    const el = document.getElementById(id);
    const src = document.getElementById(cat === "PHYSIQUE" ? "fq-phys" : "fq-spec");
    if (!el) return;
    const ev = formuleEval(src ? src.value : this.expr(cat), formuleContexteEssai(this.essai, this.diviseur()));
    el.classList.toggle("bad", !ev.ok);
    if (!ev.ok) el.textContent = ev.err;
    else {
      const n = Math.max(0, Math.ceil(ev.value));
      el.textContent = `essai  ⌈ ${Math.round(ev.value * 1000) / 1000} ⌉  =  ${n}`;
    }
  },
};

function esc(s) {
  return String(s ?? "").replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
}

function formuleSelfTest() {
  const ctx = {
    "lanceur.attaque": 50,
    "lanceur.zone.attaque": 1,
    "receveur.defense": 50,
    "receveur.zone.defense": 1,
    puissance: 40,
    affinite: 1,
    diviseur: 3,
  };
  const ev = formuleEval(FORMULE_EXPR.PHYSIQUE, ctx);
  const expect = (50 * 40) / (3 * 50);
  if (!ev.ok || Math.abs(ev.value - expect) > 1e-9) {
    console.error("formule", ev, expect);
    process.exit(1);
  }
  if (formuleEval("lanceur.foo", ctx).ok) process.exit(1);
  if (formuleEval("1/0", ctx).ok) process.exit(1);
  if (!formuleEval("lanceur.attaque_spe", { "lanceur.attaque_spe": 8, "lanceur.attaque": 1 }).ok) process.exit(1);
  const spe = formuleEval("lanceur.attaque_spe", { "lanceur.attaque_spe": 8, "lanceur.attaque": 1 });
  if (spe.value !== 8) process.exit(1);
  console.log("formule ok", ev.value);
}

if (typeof window === "undefined") formuleSelfTest();
