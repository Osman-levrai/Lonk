// ===============================
// Step Event — obj_menu_parent
// ===============================
action_validee = false;

if (combat_avertissement_ouvert() && !(instance_exists(obj_combat.menu_avertissement) && id == obj_combat.menu_avertissement.id)) exit;

if (instance_exists(obj_turnBasedController) && obj_turnBasedController.etat_combat == "RETARGET"
&& !(instance_exists(obj_combat) && instance_exists(obj_combat.menu_ciblage) && id == obj_combat.menu_ciblage.id)) exit;

if (instance_exists(obj_combat) && obj_combat.mode_switch_ko
&& !(instance_exists(obj_combat.menu_creatures) && id == obj_combat.menu_creatures.id)) exit;

if (actif && timer_reset <= 0) {

    var taille = array_length(boutons);
    if (taille == 0) exit;

    if (index >= taille) index = -1;

    // Attendre le relâchement après une validation (évite répétition tant que la touche est maintenue)
    if (input_attente_relachement) {
        if (!InputCheck(INPUT_VERB.ACCEPT) && !InputCheck(INPUT_VERB.PAUSE)) {
            input_attente_relachement = false;
        }
    }
    if (mouse_attente_relachement) {
        if (!device_mouse_check_button(0, mb_left)) {
            mouse_attente_relachement = false;
        }
    }

    var nav_bas    = InputPressed(INPUT_VERB.DOWN);
    var nav_haut   = InputPressed(INPUT_VERB.UP);
    var nav_droite = InputPressed(INPUT_VERB.RIGHT);
    var nav_gauche = InputPressed(INPUT_VERB.LEFT);
    var actionner  = InputPressed(INPUT_VERB.ACCEPT) && !input_attente_relachement;

    if (pause_grace > 0) {
        pause_grace--;
    } else if (InputPressed(INPUT_VERB.PAUSE) && !input_attente_relachement) {
        retour_arriere();
    }

    if (entree_bloquee > 0) {
        entree_bloquee--;
        actionner = false;
    }

    // Timer temporaire
    if (temporaire) {
        if (cooldown_timer < cooldown) {
            if (room_speed == roomSpeedDefault) room_speed = roomSpeedDefault / RALENTISSEMENT_CHOIX;
            cooldown_timer++;
        } else {
            visible        = false;
            cooldown_timer = 0;
            timer_reset    = cooldown_reset;
            room_speed     = roomSpeedDefault;
            desactiver_boutons();
            actif = false;
            exit;
        }
    }

    // Navigation clavier — selon nav_axes et position à l'écran
    if (nav_axes == "spatial") {
        if (nav_bas)    { var _n = nav_bouton_plus_proche(0,  1); if (_n != -1) index = _n; }
        else if (nav_haut)   { var _n = nav_bouton_plus_proche(0, -1); if (_n != -1) index = _n; }
        else if (nav_droite) { var _n = nav_bouton_plus_proche(1,  0); if (_n != -1) index = _n; }
        else if (nav_gauche) { var _n = nav_bouton_plus_proche(-1, 0); if (_n != -1) index = _n; }
    } else if (nav_axes == "vertical") {
        if (nav_bas)  index = (index == -1) ? 0 : (index + 1) mod taille;
        else if (nav_haut) index = (index == -1) ? taille - 1 : (index - 1 + taille) mod taille;
    } else if (nav_axes == "horizontal") {
        if (nav_droite) index = (index == -1) ? 0 : (index + 1) mod taille;
        else if (nav_gauche) index = (index == -1) ? taille - 1 : (index - 1 + taille) mod taille;
    } else {
        var avancer = nav_droite || nav_bas;
        var reculer = nav_gauche || nav_haut;
        if (avancer) index = (index == -1) ? 0 : (index + 1) mod taille;
        else if (reculer) index = (index == -1) ? taille - 1 : (index - 1 + taille) mod taille;
    }

    // Souris : survol à chaque frame (pas seulement quand la souris bouge).
    // Le rectangle est le même que le dessin (bouton_rect). Voir docs/15-points-action-read.md.
    var mx = device_mouse_x_to_gui(0);
    var my = device_mouse_y_to_gui(0);
    var souris_bouge = (point_distance(mx, my, mouse_last_x, mouse_last_y) > 2);
    var souris_clique = mouse_check_button_pressed(mb_left);
    var _souris_racine = (object_index != obj_combat)
        && variable_global_exists("combat_souris_sur_racine")
        && global.combat_souris_sur_racine;

    if (!_souris_racine) {
        var _hit = bouton_sous_souris(mx, my);
        if (_hit != -1) {
            index = _hit;
            navigation_souris = true;
            if (souris_clique && !input_attente_relachement && !mouse_attente_relachement && entree_bloquee <= 0) {
                actionner = true;
            }
        } else if (navigation_souris && souris_bouge) {
            index = -1;
        }
    }

    mouse_last_x = mx;
    mouse_last_y = my;
    initier = false;

    if (actionner && index != -1 && index < taille) {
        action_validee = true;
        input_attente_relachement = true;
    }

} else if (timer_reset > 0) {
    timer_reset--;
}
