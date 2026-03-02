// Inherit the parent event
event_inherited();

var b3 = scr_creer_bouton(400, room_height/9, spr_prot_test_rpg, spr_prot_test_rpg_hover, spr_prot_test_rpg_selected);

var b2 = scr_creer_bouton(700, 400, spr_rpg_proto_menu, spr_rpg_proto_menu_hover, spr_rpg_proto_menu_clicked, "Configurer les boutons", 150, 25);

var b1 = scr_creer_bouton(700, 200, spr_rpg_proto_menu, spr_rpg_proto_menu_hover, spr_rpg_proto_menu_clicked, "Continuer", 150, 25);

var b4 = scr_creer_bouton(700, 300, spr_rpg_proto_menu, spr_rpg_proto_menu_hover, spr_rpg_proto_menu_clicked, "Beta test", 150, 25);



marge_x = -30;
marge_y = 0;


// 2. Ajouter les IDs uniques au tableau pour la navigation

array_push(boutons, b4);
array_push(boutons, b2);
array_push(boutons, b1);


actif = true

activer()