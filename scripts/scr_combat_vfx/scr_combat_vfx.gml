// ============================================================
// scr_combat_vfx — Config VFX combat + sprite de fond
// ============================================================

/// @description Config VFX par défaut (créature / dresseur / move JSON).
function creature_combat_vfx_defaults() {
    return {
        attack_sprite   : "",
        hit_frame       : 2,
        impact_hold_frames : 25,
        anim_speed      : 1,
        dash_sprite          : "",
        dash_anim_speed      : 1,
        dash_move_frames     : 36,
        dash_approach_frames : 14,
        dash_phase_start_frames : 4,
        hurt_sprite          : "",
        hurt_duration   : 24,
        bg_sprite       : "",
        bg_anchor       : "acteur",
        bg_x            : 0,
        bg_y            : -30,
        bg_scale        : 2.4,
        bg_alpha        : 0.5,
        cam_zoom        : 1.32,
        cam_zoom_impact : 1.52
    };
}

/// @description Lit la config VFX (move prioritaire, créature ou dresseur).
function combat_acteur_vfx_config(_acteur, _move = undefined) {
    var _cfg = creature_combat_vfx_defaults();
    data_init();

    var _sc = combat_acteur_sprites_combat(_acteur);
    if (_sc != undefined) {
        if (variable_struct_exists(_sc, "attack"))         _cfg.attack_sprite   = _sc.attack;
        if (variable_struct_exists(_sc, "attack_phys"))    _cfg.attack_sprite   = _sc.attack_phys;
        if (variable_struct_exists(_sc, "hit_frame"))      _cfg.hit_frame       = _sc.hit_frame;
        if (variable_struct_exists(_sc, "hit_frame_phys")) _cfg.hit_frame       = _sc.hit_frame_phys;
        if (variable_struct_exists(_sc, "impact_hold_frames")) _cfg.impact_hold_frames = _sc.impact_hold_frames;
        if (variable_struct_exists(_sc, "impact_hold_frames_phys")) _cfg.impact_hold_frames = _sc.impact_hold_frames_phys;
        if (variable_struct_exists(_sc, "anim_speed"))     _cfg.anim_speed      = _sc.anim_speed;
        if (variable_struct_exists(_sc, "dash"))             _cfg.dash_sprite     = _sc.dash;
        if (variable_struct_exists(_sc, "dash_attack_run")) _cfg.dash_sprite     = _sc.dash_attack_run;
        if (variable_struct_exists(_sc, "dash_anim_speed"))  _cfg.dash_anim_speed      = _sc.dash_anim_speed;
        if (variable_struct_exists(_sc, "dash_move_frames"))     _cfg.dash_move_frames     = _sc.dash_move_frames;
        if (variable_struct_exists(_sc, "dash_approach_frames")) _cfg.dash_approach_frames = _sc.dash_approach_frames;
        if (variable_struct_exists(_sc, "dash_phase_start_frames")) _cfg.dash_phase_start_frames = _sc.dash_phase_start_frames;
        if (variable_struct_exists(_sc, "hurt"))             _cfg.hurt_sprite     = _sc.hurt;
        if (variable_struct_exists(_sc, "hurt_duration"))    _cfg.hurt_duration   = _sc.hurt_duration;
        if (variable_struct_exists(_sc, "bg")) {
            var _bg = _sc.bg;
            if (variable_struct_exists(_bg, "sprite")) _cfg.bg_sprite = _bg.sprite;
            if (variable_struct_exists(_bg, "anchor")) _cfg.bg_anchor = _bg.anchor;
            if (variable_struct_exists(_bg, "x"))      _cfg.bg_x      = _bg.x;
            if (variable_struct_exists(_bg, "y"))      _cfg.bg_y      = _bg.y;
            if (variable_struct_exists(_bg, "scale"))  _cfg.bg_scale  = _bg.scale;
            if (variable_struct_exists(_bg, "alpha"))  _cfg.bg_alpha  = _bg.alpha;
        }
        if (variable_struct_exists(_sc, "camera")) {
            var _cam = _sc.camera;
            if (variable_struct_exists(_cam, "zoom"))        _cfg.cam_zoom        = _cam.zoom;
            if (variable_struct_exists(_cam, "zoom_impact")) _cfg.cam_zoom_impact = _cam.zoom_impact;
        }
    }

    if (_move != undefined) {
        var _mj = combat_move_json(_move);
        if (_mj != undefined) {
            if (variable_struct_exists(_mj, "attack_sprite") && string(_mj.attack_sprite) != "") {
                _cfg.attack_sprite = _mj.attack_sprite;
            }
            if (variable_struct_exists(_mj, "hit_frame"))       _cfg.hit_frame       = _mj.hit_frame;
            if (variable_struct_exists(_mj, "anim_speed"))      _cfg.anim_speed      = _mj.anim_speed;
            if (variable_struct_exists(_mj, "dash_sprite") && string(_mj.dash_sprite) != "") {
                _cfg.dash_sprite = _mj.dash_sprite;
            }
            if (variable_struct_exists(_mj, "dash_anim_speed"))      _cfg.dash_anim_speed      = _mj.dash_anim_speed;
            if (variable_struct_exists(_mj, "dash_move_frames"))     _cfg.dash_move_frames     = _mj.dash_move_frames;
            if (variable_struct_exists(_mj, "dash_approach_frames")) _cfg.dash_approach_frames = _mj.dash_approach_frames;
            if (variable_struct_exists(_mj, "cam_zoom"))          _cfg.cam_zoom        = _mj.cam_zoom;
            if (variable_struct_exists(_mj, "cam_zoom_impact"))   _cfg.cam_zoom_impact = _mj.cam_zoom_impact;
            if (variable_struct_exists(_mj, "vfx_bg") && is_struct(_mj.vfx_bg)) {
                var _vb = _mj.vfx_bg;
                if (variable_struct_exists(_vb, "sprite")) _cfg.bg_sprite = _vb.sprite;
                if (variable_struct_exists(_vb, "anchor")) _cfg.bg_anchor = _vb.anchor;
                if (variable_struct_exists(_vb, "x"))      _cfg.bg_x      = _vb.x;
                if (variable_struct_exists(_vb, "y"))      _cfg.bg_y      = _vb.y;
                if (variable_struct_exists(_vb, "scale"))  _cfg.bg_scale  = _vb.scale;
                if (variable_struct_exists(_vb, "alpha"))  _cfg.bg_alpha  = _vb.alpha;
            }
        }
    }

    return _cfg;
}

/// @description Alias rétrocompat.
function creature_combat_vfx_config(_acteur, _move = undefined) {
    return combat_acteur_vfx_config(_acteur, _move);
}

/// @description Vitesse d'animation de l'attaque (frames / step).
function creature_combat_attack_anim_speed(_acteur, _move = undefined) {
    var _cfg = creature_combat_vfx_config(_acteur, _move);
    return max(0.15, _cfg.anim_speed);
}

/// @description Durée du dash déplacement (1 case), en frames.
function combat_acteur_dash_move_frames(_acteur, _move = undefined) {
    return max(4, combat_acteur_vfx_config(_acteur, _move).dash_move_frames);
}

/// @description Durée du dash d'approche avant attaque, en frames (échelle distance optionnelle).
function combat_acteur_dash_approach_frames(_acteur, _move = undefined, _dist_px = -1) {
    var _cfg = combat_acteur_vfx_config(_acteur, _move);
    var _frames = max(4, _cfg.dash_approach_frames);
    if (_dist_px > 0) {
        var _ref = 140;
        var _sc = combat_acteur_sprites_combat(_acteur);
        if (_sc != undefined && variable_struct_exists(_sc, "dash_approach_ref_dist")) {
            _ref = max(40, _sc.dash_approach_ref_dist);
        }
        _frames = max(4, round(_frames * (_dist_px / _ref)));
    }
    return _frames;
}

/// @description Convertit une durée frames → timer_resolution (steps).
function combat_frames_to_timer(_frames) {
    return max(4, _frames) / global.animation_speed;
}

/// @description Résout le sprite de fond (move > créature > sprite du personnage).
function creature_combat_bg_sprite(_acteur, _move = undefined) {
    var _cfg = creature_combat_vfx_config(_acteur, _move);
    if (_cfg.bg_sprite != "") {
        var _s = data_sprite_from_string(_cfg.bg_sprite);
        if (_s != -1) return _s;
    }
    var _atk = combat_acteur_attack_sprite(_acteur, _move);
    if (_atk != -1) return _atk;
    var _idle = (variable_instance_exists(_acteur, "combat_sprite_idle_saved") && _acteur.combat_sprite_idle_saved
        && sprite_exists(_acteur.combat_sprite_idle))
        ? _acteur.combat_sprite_idle
        : _acteur.sprite_index;
    if (sprite_exists(_idle)) return _idle;
    return -1;
}

/// @description Calcule la position monde du sprite de fond.
function combat_vfx_bg_world_pos(_ctrl, _anchor, _offset_x, _offset_y) {
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _bx = _gw * 0.5;
    var _by = _gh * 0.5;

    if (_anchor == "acteur" && instance_exists(_ctrl.vfx_acteur)) {
        var _pa = combat_cam_acteur_pos(_ctrl.vfx_acteur);
        _bx = _pa.x + _offset_x;
        _by = _pa.y + _offset_y;
    } else if (_anchor == "cible" && is_array(_ctrl.vfx_cibles) && array_length(_ctrl.vfx_cibles) > 0) {
        var _cx = 0; var _cy = 0; var _n = 0;
        for (var i = 0; i < array_length(_ctrl.vfx_cibles); i++) {
            if (!instance_exists(_ctrl.vfx_cibles[i])) continue;
            var _pc = combat_cam_acteur_pos(_ctrl.vfx_cibles[i]);
            _cx += _pc.x; _cy += _pc.y; _n++;
        }
        if (_n > 0) {
            _bx = _cx / _n + _offset_x;
            _by = _cy / _n + _offset_y;
        }
    } else if (_anchor == "centre") {
        _bx = _gw * 0.5 + _offset_x;
        _by = _gh * 0.45 + _offset_y;
    } else {
        _bx = _gw * 0.5 + _offset_x;
        _by = _gh * 0.5 + _offset_y;
    }
    return { x: _bx, y: _by };
}

/// @description Prépare caméra + config (le fond VFX démarre à l'attaque).
function combat_vfx_start_action(_ctrl, _acteur, _move, _cibles, _type = "capacite") {
    if (!instance_exists(_ctrl)) return;
    if (!combat_test_graphique_active("vfx_anim", true) && !combat_test_graphique_active("camera_zoom", true)) return;
    var _cfg = creature_combat_vfx_config(_acteur, _move);
    _ctrl.vfx_acteur = _acteur;
    _ctrl.vfx_cibles = _cibles;
    _ctrl.vfx_move_ref = _move;
    _ctrl.vfx_cfg = _cfg;
    _ctrl.anim_speed_mult = creature_combat_attack_anim_speed(_acteur, _move);
    _ctrl.anim_frame_accum = 0;
    _ctrl.vfx_cam_zoom = _cfg.cam_zoom;
    _ctrl.vfx_cam_zoom_impact = _cfg.cam_zoom_impact;
    if (_type == "deplacement") {
        _ctrl.vfx_cam_zoom = 1.12;
        _ctrl.vfx_cam_zoom_impact = 1.12;
    }

    combat_vfx_stop_bg(_ctrl);
    combat_atk_vis_clear(_ctrl);

    var _zoom = (_type == "deplacement") ? 1.12 : _cfg.cam_zoom;
    if (!combat_test_graphique_active("camera_zoom", true)) _zoom = 1;
    _ctrl.vfx_cam_zoom = _zoom;
    var _spr_atk = combat_acteur_attack_sprite(_acteur, _move);
    _ctrl.anim_attack_sprite = sprite_exists(_spr_atk) ? _spr_atk : -1;
    _ctrl.anim_hit_frame = combat_acteur_hit_frame_for_move(_acteur, _move);
    if (_ctrl.anim_attack_sprite != -1) {
        var _nf = sprite_get_number(_ctrl.anim_attack_sprite);
        _ctrl.anim_hit_frame = clamp(_ctrl.anim_hit_frame, 0, max(0, _nf - 1));
    }

    // Vue d'ensemble → cible : le lerp caméra fait le zoom doucement
    combat_cam_focus_acteur(_ctrl, _acteur, _zoom);
}

/// @description Active le sprite de fond au moment de l'animation d'attaque.
function combat_vfx_begin_attack(_ctrl) {
    if (!instance_exists(_ctrl) || !instance_exists(_ctrl.vfx_acteur)) return;
    var _cfg = _ctrl.vfx_cfg;
    var _spr_bg = creature_combat_bg_sprite(_ctrl.vfx_acteur, _ctrl.vfx_move_ref);
    _ctrl.vfx_bg_active = (_spr_bg != -1);
    _ctrl.vfx_bg_sprite = _spr_bg;
    _ctrl.vfx_bg_frame = 0;
    _ctrl.vfx_bg_alpha = _cfg.bg_alpha;
    _ctrl.vfx_bg_scale = _cfg.bg_scale;
    _ctrl.vfx_bg_anchor = _cfg.bg_anchor;
    _ctrl.vfx_bg_ox = _cfg.bg_x;
    _ctrl.vfx_bg_oy = _cfg.bg_y;
}

/// @description Swap sprite personnage → attaque + mémorise sur le controller.
function combat_atk_vis_set(_ctrl, _acteur, _spr, _sub) {
    if (!instance_exists(_acteur)) return;
    combat_acteur_swap_attaque(_acteur, _spr, _sub);
    if (!instance_exists(_ctrl)) return;
    _ctrl.atk_vis_acteur = _acteur;
    _ctrl.atk_vis_sprite = _spr;
    _ctrl.atk_vis_subimg = _sub;
    _ctrl.anim_attack_sprite = _spr;
}

/// @description Restaure le sprite idle du personnage.
function combat_atk_vis_clear(_ctrl) {
    if (!instance_exists(_ctrl)) return;
    if (instance_exists(_ctrl.atk_vis_acteur)) {
        combat_acteur_restore_idle(_ctrl.atk_vis_acteur);
    }
    _ctrl.atk_vis_acteur = noone;
    _ctrl.atk_vis_sprite = -1;
    _ctrl.atk_vis_subimg = 0;
}

/// @description Démarre le swap idle → sprite de dash (frame 0) avec clé de phase optionnelle.
function combat_dash_vis_prepare(_ctrl, _acteur, _phase_key = "", _legacy_key = "dash") {
    if (!instance_exists(_acteur)) return;
    var _spr = (_phase_key != "")
        ? combat_acteur_dash_sprite_phase(_acteur, _phase_key, _legacy_key)
        : combat_acteur_dash_sprite(_acteur);
    if (!sprite_exists(_spr)) return;
    combat_acteur_swap_sprite(_acteur, _spr, 0);
    if (instance_exists(_ctrl)) {
        _ctrl.dash_vis_acteur = _acteur;
        _ctrl.dash_frame = 0;
        _ctrl.dash_frame_accum = 0;
        _ctrl.dash_phase_key = _phase_key;
        var _cfg = combat_acteur_vfx_config(_acteur, _ctrl.vfx_move_ref);
        _ctrl.dash_anim_speed = max(0.15, _cfg.dash_anim_speed);
    }
}

/// @description Sprite dash courant (phase ou legacy).
function combat_dash_vis_current_sprite(_ctrl, _acteur) {
    if (!instance_exists(_acteur)) return -1;
    if (instance_exists(_ctrl) && variable_instance_exists(_ctrl, "dash_phase_key")
    && is_string(_ctrl.dash_phase_key) && _ctrl.dash_phase_key != "") {
        var _s = combat_acteur_dash_sprite_phase(_acteur, _ctrl.dash_phase_key, "dash");
        if (sprite_exists(_s)) return _s;
    }
    return combat_acteur_dash_sprite(_acteur);
}

/// @description Avance l'animation de dash sur l'acteur (uniquement si dash actif).
function combat_dash_vis_step(_ctrl, _acteur) {
    if (!instance_exists(_acteur) || !instance_exists(_ctrl)) return;
    if (_ctrl.dash_vis_acteur != _acteur) return;
    var _spr = combat_dash_vis_current_sprite(_ctrl, _acteur);
    if (!sprite_exists(_spr)) return;
    if (_acteur.sprite_index != _spr) _acteur.sprite_index = _spr;
    var _maxf = max(0, sprite_get_number(_spr) - 1);
    if (_maxf <= 0) return;

    _ctrl.dash_frame_accum += _ctrl.dash_anim_speed * global.animation_speed;
    while (_ctrl.dash_frame_accum >= 1) {
        _ctrl.dash_frame_accum -= 1;
        _ctrl.dash_frame = (_ctrl.dash_frame + 1) mod (_maxf + 1);
    }
    _acteur.image_index = _ctrl.dash_frame;
}

/// @description Termine le dash — restaure l'idle sauf si enchaînement attaque.
function combat_dash_vis_end(_ctrl, _acteur, _restore_idle = true) {
    if (instance_exists(_acteur) && _restore_idle) {
        combat_acteur_restore_idle(_acteur);
    }
    if (!instance_exists(_ctrl)) return;
    if (_ctrl.dash_vis_acteur == _acteur || _acteur == noone) {
        _ctrl.dash_vis_acteur = noone;
        _ctrl.dash_frame = 0;
        _ctrl.dash_frame_accum = 0;
        _ctrl.dash_phase_key = "";
    }
}

/// @description Coupe le suivi dash sans restaurer (passage dash → attaque).
function combat_dash_vis_handoff_attaque(_ctrl) {
    if (!instance_exists(_ctrl)) return;
    _ctrl.dash_vis_acteur = noone;
    _ctrl.dash_frame = 0;
    _ctrl.dash_frame_accum = 0;
    _ctrl.dash_phase_key = "";
}

/// @description Démarre le swap idle → sprite d'attaque (frame 0).
function combat_atk_vis_prepare(_ctrl, _acteur, _move) {
    if (!instance_exists(_acteur)) return;
    var _spr = (instance_exists(_ctrl) && _ctrl.anim_attack_sprite != -1 && sprite_exists(_ctrl.anim_attack_sprite))
        ? _ctrl.anim_attack_sprite
        : combat_acteur_attack_sprite(_acteur, _move);
    if (!sprite_exists(_spr)) return;
    combat_atk_vis_set(_ctrl, _acteur, _spr, 0);
}

/// @description Arrête le sprite de fond.
function combat_vfx_stop_bg(_ctrl) {
    if (!instance_exists(_ctrl)) return;
    _ctrl.vfx_bg_active = false;
    _ctrl.vfx_bg_sprite = -1;
}

/// @description Fin de l'action — reset caméra + VFX.
function combat_vfx_end_action(_ctrl) {
    if (!instance_exists(_ctrl)) return;
    combat_vfx_stop_bg(_ctrl);
    if (instance_exists(_ctrl.dash_vis_acteur)) {
        combat_dash_vis_end(_ctrl, _ctrl.dash_vis_acteur, true);
    }
    combat_atk_vis_clear(_ctrl);
    combat_cam_reset(_ctrl);
    _ctrl.vfx_acteur = noone;
    _ctrl.vfx_cibles = [];
    _ctrl.vfx_move_ref = undefined;
    _ctrl.anim_speed_mult = 1;
    _ctrl.anim_frame_accum = 0;
    _ctrl.anim_attack_sprite = -1;
}

/// @description Suit l'acteur en mouvement (dash / déplacement).
function combat_vfx_follow_acteur(_ctrl) {
    if (!instance_exists(_ctrl) || !instance_exists(_ctrl.vfx_acteur)) return;
    combat_cam_focus_acteur(_ctrl, _ctrl.vfx_acteur, _ctrl.vfx_cam_zoom);
}

/// @description Dessine le sprite de fond VFX derrière l'attaquant (couche combat zoomée).
function combat_vfx_draw_bg() {
    var _ctrl = obj_turnBasedController;
    if (!instance_exists(_ctrl) || !_ctrl.vfx_bg_active) return;
    if (_ctrl.vfx_bg_sprite == -1 || !sprite_exists(_ctrl.vfx_bg_sprite)) return;
    if (_ctrl.etat_combat != "ANIM_ATTACK" && _ctrl.etat_combat != "ANIM_HIT" && _ctrl.etat_combat != "ANIM_RETURN") return;

    var _pos = combat_vfx_bg_world_pos(_ctrl, _ctrl.vfx_bg_anchor, _ctrl.vfx_bg_ox, _ctrl.vfx_bg_oy);
    var _t = combat_cam_transform_pos(_pos.x, _pos.y);
    var _sub = clamp(floor(_ctrl.vfx_bg_frame), 0, max(0, sprite_get_number(_ctrl.vfx_bg_sprite) - 1));
    var _sc = _ctrl.vfx_bg_scale * _t.scale;

    draw_set_alpha(_ctrl.vfx_bg_alpha);
    draw_sprite_ext(_ctrl.vfx_bg_sprite, _sub, _t.x, _t.y, _sc, _sc, 0, make_color_rgb(140, 170, 255), 1);
    draw_set_alpha(1);
    draw_set_color(c_white);
}
