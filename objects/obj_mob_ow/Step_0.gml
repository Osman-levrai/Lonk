if (global.game_paused) exit;
if (instance_exists(obj_dialogue_manager) && obj_dialogue_manager.active) exit;

image_index_precedent = image_index;
event_inherited();

if (capture_cooldown > 0) capture_cooldown -= 1;
if (attack_cd > 0) attack_cd -= 1;
if (contact_cooldown > 0) contact_cooldown -= 1;

// Stun après coup reçu
if (hit_timer > 0) {
    hit_timer--;
    if (hit_timer <= 0) {
        hspeed = 0;
        vspeed = 0;
        if (ow_state == "attaque") ow_state = aggro_actif ? "aggro" : "calme";
    } else {
        exit;
    }
}

// Animation d'attaque directionnelle (hitbox à atk_hit_frame)
if (ow_state == "attaque") {
    if (instance_exists(ow_target)) {
        var _dir = point_direction(x, y, ow_target.x, ow_target.y);
        facing_x = lengthdir_x(1, _dir);
        facing_y = lengthdir_y(1, _dir);
    }
    if (creature_id != "") mob_ow_appliquer_visuel(id, creature_id, facing_x, facing_y, "attack");
    image_index += atk_anim_speed;
    var _frame = floor(image_index);
    if (!atk_hit_done && _frame >= atk_hit_frame) {
        atk_hit_done = true;
        ow_spawn_attack_hitbox(ow_target);
    }
    if (_frame >= sprite_get_number(sprite_index) - 1) {
        image_index = 0;
        ow_state = aggro_actif ? "aggro" : "calme";
        ow_target = noone;
        if (creature_id != "") mob_ow_appliquer_visuel(id, creature_id, facing_x, facing_y, "idle");
        sprite_get_hit = (atk_sprite_hit != -1) ? atk_sprite_hit : sprite_index;
    }
    exit;
}

// Surprise à la détection du joueur
if (ow_state == "surprise") {
    if (creature_id != "") mob_ow_appliquer_visuel(id, creature_id, facing_x, facing_y, "surprise");
    image_speed = 0.2;
    surprise_timer--;
    if (instance_exists(surprise_fx)) surprise_fx.y = y - 28;
    if (surprise_timer <= 0) {
        ow_state = "aggro";
        image_speed = 1;
        if (instance_exists(surprise_fx)) {
            instance_destroy(surprise_fx);
            surprise_fx = noone;
        }
    }
    exit;
}

if (!peut_jouer) exit;

var _p = instance_exists(player_parent) ? instance_find(player_parent, 0) : noone;
if (_p == noone) exit;

var _dist = point_distance(x, y, _p.x, _p.y);
var _aggro_avant = aggro_actif;

if (_dist <= portee_aggro) {
    aggro_actif = true;
} else if (aggro_actif && _dist > portee_aggro * 1.4) {
    aggro_actif = false;
    ow_state = "calme";
}

// Transition calme → aggro : pause surprise + effet
if (aggro_actif && !_aggro_avant && ow_state == "calme") {
    ow_state = "surprise";
    surprise_timer = surprise_duration;
    image_index = 0;
    var _dir0 = point_direction(x, y, _p.x, _p.y);
    facing_x = lengthdir_x(1, _dir0);
    facing_y = lengthdir_y(1, _dir0);
    if (!instance_exists(surprise_fx)) {
        surprise_fx = instance_create_layer(x, y - 28, "Instances", obj_alert);
        surprise_fx.sprite_index = spr_efct_proto_surprise;
        surprise_fx.depth = depth - 1;
    }
}

var _bouge = false;

if (!in_knockback) {
    if (aggro_actif && ow_state == "aggro") {
        if (_dist <= portee_attaque && attack_cd <= 0) {
            ow_commencer_attaque(_p);
        } else if (ow_state != "attaque") {
            var _dir = point_direction(x, y, _p.x, _p.y);
            x += lengthdir_x(vitesse_ow * 1.15, _dir);
            y += lengthdir_y(vitesse_ow * 1.15, _dir);
            facing_x = lengthdir_x(1, _dir);
            facing_y = lengthdir_y(1, _dir);
            _bouge = true;
        }
    } else if (!aggro_actif && deplacement == "errance") {
        if (wander_timer <= 0) {
            wander_tx = home_x + random_range(-wander_radius, wander_radius);
            wander_ty = home_y + random_range(-wander_radius, wander_radius);
            wander_timer = irandom_range(40, 120);
        } else {
            wander_timer -= 1;
            if (point_distance(x, y, wander_tx, wander_ty) > 8) {
                var _dir2 = point_direction(x, y, wander_tx, wander_ty);
                x += lengthdir_x(vitesse_ow * 0.6, _dir2);
                y += lengthdir_y(vitesse_ow * 0.6, _dir2);
                facing_x = lengthdir_x(1, _dir2);
                facing_y = lengthdir_y(1, _dir2);
                _bouge = true;
            }
        }
    } else if (!aggro_actif && deplacement == "poursuite" && _dist <= portee_aggro) {
        var _dir3 = point_direction(x, y, _p.x, _p.y);
        x += lengthdir_x(vitesse_ow, _dir3);
        y += lengthdir_y(vitesse_ow, _dir3);
        facing_x = lengthdir_x(1, _dir3);
        facing_y = lengthdir_y(1, _dir3);
        _bouge = true;
    }
}

if (creature_id != "") {
    mob_ow_appliquer_visuel(id, creature_id, facing_x, facing_y, _bouge ? "run" : "idle");
    if (atk_sprite_hit != -1) sprite_get_hit = atk_sprite_hit;
    else sprite_get_hit = sprite_index;
}
depth = -bbox_bottom;

if (capture_cooldown <= 0 && InputPressed(INPUT_VERB.GRAB) && _dist <= portee_capture) {
    capture_cooldown = 90;
    overworld_tenter_capture(id);
}

if (hp <= 0) {
    peut_jouer = false;
    touchable = false;
    aggro_actif = false;
    hspeed = 0;
    vspeed = 0;
    if (!instance_exists(menu_choix)) {
        menu_choix = instance_create_layer(0, 0, "Instances_1", obj_menu_choix);
        menu_choix.pause_le_jeu = false;
        menu_choix.ennemie_choix = id;
    }
    menu_choix.activer();
}
