// obj_cinematique — affichage des messages narratifs + bandes cinéma

if (room == rm_test_tbRPG) exit;

var _gw = display_get_gui_width();
var _gh = display_get_gui_height();

// Bandes noires "cinéma"
draw_set_color(c_black);
draw_rectangle(0, 0, _gw, _gh * 0.08, false);
draw_rectangle(0, _gh * 0.92, _gw, _gh, false);

if (message != "") {
    draw_set_font(fnt_base);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_set_color(c_white);
    draw_text(_gw / 2, _gh / 2, message);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}
