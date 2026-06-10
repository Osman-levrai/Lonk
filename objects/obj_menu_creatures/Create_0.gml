event_inherited();
pause_le_jeu = false;

// Garde en mémoire la créature sur laquelle on a cliqué
// pour savoir laquelle ouvrir dans le sous-menu et le résumé
creature_cible_index = 0;

// Sous-menus créés ici
menu_actions  = instance_create_layer(0, 0, "Instances", obj_menu_actions_creature);
menu_actions.parent = id

actif = false;
desactiver_boutons();

function refresh_boutons() {
    for (var i = 0; i < array_length(boutons); i++) {
        instance_destroy(boutons[i]);
    }
    boutons = [];
    index   = 0;

    gui_x = display_get_gui_width()  / 2;
    gui_y = display_get_gui_height() / 2;

    var equipe = obj_combat.equipe_joueur;
    var nb     = array_length(equipe.creatures);
    var nb_actives = obj_combat.nb_actives;

    for (var i = 0; i < nb; i++) {
        var creature = equipe.creatures[i];
        var b = instance_create_layer(0, 0, "Instances", bouton_parent);
        b.sprite_index    = spr_rpg_proto_menu;
        b.sprite_initial  = spr_rpg_proto_menu;
        b.sprite_hover    = spr_rpg_proto_menu_hover;
        b.sprite_selected = spr_rpg_proto_menu_clicked;

        b.texte    = creature.name;
        b.x_offset = 0;
        b.creature_index = i; // Très important pour le Step

        // Vérifier si elle est déjà prévue pour un switch (scheduled)
        var is_scheduled = false;
        var actions = obj_combat.actions_joueur;
        for (var j = 0; j < array_length(actions); j++) {
            if (actions[j].type_action == "switch" && actions[j].data.in_index == i) {
                is_scheduled = true;
                break;
            }
        }

        // Positionnement intelligent selon la section
        if (i < nb_actives) {
            // Dans la section "SUR LE TERRAIN"
            b.y_offset = -120 + (i * 60);
            b.image_blend = c_ltgray;
        } else if (is_scheduled) {
            // Réservée pour un autre switch ce tour
            b.y_offset = -120 + (nb_actives * 60) + 60 + ((i - nb_actives) * 60);
            b.image_blend = c_red; // Elle devient rouge/indisponible
            b.image_alpha = 0.5;
            b.texte = string(b.texte) + " (Prévu)";
        } else {
            // Dans la section "EN RÉSERVE"
            b.y_offset = -120 + (nb_actives * 60) + 60 + ((i - nb_actives) * 60);
            b.image_blend = c_white;
        }

        array_push(boutons, b);
    }

    // Bouton retour
    var b_retour = instance_create_layer(0, 0, "Instances", bouton_parent);
    b_retour.sprite_index    = spr_rpg_proto_menu;
    b_retour.sprite_initial  = spr_rpg_proto_menu;
    b_retour.sprite_hover    = spr_rpg_proto_menu_hover;
    b_retour.texte    = { fr: "< Retour", eng: "< Back", jap: "もどる" };
    b_retour.x_offset = 0;
    b_retour.y_offset = 220;
    b_retour.is_back  = true; // Pour le Step

    array_push(boutons, b_retour);

    activer();
}