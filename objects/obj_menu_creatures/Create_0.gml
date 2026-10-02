// Ancien sous-menu. L'UI active est scr_combat_menu (docs/15-points-action-read.md).
event_inherited();
pause_le_jeu = false;
nav_axes     = "vertical";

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

    var gw = display_get_gui_width();
    var gh = display_get_gui_height();
    var col_cx = (12 + gw / 2 - 8) * 0.5;
    var y_debut = 100;
    var pas_btn = 56;

    gui_x = col_cx;
    gui_y = y_debut;

    var _camp  = obj_combat.tour_actuel;
    var equipe = (_camp == "joueur") ? obj_combat.equipe_joueur : obj_combat.equipe_ennemi;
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
        var actions = (_camp == "joueur") ? obj_combat.actions_joueur : obj_combat.actions_ennemi;
        for (var j = 0; j < array_length(actions); j++) {
            if (actions[j].type_action == "switch" && actions[j].data.in_index == i) {
                is_scheduled = true;
                break;
            }
        }

        // Positionnement selon la section (liste verticale dans le panneau gauche)
        if (i < nb_actives) {
            b.y_offset = i * pas_btn;
            b.image_blend = c_ltgray;
        } else if (is_scheduled) {
            b.y_offset = (nb_actives * pas_btn) + pas_btn + ((i - nb_actives) * pas_btn);
            b.image_blend = c_red;
            b.image_alpha = 0.5;
            b.texte = string(b.texte) + " (Prévu)";
        } else {
            b.y_offset = (nb_actives * pas_btn) + pas_btn + ((i - nb_actives) * pas_btn);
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
    b_retour.y_offset = (nb_actives * pas_btn) + pas_btn + ((nb - nb_actives) * pas_btn) + pas_btn;
    b_retour.is_back  = true; // Pour le Step

    array_push(boutons, b_retour);

    reset_boutons_sprites();
    activer_sous_menu();
}

/// @description Switch forcé : créature active KO, choisir une réserviste vivante.
function refresh_switch_ko(_slot_ko) {
    for (var i = 0; i < array_length(boutons); i++) {
        instance_destroy(boutons[i]);
    }
    boutons = [];
    index   = 0;

    var gw = display_get_gui_width();
    var col_cx = (12 + gw / 2 - 8) * 0.5;
    gui_x = col_cx;
    gui_y = 140;

    var _camp  = obj_combat.tour_actuel;
    var equipe = (_camp == "joueur") ? obj_combat.equipe_joueur : obj_combat.equipe_ennemi;
    var nb_actives = obj_combat.nb_actives;
    var pas_btn = 56;
    var _bi = 0;

    for (var i = nb_actives; i < array_length(equipe.creatures); i++) {
        var creature = equipe.creatures[i];
        if (!combat_acteur_est_vivant(creature)) continue;

        var b = instance_create_layer(0, 0, "Instances", bouton_parent);
        b.sprite_index    = spr_rpg_proto_menu;
        b.sprite_initial  = spr_rpg_proto_menu;
        b.sprite_hover    = spr_rpg_proto_menu_hover;
        b.sprite_selected = spr_rpg_proto_menu_clicked;
        b.texte           = creature.name;
        b.x_offset        = 0;
        b.y_offset        = _bi * pas_btn;
        b.creature_index  = i;
        b.switch_ko_slot  = _slot_ko;
        array_push(boutons, b);
        _bi++;
    }

    reset_boutons_sprites();
    depth = -10000;
    actif   = true;
    visible = true;
    image_alpha = 1;
    timer_reset = 0;
    action_validee = false;
    initier = true;
    navigation_souris = false;
    input_attente_relachement = InputCheck(INPUT_VERB.ACCEPT);
}