draw_set_halign(fa_center);
draw_set_valign(fa_middle);

var _is_gamepad = InputPlayerUsingGamepad(player_index); 
var _sprite_to_use = _is_gamepad ? spr_icon_gamepad : spr_icon_keyboard;

for (var i = 0; i < array_length(verb_list); i++) 
{
    var _verb = verb_list[i];
    var _yy = menu_y + (i * sep);
    var _col = (i == selection) ? c_yellow : c_white;
    
    draw_text_color(menu_x - 100, _yy, string_upper(_verb), _col, _col, _col, _col, 1);
    
    if (InputBindingScanIsActive() && verb_being_mapped == _verb) 
    {
        draw_text_color(menu_x + 100, _yy, "...", c_red, c_red, c_red, c_red, 1);
    } 
    else 
    {
        // Signature : InputBindingGet(verb, [player_index], [alternate])
        var _binding = InputBindingGet(_verb, player_index, false);
        
        if (_binding != undefined)
        {
            // Récupère le nom technique de la touche/bouton
            var _name = InputBindingGetName(_binding);
            var _img = scr_get_icon_frame(_name, _is_gamepad);
            
            draw_sprite(_sprite_to_use, _img, menu_x + 100, _yy);
        }
    }
}