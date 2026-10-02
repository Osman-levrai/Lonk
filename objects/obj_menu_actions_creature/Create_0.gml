// Ancien sous-menu. L'UI active est scr_combat_menu (docs/15-points-action-read.md).
event_inherited();
pause_le_jeu  = false;
nav_axes      = "vertical";
creature_index = 0;

actif = false;
desactiver_boutons();
menu_resume   = instance_create_layer(0, 0, "Instances", obj_menu_resume);
menu_resume.parent = id

function ouvrir(_creature_index) {
    creature_index = _creature_index;

    // Recrée les boutons à chaque ouverture (propre)
    for (var i = 0; i < array_length(boutons); i++) {
        instance_destroy(boutons[i]);
    }
    boutons = [];
    index   = 0;

    gui_x = (12 + display_get_gui_width() / 2 - 8) * 0.5;
    gui_y = 120;
    var pas_btn = 52;
    var _bi = 0;

    var etape = obj_combat.sequence[obj_combat.sequence_index];
    var est_dresseur = (etape == "dresseur");
    var nb_actives   = obj_combat.nb_actives;
    
    var is_on_field  = (creature_index < nb_actives);
    var is_scheduled = false;
    var actions = obj_combat.actions_joueur;
    for (var j = 0; j < array_length(actions); j++) {
        if (actions[j].type_action == "switch" && actions[j].data.in_index == creature_index) {
            is_scheduled = true;
            break;
        }
    }
    
    // On ne switch que si : pas dresseur, pas sur le terrain, pas déjà prévu
    if (!est_dresseur && !is_on_field && !is_scheduled) {
        var b_switch = instance_create_layer(0, 0, "Instances", bouton_parent);
        b_switch.sprite_index    = spr_rpg_proto_menu;
        b_switch.sprite_initial  = spr_rpg_proto_menu;
        b_switch.sprite_hover    = spr_rpg_proto_menu_hover;
        b_switch.sprite_selected = spr_rpg_proto_menu_clicked;
        b_switch.texte    = { fr: "Switch", eng: "Switch", jap: "交代" };
        b_switch.x_offset = 0;
        b_switch.y_offset = _bi * pas_btn;
        b_switch.action_role = "switch";
        array_push(boutons, b_switch);
        _bi++;
    }

    var b_resume = instance_create_layer(0, 0, "Instances", bouton_parent);
    b_resume.sprite_index    = spr_rpg_proto_menu;
    b_resume.sprite_initial  = spr_rpg_proto_menu;
    b_resume.sprite_hover    = spr_rpg_proto_menu_hover;
    b_resume.sprite_selected = spr_rpg_proto_menu_clicked;
    b_resume.texte    = { fr: "Résumé", eng: "Summary", jap: "まとめ" };
    b_resume.x_offset = 0;
    b_resume.y_offset = _bi * pas_btn;
    b_resume.action_role = "resume";
    array_push(boutons, b_resume);
    _bi++;

    var b_retour = instance_create_layer(0, 0, "Instances", bouton_parent);
    b_retour.sprite_index    = spr_rpg_proto_menu;
    b_retour.sprite_initial  = spr_rpg_proto_menu;
    b_retour.sprite_hover    = spr_rpg_proto_menu_hover;
    b_retour.sprite_selected = spr_rpg_proto_menu_clicked;
    b_retour.texte    = { fr: "< Retour", eng: "< Back", jap: "もどる" };
    b_retour.x_offset = 0;
    b_retour.y_offset = _bi * pas_btn;
    b_retour.action_role = "back";
    array_push(boutons, b_retour);

    activer_sous_menu();
}