/* Lonk Engine — Acteur Studio (sons, sprites étiquetés) */
"use strict";

const ActeurEditor = {
  ensure(a) {
    a.nom = a.nom ?? "";
    a.sprite_dialogue = a.sprite_dialogue ?? "";
    a.sprite_idle = a.sprite_idle ?? "";
    a.son_defaut = a.son_defaut ?? "";
    a.sons = a.sons || [];
    a.sprites = a.sprites || [];
    return a;
  },

  listActeurs() {
    const data = Core.files["acteurs.json"]?.data || {};
    return Object.keys(data).sort();
  },

  render(container, data, onChange) {
    const a = this.ensure(data);
    container.innerHTML = "";
    container.className = "acteur-studio";

    container.appendChild(this._section("Identité", this._identity(a, onChange)));
    container.appendChild(this._section("Sprites de base", this._baseSprites(a, onChange)));
    container.appendChild(this._section("Sons", this._sons(a, onChange)));
    container.appendChild(this._section("Sprites étiquetés", this._taggedSprites(a, onChange)));
    container.appendChild(this._section("Aperçu", this._preview(a)));
    this._drawPreview(a, container.querySelector("#acteur-preview-canvas"));
  },

  _section(title, el) {
    const s = document.createElement("div");
    s.className = "dlg-section";
    s.innerHTML = `<div class="dlg-section-title">${title}</div>`;
    s.appendChild(el);
    return s;
  },

  _spriteInput(value, onPick) {
    const wrap = document.createElement("div");
    wrap.className = "spr-row";
    const inp = document.createElement("input");
    inp.type = "text";
    inp.value = value || "";
    inp.placeholder = "spr_…";
    inp.oninput = () => onPick(inp.value);
    Assets.mountAutocomplete(inp, "sprites", () => onPick(inp.value));
    wrap.appendChild(inp);
    wrap.appendChild(Assets.mountSpriteBrowseButton(inp, () => onPick(inp.value)));
    return wrap;
  },

  _soundInput(value, onPick) {
    const wrap = document.createElement("div");
    wrap.className = "spr-row";
    const inp = document.createElement("input");
    inp.type = "text";
    inp.value = value || "";
    inp.placeholder = "snd_…";
    inp.oninput = () => onPick(inp.value);
    Assets.mountAutocomplete(inp, "sounds", () => onPick(inp.value));
    wrap.appendChild(inp);
    const play = document.createElement("button");
    play.type = "button";
    play.className = "ghost mini";
    play.textContent = "▶";
    play.title = "Écouter";
    play.onclick = () => Assets.previewSound(inp.value, false);
    wrap.appendChild(play);
    return wrap;
  },

  _identity(a, onChange) {
    const w = document.createElement("div");
    w.className = "dlg-grid-3";
    const nom = document.createElement("div");
    nom.innerHTML = `<label>Nom affiché</label>`;
    const nomInp = document.createElement("input");
    nomInp.value = a.nom;
    nomInp.oninput = () => { a.nom = nomInp.value; onChange(); };
    nom.appendChild(nomInp);
    w.appendChild(nom);
    return w;
  },

  _baseSprites(a, onChange) {
    const w = document.createElement("div");
    w.className = "acteur-sprite-block";
    const redraw = () => this._drawPreview(a, document.getElementById("acteur-preview-canvas"));

    const dlg = document.createElement("div");
    dlg.innerHTML = `<label>Sprite dialogue (parole)</label>`;
    dlg.appendChild(this._spriteInput(a.sprite_dialogue, v => { a.sprite_dialogue = v; onChange(); redraw(); }));
    w.appendChild(dlg);

    const idle = document.createElement("div");
    idle.innerHTML = `<label>Sprite idle (attente / fin)</label>`;
    idle.appendChild(this._spriteInput(a.sprite_idle, v => { a.sprite_idle = v; onChange(); redraw(); }));
    w.appendChild(idle);
    return w;
  },

  _sons(a, onChange) {
    const w = document.createElement("div");
    const draw = () => {
      w.querySelectorAll(".son-row").forEach(r => r.remove());
      const addBtn = w.querySelector(".add-son");
      a.sons.forEach((s, i) => {
        const row = document.createElement("div");
        row.className = "son-row";
        row.innerHTML = `
          <input placeholder="id (ex: parler)" data-f="id" value="${s.id || ""}">
          <input placeholder="Nom affiché" data-f="nom" value="${s.nom || ""}">
          <span class="son-snd-lbl">Son</span>`;
        const sndWrap = this._soundInput(s.sound, v => { s.sound = v; onChange(); });
        sndWrap.classList.add("son-snd");
        row.appendChild(sndWrap);
        const rm = document.createElement("button");
        rm.type = "button";
        rm.className = "danger mini rm";
        rm.textContent = "×";
        rm.onclick = () => { a.sons.splice(i, 1); if (a.son_defaut === s.id) a.son_defaut = a.sons[0]?.id || ""; onChange(); draw(); };
        row.appendChild(rm);
        row.querySelectorAll("input[data-f]").forEach(inp => {
          inp.oninput = () => {
            s[inp.dataset.f] = inp.value;
            onChange();
          };
        });
        w.insertBefore(row, addBtn);
      });

      let defRow = w.querySelector(".son-defaut");
      if (!defRow) {
        defRow = document.createElement("div");
        defRow.className = "son-defaut dlg-row";
        w.insertBefore(defRow, addBtn);
      }
      const opts = a.sons.map(s => `<option value="${s.id}" ${a.son_defaut === s.id ? "selected" : ""}>${s.nom || s.id}</option>`).join("");
      defRow.innerHTML = `<label>Son par défaut</label><select id="son-def">${opts || "<option value=''>—</option>"}</select>`;
      defRow.querySelector("select")?.addEventListener("change", e => { a.son_defaut = e.target.value; onChange(); });
    };

    const addBtn = document.createElement("button");
    addBtn.type = "button";
    addBtn.className = "sec mini add-son";
    addBtn.textContent = "+ Son";
    addBtn.onclick = () => {
      const id = "son_" + (a.sons.length + 1);
      a.sons.push({ id, nom: "Nouveau son", sound: "" });
      if (!a.son_defaut) a.son_defaut = id;
      onChange();
      draw();
    };
    w.appendChild(addBtn);
    draw();
    return w;
  },

  _taggedSprites(a, onChange) {
    const w = document.createElement("div");
    const redraw = () => this._drawPreview(a, document.getElementById("acteur-preview-canvas"));
    const draw = () => {
      w.querySelectorAll(".tag-spr-row").forEach(r => r.remove());
      const addBtn = w.querySelector(".add-tag-spr");
      a.sprites.forEach((t, i) => {
        const row = document.createElement("div");
        row.className = "tag-spr-row";
        row.innerHTML = `
          <input placeholder="Étiquette" data-f="etiquette" value="${t.etiquette || ""}">
          <span class="tag-spr-lbl">Sprite</span>
          <input type="number" placeholder="Vit." data-f="vitesse" value="${t.vitesse ?? 0.1}" step="0.05" min="0.01" max="2" title="Vitesse anim">`;
        const spr = this._spriteInput(t.sprite, v => { t.sprite = v; onChange(); redraw(); });
        spr.classList.add("tag-spr-inp");
        row.insertBefore(spr, row.querySelector('[data-f="vitesse"]'));
        const rm = document.createElement("button");
        rm.type = "button";
        rm.className = "danger mini rm";
        rm.textContent = "×";
        rm.onclick = () => { a.sprites.splice(i, 1); onChange(); draw(); redraw(); };
        row.appendChild(rm);
        row.querySelectorAll("input[data-f]").forEach(inp => {
          inp.oninput = () => {
            const f = inp.dataset.f;
            t[f] = f === "vitesse" ? Number(inp.value) : inp.value;
            onChange();
          };
        });
        w.insertBefore(row, addBtn);
      });
    };
    const addBtn = document.createElement("button");
    addBtn.type = "button";
    addBtn.className = "sec mini add-tag-spr";
    addBtn.textContent = "+ Sprite étiqueté";
    addBtn.onclick = () => {
      a.sprites.push({ etiquette: "nouveau", sprite: "", vitesse: 0.1 });
      onChange();
      draw();
    };
    w.appendChild(addBtn);
    draw();
    return w;
  },

  _preview(a) {
    const w = document.createElement("div");
    w.className = "dlg-preview-wrap";
    w.innerHTML = `<canvas id="acteur-preview-canvas" width="320" height="200"></canvas>
      <p class="hint">Sprites dialogue (parole) et idle côte à côte</p>`;
    return w;
  },

  async _drawPreview(a, cv) {
    if (!cv) return;
    const ctx = cv.getContext("2d");
    ctx.fillStyle = "#0e1018";
    ctx.fillRect(0, 0, cv.width, cv.height);
    const drawSpr = async (name, x, label) => {
      if (!name) return;
      const sheet = await Assets.loadSpriteSheet(name);
      if (!sheet?.frames?.length) return;
      const f = sheet.frames[Math.floor((performance.now() / (1000 / (sheet.playbackSpeed || 8))) % sheet.frames.length) % sheet.frames.length];
      const img = f.img;
      if (!img?.complete) { img.onload = () => this._drawPreview(a, cv); return; }
      const ox = sheet.originX ?? sheet.w / 2;
      const oy = sheet.originY ?? sheet.h;
      const sc = Math.min(2, 80 / Math.max(sheet.w, sheet.h, 1));
      ctx.drawImage(img, x - ox * sc, 120 - oy * sc, sheet.w * sc, sheet.h * sc);
      ctx.fillStyle = "#aaa";
      ctx.font = "10px sans-serif";
      ctx.textAlign = "center";
      ctx.fillText(label, x, 140);
    };
    await drawSpr(a.sprite_dialogue, 100, "dialogue");
    await drawSpr(a.sprite_idle, 220, "idle");
  },

  /** Résout une ref { sprite } ou { etiquette } vers un nom spr_ */
  resolveSpriteRef(acteurData, ref, fallback = "") {
    if (!ref) return fallback;
    if (typeof ref === "string") return ref || fallback;
    if (ref.sprite) return ref.sprite;
    if (ref.etiquette && acteurData?.sprites) {
      const t = acteurData.sprites.find(s => s.etiquette === ref.etiquette);
      if (t?.sprite) return t.sprite;
    }
    return fallback;
  },

  resolveAnimSpeed(acteurData, ref, fallback = 0.1) {
    if (!ref?.etiquette || !acteurData?.sprites) return fallback;
    const t = acteurData.sprites.find(s => s.etiquette === ref.etiquette);
    return t?.vitesse ?? fallback;
  },

  getActeurData(acteurId) {
    if (!acteurId) return null;
    return Core.files["acteurs.json"]?.data?.[acteurId] || null;
  },
};
