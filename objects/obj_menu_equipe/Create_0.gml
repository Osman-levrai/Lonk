event_inherited();
pause_le_jeu = true;
data_init();

gui_x = display_get_gui_width() / 2;
gui_y = display_get_gui_height() / 2;

var _y = -120;

// Dresseur (affiché comme membre de l'équipe OW)
var _did = global.ow_dresseur;
var _dnom = { fr: _did, eng: _did, jap: _did };
if (variable_struct_exists(global.data_dresseurs, _did)) {
    _dnom = global.data_dresseurs[$ _did].nom;
}
var b_dr = instance_create_layer(0, 0, "Instances", bouton_parent);
b_dr.sprite_index    = spr_rpg_proto_menu;
b_dr.sprite_initial  = spr_rpg_proto_menu;
b_dr.sprite_hover    = spr_rpg_proto_menu_hover;
b_dr.sprite_selected = spr_rpg_proto_menu_clicked;
b_dr.texte           = {
    fr:  "★ " + string(variable_struct_exists(_dnom, "fr")  ? _dnom.fr  : _did),
    eng: "★ " + string(variable_struct_exists(_dnom, "eng") ? _dnom.eng : _did),
    jap: "★ " + string(variable_struct_exists(_dnom, "jap") ? _dnom.jap : _did)
};
b_dr.x_offset        = 0;
b_dr.y_offset        = _y;
b_dr.is_info         = true;
b_dr.is_dresseur     = true;
array_push(boutons, b_dr);
_y += 50;

var _equipe = global.ow_equipe;
var _nb = array_length(_equipe);

for (var i = 0; i < _nb; i++) {
    var _cid = _equipe[i];
    var _nom = { fr: _cid, eng: _cid, jap: _cid };
    if (variable_struct_exists(global.data_creatures, _cid)) {
        _nom = global.data_creatures[$ _cid].nom;
    }
    var b = instance_create_layer(0, 0, "Instances", bouton_parent);
    b.sprite_index    = spr_rpg_proto_menu;
    b.sprite_initial  = spr_rpg_proto_menu;
    b.sprite_hover    = spr_rpg_proto_menu_hover;
    b.sprite_selected = spr_rpg_proto_menu_clicked;
    b.texte           = _nom;
    b.x_offset        = 0;
    b.y_offset        = _y;
    b.is_info         = true;
    array_push(boutons, b);
    _y += 50;
}

var b_retour = instance_create_layer(0, 0, "Instances", bouton_parent);
b_retour.sprite_index    = spr_rpg_proto_menu;
b_retour.sprite_initial  = spr_rpg_proto_menu;
b_retour.sprite_hover    = spr_rpg_proto_menu_hover;
b_retour.sprite_selected = spr_rpg_proto_menu_clicked;
b_retour.texte           = { fr: "< Retour", eng: "< Back", jap: "もどる" };
b_retour.x_offset        = 0;
b_retour.y_offset        = _y + 20;
b_retour.is_back         = true;
array_push(boutons, b_retour);

activer();
