var _horizon_corps = variable_global_exists("aventure_horizon") && global.aventure_horizon;
if (sprite_exists(sprite_index) && !_horizon_corps) {
    var _scx = image_xscale;
    var _scy = image_yscale;
    var _ow = sprite_get_width(sprite_index);
    var _oh = sprite_get_height(sprite_index);
    var _gauche = x - sprite_get_xoffset(sprite_index) * _scx;
    var _haut = y - sprite_get_yoffset(sprite_index) * _scy;
    var _lw = _ow * _scx;
    var _lh = _oh * _scy;
    if (_lw < 0) {
        _gauche += _lw;
        _lw = -_lw;
    }
    if (_lh < 0) {
        _haut += _lh;
        _lh = -_lh;
    }
    aventure_ombre_sprite(sprite_index, image_index, 0, 0, _ow, _oh, _gauche, _haut, _lw, _lh, image_xscale < 0);
    draw_self();
} else if (!_horizon_corps) {
    draw_set_color(c_white);
    draw_circle(av_x, av_y - 14, 8, false);
}
if (av_label != "" && av_kind != "joueur") {
    draw_set_halign(fa_center);
    draw_set_valign(fa_bottom);
    draw_set_color(c_white);
    draw_text(av_x, av_y - 40, av_label);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}
if (av_kind == "pnj" && instance_exists(obj_aventure) && variable_instance_exists(obj_aventure, "joueur") && instance_exists(obj_aventure.joueur)) {
    var _j = obj_aventure.joueur;
    var _libre = !instance_exists(obj_dialogue_manager) || !obj_dialogue_manager.active;
    if (_libre && point_distance(av_x, av_y, _j.av_x, _j.av_y) < 72) {
        draw_set_halign(fa_center);
        draw_set_valign(fa_bottom);
        draw_set_color(make_color_rgb(236, 208, 120));
        draw_text(av_x, av_y - 56, "Espace");
        draw_set_halign(fa_left);
        draw_set_valign(fa_top);
    }
}
if (variable_global_exists("aventure_debug_col") && global.aventure_debug_col) {
    var _b = aventure_boite(av_x, av_y);
    draw_set_color(c_lime);
    draw_rectangle(_b.l, _b.t, _b.r, _b.b, true);
}
draw_set_color(c_white);
