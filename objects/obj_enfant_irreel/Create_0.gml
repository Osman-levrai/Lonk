// Inherit the parent event
event_inherited();
actuel = true;
mere = obj_maman_irreel;
change = ord("S");
maman_moov = ord("T");
switchKey = ord("F");
shield = ord("R");
mode_tactical = keyboard_check_pressed(ord("X"));
tirage = ord(" ");
pause = false;

actions_enregistrees = ds_list_create();



//changement de personnage mode
switch_mode = false;
DefaultRoomSpeed =room_speed;

distanceMax = 250;
distanceTirage = 50; //Distance ou l'on peut tirer en plus l'elastic pour mécanique de gameplay

arme = "pinceau"
// Apparence du lien
lien_couleur = c_white;  // tu peux changer la couleur
lien_epaisseur = 2;

// Variables de Ressort/Tirage
rigidite = 0.05;    // Votre rigidité de base
puissanceRessort = 20; // Facteur multiplicateur pour le jet (à ajuster)
entrain_tirer = false; // Pour savoir si on est en train de tirer
tirage_relache = false; // Pour signaler le relâchement
distanceTirage_actuelle = 0; // Distance ajoutée au maximum actuel (commence à 0)
vitesseTirage = 0.5;         // Vitesse à laquelle cette distance augmente (à ajuster)
vitesse = 3;
vitesse_max = 3;
vx = 0;
vy = 0;

dash_speed = 10;           // Vitesse maximale du dash
dash_time = 8;             // Durée en frames (≈0.13s à 60fps)
dash_cooldown = 30;        // Temps avant de pouvoir redasher
dash_timer = 0;
dash_cooldown_timer = 0;
is_dashing = false;

attack_range = 40;      // portée de l'attaque (pixels)
attack_damage = 10;     // dégâts
attack_cooldown = 30;   // durée entre deux attaques (en frames)
attack_timer = 0;       // timer de recharge

last_dir_angle = 0; // angle sauvegardé de la dernière direction
attack_distance = 20; // distance constante de création de la hitbox

//Ombre durant le switch
record = false;
play = true;
vx = 0;
vy = 0;
ombre = instance_create_layer(0,0, "Instances_1", ombreM);
ombre.sprite_index = spr_testPerso_ombre;
temps_record_max = 200; // Durée max de l'enregistrement (en steps/frames)
temps_ecoule = 0;      // Compteur d'étapes
// Nouvelle liste pour stocker les DIRECTIONS de mouvement (au lieu des coordonnées)
mouvements_enregistres = ds_list_create();
irections_enregistrees = ds_list_create();
function initier_ombre(){
	ombre.x = x;
	ombre.y = y;
}
state = "IDLE";
play_step_counter = 0;
speedOmbre= vitesse_max*2;
type_comportement = "FLEE";
coop_state = "CHASE"

x_attack = 0;
y_attack = 0;

shield_obj = instance_find(obj_shield, 0);
sprite_inital = sprite_index;
sprite_get_hit = spr_testPerso_get_hit;
sprite_dodge = spr_testPerso_dodge;
sprite_grab = spr_testPerso_grab;
sprite_choix_throw = spr_testPerso_ThrowC;
// (frame start, x, y, w, h, lifetime, damage,
//  knockback_force, knockback_duration, hit_stun,
//  shield_knockback, shield_lag)
list_hitbox_attack = []; 
list_hitbox_attack2 = []; 
list_hitbox_attack3 = []; 
array_push(list_hitbox_attack, [2, 0, 0, 0.5, 0.5, 5, 5, 
								0.1, 10, 30,
								6, 60]);
								
array_push(list_hitbox_attack2, [2, 0, 0, 0.5, 0.5, 5, 5, 
								0.05, 10, 30,
								6, 60]);
array_push(list_hitbox_attack3, [2, 0, 0, 0.8, 0.8, 5, 5, 
								1, 20, 50,
								6, 60]);


combo = instance_create_layer(x, y, "Instances", obj_auto_combo);
combo.obj_ = id;

array_push(combo.sprites, spr_c_adv_attack1_d)
array_push(combo.hitboxs_from_animation, list_hitbox_attack)
array_push(combo.frames_combo_switch, 5)
array_push(combo.sprites, spr_c_adv_attack2_d)
array_push(combo.hitboxs_from_animation, list_hitbox_attack2)
array_push(combo.frames_combo_switch, 5)
array_push(combo.sprites, spr_c_adv_attack3_d)
array_push(combo.hitboxs_from_animation, list_hitbox_attack3)


pinceau = instance_create_layer(x, y, "Instances", obj_pinceau);
pinceau.obj_ = id;

list_grab = [] //(frame start, x offset, y offset, width, height, lifetime)
array_push(list_grab, [3, 0, 0, 0.6, 0.6, 5]);


cooldown = 0;
cooldown_limit = 10;
cooldown_speed_switch = 10;
cooldown_speed_switch_timer = cooldown_speed_switch;
attrape = noone;

coop_spacing_defense = 100;

// IDLE
sprite_iddle_down = spr_c_adv_iddle_d;
sprite_iddle_ds = spr_c_adv_iddle_ds;
sprite_iddle_s = spr_c_adv_iddle_ds;
sprite_iddle_us = spr_c_adv_iddle_us;
sprite_iddle_u = spr_c_adv_iddle_u;

// RUN
sprite_run_down = spr_c_adv_walk_d;
sprite_run_ds = spr_c_adv_walk_ds;
sprite_run_s = spr_c_adv_walk_ds;
sprite_run_us = spr_c_adv_walk_us;
sprite_run_u = spr_c_adv_walk_u;


function scr_find_best_flee_point(_enemy, _ally, _radius) {

    var best_score = -1;
    var best_x = x;
    var best_y = y;

    for (var a = 0; a < 360; a += 30) {

        var tx = x + lengthdir_x(_radius, a);
        var ty = y + lengthdir_y(_radius, a);

        // Inaccessible
        if (!mp_grid_path(grid, coop_path, x, y, tx, ty, true)) continue;

        var d_enemy = point_distance(tx, ty, _enemy.x, _enemy.y);
        var d_ally  = point_distance(tx, ty, _ally.x, _ally.y);

        // Proximité mur (raycast simple)
        var wall_dist = collision_line(
            tx, ty,
            tx + lengthdir_x(16, a),
            ty + lengthdir_y(16, a),
            obj_colision, true, true
        ) ? 1 : 0;

        // Score pondéré
        var _score =
            d_enemy * 1.5 +
            wall_dist * 200 -
            d_ally * 0.4;

        if (_score > best_score) {
            best_score = _score;
            best_x = tx;
            best_y = ty;
        }
    }

    return [best_x, best_y];
}

