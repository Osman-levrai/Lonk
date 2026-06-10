// Inherit the parent event
event_inherited();

timer_reset = 15;
var attack = instance_create_layer(0, 0, "Instances", bouton_parent);
attack.sprite_index = spr_hud_config_attaque;
attack.x_offset = 0;
attack.y_offset = 0;


var defense = instance_create_layer(0, 0, "Instances", bouton_parent);
defense.sprite_index = spr_hud_config_test;
defense.x_offset = 0;
defense.y_offset = 120;

var controle = instance_create_layer(0, 0, "Instances", bouton_parent);
controle.sprite_index = spr_hud_config_controle;
controle.x_offset = 0;
controle.y_offset = 240;


caractere = noone;
parent = obj_menu_tactical;

// 2. Ajouter les IDs uniques au tableau pour la navigation
array_push(boutons, attack);
array_push(boutons, defense);
array_push(boutons, controle);
actif = false;
desactiver_boutons();

pause_le_jeu = false;