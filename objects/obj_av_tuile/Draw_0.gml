if (variable_global_exists("aventure_horizon") && global.aventure_horizon) {
    aventure_horizon_tuile_dessiner();
} else {
var _pop_a = tuile_popup_alpha;
if (tuile_popup_pres && _pop_a <= 0.02) exit;
var _pop_tourne = tuile_popup_pres && !tuile_popup_dedans && tuile_popup_p > 0.02 && aventure_dresse_tourne(tuile_dresse);
if (_pop_tourne && aventure_popup_dessiner(_pop_a)) {
} else {
var _ang = tuile_volant ? tuile_angle : 0;
if (_pop_a < 0.999) draw_set_alpha(_pop_a);
var _uv = aventure_tuile_uv();
var _uu = _uv.u;
var _vv = _uv.v;
if (tuile_mode == "tile") {
    if (tuile_set != -1) {
        if (tuile_volant) {
            var _vs = aventure_volant_tuile_sprite(tuile_set, tuile_data, tuile_dw, tuile_dh);
            if (sprite_exists(_vs)) {
                aventure_ombre_tuile(tuile_set, tuile_data, x, y, tuile_dw, tuile_dh, _ang);
                draw_sprite_ext(_vs, 0, x + tuile_dw * 0.5, y + tuile_dh, 1, 1, _ang, tuile_blend, 1);
            } else draw_tile(tuile_set, tuile_data, 0, x, y);
        } else {
            var _data = tuile_data;
            if (is_array(tuile_frames) && array_length(tuile_frames) > 0 && tuile_sw > 0 && tuile_sh > 0) {
                var _cols = tuile_colonnes;
                if (_cols < 1) _cols = 1;
                var _fid = floor(_vv / tuile_sh + 0.001) * _cols + floor(_uu / tuile_sw + 0.001);
                _data = tile_set_index(tuile_data, _fid + 1);
            }
            aventure_ombre_tuile(tuile_set, _data, x, y, tuile_dw, tuile_dh);
            draw_tile(tuile_set, _data, 0, x, y);
        }
    }
} else if (sprite_exists(tuile_spr) && tuile_sw > 0 && tuile_sh > 0) {
    if (!is_struct(tuile_ombre) || tuile_ombre_u != _uu || tuile_ombre_v != _vv) {
        tuile_ombre = aventure_ombre_source(tuile_spr, 0, _uu, _vv, tuile_sw, tuile_sh);
        tuile_ombre_u = _uu;
        tuile_ombre_v = _vv;
    }
    aventure_ombre_poser(tuile_ombre, tuile_sw, tuile_sh, x, y, tuile_dw, tuile_dh, false, _ang);
    if (tuile_volant) {
        if (!sprite_exists(tuile_vol_spr) || tuile_vol_u != _uu || tuile_vol_v != _vv) {
            tuile_vol_spr = aventure_volant_sprite(tuile_spr, _uu, _vv, tuile_sw, tuile_sh);
            tuile_vol_u = _uu;
            tuile_vol_v = _vv;
        }
        if (sprite_exists(tuile_vol_spr)) {
            draw_sprite_ext(tuile_vol_spr, 0, x + tuile_dw * 0.5, y + tuile_dh, tuile_dw / tuile_sw, tuile_dh / tuile_sh, _ang, tuile_blend, 1);
        } else {
            draw_sprite_part_ext(tuile_spr, 0, _uu, _vv, tuile_sw, tuile_sh, x, y, tuile_dw / tuile_sw, tuile_dh / tuile_sh, tuile_blend, 1);
        }
    } else {
        draw_sprite_part_ext(tuile_spr, 0, _uu, _vv, tuile_sw, tuile_sh, x, y, tuile_dw / tuile_sw, tuile_dh / tuile_sh, tuile_blend, 1);
    }
}
if (_pop_a < 0.999) draw_set_alpha(1);
}
}
if (variable_global_exists("aventure_debug_col") && global.aventure_debug_col && is_array(cols)) {
    draw_set_alpha(0.35);
    draw_set_color(c_red);
    for (var _c = 0; _c < array_length(cols); _c++) {
        var _b = cols[_c];
        draw_rectangle(_b.l, _b.t, _b.r, _b.b, true);
    }
    draw_set_alpha(1);
    draw_set_color(c_white);
}
