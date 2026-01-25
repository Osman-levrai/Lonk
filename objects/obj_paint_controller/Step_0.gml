// convertir position joueur → grille
var gx = floor(x / tile_size);
var gy = floor(y / tile_size);

// sécurité
if (gx >= 0 && gy >= 0 && gx < obj_paint_controller.grid_w && gy < obj_paint_controller.grid_h)
{
    // check si case peinte
    if (obj_paint_controller.grid[# gx, gy] != -1)
    {
        // 🟢 le joueur est sur de la peinture
        show_debug_message("Joueur dans la peinture");

        // exemple d'effet
        speed = 1;
    }
    else
    {
        // hors peinture
        speed = 3;
    }
}
