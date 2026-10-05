draw_set_alpha(0.28);
draw_set_color(c_black);
draw_ellipse(av_x - 12, av_y - 5, av_x + 12, av_y + 3, false);
draw_set_alpha(1);
if (sprite_exists(sprite_index)) draw_self();
else {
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
