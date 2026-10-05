/* Lonk Engine — ordre du registre d'équipe (aventure.json) */
"use strict";

const RegistreStudio = {
  q: "",

  nom(id) {
    const c = Core.files["creatures.json"]?.data?.[id];
    return UI.entryLabel(c, id);
  },

  stats(id) {
    const s = Core.files["creatures.json"]?.data?.[id]?.stats;
    if (!s) return "";
    return `PV ${s.hp} · ATQ ${s.attaque} · DEF ${s.defense} · ASP ${s.attaque_spe} · DSP ${s.defense_spe} · VIT ${s.vitesse}`;
  },

  render() {
    const root = document.getElementById("view-registre");
    if (!root) return;
    const data = Core.files["aventure.json"]?.data;
    const creatures = Core.files["creatures.json"]?.data || {};
    if (!data || typeof data !== "object" || Array.isArray(data)) {
      root.innerHTML = `<div class="rg-wrap"><p class="rg-lead">aventure.json est introuvable. Rouvre le projet.</p></div>`;
      return;
    }
    const registre = Array.isArray(data.registre) ? data.registre : [];
    const q = this.q.trim().toLowerCase();
    const ids = Object.keys(creatures).filter(id => {
      if (!q) return true;
      return (id + " " + this.nom(id)).toLowerCase().includes(q);
    }).sort((a, b) => this.nom(a).localeCompare(this.nom(b), "fr"));

    root.innerHTML = `
      <div class="rg-wrap">
        <p class="rg-kicker">Aventure</p>
        <h2>Registre</h2>
        <p class="rg-lead">Pokédex de départ. Une sauvegarde neuve connaît ces créatures, dans cet ordre. Les six premières forment l'équipe, les suivantes vont dans la boîte. En jeu, C déplace l'équipe et la boîte. R affiche les informations.</p>
        <div class="rg-cols">
          <section class="rg-col">
            <h3>Créatures</h3>
            <input id="rg-q" type="search" placeholder="Filtrer…" value="${this.esc(this.q)}" autocomplete="off">
            <div class="rg-list" id="rg-dispo"></div>
          </section>
          <section class="rg-col">
            <h3>Pokédex <span class="rg-count">${registre.length}</span></h3>
            <div class="rg-list" id="rg-ordre"></div>
          </section>
        </div>
      </div>`;

    const dispo = root.querySelector("#rg-dispo");
    if (!ids.length) {
      dispo.innerHTML = `<p class="rg-empty">Aucune créature.</p>`;
    }
    ids.forEach(id => {
      const deja = registre.includes(id);
      const row = document.createElement("div");
      row.className = "rg-row";
      const name = document.createElement("div");
      name.className = "rg-name";
      name.innerHTML = `<b>${this.esc(this.nom(id))}</b><span>${this.esc(id)}</span>`;
      const btn = document.createElement("button");
      btn.type = "button";
      btn.className = "sec mini";
      btn.textContent = deja ? "Déjà là" : "Ajouter";
      btn.disabled = deja;
      btn.addEventListener("click", () => this.add(id));
      row.append(name, btn);
      dispo.append(row);
    });

    const ordre = root.querySelector("#rg-ordre");
    if (!registre.length) {
      ordre.innerHTML = `<p class="rg-empty">Le registre est vide. Ajoute une créature.</p>`;
    }
    registre.forEach((id, i) => {
      const row = document.createElement("div");
      row.className = "rg-row";
      const name = document.createElement("div");
      name.className = "rg-name";
      const connu = Object.prototype.hasOwnProperty.call(creatures, id);
      name.innerHTML = `<b>${i + 1}. ${this.esc(connu ? this.nom(id) : id)}</b><span>${this.esc(connu ? this.stats(id) : "créature inconnue")}</span>`;
      const tools = document.createElement("div");
      tools.className = "rg-tools";
      const up = document.createElement("button");
      up.type = "button";
      up.className = "ghost mini";
      up.textContent = "Monter";
      up.disabled = i === 0;
      up.addEventListener("click", () => this.move(i, -1));
      const down = document.createElement("button");
      down.type = "button";
      down.className = "ghost mini";
      down.textContent = "Descendre";
      down.disabled = i === registre.length - 1;
      down.addEventListener("click", () => this.move(i, 1));
      const del = document.createElement("button");
      del.type = "button";
      del.className = "danger mini";
      del.textContent = "Retirer";
      del.addEventListener("click", () => this.remove(i));
      tools.append(up, down, del);
      row.append(name, tools);
      ordre.append(row);
    });

    const input = root.querySelector("#rg-q");
    input.addEventListener("input", () => {
      this.q = input.value;
      this.render();
      const again = root.querySelector("#rg-q");
      if (!again) return;
      again.focus();
      const n = again.value.length;
      again.setSelectionRange(n, n);
    });
  },

  esc(s) {
    return String(s).replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  },

  liste() {
    const data = Core.files["aventure.json"]?.data;
    if (!data || typeof data !== "object") return null;
    if (!Array.isArray(data.registre)) {
      History.record("aventure.json");
      data.registre = [];
    }
    return data.registre;
  },

  add(id) {
    const a = this.liste();
    if (!a || a.includes(id)) return;
    History.record("aventure.json");
    a.push(id);
    Core.touch("aventure.json");
    this.render();
  },

  move(i, dir) {
    const a = this.liste();
    const j = i + dir;
    if (!a || j < 0 || j >= a.length) return;
    History.record("aventure.json");
    const t = a[i];
    a[i] = a[j];
    a[j] = t;
    Core.touch("aventure.json");
    this.render();
  },

  remove(i) {
    const a = this.liste();
    if (!a || i < 0 || i >= a.length) return;
    History.record("aventure.json");
    a.splice(i, 1);
    Core.touch("aventure.json");
    this.render();
  },
};
