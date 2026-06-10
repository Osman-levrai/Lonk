/* Lonk Engine — assets, autocomplete, sprite cache */
"use strict";

const Assets = {
  manifest: null,
  projectDir: null,
  spriteCache: new Map(),

  async loadManifestFallback() {
    try {
      const r = await fetch("../lonk_manifest.json");
      this.manifest = await r.json();
    } catch {
      this.manifest = { sprites: [], sounds: [], rooms: [], roomsMeta: {}, types: [], hooks: [] };
    }
  },

  async scanProject(dir) {
    this.projectDir = dir;
    const sprites = new Set(this.manifest?.sprites || []);
    const sounds = new Set(this.manifest?.sounds || []);
    const rooms = new Set(this.manifest?.rooms || []);
    const roomsMeta = { ...(this.manifest?.roomsMeta || {}) };

    try {
      for await (const [name, handle] of dir.entries()) {
        if (name === "sprites" && handle.kind === "directory") {
          for await (const [sn] of handle.entries()) {
            if (sn.startsWith("spr_")) sprites.add(sn);
          }
        }
        if (name === "sounds" && handle.kind === "directory") {
          for await (const [sn] of handle.entries()) {
            if (sn.startsWith("snd_")) sounds.add(sn);
          }
        }
        if (name === "rooms" && handle.kind === "directory") {
          for await (const [rn] of handle.entries()) rooms.add(rn);
        }
      }
    } catch (e) { console.warn("scan", e); }

    this.manifest = {
      ...(this.manifest || {}),
      sprites: [...sprites].sort(),
      sounds: [...sounds].sort(),
      rooms: [...rooms].sort(),
      roomsMeta,
    };
  },

  async getSpriteUrl(name) {
    if (!name || !this.projectDir) return null;
    if (this.spriteCache.has(name)) return this.spriteCache.get(name);
    try {
      const sprDir = await this.projectDir.getDirectoryHandle("sprites").then(h => h.getDirectoryHandle(name));
      for await (const [fn, fh] of sprDir.entries()) {
        if (fn.endsWith(".png") && fh.kind === "file") {
          const file = await fh.getFile();
          const url = URL.createObjectURL(file);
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
    } catch { /* sprite folder missing */ }
    return null;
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
      const items = Assets.filter(list, input.value, 10);
      ul.innerHTML = "";
      sel = -1;
      if (!items.length) { ul.classList.remove("open"); return; }
      for (const name of items) {
        const row = document.createElement("div");
        row.className = "ac-item";
        const url = listKey === "sprites" ? await Assets.getSpriteUrl(name) : null;
        if (url) {
          const img = document.createElement("img");
          img.className = "ac-thumb"; img.src = url;
          row.appendChild(img);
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
};
