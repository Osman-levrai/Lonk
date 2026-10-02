/* Lonk Engine — Dialogue Studio */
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

  PREVIEW_W: 680,
  PREVIEW_H: 384,
  GAME_W: 1366,
  GAME_H: 768,

  _previewState: null,
  _previewRaf: 0,
  _previewData: null,
  _onPreviewChange: null,

  ensure(d) {
    d.should_pause = d.should_pause ?? true;
    d.is_cinematic = d.is_cinematic ?? false;
    d.box = d.box || { x: 50, y: 400, w: 700, h: 120, sprite: "spr_box" };
    d.box.sprite = d.box.sprite ?? "spr_box";
    d.casting = d.casting || [];
    d.lignes = d.lignes || [];
    d.lignes.forEach(ln => {
      if (!ln.texte) ln.texte = { fr: "", eng: "", jap: "" };
      if (!ln.acteurs) ln.acteurs = {};
    });
    return d;
  },

  render(container, data, onChange) {
    const d = this.ensure(data);
    this._stopPreviewLoop();
    this._previewData = d;
    this._onPreviewChange = onChange;
    container.innerHTML = "";
    container.className = "dialogue-studio";

    container.appendChild(this._section("Aperçu scène (live)", this._preview(d, onChange)));
    container.appendChild(this._section("Options globales", this._opts(d, onChange)));
    container.appendChild(this._section("Boîte de dialogue", this._box(d, onChange)));
    container.appendChild(this._section("Casting (acteurs)", this._casting(d, onChange)));
    container.appendChild(this._section("Répliques", this._lines(d, onChange)));

    const cv = container.querySelector("#dlg-preview-canvas");
    this._initPreviewState(d);
    this._bindPreviewCanvas(cv, d, onChange);
    this._startPreviewLoop(cv, d);
  },

  _section(title, el) {
    const s = document.createElement("div");
    s.className = "dlg-section";
    s.innerHTML = `<div class="dlg-section-title">${title}</div>`;
    s.appendChild(el);
    return s;
  },

  _redraw(d) {
    const cv = document.getElementById("dlg-preview-canvas");
    if (cv) this._drawPreview(d, cv);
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
    const redraw = () => { this._redraw(d); onChange(); };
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

  _acteurOptions(selected = "") {
    const ids = ActeurEditor.listActeurs();
    let html = `<option value="">— Acteur libre —</option>`;
    for (const id of ids) {
      const nom = ActeurEditor.getActeurData(id)?.nom || id;
      html += `<option value="${id}" ${selected === id ? "selected" : ""}>${nom} (${id})</option>`;
    }
    return html;
  },

  _applyActeurToCast(a) {
    if (!a.acteur_id) return;
    const def = ActeurEditor.getActeurData(a.acteur_id);
    if (!def) return;
    if (!a.nom) a.nom = def.nom;
    if (!a.idle_spr) a.idle_spr = def.sprite_idle;
    if (!a.speak_spr) a.speak_spr = def.sprite_dialogue;
    if (!a.son_parole) a.son_parole = def.son_defaut;
  },

  _casting(d, onChange) {
    const w = document.createElement("div");
    const draw = () => {
      w.querySelectorAll(".cast-row").forEach(r => r.remove());
      const addBtn = w.querySelector(".add-cast");
      d.casting.forEach((a, i) => {
        if (!a.acteur_id) a.acteur_id = a.acteur_id ?? "";
        const row = document.createElement("div");
        row.className = "cast-row cast-row-rich";
        row.innerHTML = `
          <select data-f="acteur_id" class="cast-acteur">${this._acteurOptions(a.acteur_id || "")}</select>
          <input placeholder="Nom affiché" data-f="nom" value="${a.nom || ""}">
          <input placeholder="Idle spr" data-f="idle_spr" value="${a.idle_spr || ""}">
          <input placeholder="Speak spr" data-f="speak_spr" value="${a.speak_spr || ""}">
          <input placeholder="BG spr" data-f="bg_sprite" value="${a.bg_sprite || ""}">
          <input placeholder="Son (id)" data-f="son_parole" value="${a.son_parole || ""}" title="Id du son acteur">
          <input type="number" placeholder="X" data-f="x" value="${a.x ?? 320}" style="width:56px">
          <input type="number" placeholder="Y" data-f="y" value="${a.y ?? 300}" style="width:56px">
          <input type="number" placeholder="Scale" data-f="scale_x" value="${a.scale_x ?? 1}" step="0.1" style="width:56px">
          <button type="button" class="danger mini rm">×</button>`;
        row.querySelector('[data-f="acteur_id"]').onchange = e => {
          a.acteur_id = e.target.value;
          this._applyActeurToCast(a);
          onChange();
          draw();
          this._redraw(d);
        };
        row.querySelectorAll("input").forEach(inp => {
          inp.oninput = () => {
            const f = inp.dataset.f;
            a[f] = f === "x" || f === "y" || f === "scale_x" ? Number(inp.value) : inp.value;
            onChange();
            this._redraw(d);
          };
          if (["idle_spr", "speak_spr", "bg_sprite"].includes(inp.dataset.f))
            Assets.mountAutocomplete(inp, "sprites", () => { a[inp.dataset.f] = inp.value; onChange(); this._redraw(d); });
        });
        row.querySelector(".rm").onclick = () => { d.casting.splice(i, 1); onChange(); draw(); this._redraw(d); };
        w.insertBefore(row, addBtn);
      });
    };
    const addBtn = document.createElement("button");
    addBtn.type = "button";
    addBtn.className = "sec mini add-cast";
    addBtn.textContent = "+ Acteur";
    addBtn.onclick = () => {
      d.casting.push({ acteur_id: "", nom: "PNJ", idle_spr: "", speak_spr: "", bg_sprite: "", x: 320, y: 300, scale_x: 1 });
      onChange();
      draw();
    };
    w.appendChild(addBtn);
    draw();
    return w;
  },

  _spriteRefSelect(acteurId, current, onPick) {
    const wrap = document.createElement("div");
    wrap.className = "spr-ref-row";
    const mode = document.createElement("select");
    mode.innerHTML = `<option value="sprite">Sprite direct</option><option value="etiquette">Étiquette</option>`;
    const valInp = document.createElement("input");
    valInp.placeholder = "spr_… ou étiquette";
    const cur = current || {};
    if (cur.etiquette) { mode.value = "etiquette"; valInp.value = cur.etiquette; }
    else { mode.value = "sprite"; valInp.value = cur.sprite || ""; }

    const etiquettes = (ActeurEditor.getActeurData(acteurId)?.sprites || []).map(s => s.etiquette).filter(Boolean);
    if (etiquettes.length && mode.value === "etiquette") {
      const dl = document.createElement("datalist");
      dl.id = "etq-" + Math.random().toString(36).slice(2);
      etiquettes.forEach(e => { const o = document.createElement("option"); o.value = e; dl.appendChild(o); });
      valInp.setAttribute("list", dl.id);
      wrap.appendChild(dl);
    }

    const emit = () => {
      const v = valInp.value.trim();
      if (!v) { onPick(undefined); return; }
      onPick(mode.value === "etiquette" ? { etiquette: v } : { sprite: v });
    };
    mode.onchange = () => { valInp.value = ""; emit(); };
    valInp.oninput = emit;
    if (mode.value === "sprite") Assets.mountAutocomplete(valInp, "sprites", emit);
    wrap.appendChild(mode);
    wrap.appendChild(valInp);
    return wrap;
  },

  _lines(d, onChange) {
    const w = document.createElement("div");
    const draw = () => {
      w.querySelectorAll(".line-card").forEach(c => c.remove());
      const addBtn = w.querySelector(".add-line");
      d.lignes.forEach((ln, i) => {
        if (!ln.acteurs) ln.acteurs = {};
        const card = document.createElement("div");
        card.className = "line-card";
        const isPreviewLine = this._previewState?.lineIdx === i;
        if (isPreviewLine) card.classList.add("line-preview-on");

        const castOpts = d.casting.map((a, xi) => `<option value="${xi}" ${ln.id == xi ? "selected" : ""}>${a.nom || "Acteur " + xi}</option>`).join("")
          || `<option value="0">Aucun acteur</option>`;

        card.innerHTML = `
          <div class="line-head">
            <select data-f="id">${castOpts}</select>
            <button type="button" class="ghost mini preview-line ${isPreviewLine ? "on" : ""}" title="Aperçu cette ligne">👁</button>
            <div><label>Durée (frames)</label><input type="number" data-f="duree" value="${ln.duree ?? 0}" style="width:72px"></div>
            <div><label>Vit. texte</label><input type="number" data-f="vitesse_texte" value="${ln.vitesse_texte ?? 1}" min="1" max="10" style="width:56px" title="Frames entre chaque caractère"></div>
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
            <button type="button" class="ghost mini anim-tog on">Animations acteurs</button>
          </div>
          <div class="ovr-box ${ln.box ? "" : "hidden"}"></div>
          <div class="ovr-anims"></div>`;

        const tagBar = card.querySelector(".tag-bar");
        this.TAGS.forEach(tag => {
          const b = document.createElement("button");
          b.type = "button"; b.className = "tag-btn"; b.textContent = tag.l;
          b.onclick = () => {
            let val = tag.t;
            if (tag.prompt) { const u = prompt(tag.prompt); if (!u) return; val = tag.t + u + "]"; }
            const ta = card.querySelector("textarea:not(.hidden)");
            const start = ta.selectionStart, end = ta.selectionEnd;
            const lang = ta.dataset.lang;
            const cur = ln.texte[lang] || "";
            ln.texte[lang] = cur.slice(0, start) + val + cur.slice(end);
            ta.value = ln.texte[lang];
            onChange();
          };
          tagBar.appendChild(b);
        });

        card.querySelector('[data-f="id"]').onchange = e => {
          ln.id = Number(e.target.value);
          onChange();
          this._redraw(d);
        };
        card.querySelector('[data-f="duree"]').oninput = e => { ln.duree = Number(e.target.value) || undefined; if (!ln.duree) delete ln.duree; onChange(); };
        card.querySelector('[data-f="vitesse_texte"]').oninput = e => {
          ln.vitesse_texte = Number(e.target.value) || 1;
          if (ln.vitesse_texte <= 1) delete ln.vitesse_texte;
          onChange();
        };
        card.querySelector('[data-f="no_skip"]').onchange = e => { if (e.target.checked) ln.no_skip = true; else delete ln.no_skip; onChange(); };
        card.querySelector(".rm").onclick = () => { d.lignes.splice(i, 1); onChange(); draw(); };
        card.querySelector(".preview-line").onclick = e => {
          this._previewState.lineIdx = i;
          this._previewState.charIdx = 0;
          this._previewState.charTimer = 0;
          this._previewState.speaking = true;
          document.querySelectorAll(".preview-line").forEach(b => b.classList.remove("on"));
          document.querySelectorAll(".line-card").forEach(c => c.classList.remove("line-preview-on"));
          e.target.classList.add("on");
          card.classList.add("line-preview-on");
          this._redraw(d);
        };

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
        const animOvr = card.querySelector(".ovr-anims");
        const mountBox = () => { boxOvr.innerHTML = ""; boxOvr.appendChild(this._miniBoxEl(ln.box, () => { onChange(); this._redraw(d); })); };
        if (ln.box) mountBox();

        const mountAnims = () => {
          animOvr.innerHTML = "";
          if (!d.casting.length) {
            animOvr.innerHTML = `<p class="hint-sm">Ajoute des acteurs au casting.</p>`;
            return;
          }
          d.casting.forEach((cast, ai) => {
            if (!ln.acteurs[String(ai)]) ln.acteurs[String(ai)] = {};
            const st = ln.acteurs[String(ai)];
            const block = document.createElement("div");
            block.className = "line-acteur-block";
            const acteurId = cast.acteur_id || "";
            block.innerHTML = `<div class="line-acteur-title">${cast.nom || "Acteur " + ai}</div>
              <div class="dlg-grid-5 mini line-acteur-grid">
                <div><label>X</label><input type="number" data-k="x" value="${st.x ?? cast.x ?? 320}"></div>
                <div><label>Y</label><input type="number" data-k="y" value="${st.y ?? cast.y ?? 300}"></div>
                <div><label>Vit. parole</label><input type="number" data-k="vitesse_parole" step="0.05" value="${st.vitesse_parole ?? 0.2}"></div>
                <div><label>Vit. attente</label><input type="number" data-k="vitesse_attente" step="0.05" value="${st.vitesse_attente ?? 0.05}"></div>
                <div><label>Son (id)</label><input type="text" data-k="son" value="${st.son || ""}" placeholder="id son acteur"></div>
              </div>
              <div class="spr-ref-pair"><span>Parole</span><span class="spr-ref-slot" data-ref="parole"></span></div>
              <div class="spr-ref-pair"><span>Attente</span><span class="spr-ref-slot" data-ref="attente"></span></div>`;

            block.querySelectorAll("input[data-k]").forEach(inp => {
              inp.oninput = () => {
                const k = inp.dataset.k;
                const v = ["x", "y", "vitesse_parole", "vitesse_attente"].includes(k) ? Number(inp.value) : inp.value;
                if (v === "" || v === undefined) delete st[k];
                else st[k] = v;
                onChange();
                this._redraw(d);
              };
            });

            const paroleSlot = block.querySelector('[data-ref="parole"]');
            paroleSlot.appendChild(this._spriteRefSelect(acteurId, st.parole, ref => {
              if (!ref) delete st.parole; else st.parole = ref;
              onChange();
              this._redraw(d);
            }));
            const attenteSlot = block.querySelector('[data-ref="attente"]');
            attenteSlot.appendChild(this._spriteRefSelect(acteurId, st.attente, ref => {
              if (!ref) delete st.attente; else st.attente = ref;
              onChange();
              this._redraw(d);
            }));

            animOvr.appendChild(block);
          });
        };
        mountAnims();

        card.querySelector(".box-tog").onclick = e => {
          if (ln.box) { delete ln.box; e.target.classList.remove("on"); boxOvr.classList.add("hidden"); boxOvr.innerHTML = ""; }
          else { ln.box = { x: d.box.x, y: d.box.y, w: d.box.w, h: d.box.h, sprite: d.box.sprite || "spr_box" }; e.target.classList.add("on"); boxOvr.classList.remove("hidden"); mountBox(); }
          onChange();
        };

        w.insertBefore(card, addBtn);
      });
    };
    const addBtn = document.createElement("button");
    addBtn.type = "button";
    addBtn.className = "sec add-line";
    addBtn.textContent = "+ Réplique";
    addBtn.onclick = () => { d.lignes.push({ id: 0, texte: { fr: "", eng: "", jap: "" }, acteurs: {} }); onChange(); draw(); };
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

  _preview(d, onChange) {
    const w = document.createElement("div");
    w.className = "dlg-preview-wrap dlg-preview-live";
    w.innerHTML = `
      <div class="dlg-preview-bar">
        <label>Langue <select id="dlg-prev-lang"><option value="fr">FR</option><option value="eng">EN</option><option value="jap">JP</option></select></label>
        <button type="button" class="ghost mini" id="dlg-prev-restart">↻ Rejouer ligne</button>
        <button type="button" class="ghost mini" id="dlg-prev-pause">⏸ Pause</button>
        <span class="hint-sm" id="dlg-prev-hint">Glisse les acteurs · clic boîte pour sélectionner</span>
      </div>
      <canvas id="dlg-preview-canvas" width="${this.PREVIEW_W}" height="${this.PREVIEW_H}"></canvas>
      <p class="hint">Aperçu 1366×768 — sprites animés, typewriter, vitesses par ligne</p>`;
    w.querySelector("#dlg-prev-restart").onclick = () => {
      this._previewState.charIdx = 0;
      this._previewState.charTimer = 0;
      this._previewState.speaking = true;
      d.casting.forEach((_, i) => { this._previewState.actorFrames[i] = 0; });
    };
    w.querySelector("#dlg-prev-pause").onclick = e => {
      this._previewState.paused = !this._previewState.paused;
      e.target.textContent = this._previewState.paused ? "▶ Lecture" : "⏸ Pause";
    };
    w.querySelector("#dlg-prev-lang").onchange = e => {
      this._previewState.lang = e.target.value;
      this._previewState.charIdx = 0;
      this._previewState.speaking = true;
    };
    return w;
  },

  _initPreviewState(d) {
    this._previewState = {
      lineIdx: 0,
      charIdx: 0,
      charTimer: 0,
      speaking: true,
      paused: false,
      lang: "fr",
      actorFrames: d.casting.map(() => 0),
      boxFrame: 0,
      drag: null,
      lastTs: 0,
    };
  },

  _stopPreviewLoop() {
    if (this._previewRaf) cancelAnimationFrame(this._previewRaf);
    this._previewRaf = 0;
  },

  _startPreviewLoop(cv, d) {
    this._stopPreviewLoop();
    const tick = ts => {
      if (!this._previewState || !cv) return;
      const st = this._previewState;
      const dt = st.lastTs ? (ts - st.lastTs) / 1000 : 0;
      st.lastTs = ts;
      if (!st.paused && dt > 0) this._advancePreview(d, dt);
      this._drawPreview(d, cv);
      this._previewRaf = requestAnimationFrame(tick);
    };
    this._previewRaf = requestAnimationFrame(tick);
  },

  _getLineText(ln, lang) {
    const t = ln?.texte;
    if (!t) return "";
    return t[lang] || t.fr || "";
  },

  _stripTagsForLen(s) {
    let out = s;
    while (out.includes("[")) {
      const i = out.indexOf("[");
      const j = out.indexOf("]", i);
      if (j < 0) break;
      out = out.slice(0, i) + out.slice(j + 1);
    }
    return out;
  },

  _advancePreview(d, dt) {
    const st = this._previewState;
    const ln = d.lignes[st.lineIdx];
    if (!ln) return;
    const full = this._getLineText(ln, st.lang);
    const plain = this._stripTagsForLen(full);
    const charDelay = (ln.vitesse_texte || 1) / 60;

    d.casting.forEach((cast, ai) => {
      const ast = ln.acteurs?.[String(ai)] || {};
      const isSpeaker = ai === (ln.id ?? 0);
      const speaking = isSpeaker && st.speaking && st.charIdx < plain.length;
      const spd = speaking
        ? (ast.vitesse_parole ?? 0.2)
        : (ast.vitesse_attente ?? 0.05);
      st.actorFrames[ai] = (st.actorFrames[ai] || 0) + spd * (dt * 60);
    });
    st.boxFrame += 0.1 * (dt * 60);

    if (st.speaking) {
      st.charTimer += dt;
      while (st.charTimer >= charDelay && st.charIdx < plain.length) {
        st.charTimer -= charDelay;
        st.charIdx++;
      }
      if (st.charIdx >= plain.length) {
        st.speaking = false;
        st.charTimer = 0;
      }
    }
  },

  _resolveActorSprite(cast, ast, mode) {
    const def = ActeurEditor.getActeurData(cast.acteur_id);
    const ref = ast?.[mode];
    const fb = mode === "parole"
      ? (cast.speak_spr || def?.sprite_dialogue || "")
      : (cast.idle_spr || def?.sprite_idle || "");
    return ActeurEditor.resolveSpriteRef(def, ref, fb);
  },

  _actorPos(cast, ast) {
    return {
      x: ast?.x ?? cast.x ?? 320,
      y: ast?.y ?? cast.y ?? 300,
      scale: cast.scale_x ?? 1,
    };
  },

  _bindPreviewCanvas(cv, d, onChange) {
    if (!cv) return;
    const sx = cv.width / this.GAME_W;
    const sy = cv.height / this.GAME_H;

    const hitTest = (mx, my) => {
      const ln = d.lignes[this._previewState?.lineIdx ?? 0];
      for (let i = d.casting.length - 1; i >= 0; i--) {
        const cast = d.casting[i];
        const ast = ln?.acteurs?.[String(i)] || {};
        const p = this._actorPos(cast, ast);
        const dx = mx / sx - p.x;
        const dy = my / sy - p.y;
        if (Math.hypot(dx, dy) < 40) return { type: "actor", index: i };
      }
      const b = (ln?.box || d.box);
      if (mx >= b.x * sx && mx <= (b.x + b.w) * sx && my >= b.y * sy && my <= (b.y + b.h) * sy)
        return { type: "box" };
      return null;
    };

    cv.onmousedown = e => {
      const r = cv.getBoundingClientRect();
      const hit = hitTest(e.clientX - r.left, e.clientY - r.top);
      if (!hit) return;
      this._previewState.drag = {
        ...hit,
        ox: e.clientX,
        oy: e.clientY,
        ln: this._previewState.lineIdx,
      };
    };
    window.addEventListener("mousemove", e => {
      const drag = this._previewState?.drag;
      if (!drag || drag.type !== "actor") return;
      const ln = d.lignes[drag.ln];
      if (!ln) return;
      if (!ln.acteurs) ln.acteurs = {};
      if (!ln.acteurs[String(drag.index)]) ln.acteurs[String(drag.index)] = {};
      const ast = ln.acteurs[String(drag.index)];
      const r = cv.getBoundingClientRect();
      const mx = (e.clientX - r.left) / sx;
      const my = (e.clientY - r.top) / sy;
      ast.x = Math.round(mx);
      ast.y = Math.round(my);
      onChange();
    });
    window.addEventListener("mouseup", () => {
      if (this._previewState?.drag) this._previewState.drag = null;
    });
  },

  async _drawPreview(d, cv) {
    if (!cv || !this._previewState) return;
    const ctx = cv.getContext("2d");
    const sx = cv.width / this.GAME_W;
    const sy = cv.height / this.GAME_H;
    const st = this._previewState;
    const ln = d.lignes[st.lineIdx] || d.lignes[0];
    const box = ln?.box || d.box || { x: 50, y: 400, w: 700, h: 120 };

    ctx.fillStyle = "#0e1018";
    ctx.fillRect(0, 0, cv.width, cv.height);
    ctx.strokeStyle = "#2a3048";
    for (let x = 0; x < cv.width; x += 32 * sx) { ctx.beginPath(); ctx.moveTo(x, 0); ctx.lineTo(x, cv.height); ctx.stroke(); }
    for (let y = 0; y < cv.height; y += 32 * sy) { ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(cv.width, y); ctx.stroke(); }

    for (let i = 0; i < (d.casting || []).length; i++) {
      const cast = d.casting[i];
      const ast = ln?.acteurs?.[String(i)] || {};
      const pos = this._actorPos(cast, ast);
      const isSpeaker = i === (ln?.id ?? 0);
      const speaking = isSpeaker && st.speaking;
      const sprName = speaking
        ? this._resolveActorSprite(cast, ast, "parole")
        : this._resolveActorSprite(cast, ast, "attente");
      const sheet = sprName ? await Assets.loadSpriteSheet(sprName) : null;
      const frameIdx = sheet?.frames?.length
        ? Math.floor(st.actorFrames[i] || 0) % sheet.frames.length
        : 0;
      const col = isSpeaker ? "#fff" : "#888";

      if (sheet?.frames?.[frameIdx]?.img) {
        const img = sheet.frames[frameIdx].img;
        const ox = sheet.originX ?? sheet.w / 2;
        const oy = sheet.originY ?? sheet.h;
        const sc = (pos.scale || 1) * sx;
        ctx.save();
        ctx.globalAlpha = isSpeaker ? 1 : 0.75;
        ctx.filter = isSpeaker ? "none" : "grayscale(30%)";
        if (img.complete) {
          ctx.drawImage(img, pos.x * sx - ox * sc, pos.y * sy - oy * sc, sheet.w * sc, sheet.h * sc);
        }
        ctx.restore();
      } else {
        ctx.fillStyle = `hsl(${i * 60 + 200}, 70%, 55%)`;
        ctx.beginPath();
        ctx.arc(pos.x * sx, pos.y * sy, 14, 0, Math.PI * 2);
        ctx.fill();
      }

      ctx.fillStyle = col;
      ctx.font = "10px sans-serif";
      ctx.textAlign = "center";
      ctx.fillText(cast.nom || String(i), pos.x * sx, pos.y * sy + 36);
    }

    ctx.strokeStyle = "#ffd166";
    ctx.lineWidth = 2;
    ctx.strokeRect(box.x * sx, box.y * sy, box.w * sx, box.h * sy);
    ctx.fillStyle = "rgba(255,209,102,.1)";
    ctx.fillRect(box.x * sx, box.y * sy, box.w * sx, box.h * sy);

    const full = this._getLineText(ln, st.lang);
    const plain = this._stripTagsForLen(full);
    const shown = plain.slice(0, st.charIdx);
    ctx.fillStyle = "#e8ecf4";
    ctx.font = "13px 'IBM Plex Sans', sans-serif";
    ctx.textAlign = "left";
    const tx = box.x * sx + 24;
    const ty = box.y * sy + 28;
    const maxW = box.w * sx - 48;
    this._wrapText(ctx, shown || "…", tx, ty, maxW, 18);

    const hint = document.getElementById("dlg-prev-hint");
    if (hint && ln) hint.textContent = `Ligne ${st.lineIdx + 1}/${d.lignes.length} · ${st.charIdx}/${plain.length} car.`;
  },

  _wrapText(ctx, text, x, y, maxW, lineH) {
    const words = text.split(" ");
    let line = "";
    let cy = y;
    for (const w of words) {
      const test = line ? line + " " + w : w;
      if (ctx.measureText(test).width > maxW && line) {
        ctx.fillText(line, x, cy);
        line = w;
        cy += lineH;
      } else line = test;
    }
    if (line) ctx.fillText(line, x, cy);
  },
};
