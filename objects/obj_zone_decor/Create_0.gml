// obj_zone_decor — sprite de décor overworld (sans collision), spawn via zones.json → sprites[]

sprite_nom = "";
scale_x = 1;
scale_y = 1;

appliquer = function(_def) {
    sprite_nom = _def.sprite;
    scale_x = variable_struct_exists(_def, "scale_x") ? _def.scale_x : 1;
    scale_y = variable_struct_exists(_def, "scale_y") ? _def.scale_y : 1;
    var _spr = asset_get_index(sprite_nom);
    if (_spr != -1) sprite_index = _spr;
    image_xscale = scale_x;
    image_yscale = scale_y;
    if (sprite_index != -1) depth = -bbox_bottom;
};
