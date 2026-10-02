// Ancien sous-menu. L'UI active est scr_combat_menu (docs/15-points-action-read.md).
event_inherited();
pause_le_jeu = false;
nav_axes     = "horizontal";
actif        = false;

message_avertissement = "";
pending_type          = "";
pending_data          = undefined;
menu_source           = noone;

/// @description Ouvre la confirmation (statut bloquant, etc.)
function ouvrir(_message, _type, _data, _menu_source = noone) {
    message_avertissement = _message;
    pending_type          = _type;
    pending_data          = _data;
    menu_source           = _menu_source;

    if (instance_exists(menu_source)) {
        menu_source.actif   = false;
        menu_source.visible = false;
    }

    for (var i = 0; i < array_length(boutons); i++) {
        instance_destroy(boutons[i]);
    }
    boutons = [];

    var gw = display_get_gui_width();
    var gh = display_get_gui_height();
    gui_x = gw / 2;
    gui_y = gh / 2 + 36;

    var _lbl_non = { fr: "Non", eng: "No", jap: "いいえ" };
    var _lbl_oui = { fr: "Oui", eng: "Yes", jap: "はい" };

    var b_non = instance_create_layer(0, 0, "Instances", bouton_parent);
    b_non.sprite_index    = spr_rpg_proto_menu;
    b_non.sprite_initial  = spr_rpg_proto_menu;
    b_non.sprite_hover    = spr_rpg_proto_menu_hover;
    b_non.sprite_selected = spr_rpg_proto_menu_clicked;
    b_non.texte           = _lbl_non;
    b_non.text_color      = make_color_rgb(255, 180, 180);
    b_non.x_offset        = -90;
    b_non.y_offset        = 0;
    array_push(boutons, b_non);

    var b_oui = instance_create_layer(0, 0, "Instances", bouton_parent);
    b_oui.sprite_index    = spr_rpg_proto_menu;
    b_oui.sprite_initial  = spr_rpg_proto_menu;
    b_oui.sprite_hover    = spr_rpg_proto_menu_hover;
    b_oui.sprite_selected = spr_rpg_proto_menu_clicked;
    b_oui.texte           = _lbl_oui;
    b_oui.text_color      = make_color_rgb(255, 220, 180);
    b_oui.x_offset        = 90;
    b_oui.y_offset        = 0;
    array_push(boutons, b_oui);

    depth = -11000;
    actif   = true;
    visible = true;
    image_alpha = 1;
    timer_reset = 0;
    action_validee = false;
    index = 0;
    initier = true;
    navigation_souris = false;
    entree_bloquee = 0;
    pause_grace = 0;
    input_attente_relachement = InputCheck(INPUT_VERB.ACCEPT);
    mouse_last_x = device_mouse_x_to_gui(0);
    mouse_last_y = device_mouse_y_to_gui(0);
    reset_boutons_sprites();
}

function annuler() {
    actif   = false;
    visible = false;
    depth   = 0;
    if (instance_exists(menu_source)) {
        menu_source.actif   = true;
        menu_source.visible = true;
        menu_source.action_validee = false;
        menu_source.reset_boutons_sprites();
    }
    menu_source = noone;
}

function valider() {
    var _type = pending_type;
    var _data = pending_data;
    var _src  = menu_source;

    actif   = false;
    visible = false;
    depth   = 0;
    menu_source = noone;

    if (instance_exists(_src)) {
        _src.desactiver_boutons();
    }
    if (instance_exists(parent)) {
        parent.confirmer_action(_type, _data, true);
    }
}
