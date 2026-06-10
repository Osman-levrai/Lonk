event_inherited();
if (!actif || timer_reset > 0) exit;

var move = move_ref;
if (move == noone) exit;

var confirmer  = InputReleased(INPUT_VERB.ACCEPT);
var retour     = InputReleased(INPUT_VERB.PAUSE);
var nav_gauche = InputReleased(INPUT_VERB.LEFT);
var nav_droite = InputReleased(INPUT_VERB.RIGHT);
var nav_haut   = InputReleased(INPUT_VERB.UP);
var nav_bas    = InputReleased(INPUT_VERB.DOWN);

var gw = display_get_gui_width();
var gh = display_get_gui_height();
var mx = device_mouse_x_to_gui(0);
var my = device_mouse_y_to_gui(0);

// ---------------------------------------------------------------
//  Navigation
// ---------------------------------------------------------------
if (move.range != "all" && move.range != "ennemies") {

    // ---- CLAVIER ----
    if (nav_gauche || nav_droite || nav_haut || nav_bas) {
		show_debug_message("range=" + string(move.range) + " curseur=" + string(curseur_zone));
        // --- Zone : navigation sur les 6 cases fixes, ignores les acteurs ---
        if (move.range == "zone" || move.range == "double_colle") {
            if (nav_gauche) curseur_zone = max(curseur_zone - 1, 0);
            if (nav_droite) curseur_zone = min(curseur_zone + 1, 5);
            // haut/bas : saute d'un camp à l'autre (même colonne relative)
            if (nav_haut || nav_bas) {
                if (curseur_zone <= 2) curseur_zone = curseur_zone + 3;
                else                   curseur_zone = curseur_zone - 3;
            }
            sous_index = 0;

        // --- Autres ranges : navigation sur les acteurs présents ---
        } else {
            var acteurs_terrain = get_tous_acteurs();

            // Swap visuel : G→C→D par ligne
            var tmp;
            tmp = acteurs_terrain[1]; acteurs_terrain[1] = acteurs_terrain[2]; acteurs_terrain[2] = tmp;
            tmp = acteurs_terrain[4]; acteurs_terrain[4] = acteurs_terrain[5]; acteurs_terrain[5] = tmp;

            // Gauche/droite : change de camp (±3)
            if (nav_gauche) index_actuel = max(index_actuel - 3, 0);
            if (nav_droite) index_actuel = min(index_actuel + 3, 5);

            // Haut/bas : reste dans le même camp
            if (nav_haut) index_actuel = (index_actuel <= 2)
                ? max(index_actuel - 1, 0)
                : max(index_actuel - 1, 3);
            if (nav_bas) index_actuel = (index_actuel <= 2)
                ? min(index_actuel + 1, 2)
                : min(index_actuel + 1, 5);

            // Applique curseur_zone et sous_index depuis l'acteur ciblé
            var info = acteurs_terrain[index_actuel];
            curseur_zone = info.case_;
            sous_index   = info.slot;
        }
    }

    // ---- SOURIS ----
    else if (cooldown_switch_timer <= 0) {

        // Zone/double_colle : survol des colonnes écran
        if (move.range == "zone" || move.range == "double_colle") {
            for (var c = 0; c < 6; c++) {
                var pos_c = get_pos_terrain_case(c, 1, gw, gh);
                if (point_in_rectangle(mx, my, pos_c.x - 50, 0, pos_c.x + 50, gh)) {
                    curseur_zone = c;
                    sous_index   = 0;
                    if (mouse_check_button_pressed(mb_left)) confirmer = true;
                }
            }

        // Autres ranges : survol des sprites
        } else {
            var acteurs_terrain = get_tous_acteurs();
            for (var i = 0; i < array_length(acteurs_terrain); i++) {
                var info = acteurs_terrain[i];
                if (info.acteur == noone) continue;

                var pos = get_pos_terrain_case(info.case_, info.slot, gw, gh);
                var hw  = sprite_get_width(info.acteur.sprite_index)  * abs(info.acteur.image_xscale) * 0.5;
                var hh  = sprite_get_height(info.acteur.sprite_index) * abs(info.acteur.image_yscale) * 0.5;

                if (point_in_rectangle(mx, my, pos.x - hw, pos.y - hh, pos.x + hw, pos.y + hh)) {
                    if (curseur_zone != info.case_) {
                        curseur_zone = info.case_;
                        sous_index   = 0;
                    }
                    var acteurs_case = get_acteurs_sur_case(info.case_);
                    for (var j = 0; j < array_length(acteurs_case); j++) {
                        if (acteurs_case[j] == info.acteur) {
                            sous_index = j;
                            break;
                        }
                    }
                    if (mouse_check_button_pressed(mb_left)) confirmer = true;
                }
            }
            sous_index = clamp(sous_index, 0, max(0, array_length(get_acteurs_sur_case(curseur_zone)) - 1));
            if (mouse_check_button_pressed(mb_left)) confirmer = true;
        }
    } else {
        cooldown_switch_timer--;
    }
}

// ---------------------------------------------------------------
//  Retour
// ---------------------------------------------------------------
if (retour || mouse_check_button_pressed(mb_right)) {
    actif   = false;
    visible = false;
    obj_combat.activer();
    exit;
}

// ---------------------------------------------------------------
//  Confirmation
// ---------------------------------------------------------------
if (confirmer) {
    var acteur_actuel_ref = get_acteur_actuel().acteur;

    switch (move.range) {

        case "all":
            var cibles_all = [];
            var nb_j = min(obj_combat.nb_actives, array_length(obj_combat.equipe_joueur.creatures));
            var nb_e = min(obj_combat.nb_actives, array_length(obj_combat.equipe_ennemi.creatures));
            for (var i = 0; i < nb_j; i++) array_push(cibles_all, obj_combat.equipe_joueur.creatures[i]);
            for (var i = 0; i < nb_e; i++) array_push(cibles_all, obj_combat.equipe_ennemi.creatures[i]);
            array_push(cibles_all, obj_combat.dresseur_joueur);
            array_push(cibles_all, obj_combat.dresseur_ennemie);
            obj_combat.confirmer_action("capacite", { move: move, cibles: cibles_all });
            actif = false; visible = false;
            break;

        case "ennemies":
            var eq_adv = (obj_combat.tour_actuel == "joueur") ? obj_combat.equipe_ennemi : obj_combat.equipe_joueur;
            var dr_adv = (obj_combat.tour_actuel == "joueur") ? obj_combat.dresseur_ennemie : obj_combat.dresseur_joueur;
            var cibles_ennemies = [];
            var nb_adv = min(obj_combat.nb_actives, array_length(eq_adv.creatures));
            for (var i = 0; i < nb_adv; i++) array_push(cibles_ennemies, eq_adv.creatures[i]);
            array_push(cibles_ennemies, dr_adv);
            obj_combat.confirmer_action("capacite", { move: move, cibles: cibles_ennemies });
            actif = false; visible = false;
            break;

        case "solo":
            var acteurs_solo = get_acteurs_sur_case(curseur_zone);
            if (array_length(acteurs_solo) == 0) break;
            sous_index = clamp(sous_index, 0, array_length(acteurs_solo) - 1);
            var acteur_solo = acteurs_solo[sous_index];
            if (!peut_se_cibler_soi(move, acteur_actuel_ref, acteur_solo)) break;
            obj_combat.confirmer_action("capacite", { move: move, cibles: [acteur_solo] });
            actif = false; visible = false;
            break;

        case "double":
            var acteurs_double = get_acteurs_sur_case(curseur_zone);
            if (array_length(acteurs_double) == 0) break;
            sous_index = clamp(sous_index, 0, array_length(acteurs_double) - 1);
            var acteur_double = acteurs_double[sous_index];
            if (!peut_se_cibler_soi(move, acteur_actuel_ref, acteur_double)) break;
            var deja = false;
            for (var i = 0; i < array_length(cibles_selectionnees); i++) {
                if (cibles_selectionnees[i] == acteur_double) { deja = true; break; }
            }
            if (!deja) array_push(cibles_selectionnees, acteur_double);
            if (array_length(cibles_selectionnees) >= 2) {
                obj_combat.confirmer_action("capacite", { move: move, cibles: cibles_selectionnees });
                actif = false; visible = false;
            }
            break;

        case "double_colle":
            var cibles_radius = get_acteurs_en_radius(curseur_zone, move.radius);
            var cibles_filtrees = [];
            for (var i = 0; i < array_length(cibles_radius); i++) {
                if (peut_se_cibler_soi(move, acteur_actuel_ref, cibles_radius[i]))
                    array_push(cibles_filtrees, cibles_radius[i]);
            }
            // Confirme même si la zone est vide — le move s'applique quand même
            obj_combat.confirmer_action("capacite", { move: move, cibles: cibles_filtrees });
            actif = false; visible = false;
            break;

        case "zone":
            var cibles_zone = get_acteurs_en_case(curseur_zone);
            var cibles_filtrees_zone = [];
            for (var i = 0; i < array_length(cibles_zone); i++) {
                if (peut_se_cibler_soi(move, acteur_actuel_ref, cibles_zone[i]))
                    array_push(cibles_filtrees_zone, cibles_zone[i]);
            }
            // Confirme même si la zone est vide
            obj_combat.confirmer_action("capacite", { move: move, cibles: cibles_filtrees_zone });
            actif = false; visible = false;
            break;
    }
}