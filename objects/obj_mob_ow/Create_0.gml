event_inherited();

ow_id = "";
creature_id = "";
creature_nom = { fr: "", eng: "", jap: "" };
taux_capture = 0.3;
hp = 50;
max_hp = 50;
capture_cooldown = 0;

deplacement = "errance";
vitesse_ow = 1.2;
portee_capture = 90;
portee_aggro = 220;

home_x = x;
home_y = y;
wander_radius = 80;
wander_timer = 0;
wander_tx = x;
wander_ty = y;
facing_x = 0;
facing_y = 1;

aggro_actif = false;
ow_state = "calme"; // calme | surprise | aggro | attaque
ow_target = noone;
surprise_timer = 0;
surprise_duration = 45;
surprise_fx = noone;

// Attaque (valeurs par défaut, écrasées par mob_ow_apply_attack_config)
portee_attaque = 52;
attack_damage = 10;
attack_cd = 0;
atk_knockback_force = 5;
atk_knockback_duration = 14;
atk_hit_stun = 18;
atk_cooldown_cfg = 50;
atk_hit_frame = 1;
atk_anim_speed = 0.3;
atk_hit_done = false;
atk_sprite_hit = -1;
ow_sprite_attack_fallback = -1;

contact_damage = 0;
contact_knockback = 4;
contact_stun = 14;
contact_cooldown = 0;
contact_cooldown_cfg = 24;

touchable = true;
peut_jouer = true;
hit_timer = 0;
menu_choix = noone;
invulnerable = false;
image_index_precedent = 0;

configurer = function(_def) {
    data_init();
    if (variable_struct_exists(_def, "deplacement")) deplacement = _def.deplacement;
    if (variable_struct_exists(_def, "vitesse")) vitesse_ow = _def.vitesse;
    if (variable_struct_exists(_def, "portee_aggro")) portee_aggro = _def.portee_aggro;
    mob_creature_attach(id, creature_id);
    mob_ow_apply_attack_config(id, creature_id, _def);
    ow_appliquer_hp(id, _def);
    sprite_get_hit = (atk_sprite_hit != -1) ? atk_sprite_hit : sprite_index;
    mask_index = sprite_index;
    home_x = x; home_y = y;
    depth = -bbox_bottom;

    var _ctrl = instance_find(objCombat_tactical, 0);
    if (instance_exists(_ctrl) && variable_instance_exists(_ctrl, "_ennemies_array")) {
        array_push(_ctrl._ennemies_array, self);
    }
};

ow_commencer_attaque = function(_cible) {
    if (ow_state == "attaque" || attack_cd > 0) return false;
    if (!instance_exists(_cible)) return false;
    ow_target = _cible;
    ow_state = "attaque";
    atk_hit_done = false;
    image_index = 0;
    attack_cd = atk_cooldown_cfg;
    var _dir = point_direction(x, y, _cible.x, _cible.y);
    facing_x = lengthdir_x(1, _dir);
    facing_y = lengthdir_y(1, _dir);
    if (creature_id != "") mob_ow_appliquer_visuel(id, creature_id, facing_x, facing_y, "attack");
    flash_alpha = 2;
    return true;
};

ow_spawn_attack_hitbox = function(_cible) {
    if (!instance_exists(_cible)) return;
    var _dir = point_direction(x, y, _cible.x, _cible.y);
    var _hx = x + lengthdir_x(portee_attaque * 0.45, _dir);
    var _hy = y + lengthdir_y(portee_attaque * 0.45, _dir);
    var _hb = instance_create_layer(_hx, _hy, "Instances", obj_hitbox);
    _hb.creator = id;
    _hb.damage = attack_damage;
    _hb.lifetime = 8;
    _hb.knockback_force = atk_knockback_force;
    _hb.knockback_duration = atk_knockback_duration;
    _hb.hit_timer = atk_hit_stun;
    _hb.knockback_onshield = atk_knockback_force * 0.6;
    _hb.hitstun_onshield = max(8, atk_hit_stun * 0.6);
    _hb.already_hit = [];
    _hb.image_xscale = 1.4;
    _hb.image_yscale = 1.4;
    _hb.image_angle = _dir;
};
