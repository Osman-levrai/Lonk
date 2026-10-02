// ============================================================
// scr_creature_sprites — Sprites OW + combat (creatures.json)
// ============================================================

/// @description Suffixe directionnel l / r / u / d selon le vecteur de facing.
function creature_ow_dir_suffix(_dx, _dy) {
    if (abs(_dy) >= abs(_dx)) {
        if (_dy < -0.3) return "u";
        if (_dy > 0.3)  return "d";
    }
    if (_dx < -0.3) return "l";
    if (_dx > 0.3)  return "r";
    return "d";
}

/// @description Résout un sprite OW par mode (idle, run, attack, surprise) + direction.
function creature_ow_sprite_mode(_creature_id, _dx, _dy, _mode = "idle") {
    data_init();
    if (!variable_struct_exists(global.data_creatures, _creature_id)) return -1;
    var _d = global.data_creatures[$ _creature_id];
    var _ow = variable_struct_exists(_d, "sprites_ow") ? _d.sprites_ow : undefined;
    var _suffix = creature_ow_dir_suffix(_dx, _dy);

    if (_ow != undefined) {
        var _keys = [];
        if (_mode == "surprise") {
            _keys = ["surprise", "surprise_" + _suffix, "idle_" + _suffix, "idle_d"];
        } else {
            _keys = [
                _mode + "_" + _suffix,
                _mode + "_d",
                "idle_" + _suffix,
                "idle_d"
            ];
            // compat anciennes clés diagonales
            if (_suffix == "l") array_push(_keys, _mode + "_sd");
            if (_suffix == "r") array_push(_keys, _mode + "_d");
            if (_suffix == "u") array_push(_keys, _mode + "_u");
        }
        for (var i = 0; i < array_length(_keys); i++) {
            var _k = _keys[i];
            if (variable_struct_exists(_ow, _k)) {
                var _s = data_sprite_from_string(_ow[$ _k]);
                if (_s != -1) return _s;
            }
        }
    }
    return data_sprite_from_string(_d.sprite);
}

/// @description (Legacy) idle ou run selon mouvement.
function creature_ow_sprite(_creature_id, _dx, _dy, _idle) {
    return creature_ow_sprite_mode(_creature_id, _dx, _dy, _idle ? "idle" : "run");
}

/// @description Échelle overworld (distincte du scale combat TB).
function creature_ow_scale(_creature_id) {
    data_init();
    if (!variable_struct_exists(global.data_creatures, _creature_id)) return 1;
    var _d = global.data_creatures[$ _creature_id];
    if (variable_struct_exists(_d, "scale_ow")) return _d.scale_ow;
    return 1;
}

/// @description Applique sprite + échelle overworld (_mode : idle | run | attack | surprise).
function creature_ow_appliquer(_inst, _creature_id, _dx = 0, _dy = 1, _mode = "idle") {
    if (!instance_exists(_inst)) return;
    var _idle_mode = is_bool(_mode);
    var _m = _idle_mode ? ((_mode) ? "idle" : "run") : _mode;
    var _spr = creature_ow_sprite_mode(_creature_id, _dx, _dy, _m);
    if (_spr != -1) _inst.sprite_index = _spr;
    var _sc = creature_ow_scale(_creature_id);
    var _suffix = creature_ow_dir_suffix(_dx, _dy);
    var _flip = (_suffix == "l");
    _inst.image_xscale = _flip ? -abs(_sc) : abs(_sc);
    _inst.image_yscale = abs(_sc);
}

/// @description Applique le visuel OW d'un mob (fallback sprite_attack zone si défini).
function mob_ow_appliquer_visuel(_inst, _creature_id, _dx = 0, _dy = 1, _mode = "idle") {
    if (!instance_exists(_inst)) return;
    if (_mode == "attack" && variable_instance_exists(_inst, "ow_sprite_attack_fallback")
    && _inst.ow_sprite_attack_fallback != -1) {
        _inst.sprite_index = _inst.ow_sprite_attack_fallback;
        var _sc = creature_ow_scale(_creature_id);
        var _flip = (creature_ow_dir_suffix(_dx, _dy) == "l");
        _inst.image_xscale = _flip ? -abs(_sc) : abs(_sc);
        _inst.image_yscale = abs(_sc);
        return;
    }
    creature_ow_appliquer(_inst, _creature_id, _dx, _dy, _mode);
}

/// @description Résout les données JSON d'un move (instance obj_creature_moov ou struct).
function combat_move_json(_move) {
    if (_move == undefined) return undefined;
    if (is_struct(_move)) return _move;
    if (instance_exists(_move) && variable_instance_exists(_move, "move_id")) {
        data_init();
        var _mid = _move.move_id;
        if (is_string(_mid) && variable_struct_exists(global.data_moves, _mid)) {
            return global.data_moves[$ _mid];
        }
    }
    return undefined;
}

/// @description Données JSON d'un acteur combat (créature ou dresseur).
function combat_acteur_json_data(_acteur) {
    if (!instance_exists(_acteur) || !variable_instance_exists(_acteur, "data_id")) return undefined;
    var _id = string(_acteur.data_id);
    if (_id == "") return undefined;
    data_init();
    if (variable_struct_exists(global.data_creatures, _id)) return global.data_creatures[$ _id];
    if (variable_struct_exists(global.data_dresseurs, _id)) return global.data_dresseurs[$ _id];
    return undefined;
}

/// @description Section sprites_combat d'un acteur (créature ou dresseur).
function combat_acteur_sprites_combat(_acteur) {
    var _d = combat_acteur_json_data(_acteur);
    if (_d == undefined || !variable_struct_exists(_d, "sprites_combat")) return undefined;
    return _d.sprites_combat;
}

/// @description Résout un sprite sprites_combat par clé (attack, dash, hurt…).
function combat_acteur_sprite_combat(_acteur, _key, _fallback = -1) {
    var _sc = combat_acteur_sprites_combat(_acteur);
    if (_sc != undefined && variable_struct_exists(_sc, _key) && string(_sc[$ _key]) != "") {
        var _s = data_sprite_from_string(_sc[$ _key]);
        if (_s != -1) return _s;
    }
    if (_fallback != -1 && sprite_exists(_fallback)) return _fallback;
    if (instance_exists(_acteur) && sprite_exists(_acteur.sprite_index)) return _acteur.sprite_index;
    return -1;
}

/// @description Sprite idle TB (sprites_combat.idle ou sprite de base).
function combat_acteur_idle_sprite(_acteur) {
    if (!instance_exists(_acteur)) return -1;
    var _s = combat_acteur_sprite_combat(_acteur, "idle", -1);
    if (_s != -1 && _s != _acteur.sprite_index) return _s;
    if (sprite_exists(_acteur.sprite_index)) return _acteur.sprite_index;
    return -1;
}

/// @description Sprite boost stats (défaut spr_test_buff).
function combat_acteur_boost_sprite(_acteur) {
    if (!instance_exists(_acteur)) return spr_test_buff;
    var _s = combat_acteur_sprite_combat(_acteur, "boost", -1);
    if (_s != -1) return _s;
    return spr_test_buff;
}

/// @description Sprite blocage / parade.
function combat_acteur_block_sprite(_acteur, _on_hit = false) {
    if (!instance_exists(_acteur)) return -1;
    var _key = _on_hit ? "block_attack" : "block";
    return combat_acteur_sprite_combat(_acteur, _key, -1);
}

/// @description Dash par phase (start / run / arrive) avec repli legacy.
function combat_acteur_dash_sprite_phase(_acteur, _phase_key, _legacy_key = "dash") {
    if (!instance_exists(_acteur)) return -1;
    var _s = combat_acteur_sprite_combat(_acteur, _phase_key, -1);
    if (_s != -1) return _s;
    return combat_acteur_sprite_combat(_acteur, _legacy_key, _acteur.sprite_index);
}

/// @description Move offensif physique ?
function combat_move_est_physique(_move) {
    if (_move == undefined) return true;
    if (is_struct(_move)) {
        if (variable_struct_exists(_move, "categorie")) {
            var _c = _move.categorie;
            if (is_string(_c)) return (_c == "PHYSIQUE");
            return (_c == TYPE_MOOV.PHYSIQUE);
        }
        return true;
    }
    if (!instance_exists(_move)) return true;
    return (_move.categorie == TYPE_MOOV.PHYSIQUE);
}

/// @description Frame d'impact selon catégorie du move.
function combat_acteur_hit_frame_for_move(_acteur, _move = undefined) {
    var _sc = combat_acteur_sprites_combat(_acteur);
    var _phys = combat_move_est_physique(_move);
    if (_sc != undefined) {
        var _pk = _phys ? "hit_frame_phys" : "hit_frame_spe";
        if (variable_struct_exists(_sc, _pk) && is_real(_sc[$ _pk])) return _sc[$ _pk];
        if (variable_struct_exists(_sc, "hit_frame") && is_real(_sc.hit_frame)) return _sc.hit_frame;
    }
    return creature_combat_vfx_config(_acteur, _move).hit_frame;
}

/// @description Durée pose impact (attaquant + cible) en frames.
function combat_acteur_impact_hold_frames(_acteur, _move = undefined) {
    var _sc = combat_acteur_sprites_combat(_acteur);
    var _phys = combat_move_est_physique(_move);
    if (_sc != undefined) {
        var _pk = _phys ? "impact_hold_frames_phys" : "impact_hold_frames_spe";
        if (variable_struct_exists(_sc, _pk) && is_real(_sc[$ _pk])) return max(0, _sc[$ _pk]);
        if (variable_struct_exists(_sc, "impact_hold_frames") && is_real(_sc.impact_hold_frames)) {
            return max(0, _sc.impact_hold_frames);
        }
    }
    var _cfg = creature_combat_vfx_config(_acteur, _move);
    if (variable_struct_exists(_cfg, "impact_hold_frames")) return max(0, _cfg.impact_hold_frames);
    return 25;
}

/// @description Frames phase « début » avant la run (dash attaque / déplacement).
function combat_acteur_dash_phase_start_frames(_acteur) {
    var _sc = combat_acteur_sprites_combat(_acteur);
    if (_sc != undefined && variable_struct_exists(_sc, "dash_phase_start_frames")) {
        return max(0, _sc.dash_phase_start_frames);
    }
    return 4;
}

/// @description Sprite d'attaque combat (physique / spéciale / legacy).
function combat_acteur_attack_sprite(_acteur, _move = undefined) {
    if (!instance_exists(_acteur)) return -1;
    data_init();
    var _mj = combat_move_json(_move);
    if (_mj != undefined && variable_struct_exists(_mj, "attack_sprite") && string(_mj.attack_sprite) != "") {
        var _sm = data_sprite_from_string(_mj.attack_sprite);
        if (_sm != -1) return _sm;
    }
    var _phys = combat_move_est_physique(_move);
    var _key = _phys ? "attack_phys" : "attack_spe";
    var _s = combat_acteur_sprite_combat(_acteur, _key, -1);
    if (_s != -1) return _s;
    return combat_acteur_sprite_combat(_acteur, "attack", _acteur.sprite_index);
}

/// @description Sprite de course / dash combat (legacy — voir dash_sprite_phase).
function combat_acteur_dash_sprite(_acteur) {
    if (!instance_exists(_acteur)) return -1;
    return combat_acteur_sprite_combat(_acteur, "dash", _acteur.sprite_index);
}

/// @description Sprite hurt aléatoire (hurt_sprites[]) ou unique hurt.
function combat_acteur_hurt_sprite(_acteur) {
    if (!instance_exists(_acteur)) return -1;
    var _sc = combat_acteur_sprites_combat(_acteur);
    if (_sc != undefined && variable_struct_exists(_sc, "hurt_sprites") && is_array(_sc.hurt_sprites)) {
        var _arr = _sc.hurt_sprites;
        var _n = array_length(_arr);
        if (_n > 0) {
            var _pick = _arr[irandom(_n - 1)];
            if (is_string(_pick) && _pick != "") {
                var _sr = data_sprite_from_string(_pick);
                if (_sr != -1) return _sr;
            }
        }
    }
    return combat_acteur_sprite_combat(_acteur, "hurt", -1);
}

/// @description Alias rétrocompat.
function creature_combat_attack_sprite(_acteur, _move = undefined) {
    return combat_acteur_attack_sprite(_acteur, _move);
}

/// @description Frame d'impact (dégâts appliqués à cette frame).
function creature_combat_hit_frame(_acteur, _move = undefined) {
    return combat_acteur_hit_frame_for_move(_acteur, _move);
}

/// @description Remplace le sprite idle du personnage par le sprite d'attaque (combat TB).
function combat_acteur_swap_attaque(_acteur, _spr, _sub = 0) {
    if (!instance_exists(_acteur) || !sprite_exists(_spr)) return false;
    if (!variable_instance_exists(_acteur, "combat_sprite_idle_saved") || !_acteur.combat_sprite_idle_saved) {
        _acteur.combat_sprite_idle = _acteur.sprite_index;
        _acteur.combat_sprite_idle_saved = true;
    }
    _acteur.sprite_index = _spr;
    _acteur.image_index = _sub;
    return true;
}

/// @description Avance la frame du sprite d'attaque (personnage déjà swappé).
function combat_acteur_attaque_frame(_acteur, _sub) {
    if (!instance_exists(_acteur)) return;
    _acteur.image_index = _sub;
}

/// @description Restaure le sprite idle après l'attaque.
function combat_acteur_restore_idle(_acteur) {
    if (!instance_exists(_acteur)) return;
    if (variable_instance_exists(_acteur, "combat_sprite_idle_saved") && _acteur.combat_sprite_idle_saved) {
        if (sprite_exists(_acteur.combat_sprite_idle)) {
            _acteur.sprite_index = _acteur.combat_sprite_idle;
        }
        _acteur.image_index = 0;
        _acteur.combat_sprite_idle_saved = false;
    }
}

/// @description Swap générique (idle sauvegardé une seule fois).
function combat_acteur_swap_sprite(_acteur, _spr, _sub = 0) {
    return combat_acteur_swap_attaque(_acteur, _spr, _sub);
}

/// @description L'acteur joue-t-il une anim d'attaque exclusive ?
function combat_acteur_en_anim_attaque(_acteur) {
    if (!instance_exists(_acteur)) return false;
    var _ctrl = obj_turnBasedController;
    if (!instance_exists(_ctrl) || _ctrl.current_action == noone) return false;
    if (!variable_struct_exists(_ctrl.current_action, "acteur")) return false;
    if (_ctrl.current_action.acteur != _acteur) return false;
    if (!variable_struct_exists(_ctrl.current_action, "type_action")) return false;
    if (_ctrl.current_action.type_action != "capacite") return false;
    var _et = _ctrl.etat_combat;
    return (_et == "ANIM_DASH" || _et == "ANIM_ATTACK" || _et == "ANIM_HIT" || _et == "ANIM_RETURN");
}

/// @description Affiche le sprite de dégât — joue une fois puis garde la pose finale.
function combat_acteur_trigger_hurt(_acteur, _hold_frames = -1) {
    if (!instance_exists(_acteur) || combat_acteur_en_anim_attaque(_acteur)) return;
    var _spr = combat_acteur_hurt_sprite(_acteur);
    if (!sprite_exists(_spr)) return;
    if (variable_instance_exists(_acteur, "combat_hurt_active") && _acteur.combat_hurt_active) return;

    var _cfg = combat_acteur_vfx_config(_acteur);
    var _dur = (_hold_frames >= 0) ? _hold_frames : _cfg.hurt_duration;
    _acteur.combat_hurt_return_spr = _acteur.sprite_index;
    _acteur.combat_hurt_return_sub = _acteur.image_index;
    _acteur.sprite_index = _spr;
    _acteur.image_index = 0;
    _acteur.combat_hurt_timer = _dur;
    _acteur.combat_hurt_active = true;
    _acteur.combat_hurt_playing = true;
    _acteur.combat_hurt_max_sub = max(0, sprite_get_number(_spr) - 1);
}

/// @description Met à jour le timer sprite dégât (appelé chaque step).
function combat_acteur_step_hurt(_acteur) {
    if (!instance_exists(_acteur) || !variable_instance_exists(_acteur, "combat_hurt_active") || !_acteur.combat_hurt_active) return;

    if (variable_instance_exists(_acteur, "combat_hurt_playing") && _acteur.combat_hurt_playing) {
        var _max = variable_instance_exists(_acteur, "combat_hurt_max_sub") ? _acteur.combat_hurt_max_sub : 0;
        if (_acteur.image_index < _max) {
            _acteur.image_index += 1;
            return;
        }
        _acteur.combat_hurt_playing = false;
    }

    _acteur.combat_hurt_timer -= 1;
    if (_acteur.combat_hurt_timer > 0) return;

    _acteur.combat_hurt_active = false;
    if (combat_acteur_en_anim_attaque(_acteur)) return;
    if (variable_instance_exists(_acteur, "combat_sprite_idle_saved") && _acteur.combat_sprite_idle_saved) return;

    if (sprite_exists(_acteur.combat_hurt_return_spr)) {
        _acteur.sprite_index = _acteur.combat_hurt_return_spr;
        _acteur.image_index = _acteur.combat_hurt_return_sub;
    }
}

/// @description Dégâts + popup + sprite hurt (hold = impact de l'attaquant si fourni).
function combat_acteur_apply_damage_vfx(_acteur, _degats, _impact_hold = -1) {
    if (!instance_exists(_acteur)) return;
    _acteur.vfx_damage_pop = _degats;
    _acteur.vfx_damage_timer = 40;
    combat_acteur_trigger_hurt(_acteur, _impact_hold);
}

/// @description Fusionne un struct de config attaque OW (override dans zone ou créature).
function __ow_attack_merge(_base, _over) {
    if (!is_struct(_over)) return _base;
    var _keys = variable_struct_get_names(_over);
    for (var i = 0; i < array_length(_keys); i++) {
        var _k = _keys[i];
        _base[$ _k] = _over[$ _k];
    }
    return _base;
}

/// @description Valeurs par défaut attaque overworld d'un mob.
function creature_ow_attack_defaults() {
    return {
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
        anim_speed: 0.3
    };
}

/// @description Lit la config attaque OW (creatures.json + override zones.json mobs[]).
function creature_ow_attack_config(_creature_id, _zone_def = undefined) {
    var _cfg = creature_ow_attack_defaults();
    data_init();
    if (_creature_id != "" && variable_struct_exists(global.data_creatures, _creature_id)) {
        var _d = global.data_creatures[$ _creature_id];
        if (variable_struct_exists(_d, "ow_attack")) _cfg = __ow_attack_merge(_cfg, _d.ow_attack);
    }
    if (_zone_def != undefined && variable_struct_exists(_zone_def, "ow_attack")) {
        _cfg = __ow_attack_merge(_cfg, _zone_def.ow_attack);
    }
    return _cfg;
}

/// @description Applique la config attaque sur une instance obj_mob_ow.
function mob_ow_apply_attack_config(_inst, _creature_id, _zone_def = undefined) {
    if (!instance_exists(_inst)) return;
    var _cfg = creature_ow_attack_config(_creature_id, _zone_def);
    _inst.portee_attaque         = _cfg.portee;
    _inst.attack_damage          = _cfg.damage;
    _inst.atk_knockback_force    = _cfg.knockback_force;
    _inst.atk_knockback_duration = _cfg.knockback_duration;
    _inst.atk_hit_stun           = _cfg.hit_stun;
    _inst.atk_cooldown_cfg       = _cfg.cooldown;
    _inst.contact_damage         = _cfg.contact_damage;
    _inst.contact_knockback      = _cfg.contact_knockback;
    _inst.contact_stun           = _cfg.contact_stun;
    _inst.contact_cooldown_cfg   = _cfg.contact_cooldown;
    _inst.surprise_duration      = _cfg.surprise_duration;
    _inst.atk_hit_frame          = max(0, _cfg.hit_frame);
    _inst.atk_anim_speed         = _cfg.anim_speed;
    _inst.atk_sprite_hit = -1;
    if (variable_struct_exists(_cfg, "sprite_hit")) {
        _inst.atk_sprite_hit = data_sprite_from_string(_cfg.sprite_hit);
    }
    _inst.ow_sprite_attack_fallback = -1;
    if (variable_struct_exists(_cfg, "sprite_attack")) {
        _inst.ow_sprite_attack_fallback = data_sprite_from_string(_cfg.sprite_attack);
    }
}

/// @description Choc joueur au contact d'un mob en aggro (knockback + flash).
function mob_ow_appliquer_choc_joueur(_mob, _joueur) {
    if (!instance_exists(_mob) || !instance_exists(_joueur)) return;
    if (_mob.contact_cooldown > 0) return;
    _mob.contact_cooldown = _mob.contact_cooldown_cfg;

    with (_joueur) {
        if (variable_instance_exists(id, "hit_timer") && hit_timer > 8) exit;
        flash_alpha = 3;
        hit_timer = _mob.contact_stun;
        if (variable_instance_exists(id, "sprite_get_hit") && sprite_exists(sprite_get_hit)) {
            sprite_index = sprite_get_hit;
        }
        var _dir = point_direction(_mob.x, _mob.y, x, y);
        kb_force    = _mob.contact_knockback;
        kb_dir      = _dir;
        kb_timer    = _mob.contact_knockback;
        kb_duration = _mob.contact_knockback;
        in_knockback = true;
        kb_axis_lock_x = false;
        kb_axis_lock_y = false;
        hspeed += lengthdir_x(kb_force, _dir);
        vspeed += lengthdir_y(kb_force, _dir);
        if (_mob.contact_damage > 0 && variable_instance_exists(id, "hp")) {
            hp = max(0, hp - _mob.contact_damage);
        }
    }
    _mob.flash_alpha = 2;
}
