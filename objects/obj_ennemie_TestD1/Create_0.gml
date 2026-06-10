event_inherited();

// --- INFORMATIONS POUR LE COMBAT (À PASSER À LA NOUVELLE SALLE) ---
mob_type = "obj_mob_parent";  // Type spécifique pour le setup de l'ennemi dans la salle de combat
max_hp = 50;                // Points de vie max (pour configurer le combat)
combat_difficulty = 1;      // Niveau de difficulté ou force

point_origine_x = x
point_origine_y = y

peut_jouer = true;
//stats
hp = 50;
max_hp = hp;

// --- Identité data-driven (zones.json / creatures.json) ---
// Renseigné via mob_creature_attach() quand le mob est une créature sauvage capturable
creature_id  = "";
creature_nom = { fr: "", eng: "", jap: "" };
taux_capture = 0.3;
capture_cooldown = 0;
attack = 5;
defense = 5;
vitesse = 2;
niveau = 1;

// --- STATISTIQUES ET PARAMÈTRES DU MONDE RÉEL ---
speed_base = vitesse;         // Vitesse de déplacement du mob (pixels par frame)
target = noone;           // Cible actuelle (sera obj_maman ou obj_enfant)

// --- ÉTAT DU MOB ---
state = "IDLE";           // État initial : "IDLE" (immobile)

_controllerTactique = instance_find(objCombat_tactical, 0);
array_push(_controllerTactique._ennemies_array, self)

menu_interaction_maman = instance_find(obj_menu_maman_chien, 0);
actionner = false;

hit_from = 60;

cooldown_hit = 60;
timer_hit = 0;
poid = 0.8;

//Patrouille
idle_timer = 0;
idle_next_state = "";
wander_radius = 96;
wander_min_time = 30;
wander_max_time = 90;
home_x = x;
home_y = y;
zone_aggro = 300

view_distance = 220;      // portée de vision
vue_angle = 180;          // demi-angle (=> FOV total = 140°)
view_direction = 0;       // direction regardée (en degrés)
vision_refresh = 5;       // refresh vision (frames)
vision_timer = 0;

// (frame start, x, y, w, h, lifetime, damage,
//  knockback_force, knockback_duration, hit_stun,
//  shield_knockback, shield_lag)
list_hitbox= instance_create_layer(0, 0, "Instances", obj_attack)
scr_add_hitbox_to_attack(list_hitbox, [1, 0, 0, 1, 1, 5, 10, 
                                1, 20, 30,
                                6, 60]);
                                

list_grab = [] //(frame start, x offset, y offset, width, height, lifetime)
array_push(list_grab, [2,0,0,0.8,0.8,5,5,1,20,50,6,60]);

// PATHFINDING SETUP
cell_size = 16;
grid_width  = room_width div 16;
grid_height = room_height div 16

grid = mp_grid_create(
    0, 0,
    grid_width,
    grid_height,
    16,
    16
);

// Obstacles du décor
mp_grid_add_instances(grid, obj_colision, true);

grid_left   = 0;
grid_top    = 0;
grid_right  =  grid_width ;
grid_bottom = grid_height;

// Créer le path
path = path_add();
following_path = false;

hit_timer = 0;
target_last_x = 0;
target_last_y = 0;

roomSpeedDefault = room_speed;
image_index_precedent = image_index;

archetype = "NORMAL";

//SPRITE
sprite_attack_down = spr_ennemie_testD1_attack;
sprite_attack_down_right =  spr_ennemie_testD1_attack;
sprite_attack_up =  spr_ennemie_testD1_attack;
sprite_attack_up_right =  spr_ennemie_testD1_attack;
sprite_attack_right = spr_ennemie_testD1_attack;

sprite_initial = sprite_index;
sprite_run_right = spr_ennemie_testD1_right;
sprite_run_up = spr_ennemie_testD1_up;
sprite_run_up_right = spr_ennemie_testD1_up;
sprite_run_down = sprite_index;
sprite_run_down_right = sprite_index;

sprite_get_hit = spr_testPerso_get_hit;

sprite_dodge = spr_ennemie_testD1_attack;
dodge = instance_create_layer(0, 0, "Instances_1", obj_dodge_ennemie);
dodge.player = self;

invulnerable = false;

sprite_get_hit = sprite_index;
menu_choix = noone;

spacing = 50; // Zone ou l'ennemie est à l'aise

// --- PATH CONTROL ---
path_need_recalc = false;

point_attack = 3;
point_defense = 1;
point_dodge = 2;
point_nothing = 0;
point_dash_back = 1;
point_dash_in = 0;
point_fuir = 2;
point_grab = 1;

surprise = spr_efct_proto_surprise

shield = instance_create_layer(0, 0, "Instances_1", obj_shield_ennemie);
shield.ennemie = self;
shield.margin_y = 20;
shield.margin_x = 20;
attrape = noone;
grab_range = 10; 

// =====================================================================
// ==================== DÉFINITION DES COMPORTEMENTS ===================
// =====================================================================
// Ces variables contiennent ton code exact. Un enfant pourra les écraser.

logic_tactique = function() {
    return scr_point_ennemie_defensive();
}

state_idle = function() {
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
}

state_chase = function() {
    dir = direction;
    if (dir == 0) {
        sprite_index = sprite_initial;
    }
    else {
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
        if (!following_path) {
            var distance_target_move = point_distance(target.x, target.y, target_last_x, target_last_y);
            if (mp_grid_path(grid, path, x, bbox_bottom - 1,target.x, target.y, true)) {
                path_start(path, speed_base, path_action_stop, false);
                following_path = true;
            }
            if (distance_target_move > 0) {
                following_path = false;
            }
        }
        if (point_distance(x, y, target.x, target.y) <= spacing) {
            path_end();
            following_path = false;
            state = logic_tactique()
            return; // Remplace le break original
        }
    } else {
        path_end();
        following_path = false;
        state = "IDLE";
    }
}

state_combat_triggered = function() {
    if (point_distance(x, y, target.x, target.y) > hit_from) {
        state = "CHASE";
        sprite_index = sprite_initial;
        speed = 0;
    }
    if (timer_hit <= 0) {
        state = "ATTACK";
    }
}

state_punish = function() {
    if (point_distance(x, y, target.x, target.y) > hit_from) {
        if (mp_grid_path(grid, path, x, bbox_bottom - 1, target.x, target.y, true)) {
            path_start(path, speed_base, path_action_stop, false)
        }
    }
    if (timer_hit <= 0) {
        state = "ATTACK";
    }
}

state_attack = function() {
    var dir_attack = point_direction(x, y, target.x, target.y);
    timer_hit = cooldown_hit;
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
    scr_create_hitboxs(list_hitbox, target.x, target.y);
    image_index_precedent = image_index;
}

state_flee = function() {
    if (target != noone) {
        var dist = point_distance(x, y, target.x, target.y);
        if (dist > spacing) {
            if (following_path) path_end();
            following_path = false;
            speed = speed_base;
            state = "CHASE";
            return; // Remplace exit
        }
        var dir = point_direction(target.x, target.y, x, y);
        var flee_dist = 128;
        var flee_x = x + lengthdir_x(flee_dist, dir);
        var flee_y = y + lengthdir_y(flee_dist, dir);
        flee_x = clamp(flee_x, 0, room_width);
        flee_y = clamp(flee_y, 0, room_height);
        
        if (!following_path || path_position >= 1) {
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
        sprite_index = sprite_run_right;
        image_xscale = (dir > 90 && dir < 270) ? -1 : 1;
    } else {
        if (following_path) path_end();
        following_path = false;
        state = "IDLE";
    }
}
state_hit = function() {
    shield.desactiver_shield();
}
state_defense = function() {
    shield.activer_shield();
    path_end()
}

state_defense_active = function() {
	direction = point_direction(x, y, target.x, target.y)
	var dist = point_distance(x, y, target.x, target.y);
    if (dist > spacing+20) {
		state="CHASE"
		shield.desactiver_shield();
	}
}

state_dodge = function() {
    sprite_index = sprite_dodge;
    state = "DODGE-ACTIVE";
    invulnerable = true;
    dodge.dodge_timer = dodge.dodge_duration;
    state_dodge_active(); // Fallthrough comme ton code original
}

state_dodge_active = function() {
    dodge.dodge_actif();
    path_end()
}

state_grab = function() {
    scr_create_hitboxs(list_hitbox, target.x, target.y);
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
}

state_grab_triggered = function() {
    sprite_index = sprite_attack_down;
    if(image_index >= image_number-1){
        image_index = 0;           // <- IMPORTANT
        sprite_index = sprite_initial;
        state = "IDLE";
    }
    scr_create_grab(list_grab, target.x, target.y);
    image_index_precedent = image_index;
}

state_attraper = function() {
    sprite_index = sprite_get_hit;
    path_end()
}

state_throw = function() {
    scr_throw(3, 10, 5, point_direction(0, 0, 1, 1),40, attrape);
    attrape = noone;
    show_debug_message("ejejé")
    sprite_index = sprite_initial;
    state = "CHASE";
    speed_base = vitesse
}

state_wander = function() {
    if (!following_path) {
        var angle = irandom(359);
        var tx = x + lengthdir_x(speed_base*12, angle);
        var ty = y + lengthdir_y(speed_base*12, angle);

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
    if (following_path && path_position >= 1) {
        path_end();
        following_path = false;
        idle_timer = irandom_range(20, 50);
        state = "WAIT";
    }
    sprite_index = sprite_run_right;
}

state_wait = function() {
    speed = 0;
    sprite_index = sprite_initial;
    idle_timer--;
    if (idle_timer <= 0) {
        state = "IDLE";
    }
}

state_look_around = function() {
    speed = 0;
    if (idle_timer mod 20 == 0) {
        image_xscale = choose(-1, 1);
    }
    sprite_index = sprite_initial;
    idle_timer--;
    if (idle_timer <= 0) {
        state = "IDLE";
    }
}