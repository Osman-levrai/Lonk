// --- Variables (à adapter à ton projet)
var max_ralenti = ralenti_limit; 
var _ralenti = ralenti;


// --- Paramètres visuels
var bar_width  = 200;
var bar_height = 20;
var padding = 20;

// --- Positions bas droite
var scr_w = display_get_gui_width();
var scr_h = display_get_gui_height();

var _x = scr_w - bar_width - padding;
var _y = scr_h - (bar_height * 20 + 30) - padding; // deux barres + espace

//--------------------------------------
// BARRE DE HP FILS
//--------------------------------------
draw_set_colour(c_black);
draw_rectangle(_x - 2, _y - 2, _x + bar_width + 2, _y + bar_height + 2, false); // bordure

var hp_ratio = _ralenti /  max_ralenti ;
draw_set_colour(c_purple);
draw_rectangle(_x, _y, _x + (bar_width * hp_ratio), _y + bar_height, false);

draw_set_colour(c_white);
draw_text(_x, _y - 20, "Ralentit Barre");