// obj_pnj_ennemie — dessin + zone d'approche + prompts

draw_self();

if (vaincu) {
    draw_set_font(fnt_base);
    draw_set_halign(fa_center);
    draw_set_color(c_gray);
    draw_text(x, bbox_top - 4, "Vaincu");
    draw_set_halign(fa_left);
    exit;
}

// Zone d'approche (debug visuel discret)
draw_set_alpha(0.12);
draw_set_color(comportement == "forcer" ? c_red : c_yellow);
draw_circle(x, y, portee, false);
draw_set_alpha(1);

draw_set_font(fnt_base);
draw_set_halign(fa_center);
draw_set_valign(fa_bottom);

if (joueur_proche) {
    if (comportement == "forcer") {
        draw_set_color(c_red);
        draw_text(x, bbox_top - 4, "!!");
    } else {
        draw_set_color(c_yellow);
        draw_text(x, bbox_top - 4, "[ESPACE] Combattre");
    }
    if (creature_id != "" && combat_type == "rt") {
        draw_set_color(c_aqua);
        draw_text(x, bbox_top - 20, "[E] Capturer");
    }
} else {
    draw_set_color(c_white);
    var _lbl = (comportement == "forcer") ? "!" : "?";
    draw_text(x, bbox_top - 4, _lbl);
}

draw_set_color(c_white);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
