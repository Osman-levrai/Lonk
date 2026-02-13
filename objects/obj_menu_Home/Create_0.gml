// Inherit the parent event
event_inherited();



var b3 = instance_create_layer(0, 0, "Instances", bouton_parent);
b3.sprite_index = spr_prot_test_rpg;
b3.sprite_initial = spr_prot_test_rpg;
b3.sprite_hover = spr_prot_test_rpg_hover
b3.sprite_selected = spr_prot_test_rpg_selected
b3.x_offset = 400;
b3.y_offset = room_height/9;


var b2 = instance_create_layer(0, 0, "Instances", bouton_parent);
b2.sprite_index = spr_rpg_proto_menu
b2.sprite_initial = spr_rpg_proto_menu
b2.sprite_hover = spr_rpg_proto_menu_hover
b2.sprite_selected = spr_rpg_proto_menu_clicked
b2.texte = "Continuer"
b2.padding_x = 150
b2.padding_y = 50
b2.x_offset = 400;
b2.y_offset = 200;


marge_x = -30;
marge_y = 0;


// 2. Ajouter les IDs uniques au tableau pour la navigation

array_push(boutons, b3);
array_push(boutons, b2);
actif = true

activer()