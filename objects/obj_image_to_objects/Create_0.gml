// --- CONFIGURATION ---
var grid_h = 8;  // Hauteur fine pour un meilleur depth (8 ou 16)
var grid_w = 32; // Largeur standard
var spr = sprite_index

var w = sprite_get_width(spr);
var h = sprite_get_height(spr);

// --- BOUCLE DE DÉCOUPE ---
for (var yy = 0; yy < h; yy += grid_h) {
    for (var xx = 0; xx < w; xx += grid_w) {
        
        // 1. On crée le morceau
        var inst = instance_create_layer(x + xx, y + yy, layer, obj_segment);
        
        // 2. On lui donne ses infos
        inst.my_sprite = spr;
        inst.my_left = xx;
        inst.my_top = yy;
        inst.my_width = grid_w;
        inst.my_height = grid_h;
        
        // 3. OPTIMISATION DEPTH (On le fait UNE seule fois ici)
        // Le depth est basé sur le BAS de ce morceau précis
        inst.depth = -(inst.y + grid_h); 
    }
}

// Une fois fini, le splitter ne sert plus à rien
instance_destroy();