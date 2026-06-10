// Inherit the parent event
event_inherited();

var b3 = instance_create_layer(0, 0, "Instances", bouton_parent);
b3.sprite_index = spr_rpg_proto_menu
b3.sprite_initial = spr_rpg_proto_menu
b3.sprite_hover = spr_rpg_proto_menu_hover
b3.sprite_selected = spr_rpg_proto_menu_clicked
b3.texte = "Accepter"
b3.x_offset = 400;
b3.y_offset = room_height/1.3;

var b2 = instance_create_layer(0, 0, "Instances", bouton_parent);
b2.sprite_index = spr_rpg_proto_menu
b2.sprite_initial = spr_rpg_proto_menu
b2.sprite_hover = spr_rpg_proto_menu_hover
b2.sprite_selected = spr_rpg_proto_menu_clicked
b2.texte = "TUER"
b2.x_offset = 400;
b2.y_offset = room_height/1.5;


ennemie_choix = noone;
marge_x = -30;
marge_y = 0;



// 2. Ajouter les IDs uniques au tableau pour la navigation

array_push(boutons, b3);
array_push(boutons, b2);
actif = false
desactiver_boutons()