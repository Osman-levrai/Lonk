// Paramètres de base
damage = 10;         // dégâts infligés
lifetime = 5;        // durée de vie en frames (par ex. 5 frames)
creator = noone;     // référence vers l'attaquant
index_attack = noone;

// Hitbox visuelle optionnelle
constant_hitbox =false
already_hit = [];

knockback_duration = 5;
force = 2; 

hit_timer = 20;

knockback_onshield = 0;
hitstun_onshield = 0;

projectile = false;

obj_hittable = [obj_ennemie_parent, player_parent];