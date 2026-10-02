/* Lonk Engine — Éditeurs sprites OW + combat TB */
"use strict";

const SpriteEditors = {
  OW_KEYS: [
    { k: "idle_d", l: "Idle bas" },
    { k: "idle_u", l: "Idle haut" },
    { k: "idle_sd", l: "Idle bas-droite" },
    { k: "idle_us", l: "Idle haut-droite" },
    { k: "surprise", l: "Surprise" },
    { k: "run_l", l: "Course gauche" },
    { k: "run_r", l: "Course droite" },
    { k: "run_u", l: "Course haut" },
    { k: "run_d", l: "Course bas" },
    { k: "attack_l", l: "Attaque gauche" },
    { k: "attack_r", l: "Attaque droite" },
    { k: "attack_u", l: "Attaque haut" },
    { k: "attack_d", l: "Attaque bas" },
  ],

  OW_ATTACK_DEFAULTS: {
    damage: 10,
    portee: 52,
    knockback_force: 5,
    knockback_duration: 14,
    hit_stun: 18,
    cooldown: 50,
    contact_damage: 0,
    contact_knockback: 4,
    contact_stun: 14,
    contact_cooldown: 24,
    surprise_duration: 45,
    hit_frame: 1,
    anim_speed: 0.3,
    sprite_hit: "",
    sprite_attack: "",
  },

  COMBAT_SECTIONS: [
    {
      label: "Base",
      fields: [
        { k: "idle", l: "Idle (TB)", t: "sprite" },
        { k: "boost", l: "Boost stats (défaut: spr_test_buff)", t: "sprite" },
      ],
    },
    {
      label: "Attaque physique",
      fields: [
        { k: "attack_phys", l: "Sprite attaque", t: "sprite", fb: "attack" },
        { k: "hit_frame_phys", l: "Frame d'impact", t: "num", fb: "hit_frame", min: 0, max: 60 },
        { k: "impact_hold_frames_phys", l: "Durée pose impact (frames)", t: "num", fb: "impact_hold_frames", min: 0, max: 120 },
      ],
    },
    {
      label: "Attaque spéciale",
      fields: [
        { k: "attack_spe", l: "Sprite attaque", t: "sprite" },
        { k: "hit_frame_spe", l: "Frame d'impact", t: "num", min: 0, max: 60 },
        { k: "impact_hold_frames_spe", l: "Durée pose impact (frames)", t: "num", min: 0, max: 120 },
      ],
    },
    {
      label: "Rétrocompat (alias)",
      aide: "attack / hit_frame servent de repli si les champs phys/spé ne sont pas remplis.",
      fields: [
        { k: "attack", l: "attack (legacy)", t: "sprite" },
        { k: "hit_frame", l: "hit_frame (legacy)", t: "num", min: 0, max: 60 },
        { k: "impact_hold_frames", l: "impact_hold (legacy)", t: "num", min: 0, max: 120 },
        { k: "anim_speed", l: "Vitesse anim attaque", t: "num", step: 0.05, min: 0.1, max: 4 },
      ],
    },
    {
      label: "Dash attaque (approche cible)",
      fields: [
        { k: "dash_attack_start", l: "Début dash attaque", t: "sprite" },
        { k: "dash_attack_run", l: "Run dash attaque", t: "sprite", fb: "dash" },
        { k: "dash_phase_start_frames", l: "Frames phase début", t: "num", min: 0, max: 30 },
        { k: "dash", l: "dash (legacy)", t: "sprite" },
        { k: "dash_anim_speed", l: "Vitesse dash", t: "num", step: 0.05, min: 0.1, max: 4 },
        { k: "dash_approach_frames", l: "Durée approche (frames)", t: "num", min: 4, max: 120 },
        { k: "dash_approach_ref_dist", l: "Distance ref. approche (px)", t: "num", min: 40, max: 400 },
      ],
    },
    {
      label: "Dash déplacement (aller)",
      fields: [
        { k: "dash_in_start", l: "Début dash in", t: "sprite" },
        { k: "dash_in_run", l: "Run dash in", t: "sprite" },
        { k: "dash_in_arrive", l: "Arrivée dash in", t: "sprite" },
        { k: "dash_move_frames", l: "Durée déplacement (frames)", t: "num", min: 4, max: 120 },
      ],
    },
    {
      label: "Dash retour",
      fields: [
        { k: "dash_back_start", l: "Début dash back", t: "sprite" },
        { k: "dash_back_run", l: "Run dash back", t: "sprite" },
        { k: "dash_back_arrive", l: "Arrivée dash back", t: "sprite" },
      ],
    },
    {
      label: "Dégâts subis",
      fields: [
        { k: "hurt", l: "Sprite hurt (unique)", t: "sprite" },
        { k: "hurt_sprites", l: "Sprites hurt (aléatoire)", t: "spritelist" },
        { k: "hurt_duration", l: "Durée hurt (fallback frames)", t: "num", min: 4, max: 120 },
      ],
    },
    {
      label: "Blocage",
      fields: [
        { k: "block", l: "Sprite blocage (tour)", t: "sprite" },
        { k: "block_attack", l: "Sprite bloquer attaque", t: "sprite" },
      ],
    },
    {
      label: "VFX fond & caméra",
      fields: [
        { k: "bg.sprite", l: "Fond VFX sprite", t: "sprite", path: ["bg", "sprite"] },
        { k: "bg.anchor", l: "Ancre fond", t: "enum", path: ["bg", "anchor"], opts: ["acteur", "cible", "centre"] },
        { k: "bg.x", l: "Fond offset X", t: "num", path: ["bg", "x"] },
        { k: "bg.y", l: "Fond offset Y", t: "num", path: ["bg", "y"] },
        { k: "bg.scale", l: "Fond scale", t: "num", path: ["bg", "scale"], step: 0.1 },
        { k: "bg.alpha", l: "Fond alpha", t: "num", path: ["bg", "alpha"], step: 0.05, min: 0, max: 1 },
        { k: "camera.zoom", l: "Zoom caméra", t: "num", path: ["camera", "zoom"], step: 0.01 },
        { k: "camera.zoom_impact", l: "Zoom impact", t: "num", path: ["camera", "zoom_impact"], step: 0.01 },
      ],
    },
  ],

  ensureOw(target) {
    if (!target.sprites_ow || typeof target.sprites_ow !== "object") target.sprites_ow = {};
    return target.sprites_ow;
  },

  ensureOwAttack(target) {
    if (!target.ow_attack || typeof target.ow_attack !== "object") {
      target.ow_attack = { ...this.OW_ATTACK_DEFAULTS };
    }
    return target.ow_attack;
  },

  ensureCombat(target) {
    if (!target.sprites_combat || typeof target.sprites_combat !== "object") target.sprites_combat = {};
    const sc = target.sprites_combat;
    if (!sc.bg || typeof sc.bg !== "object") sc.bg = { sprite: "", anchor: "acteur", x: 0, y: -30, scale: 2.4, alpha: 0.45 };
    if (!sc.camera || typeof sc.camera !== "object") sc.camera = { zoom: 1.32, zoom_impact: 1.52 };
    if (!Array.isArray(sc.hurt_sprites)) sc.hurt_sprites = [];
    return sc;
  },

  _getNested(obj, path) {
    if (!path) return obj;
    let o = obj;
    for (const p of path) o = o?.[p];
    return o;
  },

  _setNested(obj, path, val) {
    if (!path || path.length === 0) return;
    let o = obj;
    for (let i = 0; i < path.length - 1; i++) {
      if (!o[path[i]] || typeof o[path[i]] !== "object") o[path[i]] = {};
      o = o[path[i]];
    }
    o[path[path.length - 1]] = val;
  },

  _spriteRow(label, value, onChange, preview = true) {
    const row = document.createElement("div");
    row.className = "spr-row";
    const lab = document.createElement("label");
    lab.textContent = label;
    row.appendChild(lab);
    const inp = document.createElement("input");
    inp.type = "text";
    inp.value = value ?? "";
    inp.placeholder = "spr_…";
    inp.oninput = () => onChange(inp.value);
    row.appendChild(inp);
    if (typeof Assets !== "undefined" && Assets.mountSpriteBrowseButton) {
      row.appendChild(Assets.mountSpriteBrowseButton(inp, onChange));
    }
    if (typeof Assets !== "undefined") {
      Assets.mountAutocomplete(inp, "sprites", () => onChange(inp.value));
    }
    if (preview && inp.value) {
      const img = document.createElement("img");
      img.className = "spr-thumb";
      img.alt = "";
      Assets.getSpriteUrl(inp.value).then(u => { if (u) img.src = u; });
      inp.addEventListener("input", () => {
        Assets.getSpriteUrl(inp.value).then(u => { img.src = u || ""; });
      });
      row.appendChild(img);
    }
    return row;
  },

  _numRow(label, value, onChange, opts = {}) {
    const row = document.createElement("div");
    row.className = "spr-row";
    const lab = document.createElement("label");
    lab.textContent = label;
    row.appendChild(lab);
    const inp = document.createElement("input");
    inp.type = "number";
    inp.value = value ?? opts.def ?? 0;
    if (opts.step != null) inp.step = opts.step;
    if (opts.min != null) inp.min = opts.min;
    if (opts.max != null) inp.max = opts.max;
    inp.oninput = () => onChange(Number(inp.value));
    row.appendChild(inp);
    return row;
  },

  mountOw(target, onChange) {
    const root = document.createElement("div");
    root.className = "spr-editor";
    const ow = this.ensureOw(target);
    const scaleRow = this._numRow("Échelle overworld (scale_ow)", target.scale_ow ?? 1, v => {
      target.scale_ow = v;
      onChange();
    }, { step: 0.1, min: 0.25, max: 8 });
    root.appendChild(scaleRow);

    const grid = document.createElement("div");
    grid.className = "spr-grid";
    for (const { k, l } of this.OW_KEYS) {
      grid.appendChild(this._spriteRow(l, ow[k] ?? "", v => {
        if (v) ow[k] = v; else delete ow[k];
        onChange();
      }));
    }
    root.appendChild(grid);
    return root;
  },

  mountOwAttack(target, onChange, opts = {}) {
    const root = document.createElement("div");
    root.className = "spr-editor";
    if (opts.hint) {
      const h = document.createElement("p");
      h.className = "spr-hint";
      h.textContent = opts.hint;
      root.appendChild(h);
    }
    const cfg = this.ensureOwAttack(target);
    const fields = [
      ["damage", "Dégâts", { min: 0, max: 999 }],
      ["portee", "Portée attaque (px)", { min: 8, max: 300 }],
      ["knockback_force", "Knockback force", { min: 0, max: 30 }],
      ["knockback_duration", "Knockback durée", { min: 0, max: 120 }],
      ["hit_stun", "Hit stun", { min: 0, max: 120 }],
      ["cooldown", "Cooldown attaque", { min: 0, max: 300 }],
      ["contact_damage", "Dégâts contact", { min: 0, max: 999 }],
      ["contact_knockback", "KB contact", { min: 0, max: 30 }],
      ["contact_stun", "Stun contact", { min: 0, max: 120 }],
      ["contact_cooldown", "CD contact", { min: 0, max: 300 }],
      ["surprise_duration", "Durée surprise", { min: 0, max: 300 }],
      ["hit_frame", "Frame impact OW", { min: 0, max: 60 }],
      ["anim_speed", "Vitesse anim OW", { step: 0.05, min: 0.05, max: 4 }],
    ];
    for (const [k, l, o] of fields) {
      root.appendChild(this._numRow(l, cfg[k] ?? this.OW_ATTACK_DEFAULTS[k], v => {
        cfg[k] = v;
        onChange();
      }, o));
    }
    root.appendChild(this._spriteRow("Sprite hit (frame impact)", cfg.sprite_hit ?? "", v => {
      cfg.sprite_hit = v;
      onChange();
    }));
    root.appendChild(this._spriteRow("Sprite attaque (override zone)", cfg.sprite_attack ?? "", v => {
      if (v) cfg.sprite_attack = v; else delete cfg.sprite_attack;
      onChange();
    }));
    return root;
  },

  mountCombat(target, onChange) {
    const root = document.createElement("div");
    root.className = "spr-editor spr-editor-combat";
    const sc = this.ensureCombat(target);

    for (const sec of this.COMBAT_SECTIONS) {
      const box = document.createElement("div");
      box.className = "spr-subsection";
      box.innerHTML = `<div class="spr-subtitle">${sec.label}</div>`;
      if (sec.aide) {
        const a = document.createElement("p");
        a.className = "spr-hint";
        a.textContent = sec.aide;
        box.appendChild(a);
      }
      for (const f of sec.fields) {
        const cur = f.path ? this._getNested(sc, f.path) : sc[f.k];
        const fbVal = f.fb ? sc[f.fb] : undefined;
        if (f.t === "sprite") {
          box.appendChild(this._spriteRow(f.l, cur ?? fbVal ?? "", v => {
            if (f.path) this._setNested(sc, f.path, v);
            else if (v) sc[f.k] = v; else delete sc[f.k];
            onChange();
          }));
        } else if (f.t === "enum") {
          const row = document.createElement("div");
          row.className = "spr-row";
          row.innerHTML = `<label>${f.l}</label>`;
          const sel = document.createElement("select");
          sel.innerHTML = (f.opts || []).map(o =>
            `<option value="${o}" ${(cur ?? "acteur") === o ? "selected" : ""}>${o}</option>`
          ).join("");
          sel.onchange = () => {
            if (f.path) this._setNested(sc, f.path, sel.value);
            else sc[f.k] = sel.value;
            onChange();
          };
          row.appendChild(sel);
          box.appendChild(row);
        } else if (f.t === "spritelist") {
          const wl = document.createElement("div");
          wl.className = "spr-list-editor";
          const refresh = () => {
            wl.querySelectorAll(".spr-list-item").forEach(n => n.remove());
            const arr = Array.isArray(sc.hurt_sprites) ? sc.hurt_sprites : [];
            arr.forEach((spr, i) => {
              const it = document.createElement("div");
              it.className = "spr-list-item";
              it.appendChild(this._spriteRow(`#${i + 1}`, spr, v => {
                arr[i] = v;
                onChange();
              }));
              const rm = document.createElement("button");
              rm.type = "button";
              rm.className = "ghost mini";
              rm.textContent = "×";
              rm.onclick = () => { arr.splice(i, 1); onChange(); refresh(); };
              it.appendChild(rm);
              wl.appendChild(it);
            });
          };
          refresh();
          const add = document.createElement("button");
          add.type = "button";
          add.className = "ghost mini";
          add.textContent = "+ Sprite hurt";
          add.onclick = () => {
            if (!Array.isArray(sc.hurt_sprites)) sc.hurt_sprites = [];
            sc.hurt_sprites.push("");
            onChange();
            refresh();
          };
          wl.appendChild(add);
          const row = document.createElement("div");
          row.className = "spr-row";
          row.innerHTML = `<label>${f.l}</label>`;
          row.appendChild(wl);
          box.appendChild(row);
        } else {
          box.appendChild(this._numRow(f.l, cur ?? fbVal, v => {
            if (f.path) this._setNested(sc, f.path, v);
            else sc[f.k] = v;
            onChange();
          }, { step: f.step, min: f.min, max: f.max }));
        }
      }
      root.appendChild(box);
    }
    return root;
  },

  mountMobOverworld(mob, onChange) {
    const root = document.createElement("div");
    root.className = "spr-editor";

    const creatureId = mob.creature || "";
    const cr = creatureId ? Core.files["creatures.json"]?.data?.[creatureId] : null;
    if (cr) {
      const link = document.createElement("div");
      link.className = "spr-hint";
      link.innerHTML = `Données de base : créature <b>${creatureId}</b> — sprites OW & attaque dans l'onglet Créatures. Les champs ci-dessous <em>surchargent</em> la zone.`;
      root.appendChild(link);
    }

    const fields = [
      ["deplacement", "enum", "Déplacement", ["statique", "errance", "poursuite"]],
      ["vitesse", "num", "Vitesse OW", { min: 0.1, max: 10, step: 0.1 }],
      ["portee_aggro", "num", "Portée aggro (px)", { min: 0, max: 500 }],
      ["max_hp", "num", "PV max (override)", { min: 1, max: 9999 }],
      ["hp", "num", "PV actuels (override)", { min: 0, max: 9999 }],
      ["depth", "num", "Depth (optionnel)", { min: -99999, max: 99999 }],
    ];

    for (const [key, type, label, extra] of fields) {
      if (type === "enum") {
        const row = document.createElement("div");
        row.className = "spr-row";
        row.innerHTML = `<label>${label}</label>`;
        const sel = document.createElement("select");
        const val = mob[key] ?? "errance";
        sel.innerHTML = extra.map(o => `<option value="${o}" ${val === o ? "selected" : ""}>${o}</option>`).join("");
        sel.onchange = () => { mob[key] = sel.value; onChange(); };
        row.appendChild(sel);
        root.appendChild(row);
      } else {
        root.appendChild(this._numRow(label, mob[key] ?? "", v => {
          if (v === "" || v == null || Number.isNaN(v)) delete mob[key];
          else mob[key] = v;
          onChange();
        }, extra));
      }
    }

    const sep = document.createElement("div");
    sep.className = "spr-subtitle";
    sep.textContent = "Surcharge attaque OW (zones.json → ow_attack)";
    root.appendChild(sep);
    if (!mob.ow_attack) mob.ow_attack = {};
    root.appendChild(this.mountOwAttack(mob, onChange, {
      hint: "Laisse vide pour hériter de creatures.json. Seuls les champs remplis écrasent la créature.",
    }));

    return root;
  },

  mountCreatureLink(creatureId, onSelectCreature) {
    const root = document.createElement("div");
    root.className = "spr-editor-link";
    if (!creatureId) {
      root.textContent = "Choisis une créature pour éditer ses sprites OW.";
      return root;
    }
    const btn = document.createElement("button");
    btn.type = "button";
    btn.className = "sec block";
    btn.textContent = `✎ Éditer créature « ${creatureId} » (sprites OW + combat)`;
    btn.onclick = () => onSelectCreature?.(creatureId);
    root.appendChild(btn);
    return root;
  },
};
