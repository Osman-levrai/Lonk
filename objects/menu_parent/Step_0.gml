// ===============================
// Step Event — obj_menu_parent (CORRIGÉ & PRÉCIS)
// ===============================

action_validee = false;

if(actif && timer_reset <= 0){
    
    var taille = array_length(boutons);
    if (taille == 0) exit; 

    // --- A. INPUTS ---
    var avancer = InputReleased(INPUT_VERB.RIGHT) || InputReleased(INPUT_VERB.DOWN);
    var reculer = InputReleased(INPUT_VERB.LEFT) || InputReleased(INPUT_VERB.UP);
    var actionner = InputReleased(INPUT_VERB.ACCEPT);
    
    // Gestion PAUSE
    if (InputCheck(INPUT_VERB.PAUSE)){
        if(parent){
            parent.activer();
            parent.tjrs_visible = false;
            actif = false;
            visible = false; 
            desactiver_boutons();
        } else {
			global.game_paused = false;
            desactiver_boutons();
        }
        exit;
    }

    // Timer Temporaire
    if(temporaire){
        if(cooldown_timer < cooldown){
            if(room_speed == roomSpeedDefault) room_speed = roomSpeedDefault / RALENTISSEMENT_CHOIX;
            cooldown_timer++;
        } else {
            visible = false;
            cooldown_timer = 0;
            timer_reset = cooldown_reset;
            room_speed = roomSpeedDefault;
            desactiver_boutons();
            actif = false;
            exit;
        }
    }

    // Sauvegarde ancien index
    var ancien_index = index;

    // --- B. NAVIGATION CLAVIER (Gère le cas -1) ---
    if (avancer) {
        if (index == -1) index = 0; // Si rien sélectionné, on prend le premier
        else index = (index + 1) % taille; 
    } 
    else if (reculer) {
        if (index == -1) index = taille - 1; // Si rien sélectionné, on prend le dernier
        else index = (index - 1 + taille) % taille;
    }

    // --- C. GESTION SOURIS (HITBOX 100% PRÉCISE) ---
    var mx = device_mouse_x_to_gui(0);
    var my = device_mouse_y_to_gui(0);
    var souris_bouge = (mx != mouse_last_x || my != mouse_last_y);
    var souris_clique = mouse_check_button_pressed(mb_left);

    // Variable pour savoir si on survole quelque chose cette frame
    var survol_trouve = false;

    if (souris_bouge || souris_clique) {
        
        // On applique la font pour avoir la taille EXACTE du texte
        draw_set_font(fnt_base); // IMPORTANT : Mets ici la même font que dans le Draw !
        
        for (var i = 0; i < taille; i++) {
            var b = boutons[i];
            
            // --- CALCUL IDENTIQUE AU DRAW GUI ---
            var w_final = 0;
            var h_final = 0;
            var sprite_w = sprite_get_width(b.sprite_index);
            var sprite_h = sprite_get_height(b.sprite_index);

            var a_du_texte = (variable_instance_exists(b, "texte") && b.texte != "");

            // Largeur
            if (b.largeur_fixe != -1) {
                w_final = b.largeur_fixe;
            } else if (a_du_texte) {
                // Si chaque bouton a sa propre font, on la set ici
                if (variable_instance_exists(b, "font")) draw_set_font(b.font);
                var w_txt = string_width_ext(b.texte, b.sep_texte, b.largeur_max_texte);
                w_final = w_txt + (b.padding_x * 2);
            } else {
                w_final = sprite_w;
            }

            // Hauteur
            if (b.hauteur_fixe != -1) {
                h_final = b.hauteur_fixe;
            } else if (a_du_texte) {
                 if (variable_instance_exists(b, "font")) draw_set_font(b.font);
                var h_txt = string_height_ext(b.texte, b.sep_texte, b.largeur_max_texte);
                h_final = h_txt + (b.padding_y * 2);
            } else {
                h_final = sprite_h;
            }

            // --- CHECK COLLISION ---
            var b_x = x + b.x_offset;
            var b_y = y + b.y_offset;
            
            // On suppose que l'origine du sprite est au CENTRE (Middle Center)
            var x1 = b_x - (w_final / 2);
            var y1 = b_y - (h_final / 2);
            var x2 = b_x + (w_final / 2);
            var y2 = b_y + (h_final / 2);

            if (point_in_rectangle(mx, my, x1, y1, x2, y2)) {
                if (index != i) index = i;
                if (souris_clique) actionner = true;
                survol_trouve = true; // On a trouvé un bouton !
            }
        }
        
        // --- LOGIQUE DE DÉSÉLECTION ---
        // Si la souris a bougé ET qu'on ne survole aucun bouton
        if (souris_bouge && !survol_trouve) {
            index = -1; // -1 = Aucune sélection
        }
    }
    
    mouse_last_x = mx;
    mouse_last_y = my;

    // --- D. MISE À JOUR VISUELLE ---
    // On ne fait ça que si index est valide (différent de -1)
    
    // 1. Reset de l'ancien bouton (si valide)
    if (ancien_index != -1 && ancien_index < taille) {
        if (ancien_index != index || initier) {
             boutons[ancien_index].sprite_index = boutons[ancien_index].sprite_initial;
        }
    }

    // 2. Set du nouveau bouton (si valide)
    if (index != -1 && (index != ancien_index || initier)) {
        if (variable_instance_exists(boutons[index], "sprite_hover") && boutons[index].sprite_hover != noone) {
            boutons[index].sprite_index = boutons[index].sprite_hover;
        }
        initier = false;
    }

    if (actionner && index != -1) action_validee = true;

} else if (timer_reset > 0) {
    timer_reset--;
}