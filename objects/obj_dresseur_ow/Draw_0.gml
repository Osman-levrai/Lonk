// obj_dresseur_ow — dessin + indicateur d'interaction

if (vaincu) {
    draw_sprite_ext(sprite_index, image_index, x, y, image_xscale, image_yscale, 0, c_gray, 0.5);
} else {
    draw_self();
}

draw_set_font(fnt_base);
draw_set_halign(fa_center);
draw_set_valign(fa_bottom);

if (vaincu) {
    draw_set_color(c_gray);
    draw_text(x, bbox_top - 4, "Vaincu");
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    exit;
}

var _proche = false;
if (instance_exists(player_parent)) {
    var _p = instance_nearest(x, y, player_parent);
    _proche = (_p != noone && point_distance(x, y, _p.x, _p.y) <= portee_interaction);
}

draw_set_color(_proche ? c_yellow : c_white);
draw_text(x, bbox_top - 4, _proche ? "[ESPACE] Défier" : "!");

draw_set_color(c_white);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
