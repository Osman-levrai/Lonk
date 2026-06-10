// obj_dresseur_ow — dessin + indicateur d'interaction

draw_self();

if (vaincu) exit;

draw_set_font(fnt_base);
draw_set_halign(fa_center);
draw_set_valign(fa_bottom);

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
