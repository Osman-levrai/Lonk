draw_set_halign(fa_center);
draw_set_valign(fa_middle);
draw_set_font(fnt_text); // Assure-toi d'avoir une font

// On boucle sur tous les verbes
for (var i = 0; i < array_length(verb_list); i++) {
    
    var _verb_name = verb_list[i];
    var _y_pos = menu_y + (i * line_height);
    
    // Couleur : Jaune si sélectionné, Blanc sinon
    var _color = (i == selection_index) ? c_yellow : c_white;
    var _scale = (i == selection_index) ? 1.2 : 1.0; // Petit effet de zoom
    
    // 1. DESSINER LE NOM DE L'ACTION (Gauche)
    // string_upper met le texte en majuscule (JUMP, ATTACK...)
    draw_text_transformed_color(menu_x - 100, _y_pos, string_upper(_verb_name), _scale, _scale, 0, _color, _color, _color, _color, 1);
    
    // 2. DESSINER L'ICÔNE (Droite)
    
    // Cas Spécial : Si on est en train de modifier CETTE ligne
    if (is_remapping && i == selection_index) {
        // On affiche un texte clignotant ou "..."
        draw_text(menu_x + 100, _y_pos, "Appuyez...");
    } 
    else {
        // --- RÉCUPÉRATION DE L'ICÔNE ---
        
        // A. On récupère le binding (la liaison) actuelle pour ce verbe
        var _binding = input_binding_get(_verb_name);
        
        // B. On détermine le TYPE (Est-ce Clavier ou Manette ?)
        // input_binding_get_kind renvoie une constante (0, 1, 2...)
        var _type = input_binding_get_kind(_binding);
        
        // C. On récupère le NOM interne (ex: "space", "face bottom")
        var _raw_name = input_binding_get_name(_binding);
        
        // D. Choix du Sprite et de l'Image Index
        var _sprite_to_draw = spr_icons_kb; // Par défaut clavier
        var _is_gamepad = false;
        
        // La librairie Input définit les types : 0=NONE, 1=KEYBOARD, 2=MOUSE, 3=GAMEPAD (vérifie ta version)
        // Mais souvent, on teste juste si c'est un gamepad
        if (_type == INPUT_BINDING_KIND.GAMEPAD) { // Si c'est une manette
            _sprite_to_draw = spr_icons_gp;
            _is_gamepad = true;
        }
        
        // E. Appel à NOTRE script de documentation pour avoir le bon numéro de frame
        var _img_index = scr_get_icon_index(_raw_name, _is_gamepad);
        
        // 3. DESSIN FINAL
        draw_sprite_ext(_sprite_to_draw, _img_index, menu_x + 100, _y_pos, 1, 1, 0, c_white, 1);
        
        // DEBUG : Si tu n'as pas encore fait les sprites, décommente ça pour voir le nom technique :
        // draw_text(menu_x + 150, _y_pos, _raw_name);
    }
}

// Reset draw properties
draw_set_halign(fa_left);
draw_set_valign(fa_top);