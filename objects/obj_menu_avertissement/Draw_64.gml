aventure_gui_ortho();
if (!actif) exit;

var gw = display_get_gui_width();
var gh = display_get_gui_height();

combat_hud_dessiner_scene([]);

draw_set_alpha(0.55);
draw_set_color(c_black);
draw_rectangle(0, 0, gw, gh, false);
draw_set_alpha(1);

var _bw = min(gw - 48, 500);
var _pad = 16;
var _msg_h = string_height_ext(message_avertissement, -1, _bw - _pad * 2);
var _bh = _msg_h + _pad * 2 + 56;
var _bx1 = gw / 2 - _bw / 2;
var _by1 = gh / 2 - _bh / 2 - 20;
var _bx2 = gw / 2 + _bw / 2;
var _by2 = _by1 + _bh;

combat_hud_panel(_bx1, _by1, _bx2, _by2, make_color_rgb(200, 50, 50));

draw_set_font(fnt_base);
draw_set_halign(fa_center);
draw_set_valign(fa_top);
draw_set_color(c_red);
draw_text_ext(gw / 2, _by1 + _pad, message_avertissement, -1, _bw - _pad * 2);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
draw_set_color(c_white);

dessiner_boutons_gui();
