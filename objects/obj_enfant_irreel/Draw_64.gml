/// DRAW GUI EVENT — Barre de vie Fils + PL

// --- Variables (à adapter à ton projet)
var max_hp_fils = max_hp; 
var hp_fils = hp;

var max_pl_fils = max_pl
var pl_fils = pl;

// --- Paramètres visuels
var bar_width  = 200;
var bar_height = 20;
var padding = 20;

// --- Positions bas droite
var scr_w = display_get_gui_width();
var scr_h = display_get_gui_height();

var _x = scr_w - bar_width - padding;
var _y = scr_h - (bar_height * 2 + 30) - padding; // deux barres + espace

//--------------------------------------
// BARRE DE HP FILS
//--------------------------------------
draw_set_colour(c_black);
draw_rectangle(_x - 2, _y - 2, _x + bar_width + 2, _y + bar_height + 2, false); // bordure

var hp_ratio = hp_fils / max_hp_fils;
draw_set_colour(c_red);
draw_rectangle(_x, _y, _x + (bar_width * hp_ratio), _y + bar_height, false);

draw_set_colour(c_white);
draw_text(_x, _y - 20, "HP Fils");

var _y2 = _y + bar_height + 15;

draw_set_colour(c_black);
draw_rectangle(_x - 2, _y2 - 2, _x + bar_width + 2, _y2 + bar_height + 2, false); // bordure

var pm_ratio = pl_fils / max_pl_fils;
draw_set_colour(c_red);
draw_rectangle(_x, _y2, _x + (bar_width * pm_ratio), _y2 + bar_height, false);

draw_set_colour(c_white);
draw_text(_x, _y2 - 20, "PM Fils");

