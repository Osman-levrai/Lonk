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
	
    /// ---------------------------
    /// 1 — DÉTECTION DE LA CIBLE
    /// ---------------------------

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

            if (target != noone) {
				sprite_index = sprite_initial;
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

                // Si l'ennemi est proche, arrêt du path
                if (point_distance(x, y, target.x, target.y) <= hit_from) {
                    path_end();
					show_debug_message(menu_interaction_maman.timer_reset);
					if(target== _mere && menu_interaction_maman.timer_reset<= 0){
						menu_interaction_maman.visible = true;
						menu_interaction_maman.activer_boutons();
						
						menu_interaction_maman.activer_boutons();
						menu_interaction_maman.actif = true;
					}
                    following_path = false;
                    speed = 0;
                    state = "COMBAT_TRIGGERED";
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
            if (sprite_index == sprite_initial && timer_hit <= 0) {
                state = "ATTACK";
            }
        break;


        /// =======================
        /// ======== ATTACK ========
        /// =======================
        case "ATTACK":

            timer_hit = cooldown_hit;
            sprite_index = attack_animation;
			if(image_index >= image_number-1){
				image_index = 0;           // <- IMPORTANT
				sprite_index = sprite_initial;
				state = "CHASE";
					
			}
            // Génération des hitboxes
            scr_create_hitboxs(list_hitbox, target.x, target.y);
			image_index_precedent = image_index;
			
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
    hit_timer--;
    // l'ennemi est secoué → tu peux réduire la vitesse petit à petit
    hspeed *= 0.8;
    vspeed *= 0.8;

    if (hit_timer == 0) {
        state = "IDLE"; // ou ton état normal
    }
}