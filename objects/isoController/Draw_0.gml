// Événement Draw (Dessiner)

// 1. CLEAR L'ÉCRAN
// Toujours la première chose dans l'événement Draw pour éviter les artefacts.
draw_clear_alpha(c_black, 0); // Efface l'écran avec une couleur transparente (pour le Room Background)


// S'assurer que le tilemap_id est valide
if (tilemap_id == -1) exit;

// Parcours des tuiles :
// Le tri en profondeur est assuré en dessinant de haut en bas (ty faible à ty élevé)
for (var ty = 0; ty < map_h; ty++) {
    for (var tx = 0; tx < map_w; tx++) {
        
        // 1. Récupération des données de la tuile
        var tiledata = tilemap_get(tilemap_id, tx, ty);
        var tile_index = tiledata & tile_index_mask;

        // Si la tuile est vide (index 0)
        if (tile_index == 0) continue; 
        
        // 2. Conversion → coordonnées isométriques (x, y de la Room)
        // La formule isométrique standard (Diamond/Staggered) :
        var iso_x = (tx - ty) * (iso_w / 2) + cam_x ;
        var iso_y = (tx + ty) * (iso_h / 2) + cam_y ; // Retrait de l'ajustement (- (iso_h / 2))

        // IMPORTANT : Si le point d'origine du sprite isométrique est défini
        // au MILIEU-BAS, l'ajustement de la hauteur n'est plus nécessaire.

        // 3. Dessin de la tuile isométrique correspondante
        if (tile_index < sprite_get_number(spr_iso)) {
            // draw_sprite dessine à (iso_x, iso_y) en utilisant l'ORIGINE du sprite.
            draw_sprite(spr_iso, tile_index, iso_x, iso_y);
        } else {
            draw_sprite(spr_iso, 0, iso_x, iso_y);
        }
    }
}
