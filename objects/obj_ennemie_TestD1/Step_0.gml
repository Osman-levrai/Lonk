event_inherited();
if (global.game_paused){
	path_end()
	exit
}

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
	var tile_size = 16
	var gx = x div tile_size;
	var gy = y div tile_size;

	if (obj_paint_controller.grid[# gx, gy] != -1)
	{
		speed_base = vitesse/4
	}
	else {
		speed_base = vitesse
	}

	
	if (!place_meeting(x + hspeed, y, obj_collision_parent)) {
	    x += hspeed;
	}
	
	if (!place_meeting(x, y + vspeed, obj_collision_parent)) {
	    y += vspeed;
	}
	//X BIS SI il attrape:
	if(attrape){
		state = "THROW";
		attrape.x = x;
		attrape.y = y;
		speed_base = 0;
	}
	view_direction = direction;
    var dir;
	vision_timer--;

	if (vision_timer <= 0) {

	    vision_timer = vision_refresh;
	    var best_target = noone;

	    if (scr_can_see_target(_mere) ||(target == _mere && distance_to_object(_mere) < view_distance)) {
	        best_target = _mere;
	    }

	    if (scr_can_see_target(_enfant) ||(target == _enfant && distance_to_object(_enfant) < view_distance)) {
	        if (best_target == noone ||
	            distance_to_object(_enfant) < distance_to_object(best_target)) {
	            best_target = _enfant;
	        }
	    }
		if(!target && best_target){
			var i = instance_create_layer(x, y, "Instances", obj_alert)
			i.sprite_index = spr_efct_proto_surprise
		}
		
	    if (best_target != noone) {
			
			target = best_target;

	        if (state == "IDLE" || state == "WANDER" || state == "LOOK_AROUND" || state == "WAIT") {
	            path_end();
	            following_path = false;
	            state = "CHASE";
	        }
	    }
	}
	

    /// ---------------------------
    /// 2 — MACHINE A ETATS
    /// ---------------------------
    switch (state) {

        case "IDLE":
            speed = 0;
		    if (idle_timer <= 0) {
		        var r = irandom(100);

		        if (r < 60) idle_next_state = "WANDER";
		        else if (r < 85) idle_next_state = "WAIT";
		        else idle_next_state = "LOOK_AROUND";

		        idle_timer = irandom_range(wander_min_time, wander_max_time);
		        state = idle_next_state;
		    }
		    else {
		        idle_timer--;
		    }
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

					
                    if (mp_grid_path(grid, path, x, bbox_bottom - 1,target.x, target.y, true)) {
                        path_start(path, speed_base, path_action_stop, false);
						show_debug_message(state)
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
		/// ================================
        /// ======== PUNISH ======
        /// ================================
        case "PUNISH":

            // Si cible s'éloigne, on recommence la poursuite
            if (point_distance(x, y, target.x, target.y) > hit_from) {
                if (mp_grid_path(grid, path, x, bbox_bottom - 1, target.x, target.y, true)) {
                    path_start(path, speed_base, path_action_stop, false)
                }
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
		case "FLEE":

			if (target != noone) {

			    var dist = point_distance(x, y, target.x, target.y);

			    // Assez loin → CHASE
			    if (dist > spacing) {
			        if (following_path) path_end();
			        following_path = false;
			        speed = speed_base;
			        state = "CHASE";
			        exit;
			    }

			    // Direction opposée
			    var dir = point_direction(target.x, target.y, x, y);

			    // Distance de fuite PRO
			    var flee_dist = 128;

			    var flee_x = x + lengthdir_x(flee_dist, dir);
			    var flee_y = y + lengthdir_y(flee_dist, dir);

			    // Clamp dans la room
			    flee_x = clamp(flee_x, 0, room_width);
			    flee_y = clamp(flee_y, 0, room_height);

			    // Recalcul du path uniquement si nécessaire
			    if (!following_path || path_position >= 1) {

			        // Tester plusieurs directions
					for (var i = 0; i < 8; i++) {
					    var test_dir = dir + i * 45;
					    var tx = x + lengthdir_x(128, test_dir);
					    var ty = y + lengthdir_y(128, test_dir);

					    if (mp_grid_path(grid, path, x, bbox_bottom - 1,tx, ty, true)) {
					        path_start(path, speed_base, path_action_stop, false);
							i = 8
					    }
					}

			    }

			    // Sprite
			    sprite_index = sprite_run_right;
			    image_xscale = (dir > 90 && dir < 270) ? -1 : 1;

			} else {
			    if (following_path) path_end();
			    following_path = false;
			    state = "IDLE";
			}

			break;

		/// =======================
		/// ===== DEFENSE ========= (SHIELD)
		/// =======================
		case "DEFENSE":
			shield.activer_shield();
			path_end()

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
			path_end()
		break;
		/// =======================
		/// ===== GRAB =========
		/// =======================
		case "GRAB":
		scr_create_hitboxs(list_hitbox, target.x, target.y);
			// Si cible s'éloigne, on recommence la poursuite
			if (!following_path) {
				var distance_target_move = point_distance(target.x, target.y, target_last_x, target_last_y);

					
                if (mp_grid_path(grid, path, x, bbox_bottom - 1, target.x, target.y, true)) {
                    path_start(path, speed_base, path_action_stop, false)
                }
				if (distance_target_move > 0) {
					following_path = false;
				}
            }
			if (point_distance(x, y, target.x, target.y) <= spacing) {
				state = "GRAB-TRIGGERED";
				sprite_index = sprite_attack_down;
				path_end()
			}
			path_end()
		break;
		case "GRAB-TRIGGERED":
			sprite_index = sprite_attack_down;
				if(image_index >= image_number-1){
					image_index = 0;           // <- IMPORTANT
					sprite_index = sprite_initial;
					
					state = "IDLE";
					
				}
	            // Génération des hitboxes
	            scr_create_grab(list_grab, target.x, target.y);
				image_index_precedent = image_index;
				
		break;
		case "ATTRAPER":
		
			sprite_index = sprite_get_hit;
			path_end()
		break;
		///
		case "HIT":
			
		break;
		case "THROW":
		    scr_throw(3, 10, 5, point_direction(0, 0, 1, 1),40, attrape);
			attrape = noone;
			show_debug_message("ejejé")
			sprite_index = sprite_initial;
			state = "CHASE";
			speed_base = vitesse
		break;
		
		case "WANDER":
		    if (!following_path) {

		        var angle = irandom(359);
		        var tx = x + lengthdir_x(speed_base*12, angle);
		        var ty = y + lengthdir_y(speed_base*12, angle);

		        // Clamp dans la grille
		        tx = clamp(tx, grid_left, grid_right);
		        ty = clamp(ty, grid_top, grid_bottom);
				while(!mp_grid_path(grid, path, x, y, tx, ty, true)){
					angle = irandom(359);
			        tx = x + lengthdir_x(speed_base*12, angle);
			        ty = y + lengthdir_y(speed_base*12, angle);
				}
				
		        path_start(path, speed_base * 0.5, path_action_stop, false);
		        following_path = true;
		    }

		    // Fin du déplacement
		    if (following_path && path_position >= 1) {
		        path_end();
		        following_path = false;
		        idle_timer = irandom_range(20, 50);
		        state = "WAIT";
		    }

		    sprite_index = sprite_run_right;
		break;
		case "WAIT":
		    speed = 0;
		    sprite_index = sprite_initial;

		    idle_timer--;
		    if (idle_timer <= 0) {
		        state = "IDLE";
		    }
		break;
		case "LOOK_AROUND":

		    speed = 0;

		    if (idle_timer mod 20 == 0) {
		        image_xscale = choose(-1, 1);
		    }

		    sprite_index = sprite_initial;
		    idle_timer--;

		    if (idle_timer <= 0) {
		        state = "IDLE";
		    }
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
if(hp <=0){
	instance_destroy(id);
}

