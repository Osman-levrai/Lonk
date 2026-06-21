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

    var ancien_index = index;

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

    // Navigation souris
    var mx = device_mouse_x_to_gui(0);
    var my = device_mouse_y_to_gui(0);
    var souris_bouge  = (mx != mouse_last_x || my != mouse_last_y);
    var souris_clique = mouse_check_button_pressed(mb_left);
    var survol_trouve = false;

    if (souris_bouge || souris_clique) {
        if (souris_bouge) navigation_souris = true;
        draw_set_font(fnt_base);

        for (var i = 0; i < taille; i++) {
            var b = boutons[i];

            var texte_resolu = resoudre_texte(b);
            var has_text     = (texte_resolu != "");

            if (variable_instance_exists(b, "font")) draw_set_font(b.font);

            var w_final = 0;
            var h_final = 0;

            if (b.largeur_fixe != -1) {
                w_final = b.largeur_fixe;
            } else if (has_text) {
                w_final = string_width_ext(texte_resolu, b.sep_texte, b.largeur_max_texte) + (b.padding_x * 2);
            } else {
                w_final = sprite_get_width(b.sprite_index);
            }

            if (b.hauteur_fixe != -1) {
                h_final = b.hauteur_fixe;
            } else if (has_text) {
                h_final = string_height_ext(texte_resolu, b.sep_texte, b.largeur_max_texte) + (b.padding_y * 2);
            } else {
                h_final = sprite_get_height(b.sprite_index);
            }

            var b_x = gui_x + b.x_offset;
            var b_y = gui_y + b.y_offset;
            var x1  = b_x - (w_final / 2);
            var y1  = b_y - (h_final / 2);
            var x2  = b_x + (w_final / 2);
            var y2  = b_y + (h_final / 2);

            if (point_in_rectangle(mx, my, x1, y1, x2, y2)) {
                if (index != i) index = i;
                if (souris_clique && !input_attente_relachement && !mouse_attente_relachement && entree_bloquee <= 0) actionner = true;
                survol_trouve = true;
            }
        }

        if (navigation_souris && souris_bouge && !survol_trouve) index = -1;
    }

    mouse_last_x = mx;
    mouse_last_y = my;

    // Mise à jour visuelle des sprites
    if (ancien_index != -1 && ancien_index < taille) {
        if (ancien_index != index || initier) {
            boutons[ancien_index].sprite_index = boutons[ancien_index].sprite_initial;
        }
    }

    if (index != -1 && index < taille && (index != ancien_index || initier)) {
        if (variable_instance_exists(boutons[index], "sprite_hover")
        &&  boutons[index].sprite_hover != noone) {
            boutons[index].sprite_index = boutons[index].sprite_hover;
        }
        initier = false;
    }

    if (actionner && index != -1 && index < taille) {
        action_validee = true;
        input_attente_relachement = true;
    }

} else if (timer_reset > 0) {
    timer_reset--;
}
