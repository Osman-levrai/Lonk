// Inherit the parent event
event_inherited();
if (global.game_paused) exit;
	
var keyShield = InputCheck(INPUT_VERB.SHIELD)
var keySwitch = keyboard_check(vk_tab);
var dx = mere.x - x;
var dy = mere.y - y;
var dist = point_distance(x, y, mere.x, mere.y);

// === GESTION DES ÉTATS SPÉCIAUX (GRAB / THROW) ===
if(state ==  "GRAB"){
		 // === Création de la hitbox ==
		scr_create_grab(list_grab, x+ last_dir_x * 10,  y+ last_dir_y *10);
		image_index_precedent = image_index;
		if(image_index >= image_number-1){
			state="IDLE";
			sprite_index = sprite_inital;
		}
	}
	if(state ==  "THROW"){
	    var _h_input = InputCheck(INPUT_VERB.RIGHT) - InputCheck(INPUT_VERB.LEFT);
	    var _v_input = InputCheck(INPUT_VERB.DOWN)  - InputCheck(INPUT_VERB.UP);
		sprite_index = sprite_choix_throw;
	    if (_h_input != 0 || _v_input != 0) {
        
	        var _throw_dir = point_direction(0, 0, _h_input, _v_input);
			if(InputReleased(INPUT_VERB.GRAB)){
		        scr_throw(3, 10, 5, _throw_dir,40, attrape);
				attrape = noone;
				vitesse = vitesse_max;
				sprite_index = sprite_initial;
				state = "IDLE";
				alarm[0] = cooldown_grab
				peut_grab = false
			}
	    }
	}

	if(attack_timer>0){attack_timer --;}
if (state == "SLINGSHOT") {
    // On applique le mouvement avec collisions
    move_with_collision(vx, vy);
    
    // Frottement (friction) très fort pour simuler l'élasticité qui se relâche
    vx *= 0.85; 
    vy *= 0.85;
    

    
    // Fin du Slingshot quand on est presque arrêté
    if (abs(vx) < 1 && abs(vy) < 1) {
        vx = 0;
        vy = 0;
        image_angle = 0;
        state = "IDLE";
    }
}
// ============================================================
// 1. JOUEUR ACTUEL
// ============================================================
if(actuel){
	path_end();
	obj_lien.speed_factor = 1
	if(attrape){
		mere.suivre_combo = true;
		state = "THROW";
		attrape.x = x;
		attrape.y = y;
		vitesse = 0;
	}
	// Elastique tirage
	if (state == "IDLE" || state == "WALK") { 
        
        // On récupère les inputs de mouvement
        var _h_input = InputCheck(INPUT_VERB.RIGHT) - InputCheck(INPUT_VERB.LEFT);
        var _v_input = InputCheck(INPUT_VERB.DOWN) - InputCheck(INPUT_VERB.UP);
        var _is_moving = (_h_input != 0 || _v_input != 0);
        
        // On vérifie si la corde est tendue à + de 95% de sa capacité physique
        if (instance_exists(obj_lien)) {
            var _seuil_tension = obj_lien.longueur_max_lien * 0.95;
            
            // Si la corde est tendue ET qu'on essaie encore d'avancer
            if (obj_lien.longueur_corde_actuelle >= _seuil_tension && _is_moving) {
                charge_elastique++;
                
                // --- Effet visuel optionnel (Tremblement) ---
                if (charge_elastique > 15) {
                    x += random_range(-1, 1);
                    y += random_range(-1, 1);
                    // Tu pourrais aussi changer la couleur du sprite pour montrer la tension !
                }
            } 
            // Si on lâche la direction alors qu'on a bien chargé l'élastique !
            else if (!_is_moving && charge_elastique > 20) {
                
                // DÉCLENCHEMENT DU SLINGSHOT
                state = "SLINGSHOT";
                array_push(historique_option, "SLINGSHOT"); // Optionnel pour ton record
                
                // Calcul de la puissance selon la charge
                var _puissance = (min(charge_elastique, charge_elastique_max) / charge_elastique_max) * slingshot_force_max;
                
                // On vise le premier segment de la corde pour contourner les murs proprement !
                var _cible_x, _cible_y;
                if (id == obj_lien.fils) {
                    _cible_x = obj_lien.segments_x[1];
                    _cible_y = obj_lien.segments_y[1];
                } else {
                    _cible_x = obj_lien.segments_x[obj_lien.nb_segments - 1];
                    _cible_y = obj_lien.segments_y[obj_lien.nb_segments - 1];
                }
                
                var _dir = point_direction(x, y, _cible_x, _cible_y);
                vx = lengthdir_x(_puissance, _dir);
                vy = lengthdir_y(_puissance, _dir);
                
                charge_elastique = 0; // On reset
            } 
            // Si on ne tire plus mais qu'on n'a pas lâché au max, on décharge doucement
            else {
                if (charge_elastique > 0) charge_elastique -= 2; 
            }
        }
    }
	//Instruction
	if(InputCheck(INPUT_VERB.INSTRUCTION)){
		path_end();
		mere.instruction.actif = true;
		exit;
	} else{mere.instruction.actif = false;}
	
	// Affichage Viseur / Arme
	if(viseur_activer){
		mon_viseur.update_position();
		mon_viseur.shoot_arme.visible = false;
	} else{mon_viseur.visible = false;mon_viseur.shoot_arme.visible = false;}

	if (dist > distanceMax * 5&& !keyboard_check(change)&& !InputCheck(INPUT_VERB.GRAB)) {
	    x = mere.x - lengthdir_x(distanceMax, point_direction(mere.x, mere.y, x, y));
	    y = mere.y - lengthdir_y(distanceMax, point_direction(mere.x, mere.y, x, y));
	    vx = 0;
	    vy = 0;
	} 
	
	if (keyboard_check_pressed(maman_moov)) {
	    // Si on n'enregistre ni ne rejoue
	    if (!mere.record && !mere.play) {
	        // Commence l'enregistrement
			actuel = false;
	        mere.record = true;
	        mere.temps_ecoule = 0;
			mere.initier_ombre();

	        // On vide les listes
	        ds_list_clear(mere.mouvements_enregistres); 
			ds_list_clear(mere.actions_enregistrees); 
	    } 
	}
	if(!InputReleased(INPUT_VERB.GRAB) && (!mere.record && !mere.play)){
		actuel = true;
	}
	// ============================================================
// 2. MASTER SWITCH (Gère Normal ET Spécial)
// ============================================================
if (!switch_mode && InputCheck(INPUT_VERB.SWITCH) && switch_cooldown <= 0) {
    
    // On regarde si la Mère (qui est inactive) est en combo mode
    // (Note: Si ce code est dans obj_fils, on check 'mere'. Si c'est un code parent, adapte 'mere' par 'other_player')
    var _is_special = false;
    
    if (instance_exists(mere)) {
        if (mere.combo_mode == true) {
            _is_special = true;
        }
    }

    // --- LANCEMENT DE LA FUSÉE ---
    with (obj_lien) {
        if (other.au_debut) {
            fusee_direction = 1;
            fusee_progress = 0;
        } else {
            fusee_direction = -1;
            fusee_progress = nb_segments;
        }
        
        fusee_active = true;
        if (_is_special) {
			objCombat_tactical.temps_combo_timer = objCombat_tactical.temps_combo_max
            fusee_speed = fusee_speed_initial *RALENTISSEMENT_CHOIX/2; 
            other.is_special_switch = true;    
			show_debug_message("SWITCH SPECIAL")
			
        } else {
			show_debug_message("Pas switch")
            fusee_speed = fusee_speed_initial;       
            other.is_special_switch = false;
        }
    }
    
    
    ds_list_clear(mouvements_enregistres);
    ds_list_clear(actions_enregistrees);
    keySwitch = false;
    switch_mode = true;
    
    // On passe en mode Record
    initier_ombre();
    record = true;
    mon_viseur.visible = false;
    combo.index = 0;
    actuel = false;
    
    record_start_x = x;
    record_start_y = y;
    record_origin_x = x;
    record_origin_y = y;
    ds_list_clear(positions_ombre);
}

if (switch_cooldown > 0) { switch_cooldown--; }
	
	//Action faisable si iddle
	if(state == "IDLE"){
		if (InputCheck(INPUT_VERB.ATTACK) && attack_timer <= 0 ) {
		    attack_timer = attack_cooldown;
			state = "ATTACK";
			array_push(historique_option, state);
			image_index = 0;
			
		}
		if (InputCheck(INPUT_VERB.SPECIAL) && attack_timer <= 0 ) {
		    attack_timer = attack_cooldown;
			state = "SPECIAL";
			array_push(historique_option, state);
			image_index = 0;
			
		}
		if (InputReleased(INPUT_VERB.GRAB) && peut_grab) {
			state = "GRAB";
			array_push(historique_option, state);
			image_index = 0;
		    sprite_index = sprite_grab;

		}
		if(keyShield ){
			if(viseur_activer){
				entrain_viser = true;
				mon_viseur.deplacement_viseur()
			}else{
				entrain_viser = false;
				shield_obj.activer_shield();
				if(shield_obj.visible){
					array_push(historique_option, state);
				}
			}
		}else if(viseur_activer){mon_viseur.revenir_position_base(); vitesse = vitesse_max; entrain_viser = false; }
		
		// === DASH SYSTEM ===
		if (!is_dashing) {
			if (dash_cooldown_timer > 0) dash_cooldown_timer--;

			if (InputCheck(INPUT_VERB.DASH)&& dash_cooldown_timer <= 0) {
				show_debug_message("test")
			    is_dashing = true;
			    dash_timer = dash_time;
			    dash_cooldown_timer = dash_cooldown;
			    var dash_dir;
			    dash_dir = point_direction(0, 0, last_dir_x, last_dir_y);
			    vx = lengthdir_x(dash_speed, dash_dir);
			    vy = lengthdir_y(dash_speed, dash_dir);
				array_push(historique_option, "DASH");
			}
		} else {
			dash_timer--;
			move_with_collision(vx, vy)
			if (dash_timer <= 0) {
			    is_dashing = false;
			}
		}
	}
	
	
} else if (!record){
	cooldown_speed_switch_timer = cooldown_speed_switch;
}

// ============================================================
// 2. RECORD MODE
// ============================================================
if (record) {
    
    var px = ombre.x;
    var py = ombre.y;

    // --- Gestion de la vitesse (Ralenti/Accéléré) ---
    if(room_speed != DefaultRoomSpeed){
        if(obj_lien.fusee_speed < obj_lien.fusee_speed_initial * RALENTISSEMENT){
            obj_lien.fusee_speed = obj_lien.fusee_speed_initial * RALENTISSEMENT;
        }
        cooldown_speed_switch_timer -= 1 * RALENTISSEMENT;
        var ombre_vitesse = speedOmbre * RALENTISSEMENT;
        
    } else {
        cooldown_speed_switch_timer --;
        var ombre_vitesse = speedOmbre;
        if(obj_lien.fusee_speed < obj_lien.fusee_speed_initial){
            obj_lien.fusee_speed = obj_lien.fusee_speed_initial;
        }
    }

    if(InputCheck(INPUT_VERB.SWITCH) && cooldown_speed_switch_timer <= 0){
        if(room_speed < 60){
            obj_lien.fusee_speed *= RALENTISSEMENT; 
        } else {
            obj_lien.fusee_speed *= 1.5;
        }
        cooldown_speed_switch_timer = cooldown_speed_switch;
    }

    // --- Inputs de mouvement ---
    ombre.visible = true;
    var _dx = 0;
    var _dy = 0;
    obj_lien.speed_factor = ombre_vitesse / vitesse_max;
	ombre.image_speed = ombre_vitesse/vitesse_max
    
    // --- DETECTION DE L'ACTION EN COURS ---
    _current_action = "NONE";
    if (keyboard_check_pressed(vk_shift)) _current_action = "DASH";
    else if (InputCheck(INPUT_VERB.ATTACK)) _current_action = "ATTACK";
	else if (InputCheck(INPUT_VERB.SPECIAL)) _current_action = "SPECIAL";
    else if (InputReleased(INPUT_VERB.GRAB)&& peut_grab) _current_action = "GRAB";
    if (keyShield){
		if(viseur_activer){
				mon_viseur.deplacement_viseur()
		}else{
			_current_action = "SHIELD"
		}
	}else if(viseur_activer){mon_viseur.revenir_position_base(); vitesse = vitesse_max; entrain_viser = false; }
	

    if(_current_action == "ATTACK" && arme == "attaque"){
        // Logique d'attaque spécifique si besoin
    } else {
        // ============================================================
        // FIX: APPLICATION DE LA TENSION SUR L'OMBRE
        // ============================================================
        var move_x = ombre._dx * ombre_vitesse;
        var move_y = ombre._dy * ombre_vitesse;

        var anchor = (id == obj_lien.fils) ? obj_lien.mere : obj_lien.fils;
        var dist_ombre = point_distance(ombre.x, ombre.y, anchor.x, anchor.y);
        var dist_max = obj_lien.longueur_max_lien; // Récupère la variable du lien
        var dist_activation = dist_max * 0.9;      // Zone de tension (90%)

        if (dist_ombre > dist_activation) {
            var dir_vers_anchor = point_direction(ombre.x, ombre.y, anchor.x, anchor.y);
            var depassement = dist_ombre - dist_activation;
            var force_pull = depassement * 0.2; 
            move_x += lengthdir_x(force_pull, dir_vers_anchor);
            move_y += lengthdir_y(force_pull, dir_vers_anchor);
        }

        move_object_with_collision(ombre, move_x, move_y);
    }

    // --- Enregistrement des données ---
    var rx = ombre.x - record_start_x;
    var ry = ombre.y - record_start_y;
    
    var time_factor = DefaultRoomSpeed / room_speed;
    record_time_accumulator += time_factor;

    while (record_time_accumulator >= 1) {
        ds_list_add(positions_ombre, rx, ry);
        ds_list_add(mouvements_enregistres, ombre._dx, ombre._dy);
        ds_list_add(actions_enregistrees, _current_action);

        temps_ecoule++;
        record_time_accumulator -= 1;
    }
}

// ============================================================
// 3. PARTIE RELECTURE (PLAY) - CORRIGÉE
// ============================================================
else if (play && !actuel ) {
	obj_lien.speed_factor = 1;
	
	// On ne calcule plus 'n' ici. On utilise traj_speed si besoin pour autre chose,
	// mais la synchro se fera avec l'accumulateur.
	traj_speed = vitesse_max / speedOmbre;

    // Tant qu'il reste des mouvements
    if ((temps_ecoule * 2) < ds_list_size(mouvements_enregistres)) {

        // Lire dx dy
        mx = ds_list_find_value(mouvements_enregistres, temps_ecoule * 2) * vitesse_max;
        my = ds_list_find_value(mouvements_enregistres, temps_ecoule * 2 + 1) * vitesse_max;
		
		// Lire l'action
		_action_lue = ds_list_find_value(actions_enregistrees, temps_ecoule);
			
		// --- EXECUTION DE L'ACTION LUE ---
		if(state == "IDLE"){
			if(_action_lue == "ATTACK"){
				attack_timer = attack_cooldown;
				state = "ATTACK";
				image_index = 0;
			}
			else if(_action_lue == "SPECIAL"){
				attack_timer = attack_cooldown;
				state = "SPECIAL";
				image_index = 0;
			}
			else if(_action_lue == "SHIELD"){
				shield_obj.activer_shield();
			}
			else if(_action_lue == "GRAB"){
				state = "GRAB";
				image_index = 0;
				sprite_index = sprite_grab;
			}
			else if(_action_lue == "DASH" && !is_dashing){
				is_dashing = true;
				dash_timer = dash_time;
				var dash_dir = point_direction(0, 0, last_dir_x, last_dir_y);
				vx = lengthdir_x(dash_speed, dash_dir);
				vy = lengthdir_y(dash_speed, dash_dir);
			}
			else{
				// Le fantôme avance
				move_with_collision(mx, my)
				if(mx != 0){
					last_dir_x = mx
				}
				if(my != 0){
					last_dir_y = my
				}
			}
		} else if(arme == "pinceau"){
			move_with_collision(mx, my)
			if(mx != 0){
				last_dir_x = mx
			}
			if(my != 0){
				last_dir_y = my
			}
		}

		// --- NOUVELLE LOGIQUE DE TEMPS (ACCUMULATEUR) ---
		// On ajoute notre vitesse actuelle à l'accumulateur
		play_step_accumulator += vitesse_max;
		
		// Tant qu'on a parcouru assez de "distance" pour valider un enregistrement de l'ombre
		while (play_step_accumulator >= speedOmbre) {
			// On consomme la distance équivalente à une frame de l'ombre
			play_step_accumulator -= speedOmbre;
			// On passe à l'instruction suivante
			temps_ecoule++;
		}

    } else {
		state = "IDLE"
        play = false;
        temps_ecoule = 0;
        play_step_counter = 0;
    }
} 
if(enclumed){
	poid = 10000;
}
else if (!actuel && state != "ATTACK" && hit_timer<=0 && objCombat_tactical.mob_peut_bouger && !play && !record && mode_ia && !combo_mode && !enclumed) {
    
    // 1. DÉFINITION DES CIBLES
    coop_ally = mere;
    coop_target = scr_get_nearest_enemy(150);

    // 2. LOGIQUE DE RECALCUL INTELLIGENT
    // On détermine quelle est la cible prioritaire du mouvement actuel pour vérifier si elle a bougé
    var _dest_x = x;
    var _dest_y = y;
    
    // On devine où l'IA veut aller selon son état
    if (coop_state == "CHASE" || coop_state == "OFFENSIVE") && (coop_target != noone) {
        _dest_x = coop_target.x; _dest_y = coop_target.y;
    } 
    else if (coop_state == "CONTROL" && coop_target != noone) {
        // Pour le control, la cible bouge tout le temps, on force la mise à jour souvent
        _dest_x = coop_target.x; _dest_y = coop_target.y;
    }
    else {
        _dest_x = coop_ally.x; _dest_y = coop_ally.y;
    }

    var _dist_moved = point_distance(last_target_x, last_target_y, _dest_x, _dest_y);
    if (_dist_moved > 32) {
        force_repath = true;
    }


    coop_repath_timer--;
    
    // 3. MISE À JOUR DU CHEMIN (Seulement si nécessaire ou Timer écoulé)
    if (coop_repath_timer <= 0 || force_repath) {
        
        // Reset des triggers
        coop_repath_timer = 10; // On garde un timer court (10 frames = 0.16s)
        force_repath = false;
        
        // Sauvegarde de la position pour la prochaine fois
        last_target_x = _dest_x;
        last_target_y = _dest_y;

        // On ne met à jour la grille QUE quand on calcule le chemin (Gros gain de performance)
        mp_grid_clear_all(grid);
        for(var i = 0; i < array_length(obj_collision_parent); i++){
            mp_grid_add_instances(grid, obj_collision_parent[i], false);
        }
        
        // On indique qu'on est prêt à chercher un chemin
        coop_following = false; 
    }


    // ============================================================
    // A. ÉTAT OFFENSIF (AGRESSIF & RÉACTIF)
    // ============================================================
	if(suivre_combo && instance_exists(mere)) {
    
	    var _valid_target = noone;
	    var _list = ds_list_create();
	    var _nb = collision_circle_list(mere.x, mere.y, 400, obj_ennemie, false, true, _list, true);

	    for (var i = 0; i < _nb; i++) {
	        var _e = _list[| i];
	        if (_e.hit_timer > 0) {
	            _valid_target = _e;
	            break;
	        }
	    }
	    ds_list_destroy(_list);

	    if (_valid_target != noone) {
	        var _dist_mere_ennemi = point_distance(mere.x, mere.y, _valid_target.x, _valid_target.y);
	        var _target_x, _target_y;

	        if (_dist_mere_ennemi > 100) {
	            var _dir_attack = point_direction(mere.x, mere.y, _valid_target.x, _valid_target.y);
	            var _back_x = _valid_target.x + lengthdir_x(40, _dir_attack);
	            var _back_y = _valid_target.y + lengthdir_y(40, _dir_attack);

	            if (!place_meeting(_back_x, _back_y, obj_collision_parent)) {
	                _target_x = _back_x;
	                _target_y = _back_y;
	            } else {
	                _target_x = _valid_target.x;
	                _target_y = _valid_target.y;
	            }
	        } else {
	            _target_x = _valid_target.x;
	            _target_y = _valid_target.y;
	        }

	        if (point_distance(x, y, _target_x, _target_y) < 16) {
	            path_end();
	            var _dir = point_direction(x, y, _valid_target.x, _valid_target.y);
	            last_dir_x = lengthdir_x(1, _dir);
	            last_dir_y = lengthdir_y(1, _dir);

	        } else {
	            if (!coop_following || coop_repath_timer == 10) {
	                if (mp_grid_path(grid, path, x, bbox_bottom - 1, _target_x, _target_y, true)) {
	                    path_start(path, vitesse_max, path_action_stop, false);
	                    coop_following = true;
	                }
	            }
	        }
	    } else{
			suivre_combo = false;
		}
	}
    else if (coop_state == "OFFENSIVE" && coop_target != noone) {
        var dist_enemy = point_distance(x, y, coop_target.x, coop_target.y);
        var range_attack = 40; 

        if (dist_enemy <= range_attack) {
            path_end(); 
            var _dir = point_direction(x, y, coop_target.x, coop_target.y);
            last_dir_x = lengthdir_x(1, _dir);
            last_dir_y = lengthdir_y(1, _dir);

            if (attack_timer <= 0) {
                state = "ATTACK";
                image_index = 0;
                attack_timer = attack_cooldown;
                array_push(historique_option, "ATTACK_AI");
            }
        } 
        else {
            // Si le chemin n'existe pas ou doit être mis à jour
            if (!coop_following || coop_repath_timer == 10) {
                if (mp_grid_path(grid, path, x, bbox_bottom - 1, coop_target.x, coop_target.y, true)) {
                    path_start(path, vitesse_max, path_action_stop, false);
                    coop_following = true;
                }
            }
        }
    }

    // ============================================================
    // B. & C. INTELLIGENCE TACTIQUE (CONTROL & FLEE AVANCÉS)
    // ============================================================
    else if ((coop_state == "CONTROL" || coop_state == "FLEE") && coop_target != noone) {
        
        // --- 1. DÉTECTION DE TOUS LES ENNEMIS ---
        // On récupère tous les ennemis dans un rayon de 250 pixels (Zone de danger)
        var _enemies_list = ds_list_create();
        var _count = collision_circle_list(x, y, 250, obj_ennemie, false, true, _enemies_list, false);
        
        // Paramètres selon le mode
        var _ideal_dist = 120;
        var _best_score = -999999;
        var _best_x = x;
        var _best_y = y;
        var _found_spot = false;

        // --- 2. ANALYSE DES POINTS CANDIDATS ---
        // On teste 8 directions autour de soi + sa position actuelle (9 points total)
        for (var i = 0; i < 9; i++) {
            
            var _test_x, _test_y;
            
            // i=0 est notre position actuelle (rester sur place est une option !)
            if (i == 0) {
                _test_x = x;
                _test_y = y;
            } else {
                // Les 8 autres sont autour, à une courte distance (ex: 60px) pour se repositionner
                var _angle = (i - 1) * 45; 
                _test_x = x + lengthdir_x(60, _angle);
                _test_y = y + lengthdir_y(60, _angle);
            }

            // --- A. CRITÈRE ÉLIMINATOIRE : MUR ---
            // Si le point est dans un mur, score nul, on passe au suivant
            if (place_meeting(_test_x, _test_y, obj_collision_parent)) {
                continue; 
            }

            // --- B. CALCUL DU SCORE ---
            var _current_score = 0;

            // -- Gestion des ennemis (Le plus important) --
            if (_count > 0) {
                var _dist_min_enemy = 10000;
                
                // On boucle sur TOUS les ennemis proches pour voir si ce point est sûr
                for (var k = 0; k < _count; k++) {
                    var _enn = _enemies_list[| k];
                    // Si l'ennemi est mort ou pas une menace immédiate, on l'ignore (optionnel)
                    if (!instance_exists(_enn)) continue; 
                    
                    var _d = point_distance(_test_x, _test_y, _enn.x, _enn.y);
                    if (_d < _dist_min_enemy) _dist_min_enemy = _d;
                }
                
                // Plus on est loin de l'ennemi le plus proche, mieux c'est
                // On met un poids énorme là-dessus pour la survie
                _current_score += _dist_min_enemy * 2; 
            }

            // -- Logique Spécifique au Mode --
            
            if (coop_state == "CONTROL") {
                // On veut être à ~120px de la cible principale
                var _dist_to_target = point_distance(_test_x, _test_y, coop_target.x, coop_target.y);
                var _diff = abs(_dist_to_target - _ideal_dist);
                
                // Plus la différence est petite (proche de 120), plus le score est haut
                // On soustrait la différence (pénalité)
                _current_score -= _diff * 3; 
            }
            else if (coop_state == "FLEE") {
                // On veut se rapprocher de l'allié pour se cacher
                var _dist_ally = point_distance(_test_x, _test_y, coop_ally.x, coop_ally.y);
                // Pénalité si on s'éloigne de l'allié
                _current_score -= _dist_ally * 1.5;
            }

            // --- C. SÉLECTION DU MEILLEUR ---
            if (_current_score > _best_score) {
                _best_score = _current_score;
                _best_x = _test_x;
                _best_y = _test_y;
                _found_spot = true;
            }
        }
        ds_list_destroy(_enemies_list); // Toujours nettoyer

        // --- 3. DÉPLACEMENT VERS LE MEILLEUR POINT ---
        if (_found_spot) {
            // Si le meilleur point est très proche de nous (< 8px), on ne bouge pas (stabilité)
            if (point_distance(x, y, _best_x, _best_y) > 8) {
                
                // On utilise le pathfinding standard pour y aller
                // On utilise le timer de repath pour ne pas recalculer à chaque frame si ce n'est pas nécessaire
                if (!coop_following || coop_repath_timer == 10) {
                    if (mp_grid_path(grid, path, x, bbox_bottom - 1, _best_x, _best_y, true)) {
                        path_start(path, vitesse_max, path_action_stop, false);
                        coop_following = true;
                    }
                }
            } else {
                path_end(); // On est au "Sweet Spot", on s'arrête et on vise
                
                // On se tourne vers la menace principale
                var _dir = point_direction(x, y, coop_target.x, coop_target.y);
                last_dir_x = lengthdir_x(1, _dir);
                last_dir_y = lengthdir_y(1, _dir);
            }
        }
    }

    // ============================================================
    // C. ÉTAT FUITE (FLEE) - COMPROMIS
    // ============================================================
    else if (coop_state == "FLEE" && coop_target != noone) {
         // Même logique de pondération que vu précédemment...
         // [Insérer ici le code du bloc FLEE de la réponse précédente]
         // La logique "force_repath" au début du script va aussi corriger la latence ici.
         
         // Exemple simplifié pour intégration :
        var weight_flee = 1.5; 
        var dist_enemy = point_distance(x, y, coop_target.x, coop_target.y);
        
        // Recalcul du point de fuite
        var dir_flee_to_ally = point_direction(coop_target.x, coop_target.y, coop_ally.x, coop_ally.y);
        var tx = coop_ally.x + lengthdir_x(coop_zone_autour, dir_flee_to_ally);
        var ty = coop_ally.y + lengthdir_y(coop_zone_autour, dir_flee_to_ally);
        
        if (!coop_following || coop_repath_timer == 10) {
            if (mp_grid_path(grid, path, x, bbox_bottom - 1, tx, ty, true)) {
                path_start(path, vitesse_max, path_action_stop, false);
                coop_following = true;
            }
        }
    }
    // ============================================================
    // D. SUIVI PAR DÉFAUT
    // ============================================================
    else { 
        var dist_ally = point_distance(x, y, coop_ally.x, coop_ally.y);
        if(dist_ally > coop_zone_autour){
             if (!coop_following || coop_repath_timer == 10) {
                if (mp_grid_path(grid, path, x, bbox_bottom - 1, coop_ally.x, coop_ally.y, true)) {
                    path_start(path, vitesse_max, path_action_stop, false);
                    coop_following = true;
                }
             }
        } else {
            path_end();
        }
    }
} else if(!mode_ia){
	path_end();
	if(temps_instruction > 0){
		temps_instruction --;
		switch(choix){
			case "GAUCHE":
				if(deplacement_x == 0 && deplacement_y == 0){
					deplacement_x = mere.last_dir_x;
					deplacement_y = mere.last_dir_y
				}
				move_with_collision(deplacement_x * vitesse_max/1.5, deplacement_y * vitesse_max/1.5);				break;
			case "HAUT":
				coop_state = "FLEE";
				mode_ia = true;
				break;
			case "DROITE":
				attack_timer = attack_cooldown;
				if(state != "ATTACK"){
					state = "ATTACK";
					image_index = 0;
				}
				var target = scr_get_nearest_enemy(100);
				if(target){
					dir = point_direction(x, y, target.x, target.y);
				    last_dir_x = lengthdir_x(1, dir);
				    last_dir_y = lengthdir_y(1, dir);
				}
				choix = "";
				break;
		}
	} else{mode_ia = true;deplacement_x =0;deplacement_y = 0; state="IDLE";}
}

if(switch_mode && !obj_lien.fusee_active){
	room_speed = DefaultRoomSpeed;
	mere.actuel = true;
	mere.switch_cooldown = 20;
	mere.attack_cooldown = 0;
	mere.vitesse = mere.vitesse_max;
	mere.state = "IDLE";
	switch_mode = false;
	record = false;
	play = true;
	combo.index = 0
	traj_index = 0;
    ombre.visible = false;
	temps_ecoule = 0;
	obj_lien.fusee_speed = obj_lien.fusee_speed_initial;
	
	// --- INITIALISATION DE L'ACCUMULATEUR ---
	play_step_accumulator = 0; // Nouveau : Reset de l'accumulateur précis
}
if(!actuel && mere.actuel){
	var distance = point_distance(x, y, mere.x, mere.y)
	if(distance >= distance_combo_zone){
		var _margin = 15; 
		var _liste = ds_list_create();
		var _nb = collision_rectangle_list(bbox_left-_margin, bbox_top-_margin, bbox_right+_margin, bbox_bottom+_margin, obj_ennemie, false, true, _liste, false);
		if(_nb > 0){
			for(var i = 0; i < ds_list_size(_liste); i ++){
				var ennemie = _liste[| i];
				if(ennemie.hit_timer >0){
					combo_mode = true;
				}
				else{
					combo_mode = false;
				}
			}
		}else{
			combo_mode = false;
		}
		ds_list_destroy(_liste);
	
	}else{
		combo_mode = false;
	}
	
	
} else{
	combo_mode = false
}