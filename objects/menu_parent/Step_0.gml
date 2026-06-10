// ===============================
// Step Event — obj_menu_parent
// ===============================
action_validee = false;

if (actif && timer_reset <= 0) {

    var taille = array_length(boutons);
    if (taille == 0) exit;

    var avancer   = InputReleased(INPUT_VERB.RIGHT) || InputReleased(INPUT_VERB.DOWN);
    var reculer   = InputReleased(INPUT_VERB.LEFT)  || InputReleased(INPUT_VERB.UP);
    var actionner = InputReleased(INPUT_VERB.ACCEPT);

    // Gestion PAUSE
    if (InputCheck(INPUT_VERB.PAUSE)) {
        quitter()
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

    // Navigation clavier
    if (avancer) {
        index = (index == -1) ? 0 : (index + 1) mod taille;
    } else if (reculer) {
        index = (index == -1) ? taille - 1 : (index - 1 + taille) mod taille;
    }

    // Navigation souris
    var mx = device_mouse_x_to_gui(0);
    var my = device_mouse_y_to_gui(0);
    var souris_bouge  = (mx != mouse_last_x || my != mouse_last_y);
    var souris_clique = mouse_check_button_pressed(mb_left);
    var survol_trouve = false;

    if (souris_bouge || souris_clique) {
        draw_set_font(fnt_base);

        for (var i = 0; i < taille; i++) {
            var b = boutons[i];

            // On résout le texte pour le calcul de hitbox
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

            // Hitbox centrée sur gui_x + offset (origine Middle Center)
            var b_x = gui_x + b.x_offset;
            var b_y = gui_y + b.y_offset;
            var x1  = b_x - (w_final / 2);
            var y1  = b_y - (h_final / 2);
            var x2  = b_x + (w_final / 2);
            var y2  = b_y + (h_final / 2);

            if (point_in_rectangle(mx, my, x1, y1, x2, y2)) {
                if (index != i) index = i;
                if (souris_clique) actionner = true;
                survol_trouve = true;
            }
        }

        if (souris_bouge && !survol_trouve) index = -1;
    }

    mouse_last_x = mx;
    mouse_last_y = my;

    // Mise à jour visuelle des sprites
    if (ancien_index != -1 && ancien_index < taille) {
        if (ancien_index != index || initier) {
            boutons[ancien_index].sprite_index = boutons[ancien_index].sprite_initial;
        }
    }

    if (index != -1 && (index != ancien_index || initier)) {
        if (variable_instance_exists(boutons[index], "sprite_hover")
        &&  boutons[index].sprite_hover != noone) {
            boutons[index].sprite_index = boutons[index].sprite_hover;
        }
        initier = false;
    }

    if (actionner && index != -1) action_validee = true;

} else if (timer_reset > 0) {
    timer_reset--;
}