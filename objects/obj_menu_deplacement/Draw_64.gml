aventure_gui_ortho();
if (!actif) exit;

var gw = display_get_gui_width();
var gh = display_get_gui_height();

combat_hud_dessiner_scene([]);

combat_hud_panel(16, gh - 120, gw - 16, gh - 16, make_color_rgb(80, 130, 180));
draw_set_font(fnt_base);
draw_set_halign(fa_center);
draw_set_color(make_color_rgb(200, 220, 255));
draw_text(gw / 2, gh - 108, "— Déplacement —");
draw_set_color(make_color_rgb(170, 180, 200));
draw_text(gw / 2, gh - 86, "Choisis une case accessible");
draw_set_halign(fa_left);
draw_set_color(c_white);
draw_set_alpha(1);

dessiner_boutons_gui();
