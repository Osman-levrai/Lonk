/* Lonk Engine — Validateur de données (références croisées, effets DSL)
 * Même esprit que data_validate() côté GML : ne bloque rien, liste les problèmes. */
"use strict";

const Validator = {
  run() {
    const F = n => Core.files[n]?.data || {};
    const creatures = F("creatures.json"), moves = F("moves.json"), talents = F("talents.json");
    const dresseurs = F("dresseurs.json"), status = F("status.json");
    const out = [];
    const push = (level, file, key, msg) => out.push({ level, file, key, msg });
    const isNone = t => !t || t === "none";

    for (const [k, c] of Object.entries(creatures)) {
      for (const m of c.moves || []) if (!moves[m]) push("err", "creatures.json", k, `move inconnu « ${m} »`);
      if (!isNone(c.talent) && !talents[c.talent]) push("err", "creatures.json", k, `talent inconnu « ${c.talent} »`);
      if (c.evolution?.methode === "niveau") {
        if (!c.evolution.vers) push("warn", "creatures.json", k, "évolution par niveau sans espèce d'arrivée");
        else if (!creatures[c.evolution.vers]) push("err", "creatures.json", k, `évolution vers une créature inconnue « ${c.evolution.vers} »`);
      }
      if (!c.stats) push("warn", "creatures.json", k, "pas de stats");
      const courbes = ["rapide", "moyenne", "moyenne_rapide", "moyenne_lente", "lente", "erratique", "fluctuante"];
      if (c.courbe_xp && !courbes.includes(c.courbe_xp)) push("warn", "creatures.json", k, `courbe d'XP inconnue « ${c.courbe_xp} »`);
      for (const [i, row] of (c.apprentissage || []).entries()) {
        if (!row || typeof row !== "object") {
          push("warn", "creatures.json", k, `apprentissage ${i + 1} illisible`);
          continue;
        }
        if (row.methode !== "niveau" && row.methode !== "objet") push("warn", "creatures.json", k, `apprentissage ${i + 1} : méthode « ${row.methode ?? ""} » inconnue`);
        if (!row.move || !moves[row.move]) push("err", "creatures.json", k, `apprentissage ${i + 1} : move inconnu « ${row.move ?? ""} »`);
        if (row.methode === "niveau" && !(Number(row.niveau) > 0)) push("warn", "creatures.json", k, `apprentissage ${i + 1} : niveau manquant`);
        if (row.methode === "objet" && !String(row.objet || "").trim()) push("warn", "creatures.json", k, `apprentissage ${i + 1} : objet manquant`);
      }
    }
    for (const [k, d] of Object.entries(dresseurs)) {
      for (const m of d.moves || []) if (!moves[m]) push("err", "dresseurs.json", k, `move inconnu « ${m} »`);
      if (!isNone(d.talent) && !talents[d.talent]) push("err", "dresseurs.json", k, `talent inconnu « ${d.talent} »`);
    }

    const checkCamp = (file, key, camp, label) => {
      if (!camp) return;
      if (camp.dresseur && !dresseurs[camp.dresseur]) push("err", file, key, `${label} : dresseur inconnu « ${camp.dresseur} »`);
      for (const c of camp.equipe || []) if (c && !creatures[c]) push("err", file, key, `${label} : créature inconnue « ${c} »`);
      if (camp.creature && !creatures[camp.creature]) push("err", file, key, `${label} : créature sauvage inconnue « ${camp.creature} »`);
    };
    for (const [k, cb] of Object.entries(F("combats.json"))) {
      checkCamp("combats.json", k, cb.joueur, "joueur");
      checkCamp("combats.json", k, cb.ennemi, "ennemi");
    }

    const maxEq = F("regles.json").equipe?.max ?? 6;
    for (const [k, s] of Object.entries(F("scenarios.json"))) {
      checkCamp("scenarios.json", k, s.joueur, "joueur");
      checkCamp("scenarios.json", k, s.ennemi, "ennemi");
      for (const camp of ["joueur", "ennemi"]) {
        const n = (s[camp]?.equipe || []).filter(Boolean).length;
        if (n > maxEq) push("err", "scenarios.json", k, `${camp} : ${n} créatures (max ${maxEq})`);
        if (n === 0 && !s[camp]?.dresseur) push("err", "scenarios.json", k, `${camp} : camp vide`);
      }
      (s.etat_initial || []).forEach((e, i) => {
        if (e.talent && !talents[e.talent]) push("err", "scenarios.json", k, `etat_initial[${i}] : talent inconnu « ${e.talent} »`);
        for (const st of e.statuts || []) {
          const id = typeof st === "string" ? st : st.id;
          if (!status[id]) push("err", "scenarios.json", k, `etat_initial[${i}] : statut inconnu « ${id} »`);
        }
        if (e.slot !== "dresseur" && typeof e.slot === "number") {
          const eq = (s[e.camp || "joueur"]?.equipe || []);
          if (!eq[e.slot]) push("warn", "scenarios.json", k, `etat_initial[${i}] : slot ${e.slot} vide`);
        }
      });
    }

    const legacyHooks = new Set(Assets.manifest?.hooks || []);
    const checkEffets = (file, key, effets) => {
      (effets || []).forEach((e, i) => {
        if (EffectBuilder.isDsl(e)) {
          for (const p of EffectBuilder.validate(e)) push("err", file, key, `effet ${i + 1} : ${p}`);
        } else if (e && e.hook && legacyHooks.size && !legacyHooks.has(e.hook) && !EffectBuilder.registry().hooks?.[e.hook]) {
          push("warn", file, key, `effet ${i + 1} : hook « ${e.hook} » inconnu`);
        }
      });
    };
    for (const [k, t] of Object.entries(talents)) checkEffets("talents.json", k, t.effets);
    for (const [k, m] of Object.entries(moves)) checkEffets("moves.json", k, m.effets);

    if (!Object.keys(F("effects_registry.json")).length) push("warn", "effects_registry.json", "", "registre absent : effets avancés non éditables");
    return out;
  },

  render() {
    const list = document.getElementById("entry-list");
    const panel = document.getElementById("form-panel");
    const res = this.run();
    const nErr = res.filter(r => r.level === "err").length;
    const nWarn = res.length - nErr;
    list.innerHTML = `<div class="sous"><b>${nErr}</b> erreur(s)<br><b>${nWarn}</b> avertissement(s)</div>
      <button type="button" class="sec block" id="val-rerun">↻ Relancer</button>
      <p class="hint">Le jeu fait la même vérification au chargement (sortie GameMaker, lignes [VALIDATION]).</p>`;
    document.getElementById("val-rerun").onclick = () => this.render();

    if (!res.length) {
      panel.innerHTML = `<div class="insp-head"><h3>✅ Validateur</h3></div><p class="hint">Aucun problème détecté.</p>`;
      return;
    }
    const byFile = {};
    for (const r of res) (byFile[r.file] ||= []).push(r);
    panel.innerHTML = `<div class="insp-head"><h3>Validateur</h3></div>`;
    for (const [file, rows] of Object.entries(byFile)) {
      const box = document.createElement("div");
      box.className = "insp-section";
      box.innerHTML = `<div class="insp-section-title">${file} (${rows.length})</div>`;
      for (const r of rows) {
        const d = document.createElement("div");
        d.className = "val-row " + r.level;
        d.innerHTML = `<span>${r.level === "err" ? "⛔" : "⚠"}</span> <b>${r.key || "—"}</b> ${r.msg}`;
        if (r.key && Core.files[file]?.data?.[r.key]) {
          d.style.cursor = "pointer";
          d.onclick = () => UI.openDataEntry(file, r.key);
        }
        box.appendChild(d);
      }
      panel.appendChild(box);
    }
  },
};
