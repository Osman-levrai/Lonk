// === DESSIN NORMAL DU SPRITE ===
draw_self();

// === BARRE DE VIE AU-DESSUS ===
var bar_width = 40;            // largeur totale
var bar_height = 5;            // hauteur
var bar_offset_y = sprite_get_bbox_top(sprite_index) - 10; // position au-dessus du sprite

// Position réelle de la barre
var bx1 = x - bar_width / 2;
var bx2 = x + bar_width / 2;
var by1 = y + bar_offset_y;
var by2 = by1 + bar_height;

// Couleur selon la vie restante
var hp_ratio = hp / max_hp;
var col = merge_color(c_red, c_lime, hp_ratio); // passe du rouge au vert

// Contour noir
draw_set_color(c_black);
draw_rectangle(bx1 - 1, by1 - 1, bx2 + 1, by2 + 1, false);

// Fond gris foncé
draw_set_color(make_color_rgb(40, 40, 40));
draw_rectangle(bx1, by1, bx2, by2, false);

// Barre de vie (interne)
draw_set_color(col);
draw_rectangle(bx1, by1, bx1 + (bar_width * hp_ratio), by2, false);