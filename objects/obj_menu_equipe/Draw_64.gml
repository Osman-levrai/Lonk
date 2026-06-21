event_inherited();
if (!actif) exit;

draw_set_font(fnt_base);
draw_set_halign(fa_center);
draw_set_color(c_yellow);
draw_text_transformed(gui_x, gui_y - 180, "MON ÉQUIPE", 1.4, 1.4, 0);

if (array_length(global.ow_equipe) == 0) {
    draw_set_color(c_ltgray);
    draw_text(gui_x, gui_y - 120, "(vide — capturez des créatures !)");
}

draw_set_color(c_white);
draw_set_halign(fa_left);
