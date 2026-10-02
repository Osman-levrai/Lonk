/* Lonk Engine — assets (GameMaker sprites / sounds / meta collision) */
"use strict";

const Assets = {
  manifest: null,
  projectDir: null,
  virtualSpriteCache: new Map(),
  spriteCache: new Map(),
  soundCache: new Map(),
  spriteSheetCache: new Map(),
  _previewAudio: null,

  COLLISION_KIND: { 0: "Précis", 1: "Rectangle", 2: "Ellipse" },

  DEFAULT_TYPES: [
    "ENFER", "ZODIAQUE", "CELESTE", "TENEBRES", "HEROIQUE", "CHAOS",
    "OCEAN", "MAUDIT", "ARCANE", "SYLVESTRE", "TELLURIQUE", "BRASIER",
  ],

  async loadManifestFromProject(dir) {
    try {
      const tools = await dir.getDirectoryHandle("tools");
      const fh = await tools.getFileHandle("lonk_manifest.json");
      this.manifest = JSON.parse(await (await fh.getFile()).text());
    } catch {
      await this.loadManifestFallback();
    }
    if (!this.manifest.types?.length) this.manifest.types = [...this.DEFAULT_TYPES];
    if (!this.manifest.spritesMeta) this.manifest.spritesMeta = {};
    if (!this.manifest.move_effect_ids?.length) {
      this.manifest.move_effect_ids = [
        "resurrection_enfer", "brulure_infernale",
        "zeus_foudre_vive", "zeus_jugement", "zeus_ambroisie",
      ];
    }
  },

  async saveManifest() {
    if (!this.projectDir || !this.manifest) return;
    const tools = await Core.projectDir.getDirectoryHandle("tools");
    const fh = await tools.getFileHandle("lonk_manifest.json", { create: true });
    const w = await fh.createWritable();
    await w.write(JSON.stringify(this.manifest, null, 2) + "\n");
    await w.close();
  },

  async loadManifestFallback() {
    try {
      const r = await fetch("../lonk_manifest.json");
      this.manifest = await r.json();
    } catch {
      this.manifest = { sprites: [], sounds: [], rooms: [], roomsMeta: {}, spritesMeta: {}, types: [], hooks: [], move_effect_ids: [] };
    }
    if (!this.manifest.types?.length) this.manifest.types = [...this.DEFAULT_TYPES];
    if (!this.manifest.spritesMeta) this.manifest.spritesMeta = {};
    if (!this.manifest.move_effect_ids?.length) {
      this.manifest.move_effect_ids = [
        "resurrection_enfer", "brulure_infernale",
        "zeus_foudre_vive", "zeus_jugement", "zeus_ambroisie",
      ];
    }
  },

  async scanProject(dir) {
    this.projectDir = dir;
    await this.loadManifestFromProject(dir);
    const sprites = new Set(this.manifest?.sprites || []);
    const sounds = new Set(this.manifest?.sounds || []);
    const rooms = new Set(this.manifest?.rooms || []);
    const roomsMeta = { ...(this.manifest?.roomsMeta || {}) };
    const spritesMeta = { ...(this.manifest?.spritesMeta || {}) };

    try {
      const spritesDir = await dir.getDirectoryHandle("sprites");
      for await (const [sn, handle] of spritesDir.entries()) {
        if (handle.kind !== "directory" || !sn.startsWith("spr_")) continue;
        sprites.add(sn);
        try {
          const yyFile = await (await handle.getFileHandle(sn + ".yy")).getFile();
          const yy = JSON.parse(await yyFile.text());
          spritesMeta[sn] = {
            w: yy.width ?? 32,
            h: yy.height ?? 32,
            collisionKind: yy.collisionKind ?? 1,
            bbox: { l: yy.bbox_left ?? 0, t: yy.bbox_top ?? 0, r: yy.bbox_right ?? 31, b: yy.bbox_bottom ?? 31 },
            frameCount: yy.frames?.length ?? 1,
            frameIds: (yy.frames || []).map(f => f.name || f["%Name"]),
            originX: yy.sequence?.xorigin ?? (yy.width ?? 32) / 2,
            originY: yy.sequence?.yorigin ?? (yy.height ?? 32),
            playbackSpeed: yy.sequence?.playbackSpeed ?? 8,
          };
        } catch { spritesMeta[sn] = { w: 32, h: 32, collisionKind: 1, bbox: { l: 0, t: 0, r: 31, b: 31 }, frameCount: 1, frameIds: [], originX: 16, originY: 32, playbackSpeed: 8 }; }
      }

      const soundsDir = await dir.getDirectoryHandle("sounds");
      for await (const [sn, handle] of soundsDir.entries()) {
        if (handle.kind === "directory") sounds.add(sn);
      }

      const roomsDir = await dir.getDirectoryHandle("rooms");
      for await (const [rn] of roomsDir.entries()) rooms.add(rn);
    } catch (e) { console.warn("scan", e); }

    this.manifest = {
      ...(this.manifest || {}),
      sprites: [...sprites].sort(),
      sounds: [...sounds].sort(),
      rooms: [...rooms].sort(),
      roomsMeta,
      spritesMeta,
    };
  },

  spriteMeta(name) {
    return this.manifest?.spritesMeta?.[name] || { w: 32, h: 32, collisionKind: 1, bbox: { l: 0, t: 0, r: 31, b: 31 } };
  },

  patchSpriteSize(name, w, h) {
    if (!name || !w || !h) return;
    if (!this.manifest.spritesMeta) this.manifest.spritesMeta = {};
    const prev = this.manifest.spritesMeta[name] || { collisionKind: 1, bbox: { l: 0, t: 0, r: w - 1, b: h - 1 } };
    this.manifest.spritesMeta[name] = { ...prev, w, h };
  },

  async refreshSoundsFromProject() {
    if (!this.projectDir) return this.listSounds();
    const sounds = new Set(this.manifest?.sounds || []);
    try {
      const soundsDir = await this.projectDir.getDirectoryHandle("sounds");
      for await (const [sn, handle] of soundsDir.entries()) {
        if (handle.kind === "directory") sounds.add(sn);
      }
    } catch { /* pas de dossier sounds */ }
    if (!this.manifest) this.manifest = {};
    this.manifest.sounds = [...sounds].sort();
    return this.manifest.sounds;
  },

  listSounds() {
    return [...(this.manifest?.sounds || [])].sort();
  },

  async getSoundUrl(name) {
    if (!name || !this.projectDir) return null;
    if (this.soundCache.has(name)) return this.soundCache.get(name);
    try {
      const dir = await this.projectDir.getDirectoryHandle("sounds").then(h => h.getDirectoryHandle(name));
      for await (const [fn, fh] of dir.entries()) {
        if (fh.kind === "file" && /\.(mp3|ogg|wav|m4a)$/i.test(fn)) {
          const url = URL.createObjectURL(await fh.getFile());
          this.soundCache.set(name, url);
          return url;
        }
      }
    } catch { /* missing */ }
    return null;
  },

  async previewSound(name, loop = true) {
    if (this._previewAudio) {
      this._previewAudio.pause();
      this._previewAudio = null;
    }
    const url = await this.getSoundUrl(name);
    if (!url) return false;
    this._previewAudio = new Audio(url);
    this._previewAudio.loop = loop;
    await this._previewAudio.play();
    return true;
  },

  stopPreviewSound() {
    if (this._previewAudio) {
      this._previewAudio.pause();
      this._previewAudio = null;
    }
  },

  collisionLabel(name) {
    const m = this.spriteMeta(name);
    return this.COLLISION_KIND[m.collisionKind] || "Rectangle";
  },

  async getSpriteUrl(name) {
    if (!name) return null;
    if (this.virtualSpriteCache.has(name)) return this.virtualSpriteCache.get(name);
    if (this.spriteCache.has(name)) return this.spriteCache.get(name);
    if (!this.projectDir) return null;
    try {
      const sprDir = await this.projectDir.getDirectoryHandle("sprites").then(h => h.getDirectoryHandle(name));
      for await (const [fn, fh] of sprDir.entries()) {
        if (fn.endsWith(".png") && fh.kind === "file") {
          const url = URL.createObjectURL(await fh.getFile());
          this.spriteCache.set(name, url);
          return url;
        }
        if (fh.kind === "directory") {
          for await (const [fn2, fh2] of fh.entries()) {
            if (fn2.endsWith(".png")) {
              const url = URL.createObjectURL(await fh2.getFile());
              this.spriteCache.set(name, url);
              return url;
            }
          }
        }
      }
    } catch { /* missing */ }
    return null;
  },

  async _loadFrameImage(sprDir, frameId) {
    try {
      const fh = await sprDir.getFileHandle(frameId + ".png");
      const url = URL.createObjectURL(await (await fh.getFile()));
      const img = new Image();
      img.src = url;
      await new Promise((res, rej) => { img.onload = res; img.onerror = rej; });
      return { img, url };
    } catch { return null; }
  },

  async loadSpriteSheet(name) {
    if (!name) return null;
    if (this.spriteSheetCache.has(name)) return this.spriteSheetCache.get(name);
    const meta = this.spriteMeta(name);
    const sheet = {
      w: meta.w, h: meta.h,
      originX: meta.originX ?? meta.w / 2,
      originY: meta.originY ?? meta.h,
      playbackSpeed: meta.playbackSpeed ?? 8,
      frames: [],
    };

    if (this.projectDir) {
      try {
        const sprDir = await this.projectDir.getDirectoryHandle("sprites").then(h => h.getDirectoryHandle(name));
        const ids = meta.frameIds?.length ? meta.frameIds : [];
        if (!ids.length) {
          for await (const [fn, fh] of sprDir.entries()) {
            if (fh.kind === "file" && fn.endsWith(".png") && !fn.includes("/")) ids.push(fn.replace(/\.png$/i, ""));
          }
        }
        for (const fid of ids) {
          const fr = await this._loadFrameImage(sprDir, fid);
          if (fr) sheet.frames.push(fr);
        }
      } catch { /* fallback below */ }
    }

    if (!sheet.frames.length) {
      const url = await this.getSpriteUrl(name);
      if (url) {
        const img = new Image();
        img.src = url;
        await new Promise((res, rej) => { img.onload = res; img.onerror = rej; });
        sheet.frames.push({ img, url });
      }
    }

    this.spriteSheetCache.set(name, sheet);
    return sheet;
  },

  filter(list, q, limit = 12) {
    if (!q) return list.slice(0, limit);
    const lq = q.toLowerCase();
    return list.filter(s => s.toLowerCase().includes(lq)).slice(0, limit);
  },

  mountAutocomplete(input, listKey, onPick) {
    const wrap = document.createElement("div");
    wrap.className = "ac-wrap";
    input.parentNode.insertBefore(wrap, input);
    wrap.appendChild(input);
    const ul = document.createElement("div");
    ul.className = "ac-list";
    wrap.appendChild(ul);
    let sel = -1;

    const render = async () => {
      const list = Assets.manifest?.[listKey] || [];
      const items = Assets.filter(list, input.value, 12);
      ul.innerHTML = "";
      sel = -1;
      if (!items.length) { ul.classList.remove("open"); return; }
      for (const name of items) {
        const row = document.createElement("div");
        row.className = "ac-item";
        if (listKey === "sprites") {
          const url = await Assets.getSpriteUrl(name);
          if (url) { const img = document.createElement("img"); img.className = "ac-thumb"; img.src = url; row.appendChild(img); }
        }
        row.appendChild(document.createTextNode(name));
        row.onmousedown = e => { e.preventDefault(); input.value = name; ul.classList.remove("open"); onPick?.(name); };
        ul.appendChild(row);
      }
      ul.classList.add("open");
    };

    input.addEventListener("input", render);
    input.addEventListener("focus", render);
    input.addEventListener("blur", () => setTimeout(() => ul.classList.remove("open"), 150));
    input.addEventListener("keydown", e => {
      const rows = [...ul.querySelectorAll(".ac-item")];
      if (e.key === "ArrowDown") { sel = Math.min(sel + 1, rows.length - 1); rows.forEach((r, i) => r.classList.toggle("sel", i === sel)); e.preventDefault(); }
      if (e.key === "ArrowUp") { sel = Math.max(sel - 1, 0); rows.forEach((r, i) => r.classList.toggle("sel", i === sel)); e.preventDefault(); }
      if (e.key === "Enter" && sel >= 0 && rows[sel]) { e.preventDefault(); rows[sel].dispatchEvent(new MouseEvent("mousedown")); }
    });
  },

  renderBrowser(gridEl, searchEl, onSelect) {
    const render = async () => {
      const q = searchEl.value.toLowerCase();
      const list = (Assets.manifest?.sprites || []).filter(s => s.includes(q)).slice(0, 80);
      gridEl.innerHTML = "";
      for (const name of list) {
        const cell = document.createElement("div");
        cell.className = "asset-cell";
        const url = await Assets.getSpriteUrl(name);
        if (url) { const img = document.createElement("img"); img.src = url; cell.appendChild(img); }
        cell.appendChild(document.createTextNode(name));
        cell.onclick = () => onSelect(name);
        gridEl.appendChild(cell);
      }
    };
    searchEl.oninput = render;
    render();
  },

  listSprites() {
    return [...(this.manifest?.sprites || [])].sort();
  },

  _pickCallback: null,

  initSpritePicker() {
    const modal = document.getElementById("sprite-picker-modal");
    const grid = document.getElementById("sprite-picker-grid");
    const search = document.getElementById("sprite-picker-search");
    const closeBtn = document.getElementById("sprite-picker-close");
    const backdrop = modal?.querySelector(".sprite-picker-backdrop");
    if (!modal || !grid || !search) return;

    const close = () => {
      modal.classList.add("hidden");
      modal.setAttribute("aria-hidden", "true");
      this._pickCallback = null;
    };

    closeBtn?.addEventListener("click", close);
    backdrop?.addEventListener("click", close);

    const renderGrid = async () => {
      const q = search.value.trim().toLowerCase();
      const list = this.listSprites().filter(s => !q || s.toLowerCase().includes(q)).slice(0, 120);
      const hint = document.getElementById("sprite-picker-hint");
      if (hint) {
        hint.textContent = list.length
          ? `${list.length} sprite(s) — clic pour sélectionner`
          : (Core.projectDir || Core.virtualMode)
            ? "Aucun sprite trouvé."
            : "Ouvre d'abord le projet (dossier racine Lonk).";
      }
      grid.innerHTML = "";
      for (const name of list) {
        const cell = document.createElement("button");
        cell.type = "button";
        cell.className = "sprite-picker-cell";
        const url = await this.getSpriteUrl(name);
        if (url) {
          const img = document.createElement("img");
          img.src = url;
          img.alt = "";
          cell.appendChild(img);
        }
        const lbl = document.createElement("span");
        lbl.textContent = name;
        cell.appendChild(lbl);
        cell.onclick = () => {
          const cb = this._pickCallback;
          close();
          cb?.(name);
        };
        grid.appendChild(cell);
      }
    };

    search.oninput = renderGrid;
    this._renderSpritePickerGrid = renderGrid;
  },

  openSpritePicker(onPick) {
    if (!this._renderSpritePickerGrid) this.initSpritePicker();
    this._pickCallback = onPick;
    const modal = document.getElementById("sprite-picker-modal");
    const search = document.getElementById("sprite-picker-search");
    if (!modal) return;
    modal.classList.remove("hidden");
    modal.setAttribute("aria-hidden", "false");
    if (search) { search.value = ""; search.focus(); }
    this._renderSpritePickerGrid?.();
  },

  async scanVirtualFiles(fileList) {
    const sprites = new Set(this.manifest?.sprites || []);
    this.virtualSpriteCache = new Map();
    for (const f of fileList) {
      const path = f.webkitRelativePath || f.name;
      const m = path.match(/sprites\/(spr_[^/]+)\//);
      if (!m) continue;
      const sn = m[1];
      sprites.add(sn);
      if (/\.png$/i.test(f.name) && !this.virtualSpriteCache.has(sn)) {
        this.virtualSpriteCache.set(sn, URL.createObjectURL(f));
      }
    }
    if (!this.manifest) this.manifest = {};
    this.manifest.sprites = [...sprites].sort();
  },

  mountSpriteBrowseButton(input, onPick) {
    const btn = document.createElement("button");
    btn.type = "button";
    btn.className = "ghost mini spr-browse-btn";
    btn.textContent = "…";
    btn.title = "Parcourir les sprites du projet";
    btn.onclick = () => {
      if (!Core.projectDir && !Core.virtualMode) {
        UI.toast("Ouvre d'abord le projet Lonk (dossier racine).", "err");
        return;
      }
      Assets.openSpritePicker(name => {
        input.value = name;
        onPick?.(name);
      });
    };
    return btn;
  },
};
