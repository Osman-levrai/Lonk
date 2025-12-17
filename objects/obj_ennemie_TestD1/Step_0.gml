event_inherited();
var _mere = instance_find(obj_maman_irreel, 0);
var _enfant = instance_find(obj_enfant_irreel, 0);
var _cible_proche = noone;
if (peut_jouer) {
	/// ---------------------------
    /// Les différents states
	/// 1: IDDLE : Phase de base sans réel mouvement qui permet de relier toutes les phases
	/// 2: CHASE : Course le mob le plus proche et si il est assez proche de hitfrom il fait :
			/// - Il attaque si c'est l'enfant 
			/// - Il active un menu avant d'attaquer si il attaque la maman 
	/// 3: COMBAT_TRIGGERED: Permet de faire le lien entre CHASE et ATTACK een fonction du cooldown
	/// 4: ATTACK : Mets un coup en fonction d'ou est le target et de la list d'hitbox
    /// ---------------------------
	
	//X BIS SI il attrape:
	if(attrape){
		state = "THROW";
		attrape.x = x;
		attrape.y = y;
		vitesse = 0;
	}
	
    /// ---------------------------
    /// 1 — DÉTECTION DE LA CIBLE
    /// ---------------------------
	
	
	var dir;
    if (state == "IDLE" || state == "CHASE") {

        if (instance_exists(_mere) && distance_to_object(_mere) < distance_to_object(_enfant)) {
            _cible_proche = _mere;
        } else {
            _cible_proche = _enfant;
        }

        if (_cible_proche != noone) {
            target = _cible_proche;
            state = "CHASE";
        }
    }


    /// ---------------------------
    /// 2 — MACHINE A ETATS
    /// ---------------------------
    switch (state) {

        case "IDLE":
            speed = 0;
            following_path = false;
            path_end();
        break;


        /// =======================
        /// ======== CHASE ========
        /// =======================
        case "CHASE":
			// On récupère la direction du path
		    dir = direction;

		    // Le path ne donne rien si idle → fallback à sprite_initial
		    if (dir == 0) {
		        sprite_index = sprite_initial;
		    }
		    else {
		        // Choix sprite selon direction
		        // Sprite 8 directions
				if ((dir > 337.5) || (dir <= 22.5)) {
				    sprite_index = sprite_run_right;
					image_xscale = 1;
				}
				else if (dir > 22.5 && dir <= 67.5) {
				    sprite_index = sprite_run_up_right;
					image_xscale = 1;
				}
				else if (dir > 67.5 && dir <= 112.5) {
				    sprite_index = sprite_run_up;
				}
				else if (dir > 112.5 && dir <= 157.5) {
				    sprite_index = sprite_run_up_right;
					image_xscale = -1;
				}
				else if (dir > 157.5 && dir <= 202.5) {
				    sprite_index = sprite_run_right;
					image_xscale = -1;
				}
				else if (dir > 202.5 && dir <= 247.5) {
				    sprite_index = sprite_run_down_right;
					image_xscale = -1;
				}
				else if (dir > 247.5 && dir <= 292.5) {
				    sprite_index = sprite_run_down;
				}
				else {
				    sprite_index = sprite_run_down_right;
				}

		    }
            if (target != noone) {
                // Recalcule du chemin si pas déjà en train de suivre
                if (!following_path) {
					var distance_target_move = point_distance(target.x, target.y, target_last_x, target_last_y);

					
                    if (mp_grid_path(grid, path, x, y, target.x, target.y, true)) {
                        path_start(path, speed_base, path_action_stop, false);
                        following_path = true;
						following_path = false;
                    }
					if (distance_target_move > 0) {
					    following_path = false;
					}
                }
				if (point_distance(x, y, target.x, target.y) <= spacing) {
				    path_end();
				    following_path = false;
				    state =scr_point_ennemie_defensive();
					show_debug_message(state);
				    break;
				}

            } else {
                // Cible disparue
                path_end();
                following_path = false;
                state = "IDLE";
            }
        break;


        /// ================================
        /// ======== COMBAT_TRIGGERED ======
        /// ================================
        case "COMBAT_TRIGGERED":

            // Si cible s'éloigne, on recommence la poursuite
            if (point_distance(x, y, target.x, target.y) > hit_from) {
                state = "CHASE";
                sprite_index = sprite_initial;
                speed = 0;
            }

            // Si temps de recharge terminé → attaquer
            if (timer_hit <= 0) {
                state = "ATTACK";
            }
        break;


        /// =======================
        /// ======== ATTACK ========
        /// =======================
        case "ATTACK":
			// Direction vers la target
			var dir_attack = point_direction(x, y, target.x, target.y);
            timer_hit = cooldown_hit;
           // 8 Directions pour ATTACK
			if ((dir_attack > 337.5) || (dir_attack <= 22.5)) {
			    sprite_index = sprite_attack_right;
			}
			else if (dir_attack > 22.5 && dir_attack <= 67.5) {
			    sprite_index = sprite_attack_up_right;
			}
			else if (dir_attack > 67.5 && dir_attack <= 112.5) {
			    sprite_index = sprite_attack_up;
			}
			else if (dir_attack > 112.5 && dir_attack <= 157.5) {
			    sprite_index = sprite_attack_up_right;
			    image_xscale = -1;
			}
			else if (dir_attack > 157.5 && dir_attack <= 202.5) {
			    sprite_index = sprite_attack_right;
			    image_xscale = -1;
			}
			else if (dir_attack > 202.5 && dir_attack <= 247.5) {
			    sprite_index = sprite_attack_down_right;
			    image_xscale = -1;
			}
			else if (dir_attack > 247.5 && dir_attack <= 292.5) {
			    sprite_index = sprite_attack_down;
			}
			else {
			    sprite_index = sprite_attack_down_right;
			}

			if(image_index >= image_number-1){
				image_index = 0;           // <- IMPORTANT
				sprite_index = sprite_initial;
				state = "CHASE";

			}

            // Génération des hitboxes
            scr_create_hitboxs(list_hitbox, target.x, target.y);
			image_index_precedent = image_index;
			
        break;
		/// =======================
		/// ======== FLEE =========
		/// =======================
		case "FLEE":

		    if (target != noone) {

		        var dist = point_distance(x, y, target.x, target.y);

		        // Si on a mis assez de distance, retour à chase
		        if (dist > spacing + 16) {
		            path_end();
		            following_path = false;
		            speed = speed_base;
		            state = "CHASE";
		            break;
		        }

		        // Direction opposée
		        var dir_opposee = point_direction(target.x, target.y, x, y);

		        // Point de fuite
		        var flee_x = x + lengthdir_x(spacing, dir_opposee);
		        var flee_y = y + lengthdir_y(spacing, dir_opposee);

		        // Tentative de pathfinding vers ce point
		        if (!following_path) {

		            if (mp_grid_path(grid, path, x, y, flee_x, flee_y, true)) {
		                path_start(path, speed_base, path_action_stop, false);
		                following_path = true;
		            } else {
		                // Si le path échoue : fuite brute
		                hspeed = lengthdir_x(speed_base, dir_opposee);
		                vspeed = lengthdir_y(speed_base, dir_opposee);
		            }
		        }

		        // Sprite (simple, tu peux améliorer)
		        sprite_index = sprite_run_right;
		        image_xscale = (dir_opposee > 90 && dir_opposee < 270) ? -1 : 1;

		    } else {
		        // plus de cible → idle
		        path_end();
		        following_path = false;
		        state = "IDLE";
		    }

		break;
		/// =======================
		/// ===== DEFENSE ========= (SHIELD)
		/// =======================
		case "DEFENSE":
			shield.activer_shield();

		break;
		/// =======================
		/// ===== DODGE =========
		/// =======================
		case "DODGE":
			sprite_index = sprite_dodge;
			state = "DODGE-ACTIVE";
			invulnerable = true;
			dodge.dodge_timer = dodge.dodge_duration;
		case "DODGE-ACTIVE":
			dodge.dodge_actif();
		break;
		/// =======================
		/// ===== GRAB =========
		/// =======================
		case "GRAB":
		scr_create_hitboxs(list_hitbox, target.x, target.y);
			// Si cible s'éloigne, on recommence la poursuite
			if (!following_path) {
				var distance_target_move = point_distance(target.x, target.y, target_last_x, target_last_y);

					
                if (mp_grid_path(grid, path, x, y, target.x, target.y, true)) {
                    path_start(path, speed_base, path_action_stop, false);
                    following_path = true;
					following_path = false;
                }
				if (distance_target_move > 0) {
					following_path = false;
				}
            }
			if (point_distance(x, y, target.x, target.y) <= spacing) {
				state = "GRAB-TRIGGERED";
				sprite_index = sprite_attack_down;
			}
		break;
		case "GRAB-TRIGGERED":
			sprite_index = sprite_attack_down;
				if(image_index >= image_number-1){
					image_index = 0;           // <- IMPORTANT
					sprite_index = sprite_initial;
					state = "CHASE";
				}
	            // Génération des hitboxes
	            scr_create_grab(list_grab, target.x, target.y);
				image_index_precedent = image_index;
		break;
		
		case "ATTRAPER":
			sprite_index = sprite_get_hit;
		break;
		/// =======================
		/// ===== HIT =========
		/// =======================
		case "HIT":
			var res = scr_move_with_bounce(hspeed, vspeed, 0.7);
		    hspeed = res[0];
		    vspeed = res[1];

		    // friction naturelle
		    hspeed *= 0.9;
		    vspeed *= 0.9;

		    if (abs(hspeed) < 0.1 && abs(vspeed) < 0.1)
		    {
		        hspeed = 0;
		        vspeed = 0;
		        in_knockback = false;
		    }
		break;
		/// =======================
		/// ===== THROW =========
		/// =======================
		case "THROW":
			var _throw_dir = point_direction(0, 0, 1, 1);
			scr_throw(50, 5, _throw_dir,40, attrape);
			attrape = noone;
			sprite_index = sprite_initial;
			state = "CHASE";
		break;
    }


    /// ---------------------------
    /// 3 — TIMER DE COOLDOWN
    /// ---------------------------
    if (timer_hit > 0) {
        timer_hit--;
    }
	if (target != noone) {
	    target_last_x = target.x;
	    target_last_y = target.y;
	}
	
}else{
	path_end();
    following_path = false;
    speed = 0;
    exit; // empêche toute IA de s'exécuter
}
if (hit_timer > 0) {
	path_end();
    following_path = false;
    hit_timer--;
    // l'ennemi est secoué → il faut réduire la vitesse petit à petit
    hspeed *= poid;
    vspeed *= poid;

    if (hit_timer == 0) {
        state = "IDLE"; // ou ton état normal
    }
}