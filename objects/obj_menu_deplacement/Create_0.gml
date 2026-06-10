event_inherited();
pause_le_jeu = false;

gui_x = display_get_gui_width()  / 2;
gui_y = display_get_gui_height() / 1.1;

actif = false;
desactiver_boutons();

function refresh_deplacement() {
    for (var i = 0; i < array_length(boutons); i++) {
        instance_destroy(boutons[i]);
    }
    boutons = [];
    index   = 0;

    var acteur_info   = get_acteur_actuel();
    var possibles     = get_cases_deplacements_possibles(acteur_info.case_ );
    var labels_cases  = ["G Soi", "C Soi", "D Soi", "G Ennemi", "C Ennemi", "D Ennemi"];
    var nb            = array_length(possibles);

    for (var i = 0; i < nb; i++) {
        var b = instance_create_layer(0, 0, "Instances", bouton_parent);
        b.sprite_index    = spr_rpg_proto_menu;
        b.sprite_initial  = spr_rpg_proto_menu;
        b.sprite_hover    = spr_rpg_proto_menu_hover;
        b.sprite_selected = spr_rpg_proto_menu_clicked;
        b.texte    = labels_cases[possibles[i]];
        b.x_offset = (i - nb / 2) * 110;
        b.y_offset = 0;
        array_push(boutons, b);
    }

    // Bouton retour
    var b_retour = instance_create_layer(0, 0, "Instances", bouton_parent);
    b_retour.sprite_index    = spr_rpg_proto_menu;
    b_retour.sprite_initial  = spr_rpg_proto_menu;
    b_retour.sprite_hover    = spr_rpg_proto_menu_hover;
    b_retour.sprite_selected = spr_rpg_proto_menu_clicked;
    b_retour.texte    = { fr: "< Retour", eng: "< Back", jap: "もどる" };
    b_retour.x_offset = 0;
    b_retour.y_offset = 60;
    array_push(boutons, b_retour);

    activer();
}