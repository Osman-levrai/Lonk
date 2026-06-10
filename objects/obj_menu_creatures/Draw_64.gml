// obj_menu_creatures — Draw_64 Event
event_inherited();

if (!actif) exit;

var gw = display_get_gui_width();
var gh = display_get_gui_height();
var bx = gui_x;
var by = gui_y;

draw_set_font(fnt_base);
draw_set_halign(fa_center);

// Titre principal
draw_set_color(c_yellow);
draw_text_transformed(bx, by - 220, "GESTION DE L'ÉQUIPE", 1.5, 1.5, 0);

// Dessiner les labels de section en s'adaptant aux positions des boutons
draw_set_color(c_white);
draw_set_alpha(0.7);

// Label Actives (au dessus du premier bouton)
draw_text(bx, by - 160, "--- SUR LE TERRAIN ---");

// Label Réserve (entre les actives et la réserve)
var nb_actives = obj_combat.nb_actives;
var pos_y_reserve = by - 140 + (nb_actives + 0.8) * 60;
draw_text(bx, pos_y_reserve, "--- EN RÉSERVE ---");

draw_set_alpha(1.0);
draw_set_color(c_white);
