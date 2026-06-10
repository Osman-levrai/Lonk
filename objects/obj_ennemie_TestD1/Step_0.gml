event_inherited();
if (global.game_paused){
    path_end()
    exit
}

// --- Capture en temps réel (créature sauvage data-driven, mêmes taux que le combat TB) ---
if (capture_cooldown > 0) capture_cooldown -= 1;
if (creature_id != "" && hp > 0 && capture_cooldown <= 0 && instance_exists(player_parent)) {
    var _joueur = instance_nearest(x, y, player_parent);
    if (_joueur != noone && point_distance(x, y, _joueur.x, _joueur.y) <= 90 && InputPressed(INPUT_VERB.GRAB)) {
        capture_cooldown = 90; // anti-spam : une tentative par 1.5s
        if (overworld_tenter_capture(id)) exit;
    }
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

    // La room peut ne pas avoir de peinture (mobs spawnes par obj_zone)
    if (instance_exists(obj_paint_controller) && obj_paint_controller.grid[# gx, gy] != -1)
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
        case "IDLE": state_idle(); break;
        case "CHASE": state_chase(); break;
        case "COMBAT_TRIGGERED": state_combat_triggered(); break;
        case "PUNISH": state_punish(); break;
        case "ATTACK": state_attack(); break;
        case "FLEE": state_flee(); break;
        case "DEFENSE": state_defense(); break;
		case "DEFENSE-ACTIVE": state_defense_active(); break;
        case "DODGE": state_dodge(); break;
        case "DODGE-ACTIVE": state_dodge_active(); break;
        case "GRAB": state_grab(); break;
        case "GRAB-TRIGGERED": state_grab_triggered(); break;
        case "ATTRAPER": state_attraper(); break;
        case "HIT": state_hit();  break;
        case "THROW": state_throw(); break;
        case "WANDER": state_wander(); break;
        case "WAIT": state_wait(); break;
        case "LOOK_AROUND": state_look_around(); break;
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
	state = "HIT";
    if (hit_timer == 0) {
        state = "IDLE"; // ou ton état normal
    }
}
if(hp <=0){
    peut_jouer = false;
	touchable = false;
	if(!menu_choix){
		menu_choix = instance_create_layer(0, 0, "Instances_1", obj_menu_choix);
		menu_choix.pause_le_jeu = false;
		menu_choix.ennemie_choix = id;
	}
	menu_choix.activer();
	path_end();
}