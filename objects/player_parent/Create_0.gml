event_inherited();
vitesse = 1;
vitesse_max = vitesse;
actuel = false;
positions_ombre = ds_list_create();

is_ombre = false
//Colision
ancien_actuel = actuel;
vx =0;
vy =0;
sprite_shield = sprite_index;
sprite_initial = sprite_index;
sprite_get_hit = sprite_index;

last_pos_x = 0
last_pos_y = 0


pull_x = 0;
pull_y = 0;
poids = 1; // 1 normal, 2 lourd


record_time_accumulator = 0;
direction_vitesse_x = 0;
direction_vitesse_y = 0;
image_index_precedent = image_index;

//Shield
shield = instance_create_layer(0,0, "Instances_1", obj_shield)
shield.shield_duration = 120;
hp =100;
max_hp = 100;
pl = 0;
max_pl = 10;
entrain_viser = false;
hit_timer = 0;
state = "IDLE";
temps_ecoule = 0;
changer_actuel = false;
has_changed = false;
in_knockback = false;
poid = 0.8; // plus c'est proche de 1, plus c'est leger plus c'est proche de 0 plus c'est lourd



switch_cooldown = 0;
_action_lue = "NONE"
last_dir_x = 0;
last_dir_y = 1; // par défaut vers le bas

dodge = instance_create_layer(0, 0, "Instances_1", obj_dodge_player);
dodge.dodge_duration = 60;
dodge.player = id;

invulnerable = false;

sprite_dodge = spr_ennemie_testD1_attack; // remplace par ton sprite
sprite_get_hit = spr_ennemie_testD1_attack;
historique_option = [];
record = false;
play = true;

/// ===============================
/// PATHFINDING (IA COOP PERSO)
/// ===============================
cell_size = 1;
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
for(var i =0; i < array_length(obj_collision_parent); i++){
	mp_grid_add_instances(grid, obj_collision_parent[i], false);
}


// Path
path = path_add();
following_path = false;

// Timers
coop_repath_timer = 0;
coop_repath_delay = 10;
type_comportement = "controle"; // attaque | defensif | controle

coop_state = "IDLE";
coop_target = noone;
coop_ally = noone;

coop_path = path_add();
coop_following = false;
grid_left   = 0;
grid_top    = 0;
grid_right  =  grid_width ;
grid_bottom = grid_height;


coop_spacing_attack  = 30;
coop_spacing_defense = 90;
coop_spacing_control = 55;

coop_repath_timer = 0;
coop_repath_delay = 8;

_current_action = "NONE";

// --- EFFET GOLD / COMBO MODE ---
combo_mode = false;        
gold_amount = 0;           // De 0 (normal) à 1 (entièrement jaune)
gold_pulse = 0;            
color_glow = make_color_rgb(255, 215, 0);

// ----------- SPRITE ---------------
// IDLE
sprite_iddle_down = spr_1632_model_iddle;
sprite_iddle_ds = spr_1632_model_iddle_ds;
sprite_iddle_s = spr_1632_model_iddle_s;
sprite_iddle_us = spr_1632_model_iddle_us;
sprite_iddle_u = spr_1632_model_iddle_u;

// RUN
sprite_run_down = spr_1632_model_run;
sprite_run_ds = spr_1632_model_run_ds;
sprite_run_s = spr_1632_model_run_s;
sprite_run_us = spr_1632_model_run_us;
sprite_run_u = spr_1632_model_run_u;