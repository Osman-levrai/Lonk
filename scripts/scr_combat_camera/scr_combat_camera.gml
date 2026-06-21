// ============================================================
// scr_combat_camera — Caméra virtuelle GUI (zoom + suivi TB)
// Le fond HUD reste fixe ; seule la couche combat est transformée.
// ============================================================

/// @description Position monde GUI d'un acteur (case + offsets).
function combat_cam_acteur_pos(_acteur) {
    if (!instance_exists(_acteur)) {
        var _gw = display_get_gui_width();
        var _gh = display_get_gui_height();
        return { x: _gw * 0.5, y: _gh * 0.5 };
    }
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _slot = variable_instance_exists(_acteur, "slot_visual") ? _acteur.slot_visual : 1;
    var _p = get_pos_terrain_case(_acteur.case_, _slot, _gw, _gh);
    var _ox = variable_instance_exists(_acteur, "x_offset") ? _acteur.x_offset : 0;
    var _oy = variable_instance_exists(_acteur, "y_offset") ? _acteur.y_offset : 0;
    return { x: _p.x + _ox, y: _p.y + _oy };
}

/// @description La caméra zoome-t-elle activement ?
function combat_cam_is_active(_ctrl = undefined) {
    if (_ctrl == undefined) _ctrl = obj_turnBasedController;
    if (!instance_exists(_ctrl)) return false;
    return _ctrl.cam_zoom > 1.01;
}

/// @description Transforme une position terrain → écran (pan + zoom autour du focus).
function combat_cam_transform_pos(_wx, _wy) {
    var _ctrl = obj_turnBasedController;
    if (!instance_exists(_ctrl) || !combat_cam_is_active(_ctrl)) {
        return { x: _wx, y: _wy, scale: 1 };
    }
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    return {
        x: (_wx - _ctrl.cam_x) * _ctrl.cam_zoom + _gw * 0.5,
        y: (_wy - _ctrl.cam_y) * _ctrl.cam_zoom + _gh * 0.5,
        scale: _ctrl.cam_zoom
    };
}

/// @description Interpolation fluide du focus et du zoom.
function combat_cam_update(_ctrl) {
    if (!instance_exists(_ctrl)) return;
    var _en_action = instance_exists(_ctrl.vfx_acteur);
    var _spd  = (_en_action ? 0.10 : 0.14) * global.animation_speed;
    var _zspd = (_en_action ? 0.055 : 0.10) * global.animation_speed;
    _ctrl.cam_x = lerp(_ctrl.cam_x, _ctrl.cam_tx, _spd);
    _ctrl.cam_y = lerp(_ctrl.cam_y, _ctrl.cam_ty, _spd);
    _ctrl.cam_zoom = lerp(_ctrl.cam_zoom, _ctrl.cam_tz, _zspd);
}

/// @description Retour progressif à la vue d'ensemble.
function combat_cam_reset(_ctrl, _instant = false) {
    if (!instance_exists(_ctrl)) return;
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    _ctrl.cam_tx = _gw * 0.5;
    _ctrl.cam_ty = _gh * 0.5;
    _ctrl.cam_tz = 1;
    if (_instant) {
        _ctrl.cam_x = _ctrl.cam_tx;
        _ctrl.cam_y = _ctrl.cam_ty;
        _ctrl.cam_zoom = 1;
    }
}

/// @description Cadre un acteur (centre caméra sur lui + zoom).
function combat_cam_focus_acteur(_ctrl, _acteur, _zoom = 1.38) {
    if (!instance_exists(_ctrl) || !instance_exists(_acteur)) return;
    var _p = combat_cam_acteur_pos(_acteur);
    _ctrl.cam_tx = _p.x;
    _ctrl.cam_ty = _p.y - 10;
    _ctrl.cam_tz = _zoom;
}

/// @description Cadre le milieu acteur ↔ cibles.
function combat_cam_focus_action(_ctrl, _acteur, _cibles, _zoom = 1.4) {
    if (!instance_exists(_ctrl) || !instance_exists(_acteur)) return;
    var _p0 = combat_cam_acteur_pos(_acteur);
    var _tx = _p0.x;
    var _ty = _p0.y;
    var _n = 0;
    if (is_array(_cibles)) {
        for (var i = 0; i < array_length(_cibles); i++) {
            if (!instance_exists(_cibles[i])) continue;
            var _pc = combat_cam_acteur_pos(_cibles[i]);
            _tx += _pc.x;
            _ty += _pc.y;
            _n++;
        }
    }
    if (_n > 0) {
        _ctrl.cam_tx = lerp(_p0.x, _tx / _n, 0.45);
        _ctrl.cam_ty = lerp(_p0.y, _ty / _n, 0.45) - 12;
    } else {
        _ctrl.cam_tx = _p0.x;
        _ctrl.cam_ty = _p0.y - 10;
    }
    _ctrl.cam_tz = _zoom;
}

/// @description Punch zoom à l'impact.
function combat_cam_punch_impact(_ctrl, _zoom_impact = 1.58) {
    if (!instance_exists(_ctrl)) return;
    _ctrl.cam_tz = _zoom_impact;
    if (instance_exists(_ctrl.vfx_acteur)) {
        _ctrl.vfx_acteur.vfx_shake = max(
            variable_instance_exists(_ctrl.vfx_acteur, "vfx_shake") ? _ctrl.vfx_acteur.vfx_shake : 0,
            14
        );
    }
}

/// @description Vignette fixe (overlay écran, le fond HUD ne bouge pas).
function combat_cam_draw_vignette() {
    var _ctrl = obj_turnBasedController;
    if (!instance_exists(_ctrl) || _ctrl.cam_zoom <= 1.02) return;
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _intens = clamp((_ctrl.cam_zoom - 1) * 0.4, 0, 0.5);
    draw_set_alpha(_intens);
    draw_set_color(c_black);
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1);
    draw_set_color(c_white);
}
