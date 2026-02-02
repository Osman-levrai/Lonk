/// @description Génération & Config SÉCURISÉE

// === CONFIGURATION ===
sprites_list = [spr_feuille1 ,spr_feuille4, spr_feuille3, spr_feuille2, spr_feuille5, spr_feuille6, spr_feuille7, spr_feuille8]; // Vérifie tes noms de sprites ici !

// === CORRECTION TAILLE (ANTI-BUG 0x0) ===
var _w = sprite_width;
var _h = sprite_height;

// Si pas de sprite, on utilise l'échelle x 100 pixels par défaut
if (_w == 0) _w = image_xscale * 100;
if (_h == 0) _h = image_yscale * 100;

// === GENERATION ===
var _area = _w * _h;
var _count = (_area / 10000) * (density * 50);

repeat(_count) {
    // Choix Sprite
    var _spr = sprites_list[irandom(array_length(sprites_list)-1)];
    
    // Création de l'objet réel
    var _inst = instance_create_layer(x + random(_w), y + random(_h), "Instances", obj_feuille);
    
    // Injection des paramètres
    with (_inst) {
        sprite_index = _spr;
        // Radius auto
        radius = (sprite_get_width(_spr) + sprite_get_height(_spr)) / 4;
        
        // Randomisation taille/couleur si tu veux
        image_xscale = random_range(0.8, 1.1);
        image_yscale = image_xscale;
    }
}

// On cache le spawner lui-même
visible = false;

// Timer pour l'optimisation (ne pas faire à chaque frame)
alarm[0] = 1;

show_debug_message("--- DEBUG FEUILLES ---");
show_debug_message("Largeur Zone : " + string(sprite_width));
show_debug_message("Hauteur Zone : " + string(sprite_height));
show_debug_message("Nombre calculé : " + string(_count));
show_debug_message("Objets créés ? " + string(instance_number(obj_feuille)));