event_inherited();
vitesse = 1;
vitesse_max = vitesse;
actuel = false;

//Colision
obj_colisions = obj_colision;

vx =0;
vy =0;
sprite_shield = sprite_index;
sprite_initial = sprite_index;
sprite_get_hit = sprite_index;


direction_vitesse_x = 0;
direction_vitesse_y = 0;
image_index_precedent = image_index;

//Shield
duree_Shield = 120;
shield_timer = 0;

hp =100;
max_hp = 100;
pl = 0;
max_pl = 10;

hit_timer = 0;
state = "IDLE";

changer_actuel = false;
has_changed = false;
in_knockback = false;
poid = 0.8; // plus c'est proche de 1, plus c'est leger plus c'est proche de 0 plus c'est lourd

shield = noone;

last_dir_x = 0;
last_dir_y = 1; // par défaut vers le bas

dodge = instance_create_layer(0, 0, "Instances_1", obj_dodge_player);
dodge.dodge_duration = 60;

invulnerable = false;

sprite_dodge = spr_ennemie_testD1_attack; // remplace par ton sprite
sprite_get_hit = spr_ennemie_testD1_attack;
historique_option = [];
record = false;
play = true;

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