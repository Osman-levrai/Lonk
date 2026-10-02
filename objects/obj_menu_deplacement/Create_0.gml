// Ancien sous-menu. L'UI active est scr_combat_menu (docs/15-points-action-read.md).
event_inherited();
pause_le_jeu = false;
nav_axes     = "spatial";

gui_x = 0;
gui_y = 0;

actif = false;
desactiver_boutons();

function refresh_deplacement() {
    for (var i = 0; i < array_length(boutons); i++) {
        instance_destroy(boutons[i]);
    }
    boutons = [];
    index   = 0;

    var gw = display_get_gui_width();
    var gh = display_get_gui_height();

    var acteur_info   = get_acteur_actuel();
    var possibles     = get_cases_deplacements_possibles(acteur_info.case_ );
    var labels_cases  = ["G Soi", "C Soi", "D Soi", "G Ennemi", "C Ennemi", "D Ennemi"];
    var nb            = array_length(possibles);
    var slot_acteur   = acteur_info.slot;

    for (var i = 0; i < nb; i++) {
        var pos = get_pos_terrain_case(possibles[i], slot_acteur, gw, gh);
        var b = instance_create_layer(0, 0, "Instances", bouton_parent);
        b.sprite_index    = spr_rpg_proto_menu;
        b.sprite_initial  = spr_rpg_proto_menu;
        b.sprite_hover    = spr_rpg_proto_menu_hover;
        b.sprite_selected = spr_rpg_proto_menu_clicked;
        b.texte    = labels_cases[possibles[i]];
        b.x_offset = pos.x;
        b.y_offset = pos.y + 40;
        array_push(boutons, b);
    }

    var b_retour = instance_create_layer(0, 0, "Instances", bouton_parent);
    b_retour.sprite_index    = spr_rpg_proto_menu;
    b_retour.sprite_initial  = spr_rpg_proto_menu;
    b_retour.sprite_hover    = spr_rpg_proto_menu_hover;
    b_retour.sprite_selected = spr_rpg_proto_menu_clicked;
    b_retour.texte    = { fr: "< Retour", eng: "< Back", jap: "もどる" };
    b_retour.x_offset = gw / 2;
    b_retour.y_offset = gh - 70;
    b_retour.is_back  = true;
    array_push(boutons, b_retour);

    reset_boutons_sprites();
    activer_sous_menu();
}