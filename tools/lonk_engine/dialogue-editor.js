/* Lonk Engine — Dialogue Studio (profondeur game.html) */
"use strict";

const DialogueEditor = {
  TAGS: [
    { l: "🔴", t: "[c_red]" },
    { l: "🔵", t: "[c_blue]" },
    { l: "🟢", t: "[c_green]" },
    { l: "🌈", t: "[rainbow]" },
    { l: "🔤", t: "[font=]", prompt: "Nom police" },
    { l: "📏", t: "[s=]", prompt: "Taille" },
    { l: "🫨", t: "[shake]" },
    { l: "🌊", t: "[wave]" },
    { l: "❌", t: "[/]" },
  ],

  BOX_PRESETS: {
    haut: { x: 50, y: 20 },
    milieu: { x: 50, y: 130 },
    bas: { x: 50, y: 400 },
  },

  ensure(d) {
    d.should_pause = d.should_pause ?? true;
    d.is_cinematic = d.is_cinematic ?? false;
    d.box = d.box || { x: 50, y: 400, w: 700, h: 120, sprite: "spr_box" };
    d.box.sprite = d.box.sprite ?? "spr_box";
    d.casting = d.casting || [];
    d.lignes = d.lignes || [];
    return d;
  },

  render(container, data, onChange) {
    const d = this.ensure(data);
    container.innerHTML = "";
    container.className = "dialogue-studio";

    container.appendChild(this._section("Options globales", this._opts(d, onChange)));
    container.appendChild(this._section("Boîte de dialogue", this._box(d, onChange)));
    container.appendChild(this._section("Casting (acteurs)", this._casting(d, onChange)));
    container.appendChild(this._section("Répliques", this._lines(d, onChange)));
    container.appendChild(this._section("Aperçu scène", this._preview(d)));

    this._drawPreview(d, container.querySelector("#dlg-preview-canvas"));
  },

  _section(title, el) {
    const s = document.createElement("div");
    s.className = "dlg-section";
    s.innerHTML = `<div class="dlg-section-title">${title}</div>`;
    s.appendChild(el);
    return s;
  },

  _opts(d, onChange) {
    const w = document.createElement("div");
    w.className = "dlg-row";
    w.innerHTML = `
      <label class="toggle"><input type="checkbox" id="dlg-pause" ${d.should_pause ? "checked" : ""}> ⛔ Mettre le jeu en pause</label>
      <label class="toggle"><input type="checkbox" id="dlg-cine" ${d.is_cinematic ? "checked" : ""}> 🎬 Mode cinématique</label>`;
    w.querySelector("#dlg-pause").onchange = e => { d.should_pause = e.target.checked; onChange(); };
    w.querySelector("#dlg-cine").onchange = e => { d.is_cinematic = e.target.checked; onChange(); };
    return w;
  },

  _box(d, onChange) {
    const w = document.createElement("div");
    const redraw = () => {
      const cv = document.getElementById("dlg-preview-canvas");
      if (cv) this._drawPreview(d, cv);
      onChange();
    };
    w.innerHTML = `
      <div class="dlg-presets">
        <span class="dlg-label">Position rapide</span>
        <button type="button" class="ghost mini" data-p="haut">Haut</button>
        <button type="button" class="ghost mini" data-p="milieu">Milieu</button>
        <button type="button" class="ghost mini" data-p="bas">Bas</button>
      </div>
      <div class="dlg-grid-5">
        <div><label>X</label><input type="number" data-k="x" value="${d.box.x}"></div>
        <div><label>Y</label><input type="number" data-k="y" value="${d.box.y}"></div>
        <div><label>W</label><input type="number" data-k="w" value="${d.box.w}"></div>
        <div><label>H</label><input type="number" data-k="h" value="${d.box.h}"></div>
        <div class="span2"><label>Sprite boîte</label><input type="text" data-k="sprite" value="${d.box.sprite || ""}"></div>
      </div>`;
    w.querySelectorAll("[data-p]").forEach(b => {
      b.onclick = () => {
        const p = this.BOX_PRESETS[b.dataset.p];
        d.box.x = p.x; d.box.y = p.y;
        w.querySelector('[data-k="x"]').value = p.x;
        w.querySelector('[data-k="y"]').value = p.y;
        redraw();
      };
    });
    w.querySelectorAll("input[data-k]").forEach(inp => {
      inp.oninput = () => {
        const k = inp.dataset.k;
        d.box[k] = k === "sprite" ? inp.value : Number(inp.value);
        redraw();
      };
      if (inp.dataset.k === "sprite") Assets.mountAutocomplete(inp, "sprites", () => { d.box.sprite = inp.value; redraw(); });
    });
    return w;
  },

  _casting(d, onChange) {
    const w = document.createElement("div");
    const draw = () => {
      w.querySelectorAll(".cast-row").forEach(r => r.remove());
      const addBtn = w.querySelector(".add-cast");
      d.casting.forEach((a, i) => {
        const row = document.createElement("div");
        row.className = "cast-row";
        row.innerHTML = `
          <input placeholder="Nom" data-f="nom" value="${a.nom || ""}">
          <input placeholder="Idle spr" data-f="idle_spr" value="${a.idle_spr || ""}">
          <input placeholder="Speak spr" data-f="speak_spr" value="${a.speak_spr || ""}">
          <input placeholder="BG spr" data-f="bg_sprite" value="${a.bg_sprite || ""}">
          <input type="number" placeholder="X" data-f="x" value="${a.x ?? 320}" style="width:56px">
          <input type="number" placeholder="Y" data-f="y" value="${a.y ?? 300}" style="width:56px">
          <input type="number" placeholder="Scale" data-f="scale_x" value="${a.scale_x ?? 1}" step="0.1" style="width:56px">
          <button type="button" class="danger mini rm">×</button>`;
        row.querySelectorAll("input").forEach(inp => {
          inp.oninput = () => {
            const f = inp.dataset.f;
            a[f] = f === "x" || f === "y" || f === "scale_x" ? Number(inp.value) : inp.value;
            onChange();
            this._drawPreview(d, document.getElementById("dlg-preview-canvas"));
          };
          if (["idle_spr", "speak_spr", "bg_sprite"].includes(inp.dataset.f))
            Assets.mountAutocomplete(inp, "sprites", () => { a[inp.dataset.f] = inp.value; onChange(); });
        });
        row.querySelector(".rm").onclick = () => { d.casting.splice(i, 1); onChange(); draw(); this._drawPreview(d, document.getElementById("dlg-preview-canvas")); };
        w.insertBefore(row, addBtn);
      });
    };
    const addBtn = document.createElement("button");
    addBtn.type = "button";
    addBtn.className = "sec mini add-cast";
    addBtn.textContent = "+ Acteur";
    addBtn.onclick = () => {
      d.casting.push({ nom: "PNJ", idle_spr: "spr_idle", speak_spr: "spr_talk", bg_sprite: "spr_box", x: 320, y: 300, scale_x: 1 });
      onChange(); draw();
    };
    w.appendChild(addBtn);
    draw();
    return w;
  },

  _lines(d, onChange) {
    const w = document.createElement("div");
    const draw = () => {
      w.querySelectorAll(".line-card").forEach(c => c.remove());
      const addBtn = w.querySelector(".add-line");
      d.lignes.forEach((ln, i) => {
        if (!ln.texte) ln.texte = { fr: "", eng: "", jap: "" };
        const card = document.createElement("div");
        card.className = "line-card";
        const castOpts = d.casting.map((a, xi) => `<option value="${xi}" ${ln.id == xi ? "selected" : ""}>${a.nom || "Acteur " + xi}</option>`).join("")
          || `<option value="0">Aucun acteur</option>`;

        card.innerHTML = `
          <div class="line-head">
            <select data-f="id">${castOpts}</select>
            <div><label>Durée (frames)</label><input type="number" data-f="duree" value="${ln.duree ?? 0}" style="width:72px"></div>
            <label class="toggle sm"><input type="checkbox" data-f="no_skip" ${ln.no_skip ? "checked" : ""}> NO SKIP</label>
            <button type="button" class="danger mini rm">Suppr</button>
          </div>
          <div class="tag-bar"></div>
          <div class="lang-tabs">
            <button type="button" class="ghost mini on" data-lang="fr">FR</button>
            <button type="button" class="ghost mini" data-lang="eng">EN</button>
            <button type="button" class="ghost mini" data-lang="jap">JP</button>
          </div>
          <textarea data-lang="fr" rows="3" placeholder="Texte français…">${ln.texte.fr || ""}</textarea>
          <textarea data-lang="eng" rows="3" class="hidden" placeholder="English…">${ln.texte.eng || ""}</textarea>
          <textarea data-lang="jap" rows="3" class="hidden" placeholder="日本語…">${ln.texte.jap || ""}</textarea>
          <div class="line-ovr">
            <button type="button" class="ghost mini box-tog ${ln.box ? "on" : ""}">Box override</button>
            <button type="button" class="ghost mini emo-tog ${ln.idle_spr !== undefined ? "on" : ""}">Emo override</button>
          </div>
          <div class="ovr-box ${ln.box ? "" : "hidden"}"></div>
          <div class="ovr-emo ${ln.idle_spr !== undefined ? "" : "hidden"}"></div>`;

        const tagBar = card.querySelector(".tag-bar");
        this.TAGS.forEach(tag => {
          const b = document.createElement("button");
          b.type = "button"; b.className = "tag-btn"; b.textContent = tag.l;
          b.onclick = () => {
            let val = tag.t;
            if (tag.prompt) { const u = prompt(tag.prompt); if (!u) return; val = tag.t + u + "]"; }
            const ta = card.querySelector('textarea:not(.hidden)');
            const start = ta.selectionStart, end = ta.selectionEnd;
            const lang = ta.dataset.lang;
            const cur = ln.texte[lang] || "";
            ln.texte[lang] = cur.slice(0, start) + val + cur.slice(end);
            ta.value = ln.texte[lang];
            onChange();
          };
          tagBar.appendChild(b);
        });

        card.querySelector('[data-f="id"]').onchange = e => { ln.id = Number(e.target.value); onChange(); };
        card.querySelector('[data-f="duree"]').oninput = e => { ln.duree = Number(e.target.value) || undefined; if (!ln.duree) delete ln.duree; onChange(); };
        card.querySelector('[data-f="no_skip"]').onchange = e => { if (e.target.checked) ln.no_skip = true; else delete ln.no_skip; onChange(); };
        card.querySelector(".rm").onclick = () => { d.lignes.splice(i, 1); onChange(); draw(); };

        card.querySelectorAll(".lang-tabs button").forEach(btn => {
          btn.onclick = () => {
            card.querySelectorAll(".lang-tabs button").forEach(b => b.classList.remove("on"));
            btn.classList.add("on");
            card.querySelectorAll("textarea").forEach(ta => ta.classList.toggle("hidden", ta.dataset.lang !== btn.dataset.lang));
          };
        });
        card.querySelectorAll("textarea").forEach(ta => {
          ta.oninput = () => { ln.texte[ta.dataset.lang] = ta.value; onChange(); };
        });

        const boxOvr = card.querySelector(".ovr-box");
        const emoOvr = card.querySelector(".ovr-emo");
        const mountBox = () => { boxOvr.innerHTML = ""; boxOvr.appendChild(this._miniBoxEl(ln.box, () => onChange())); };
        const mountEmo = () => { emoOvr.innerHTML = ""; emoOvr.appendChild(this._miniEmoEl(ln, () => onChange())); };
        if (ln.box) mountBox();
        if (ln.idle_spr !== undefined) mountEmo();

        card.querySelector(".box-tog").onclick = e => {
          if (ln.box) { delete ln.box; e.target.classList.remove("on"); boxOvr.classList.add("hidden"); boxOvr.innerHTML = ""; }
          else { ln.box = { x: d.box.x, y: d.box.y, w: d.box.w, h: d.box.h, sprite: d.box.sprite || "spr_box" }; e.target.classList.add("on"); boxOvr.classList.remove("hidden"); mountBox(); }
          onChange();
        };
        card.querySelector(".emo-tog").onclick = e => {
          if (ln.idle_spr !== undefined) { delete ln.idle_spr; delete ln.speak_spr; delete ln.bg_sprite; e.target.classList.remove("on"); emoOvr.classList.add("hidden"); emoOvr.innerHTML = ""; }
          else { ln.idle_spr = ""; ln.speak_spr = ""; ln.bg_sprite = ""; e.target.classList.add("on"); emoOvr.classList.remove("hidden"); mountEmo(); }
          onChange();
        };

        w.insertBefore(card, addBtn);
      });
    };
    const addBtn = document.createElement("button");
    addBtn.type = "button";
    addBtn.className = "sec add-line";
    addBtn.textContent = "+ Réplique";
    addBtn.onclick = () => { d.lignes.push({ id: 0, texte: { fr: "", eng: "", jap: "" } }); onChange(); draw(); };
    w.appendChild(addBtn);
    draw();
    return w;
  },

  _miniBoxEl(box, onUpdate) {
    const wrap = document.createElement("div");
    wrap.className = "dlg-grid-5 mini";
    [["x", "X", "number"], ["y", "Y", "number"], ["w", "W", "number"], ["h", "H", "number"], ["sprite", "Spr", "text"]].forEach(([k, lbl, typ]) => {
      const c = document.createElement("div");
      c.innerHTML = `<label>${lbl}</label>`;
      const inp = document.createElement("input");
      inp.type = typ; inp.value = box[k] ?? (typ === "number" ? 0 : "");
      inp.oninput = () => { box[k] = typ === "number" ? Number(inp.value) : inp.value; onUpdate(); };
      if (k === "sprite") Assets.mountAutocomplete(inp, "sprites", () => { box.sprite = inp.value; onUpdate(); });
      c.appendChild(inp); wrap.appendChild(c);
    });
    return wrap;
  },

  _miniEmoEl(ln, onChange) {
    const wrap = document.createElement("div");
    wrap.className = "dlg-grid-3 mini";
    [["idle_spr", "Idle"], ["speak_spr", "Speak"], ["bg_sprite", "BG"]].forEach(([k, lbl]) => {
      const c = document.createElement("div");
      c.innerHTML = `<label>${lbl}</label>`;
      const inp = document.createElement("input");
      inp.value = ln[k] || "";
      inp.oninput = () => { ln[k] = inp.value; onChange(); };
      Assets.mountAutocomplete(inp, "sprites", () => { ln[k] = inp.value; onChange(); });
      c.appendChild(inp); wrap.appendChild(c);
    });
    return wrap;
  },

  _preview(d) {
    const w = document.createElement("div");
    w.className = "dlg-preview-wrap";
    w.innerHTML = `<canvas id="dlg-preview-canvas" width="680" height="384"></canvas>
      <p class="hint">Aperçu 680×384 — boîte jaune, acteurs en cercles colorés</p>`;
    return w;
  },

  _drawPreview(d, cv) {
    if (!cv) return;
    const ctx = cv.getContext("2d");
    const sx = cv.width / 1366, sy = cv.height / 768;
    ctx.fillStyle = "#0e1018";
    ctx.fillRect(0, 0, cv.width, cv.height);
    ctx.strokeStyle = "#2a3048";
    for (let x = 0; x < cv.width; x += 32 * sx) { ctx.beginPath(); ctx.moveTo(x, 0); ctx.lineTo(x, cv.height); ctx.stroke(); }
    for (let y = 0; y < cv.height; y += 32 * sy) { ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(cv.width, y); ctx.stroke(); }

    (d.casting || []).forEach((a, i) => {
      const x = (a.x || 0) * sx, y = (a.y || 0) * sy;
      ctx.fillStyle = `hsl(${i * 60 + 200}, 70%, 55%)`;
      ctx.beginPath(); ctx.arc(x, y, 12, 0, Math.PI * 2); ctx.fill();
      ctx.fillStyle = "#fff"; ctx.font = "10px sans-serif"; ctx.textAlign = "center";
      ctx.fillText(a.nom || String(i), x, y + 28);
    });

    const b = d.box || { x: 50, y: 400, w: 700, h: 120 };
    ctx.strokeStyle = "#ffd166"; ctx.lineWidth = 2;
    ctx.strokeRect(b.x * sx, b.y * sy, b.w * sx, b.h * sy);
    ctx.fillStyle = "rgba(255,209,102,.12)";
    ctx.fillRect(b.x * sx, b.y * sy, b.w * sx, b.h * sy);
    ctx.fillStyle = "#ffd166"; ctx.font = "11px sans-serif"; ctx.textAlign = "left";
    ctx.fillText(`box ${b.w}×${b.h}`, b.x * sx + 4, b.y * sy + 14);
  },
};
