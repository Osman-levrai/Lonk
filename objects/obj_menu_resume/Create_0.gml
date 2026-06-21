event_inherited();
pause_le_jeu  = false;
creature_ref  = noone; // référence directe à l'instance créature

actif = false;
desactiver_boutons();

function ouvrir(_creature) {
    creature_ref = _creature;
    
    for (var i = 0; i < array_length(boutons); i++) {
        instance_destroy(boutons[i]);
    }
    boutons = [];
    index   = 0;

    // Ancrage à gauche — les boutons occupent la moitié gauche de l'écran
    gui_x = display_get_gui_width() / 4;
    gui_y = display_get_gui_height() / 2 + 60;

    var nb_moves = array_length(_creature.move_pool_act);

    for (var i = 0; i < nb_moves; i++) {
        var move = _creature.move_pool_act[i];

        var b = instance_create_layer(0, 0, "Instances", bouton_parent);
        b.sprite_index    = spr_rpg_proto_menu;
        b.sprite_initial  = spr_rpg_proto_menu;
        b.sprite_hover    = spr_rpg_proto_menu_hover;
        b.sprite_selected = spr_rpg_proto_menu_clicked;
        b.texte           = move.nom;
        b.largeur_fixe    = 220; // largeur fixe pour rester dans la moitié gauche
        b.x_offset        = 0;
        b.y_offset        = (i - nb_moves / 2) * 55;

        array_push(boutons, b);
    }

    var b_retour = instance_create_layer(0, 0, "Instances", bouton_parent);
    b_retour.sprite_index    = spr_rpg_proto_menu;
    b_retour.sprite_initial  = spr_rpg_proto_menu;
    b_retour.sprite_hover    = spr_rpg_proto_menu_hover;
    b_retour.sprite_selected = spr_rpg_proto_menu_clicked;
    b_retour.texte           = { fr: "< Retour", eng: "< Back", jap: "もどる" };
    b_retour.largeur_fixe    = 220;
    b_retour.x_offset        = 0;
    b_retour.y_offset        = (nb_moves - nb_moves / 2) * 55 + 50;

    array_push(boutons, b_retour);
    activer_sous_menu();
}