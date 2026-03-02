/// @function scr_creer_bouton(_x_off, _y_off, _spr_base, _spr_hover, _spr_select, [_texte], [_pad_x], [_pad_y])
function scr_creer_bouton(_x_off, _y_off, _spr_base, _spr_hover, _spr_select, _texte = "", _pad_x = 0, _pad_y = 0) {
    var _btn = instance_create_layer(0, 0, "Instances", bouton_parent);
    
    // Sprites
    _btn.sprite_index = _spr_base;
    _btn.sprite_initial = _spr_base;
    _btn.sprite_hover = _spr_hover;
    _btn.sprite_selected = _spr_select;
    
    // Position
    _btn.x_offset = _x_off;
    _btn.y_offset = _y_off;
    
    // Texte & Padding (optionnels)
    _btn.texte = _texte;
    _btn.padding_x = _pad_x;
    _btn.padding_y = _pad_y;
    
    return _btn; 
}