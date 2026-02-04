draw_set_halign(fa_center);
draw_set_valign(fa_middle);

// Ta méthode pour savoir si on affiche les icônes manette
var _is_gamepad = InputDeviceIsGamepad(InputPlayerGetDevice());
var _sprite_to_use = _is_gamepad ? spr_icons_gp : spr_icons_kb;

for (var i = 0; i < array_length(verb_list); i++) {
    
    var _verb_enum = verb_list[i]; // ex: INPUT_VERB.ATTACK
    var _verb_name = verb_names[i]; // ex: "ATTAQUE"
    
    var _yy = menu_y + (i * sep);
    var _col = (i == selection) ? c_yellow : c_white;
    
    // 1. Nom du verbe
    draw_text_color(menu_x - 100, _yy, _verb_name, _col, _col, _col, _col, 1);
    
    // 2. Icône
    if (InputDeviceGetRebinding(InputPlayerGetDevice()) && verb_being_mapped == _verb_enum) {
        draw_text(menu_x + 100, _yy, "...");
    } 
    else {
        // --- RECUPERATION ---
        // Je suppose que si tu as InputBindingSetSafe, tu as InputBindingGet ou équivalent
        // Sinon on utilise la fonction native snake_case pour lire
		
        var _binding = InputBindingGet(_is_gamepad, _verb_enum)
        
        var _name = string(_binding)
        var _img = scr_get_icon_index(_name, _is_gamepad);
        
        draw_sprite(_sprite_to_use, _img, menu_x + 100, _yy);
    }
}