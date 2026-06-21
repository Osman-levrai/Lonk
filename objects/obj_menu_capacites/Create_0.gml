event_inherited();
pause_le_jeu = false;
nav_axes     = "vertical";
creature = noone
// Les boutons sont créés dynamiquement dans refresh_boutons()
// car on ne connaît pas encore les capacités au moment du Create

function refresh_boutons() {
    for (var i = 0; i < array_length(boutons); i++) {
        instance_destroy(boutons[i]);
    }
    boutons = [];
    index   = 0;

    var gw = display_get_gui_width();
    var col_cx   = (12 + gw / 2 - 8) * 0.5;
    var y_stats  = 130;
    var pas_stat = 28;
    var y_liste  = y_stats + pas_stat * 7 + 38;
    var pas_btn  = 52;

    gui_x = col_cx;
    gui_y = y_liste;

    // Détermine qui agit : créature ou dresseur
    var etape        = obj_combat.sequence[obj_combat.sequence_index];
    var est_dresseur = (etape == "dresseur");
    var equipe_active = (obj_combat.tour_actuel == "joueur")
        ? obj_combat.equipe_joueur
        : obj_combat.equipe_ennemi;

    if (est_dresseur) {
        creature = (obj_combat.tour_actuel == "joueur")
            ? obj_combat.dresseur_joueur
            : obj_combat.dresseur_ennemie;
    } else {
        var idx = get_creature_index(etape);
        creature = combat_get_creature(obj_combat.tour_actuel, idx);
    }

    if (!instance_exists(creature)) {
        activer_sous_menu();
        exit;
    }

    var nb = array_length(creature.move_pool_act);

    for (var i = 0; i < nb; i++) {
        var move = creature.move_pool_act[i];
        var b = instance_create_layer(0, 0, "Instances", bouton_parent);
        b.sprite_index    = spr_rpg_proto_menu;
        b.sprite_initial  = spr_rpg_proto_menu;
        b.sprite_hover    = spr_rpg_proto_menu_hover;
        b.sprite_selected = spr_rpg_proto_menu_clicked;
        b.texte    = move.nom;
        b.x_offset = 0;
        b.y_offset = i * pas_btn;
        array_push(boutons, b);
    }

    var b_retour = instance_create_layer(0, 0, "Instances", bouton_parent);
    b_retour.sprite_index    = spr_rpg_proto_menu;
    b_retour.sprite_initial  = spr_rpg_proto_menu;
    b_retour.sprite_hover    = spr_rpg_proto_menu_hover;
    b_retour.sprite_selected = spr_rpg_proto_menu_clicked;
    b_retour.texte    = { fr: "< Retour", eng: "< Back", jap: "もどる" };
    b_retour.x_offset = 0;
    b_retour.y_offset = nb * pas_btn + 16;
    array_push(boutons, b_retour);

    reset_boutons_sprites();
    activer_sous_menu();
}
// get_creature_index est défini dans scr_combat_utils
actif = false;
