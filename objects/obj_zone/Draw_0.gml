// obj_zone — Draw : textes flottants + aide de capture au-dessus des mobs sauvages

draw_set_font(fnt_base);
draw_set_halign(fa_center);
draw_set_valign(fa_bottom);

// --- Aide "[E] Capturer" près des mobs sauvages ---
if (instance_exists(player_parent)) {
    with (obj_ennemie_TestD1) {
        if (creature_id == "" || hp <= 0) continue;
        var _p = instance_nearest(x, y, player_parent);
        if (_p != noone && point_distance(x, y, _p.x, _p.y) <= 90) {
            draw_set_color(c_aqua);
            draw_text(x, y - 24, "[E] Capturer");
        }
    }
}

// --- Popups flottants (capture réussie/ratée, etc.) ---
for (var i = array_length(popups) - 1; i >= 0; i--) {
    var _p = popups[i];
    _p.timer -= 1;
    _p.y -= 0.4;
    if (_p.timer <= 0) { array_delete(popups, i, 1); continue; }

    draw_set_alpha(min(1, _p.timer / 30));
    draw_set_color(_p.col);
    draw_text(_p.x, _p.y, _p.texte);
    draw_set_alpha(1);
}

draw_set_color(c_white);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
