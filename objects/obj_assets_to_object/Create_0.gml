// --- CONFIGURATION ---
var nom_layer_asset = "Assets_Decor"; // Le nom de ton calque dans l'éditeur
var obj_remplacement = obj_depth_element; // L'objet vide créé à l'étape 1

// 1. On vérifie si le calque existe
if (layer_exists(nom_layer_asset)) {
    
    var lay_id = layer_get_id(nom_layer_asset);
    
    // 2. On récupère TOUS les éléments sur ce calque (Tableau)
    var elements = layer_get_all_elements(lay_id);
    
    // 3. On boucle sur chaque élément
    for (var i = 0; i < array_length(elements); i++) {
        
        var el = elements[i];
        
        // On vérifie que c'est bien un Sprite (et pas autre chose)
        if (layer_get_element_type(el) == layerelement_type_sprite) {
            
            // --- RECUPERATION DES DONNEES VISUELLES ---
            // On copie exactement ce que tu as fait dans l'éditeur
            var _spr = layer_sprite_get_sprite(el);
            var _x = layer_sprite_get_x(el);
            var _y = layer_sprite_get_y(el);
            var _ang = layer_sprite_get_angle(el);
            var _xscale = layer_sprite_get_xscale(el);
            var _yscale = layer_sprite_get_yscale(el);
            var _col = layer_sprite_get_blend(el);
            var _alpha = layer_sprite_get_alpha(el);
            
            // --- TRANSFORMATION EN OBJET ---
            // On crée l'objet au même endroit, sur le calque "Instances"
            var inst = instance_create_layer(_x, _y, "Instances", obj_env);
            
            // On lui applique les propriétés visuelles
            inst.sprite_index = _spr;
            inst.image_angle = _ang;
            inst.image_xscale = _xscale;
            inst.image_yscale = _yscale;
            inst.image_blend = _col;
            inst.image_alpha = _alpha;
            
            // IMPORTANT : On recalcule le depth immédiatement
            // (Car l'objet vient d'être créé, il doit savoir où il est)
            with (inst) {
                depth = -bbox_bottom;
            }
            
            // --- NETTOYAGE ---
            // On supprime l'image "morte" du calque asset pour ne pas l'avoir en double
            layer_sprite_destroy(el);
        }
    }
}