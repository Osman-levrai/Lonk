// Inherit the parent event
event_inherited();

/// ===============================
/// CREATE EVENT – FILS (NETTOYÉ)
/// ===============================

//------------------------------------------------
// Héritage
//------------------------------------------------
event_inherited();

//------------------------------------------------
// État général
//------------------------------------------------
actuel = true;
state = "IDLE";

vx = 0;
vy = 0;
vitesse = 3;
vitesse_max = 3;

last_dir_x = 0;
last_dir_y = 1;

//------------------------------------------------
// Références / Inputs
//------------------------------------------------
mere        = obj_maman_irreel;
change      = ord("S");
maman_moov  = ord("T");
switchKey   = ord("F");
shield_key  = ord("R");
tirage_key  = ord(" ");

pause = false;

//------------------------------------------------
// Switch / Enregistrement
//------------------------------------------------
au_debut = true;
switch_mode = false;
record = false;
play = true;

is_special_switch = false;



poids = 1

DefaultRoomSpeed = room_speed;
cooldown_speed_switch_timer = 0
cooldown_speed_switch = 20
temps_record_max = 200;
temps_ecoule = 0;

record_start_x = 0;
record_start_y = 0;
record_origin_x = 0;
record_origin_y = 0;

play_time_accumulator = 0;

//------------------------------------------------
// Ombre
//------------------------------------------------
speedOmbre = vitesse_max * 1.5;
ombre = instance_create_layer(0, 0, "Instances_1", obj_ombre);
ombre.visible = false;
ombre.parent = id
function initier_ombre() {
    obj_ombre.x = x;
    obj_ombre.y = y;
}


//------------------------------------------------
// Trajectoires / Actions enregistrées
//------------------------------------------------
positions_ombre = ds_list_create();
mouvements_enregistres = ds_list_create();
actions_enregistrees = ds_list_create();

traj_index = 0;
traj_time_accu = 0;
traj_speed = 1;
play_step_counter = 0;

//------------------------------------------------
// Lien / Ressort
//------------------------------------------------
distanceMax = 250;
distanceTirage = 50;

rigidite = 0.05;
puissanceRessort = 20;

entrain_tirer = false;
tirage_relache = false;

distanceTirage_actuelle = 0;
vitesseTirage = 0.5;

//------------------------------------------------
// Dash
//------------------------------------------------
dash_speed = 10;
dash_time = 8;
dash_cooldown = 30;

dash_timer = 0;
dash_cooldown_timer = 0;
is_dashing = false;

//------------------------------------------------
// Combat
//------------------------------------------------
attack_range = 40;
attack_damage = 10;
attack_cooldown = 30;
attack_timer = 0;

attack_distance = 20;

//------------------------------------------------
// Shield
//------------------------------------------------
shield_obj = instance_create_layer(0, 0, "Instances", obj_shield)

//------------------------------------------------
// Viseur
//------------------------------------------------
mon_viseur = instance_create_layer(x, y, "Instances", obj_viseur);
mon_viseur.parent = id;
mon_viseur.distance_max = 600;
viseur_activer = false;
entrain_viser = false;
obj_shoot = instance_create_layer(0, 0, "Instances", obj_balle)
mon_viseur.shoot_arme = obj_shoot
//------------------------------------------------
// Coop / IA
//------------------------------------------------
enclumed = false;

mode_ia = true;
type_comportement = "FLEE";
coop_state = "SUIVRE_COMBO";
coop_spacing_defense = 100;
coop_spacing_attaque = 100;
coop_zone_autour = 60;
// Variables de mémoire pour l'IA
last_target_x = 0;
last_target_y = 0;
force_repath = false;

suivre_combo = false;

choix = "";
deplacement_x =0;
deplacement_y = 0;
temps_instruction = 0
instruction = instance_create_layer(0, 0, "Instances", obj_instruction);
instruction.mere = id
//------------------------------------------------
// Arme
//------------------------------------------------
arme = "pinceau";

//------------------------------------------------
// Sprites
//------------------------------------------------
sprite_initial     = sprite_index;
sprite_get_hit     = spr_testPerso_get_hit;
sprite_dodge       = spr_testPerso_dodge;
sprite_grab        = spr_testPerso_grab;
sprite_choix_throw = spr_testPerso_ThrowC;

//------------------------------------------------
// Hitboxes attaques
//------------------------------------------------
list_hitbox_attack  = instance_create_layer(0, 0, "Instances", obj_attack);
list_hitbox_attack2 = instance_create_layer(0, 0, "Instances", obj_attack);
list_hitbox_attack3 = instance_create_layer(0, 0, "Instances", obj_attack);
// (frame start, x, y, w, h, lifetime, damage,
//  knockback_force, knockback_duration, hit_stun,
//  shield_knockback, shield_lag)
scr_add_hitbox_to_attack(list_hitbox_attack,  [2,0,0,0.5,0.5,5,5,0.1,10,30,6,60])
scr_add_hitbox_to_attack(list_hitbox_attack,  [4,0,0,0.5,0.5,5,5,0.1,10,30,6,60])
scr_add_hitbox_to_attack(list_hitbox_attack2, [2,0,0,0.5,0.5,5,5,0.05,10,30,6,60]);
scr_add_hitbox_to_attack(list_hitbox_attack3, [2,0,0,0.8,0.8,5,5,
												1.5,20,90,
												6,60]);

//------------------------------------------------
// Combo
//------------------------------------------------
combo = instance_create_layer(x, y, "Instances", obj_auto_combo);
combo.obj_ = id;

array_push(combo.sprites, spr_c_adv_attack1_d);
array_push(combo.hitboxs_from_animation, list_hitbox_attack);
array_push(combo.frames_combo_switch, 5);

array_push(combo.sprites, spr_c_adv_attack2_d);
array_push(combo.hitboxs_from_animation, list_hitbox_attack2);
array_push(combo.frames_combo_switch, 5);

array_push(combo.sprites, spr_c_adv_attack3_d);
array_push(combo.hitboxs_from_animation, list_hitbox_attack3);

//------------------------------------------------
// Grab / Throw
//------------------------------------------------
list_grab = [];
array_push(list_grab, [2,0,0,0.8,0.8,5,5,1,20,50,6,60]);

cooldown_grab = 20;
peut_grab = true;
attrape = noone;
x_attack = 0;
y_attack = 0;


//------------------------------------------------
// Corde
//------------------------------------------------
charge_elastique = 0;
charge_elastique_max = 60; // 1 seconde de charge à 60 FPS
slingshot_force_max = 50;  // Vitesse max quand on se fait propulser

//------------------------------------------------
// Pinceau
//------------------------------------------------
pinceau = instance_create_layer(x, y, "Instances", obj_pinceau);
pinceau.obj_ = id;

//------------------------------------------------
// Sprites déplacement
//------------------------------------------------
// IDLE
sprite_inital = sprite_index 
sprite_iddle_down = spr_c_adv_iddle_d;
sprite_iddle_ds   = spr_c_adv_iddle_ds;
sprite_iddle_s    = spr_c_adv_iddle_ds;
sprite_iddle_us   = spr_c_adv_iddle_us;
sprite_iddle_u    = spr_c_adv_iddle_u;

// RUN
sprite_run_down = spr_c_adv_walk_d;
sprite_run_ds   = spr_c_adv_walk_ds;
sprite_run_s    = spr_c_adv_walk_ds;
sprite_run_us   = spr_c_adv_walk_us;
sprite_run_u    = spr_c_adv_walk_u;
