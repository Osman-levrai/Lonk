// --- Récupération du premier tilemap de la room ---


tilemap_id = layer_tilemap_get_id("Tiles_1");
// Sprite isométrique
spr_iso = sprite;

// Taille des tuiles du tilemap 2D
tile_w = tilemap_get_tile_width(tilemap_id);
tile_h = tilemap_get_tile_height(tilemap_id);

// Taille des tuiles isométriques (une frame du sprite)
iso_w = sprite_get_width(spr_iso);
show_message(sprite_get_width(spr_iso));
show_message(sprite_get_height(spr_iso));
iso_h = 16;

// Dimensions de la map
map_w = tilemap_get_width(tilemap_id);
map_h = tilemap_get_height(tilemap_id);

// Caméra centrée
cam_x = display_get_width() / 2 - (map_w * iso_w / 4);
cam_y = display_get_height() / 4;



// Vitesse caméra
cam_speed = 8;

// Initialisation du temps pour l'effet de wobble
wobble_time = 0; 

// Paramètres de l'onde :
wobble_speed = 0.1;     // Contrôle la vitesse du mouvement de l'onde (plus grand = plus rapide)
wobble_amplitude = 12;  // Amplitude maximale en pixels (hauteur du déplacement)
wobble_frequency = 0.4; // Contrôle la 'longueur d'onde' (plus petit = plus de tuiles bougent ensemble)
