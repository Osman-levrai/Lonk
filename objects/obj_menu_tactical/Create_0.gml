// Inherit the parent event
event_inherited();

var b1 = instance_create_layer(0, 0, "Instances", bouton_parent);
b1.sprite_index = spr_rpg_proto_analyser;
b1.x_offset = 0;
b1.y_offset = 0;



var b3 = instance_create_layer(0, 0, "Instances", bouton_parent);
b3.sprite_index = spr_prot_test_rpg;
b3.x_offset = 0;
b3.y_offset = room_height/9;
fils = obj_enfant_irreel;


var b2 = instance_create_layer(0, 0, "Instances", bouton_parent);
b2.sprite_index = spr_prot_test_rpg;
b2.x_offset = 0;
b2.y_offset = room_height/2.5;
mere = obj_maman_irreel;


fils = obj_enfant_irreel;
marge_x = -30;
marge_y = 0;


// 2. Ajouter les IDs uniques au tableau pour la navigation
array_push(boutons, b1);

array_push(boutons, b3);
array_push(boutons, b2);