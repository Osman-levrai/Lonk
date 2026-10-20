aventure_gui_ortho();
if (!actif) exit;

var gw = display_get_gui_width();
var gh = display_get_gui_height();

combat_hud_dessiner_scene([]);

if (obj_combat.mode_switch_ko) {
    combat_hud_panel(12, 80, gw / 2 - 8, gh - 16, make_color_rgb(180, 70, 70));
    draw_set_font(fnt_base);
    draw_set_halign(fa_center);
    draw_set_color(c_red);
    draw_text(gw / 4, 100, "Créature KO — choisissez un remplaçant");
    draw_set_color(make_color_rgb(220, 200, 200));
    draw_text(gw / 4, 124, "Sélectionnez une créature du banc");
    draw_set_halign(fa_left);
    draw_set_color(c_white);
}

dessiner_boutons_gui();
