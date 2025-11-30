// Inherit the parent event
event_inherited();

temporaire = true;
cooldown  = 1000 / RALENTISSEMENT_CHOIX;
cooldown_reset = 1000;

// Crée la première instance et stocke son ID unique dans la variable 'bouton1_id'
var bouton1_id = instance_create_layer(
    x +10, y+10, "Instances", bouton_parent
);

// Crée la deuxième instance et stocke son ID unique dans la variable 'bouton2_id'
var bouton2_id = instance_create_layer(
    x +10, y+30, "Instances", bouton_parent
);
fils = obj_enfant_irreel;
marge_x = -30;
marge_y = 0;

actif = false;
visible = false;
// --- MODIFICATION DIRECTE ET STOCKAGE DANS LE TABLEAU ---
bouton1_id.sprite_index = spr_rpg_proto_analyser;
bouton2_id.sprite_index = spr_rpg_proto_action;

// 2. Ajouter les IDs uniques au tableau pour la navigation
array_push(boutons, bouton1_id);
array_push(boutons, bouton2_id);
