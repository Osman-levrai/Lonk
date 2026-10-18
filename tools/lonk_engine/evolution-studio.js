/* Lonk Engine — évolution d'espèce, courbe d'XP, coups appris. Voir docs/19-progression.md */
"use strict";

const EvolutionStudio = {
  id: "",
  q: "",
  exemple: null,
  STATS: [
    ["hp", "PV"],
    ["attaque", "ATQ"],
    ["defense", "DEF"],
    ["attaque_spe", "ASP"],
    ["defense_spe", "DSP"],
    ["vitesse", "VIT"],
  ],

  regles() {
    return Core.files["regles.json"]?.data?.progression || {};
  },

  ptMax() { return this.regles().pt_max ?? 15; },
  peMax() { return this.regles().pe_max ?? 15; },
  niveauMax() { return this.regles().niveau_max ?? 100; },

  natures() {
    const arr = this.regles().natures;
    if (Array.isArray(arr) && arr.length) return arr;
    return [{ id: "neutre", nom: { fr: "Neutre" }, plus: "", moins: "" }];
  },

  natureMult(id, stat) {
    if (stat === "hp") return 1;
    const n = this.natures().find(x => x.id === id);
    const bonus = this.regles().nature_bonus ?? 1.1;
    const malus = this.regles().nature_malus ?? 0.9;
    if (!n) return 1;
    if (n.plus === stat) return bonus;
    if (n.moins === stat) return malus;
    return 1;
  },

  progStat(base, niveau, pt, pe, nature, estPv) {
    const min = this.regles().niveau_min ?? 1;
    const max = this.niveauMax();
    const niv = Math.min(max, Math.max(min, Math.floor(niveau)));
    const ptv = Math.min(this.ptMax(), Math.max(0, Math.floor(pt)));
    const pev = Math.min(this.peMax(), Math.max(0, Math.floor(pe)));
    const inner = (2 * base + ptv + Math.floor(pev / 4)) * niv / 100;
    if (estPv) return Math.floor(inner) + niv + 10;
    const nat = nature > 0 ? nature : 1;
    return Math.floor((Math.floor(inner) + 5) * nat);
  },

  creatures() {
    return Core.files["creatures.json"]?.data || {};
  },

  nom(id) {
    return UI.entryLabel(this.creatures()[id], id);
  },

  moves() {
    return Core.files["moves.json"]?.data || {};
  },

  nomMove(id) {
    return UI.entryLabel(this.moves()[id], id);
  },

  esc(s) {
    return String(s).replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  },

  render() {
    const root = document.getElementById("view-evolution");
    if (!root) return;
    const creatures = this.creatures();
    const ids = Object.keys(creatures).filter(id => {
      const q = this.q.trim().toLowerCase();
      if (!q) return true;
      return (id + " " + this.nom(id)).toLowerCase().includes(q);
    }).sort((a, b) => this.nom(a).localeCompare(this.nom(b), "fr"));
    if (!this.id || !creatures[this.id]) this.id = ids[0] || "";
    const c = creatures[this.id];

    root.innerHTML = `
      <div class="rg-wrap">
        <p class="rg-kicker">Combat</p>
        <h2>Évolution</h2>
        <p class="rg-lead">L'espèce choisit sa courbe d'XP, l'XP de base qu'elle rapporte, et les coups qu'elle apprend par niveau ou par objet. Le dresseur reçoit la moyenne des gains calculés pour chaque entité de son terrain, et ses créatures restent à son niveau. Nature et PT (0–${this.ptMax()}) se tirent à la génération. Les PE partent de 0.</p>
        <div class="rg-cols">
          <section class="rg-col">
            <h3>Espèces</h3>
            <input id="evo-q" type="search" placeholder="Filtrer…" value="${this.esc(this.q)}" autocomplete="off">
            <div class="rg-list" id="evo-list"></div>
          </section>
          <section class="rg-col" id="evo-form"></section>
        </div>
      </div>`;

    const list = root.querySelector("#evo-list");
    ids.forEach(id => {
      const row = document.createElement("button");
      row.type = "button";
      row.className = "rg-row" + (id === this.id ? " evo-on" : "");
      row.innerHTML = `<div class="rg-name"><b>${this.esc(this.nom(id))}</b><span>${this.esc(id)}</span></div>`;
      row.addEventListener("click", () => { this.id = id; this.render(); });
      list.append(row);
    });
    if (!ids.length) list.innerHTML = `<p class="rg-empty">Aucune créature.</p>`;

    root.querySelector("#evo-q").addEventListener("input", (e) => {
      this.q = e.target.value;
      this.render();
      const again = root.querySelector("#evo-q");
      if (!again) return;
      again.focus();
      again.setSelectionRange(again.value.length, again.value.length);
    });

    this.formulaire(root.querySelector("#evo-form"), c);
  },

  ligne(c, niveau, nature, pt, pe) {
    return this.STATS.map(([k, lab]) => {
      const base = Number(c.stats?.[k] ?? 1);
      const fin = this.progStat(base, niveau, pt?.[k] ?? 0, pe?.[k] ?? 0, this.natureMult(nature, k), k === "hp");
      return lab + " " + fin;
    }).join(" · ");
  },

  formulaire(host, c) {
    if (!c) {
      host.innerHTML = `<p class="rg-empty">Choisis une espèce.</p>`;
      return;
    }
    const evo = c.evolution && typeof c.evolution === "object" ? c.evolution : {};
    const methode = evo.methode === "niveau" ? "niveau" : "aucune";
    const seuil = Number.isFinite(evo.niveau) ? evo.niveau : 16;
    const vers = evo.vers || "";
    const courbe = c.courbe_xp || "moyenne_rapide";
    const xpBase = Number.isFinite(c.xp_base) ? c.xp_base : (this.regles().xp_base_defaut ?? 64);
    const courbes = [
      ["rapide", "Rapide"],
      ["moyenne_rapide", "Moyenne rapide"],
      ["moyenne_lente", "Moyenne lente"],
      ["lente", "Lente"],
      ["erratique", "Erratique"],
      ["fluctuante", "Fluctuante"],
    ];
    const ids = Object.keys(this.creatures()).filter(id => id !== this.id);
    const bases = this.ligne(c, 1, "neutre", {}, {});
    const ex = this.exemple;
    const exemple = ex
      ? `${this.natures().find(n => n.id === ex.nature)?.nom?.fr || ex.nature} — ${this.ligne(c, 1, ex.nature, ex.pt, ex.pe)}`
      : "";

    host.innerHTML = `
      <h3>${this.esc(this.nom(this.id))}</h3>
      <label class="evo-field">Manière d'évoluer
        <select id="evo-methode">
          <option value="aucune" ${methode === "aucune" ? "selected" : ""}>N'évolue pas</option>
          <option value="niveau" ${methode === "niveau" ? "selected" : ""}>Niveau</option>
        </select>
      </label>
      <label class="evo-field">Niveau requis
        <input id="evo-seuil" type="number" min="1" max="${this.niveauMax()}" value="${seuil}" ${methode === "niveau" ? "" : "disabled"}>
      </label>
      <label class="evo-field">Devient
        <select id="evo-vers" ${methode === "niveau" ? "" : "disabled"}>
          <option value="">—</option>
          ${ids.map(id => `<option value="${this.esc(id)}" ${id === vers ? "selected" : ""}>${this.esc(this.nom(id))}</option>`).join("")}
        </select>
      </label>
      <label class="evo-field">Courbe d'XP
        <select id="evo-courbe">
          ${courbes.map(([k, lab]) => `<option value="${k}" ${k === courbe || (courbe === "moyenne" && k === "moyenne_rapide") ? "selected" : ""}>${lab}</option>`).join("")}
        </select>
      </label>
      <label class="evo-field">XP de base (gain quand elle est vaincue)
        <input id="evo-xpbase" type="number" min="0" max="9999" value="${xpBase}">
      </label>
      <h3>Capacités apprises</h3>
      <p class="rg-lead">Par niveau, le coup s'ajoute quand le niveau du dresseur franchit ce seuil. Par objet, il s'ajoute quand cet objet est utilisé.</p>
      <div class="evo-learn" id="evo-learn"></div>
      <button type="button" class="sec" id="evo-learn-add">Ajouter un coup</button>
      <p class="rg-lead">Bases au niveau 1, sans génération : ${this.esc(bases)}</p>
      <p class="rg-lead">${exemple ? "Exemple tiré (non enregistré) : " + this.esc(exemple) : "Un exemple de génération se tire ici, sans être écrit dans l'espèce. Les PE de l'exemple restent à 0."}</p>
      <button type="button" class="sec" id="evo-roll">Tirer un exemple</button>`;

    host.querySelector("#evo-methode").addEventListener("change", (e) => this.ecrireEvo({ methode: e.target.value }));
    host.querySelector("#evo-seuil").addEventListener("change", (e) => this.ecrireEvo({ niveau: Number(e.target.value) }));
    host.querySelector("#evo-vers").addEventListener("change", (e) => this.ecrireEvo({ vers: e.target.value }));
    host.querySelector("#evo-courbe").addEventListener("change", (e) => this.ecrire({ courbe_xp: e.target.value }));
    host.querySelector("#evo-xpbase").addEventListener("change", (e) => this.ecrire({ xp_base: Math.max(0, Math.floor(Number(e.target.value) || 0)) }));
    host.querySelector("#evo-roll").addEventListener("click", () => this.tirerExemple());
    this.dessinerApprentissage(host.querySelector("#evo-learn"), c);
    host.querySelector("#evo-learn-add").addEventListener("click", () => this.ajouterApprentissage());
  },

  listeApprentissage(c) {
    const rows = Array.isArray(c?.apprentissage) ? c.apprentissage : [];
    return rows.map((r) => ({
      methode: r?.methode === "objet" ? "objet" : "niveau",
      niveau: Math.max(1, Math.floor(Number(r?.niveau) || 1)),
      objet: String(r?.objet || ""),
      move: String(r?.move || ""),
    }));
  },

  dessinerApprentissage(host, c) {
    if (!host) return;
    const rows = this.listeApprentissage(c);
    const moveIds = Object.keys(this.moves()).sort((a, b) => this.nomMove(a).localeCompare(this.nomMove(b), "fr"));
    if (!rows.length) {
      host.innerHTML = `<p class="rg-empty">Aucun coup appris.</p>`;
      return;
    }
    host.innerHTML = rows.map((row, i) => `
      <div class="evo-learn-row">
        <select data-i="${i}" data-k="methode">
          <option value="niveau" ${row.methode === "niveau" ? "selected" : ""}>Niveau</option>
          <option value="objet" ${row.methode === "objet" ? "selected" : ""}>Objet</option>
        </select>
        ${row.methode === "objet"
          ? `<input data-i="${i}" data-k="objet" type="text" placeholder="id de l'objet" value="${this.esc(row.objet)}">`
          : `<input data-i="${i}" data-k="niveau" type="number" min="1" max="${this.niveauMax()}" value="${row.niveau}">`}
        <select data-i="${i}" data-k="move">
          <option value="">—</option>
          ${moveIds.map(id => `<option value="${this.esc(id)}" ${id === row.move ? "selected" : ""}>${this.esc(this.nomMove(id))}</option>`).join("")}
        </select>
        <button type="button" class="sec" data-del="${i}">Retirer</button>
      </div>`).join("");
    host.querySelectorAll("select, input").forEach((el) => {
      el.addEventListener("change", () => this.changerApprentissage(Number(el.dataset.i), el.dataset.k, el.value));
    });
    host.querySelectorAll("[data-del]").forEach((el) => {
      el.addEventListener("click", () => this.retirerApprentissage(Number(el.dataset.del)));
    });
  },

  ecrireApprentissage(rows) {
    const c = this.cible();
    if (!c) return;
    History.record("creatures.json");
    const clean = rows.map((r) => {
      const methode = r.methode === "objet" ? "objet" : "niveau";
      const move = String(r.move || "");
      if (methode === "objet") return { methode, objet: String(r.objet || "").trim(), move };
      return { methode, niveau: Math.max(1, Math.floor(Number(r.niveau) || 1)), move };
    }).filter((r) => r.move || r.methode);
    if (!clean.length) delete c.apprentissage;
    else c.apprentissage = clean;
    Core.touch("creatures.json");
    this.render();
  },

  changerApprentissage(i, cle, valeur) {
    const rows = this.listeApprentissage(this.cible());
    if (!rows[i]) return;
    if (cle === "niveau") rows[i].niveau = Math.max(1, Math.floor(Number(valeur) || 1));
    else if (cle === "methode") rows[i].methode = valeur === "objet" ? "objet" : "niveau";
    else rows[i][cle] = valeur;
    this.ecrireApprentissage(rows);
  },

  ajouterApprentissage() {
    const rows = this.listeApprentissage(this.cible());
    const move = Object.keys(this.moves())[0] || "";
    rows.push({ methode: "niveau", niveau: 1, objet: "", move });
    this.ecrireApprentissage(rows);
  },

  retirerApprentissage(i) {
    const rows = this.listeApprentissage(this.cible());
    rows.splice(i, 1);
    this.ecrireApprentissage(rows);
  },

  cible() {
    return this.creatures()[this.id];
  },

  ecrire(partiel) {
    const c = this.cible();
    if (!c) return;
    History.record("creatures.json");
    Object.assign(c, partiel);
    Core.touch("creatures.json");
    this.render();
  },

  ecrireEvo(partiel) {
    const c = this.cible();
    if (!c) return;
    History.record("creatures.json");
    const cur = c.evolution && typeof c.evolution === "object" ? { ...c.evolution } : { methode: "niveau", niveau: 16, vers: "" };
    Object.assign(cur, partiel);
    if (cur.methode !== "niveau") delete c.evolution;
    else c.evolution = { methode: "niveau", niveau: Math.max(1, Math.floor(Number(cur.niveau) || 1)), vers: cur.vers || "" };
    Core.touch("creatures.json");
    this.render();
  },

  tirerExemple() {
    const natures = this.natures();
    const n = natures[Math.floor(Math.random() * natures.length)] || { id: "neutre" };
    const sac = (max) => Object.fromEntries(this.STATS.map(([k]) => [k, Math.floor(Math.random() * (max + 1))]));
    const pe = Object.fromEntries(this.STATS.map(([k]) => [k, 0]));
    this.exemple = { nature: n.id || "neutre", pt: sac(this.ptMax()), pe };
    this.render();
  },
};
