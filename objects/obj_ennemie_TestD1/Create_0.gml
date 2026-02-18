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
attrape = noone;
grab_range = 10;