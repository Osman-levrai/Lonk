// Paramètres de base
damage = 10;         // dégâts infligés
lifetime = 5;        // durée de vie en frames (par ex. 5 frames)
creator = noone;     // référence vers l'attaquant
index_attack = noone;

// Hitbox visuelle optionnelle
image_alpha = 0.3;   // juste pour debug (0 pour invisible)

already_hit = [];

knockback_duration = 5;
force = 2; 

hit_timer = 20;

knockback_onshield = 0;
hitstun_onshield = 0;

obj_hittable = [obj_ennemie_parent, player_parent];