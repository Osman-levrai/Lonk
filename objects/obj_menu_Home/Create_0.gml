// Inherit the parent event
event_inherited();

// Contrôleur de zones persistant (OST + spawns data-driven, zones.json)
audio_group_load(audiogroup_default);
if (!instance_exists(obj_zone)) instance_create_depth(0, 0, -10000, obj_zone);

// Titre (décoratif, non navigable)
var b_titre = scr_creer_bouton(400, room_height/9, spr_prot_test_rpg, spr_prot_test_rpg_hover, spr_prot_test_rpg_selected);

var b_libre     = scr_creer_bouton(700, 150, spr_rpg_proto_menu, spr_rpg_proto_menu_hover, spr_rpg_proto_menu_clicked, "Tour par tour libre", 150, 25);
var b_continuer = scr_creer_bouton(700, 220, spr_rpg_proto_menu, spr_rpg_proto_menu_hover, spr_rpg_proto_menu_clicked, "Continuer", 150, 25);
var b_ia        = scr_creer_bouton(700, 290, spr_rpg_proto_menu, spr_rpg_proto_menu_hover, spr_rpg_proto_menu_clicked, "Combat dresseur (vs IA)", 150, 25);
var b_pvp       = scr_creer_bouton(700, 350, spr_rpg_proto_menu, spr_rpg_proto_menu_hover, spr_rpg_proto_menu_clicked, "Combat dresseur (P1 vs P2)", 150, 25);
var b_sauvage   = scr_creer_bouton(700, 420, spr_rpg_proto_menu, spr_rpg_proto_menu_hover, spr_rpg_proto_menu_clicked, "Combat sauvage (capture)", 150, 25);
var b_config    = scr_creer_bouton(700, 490, spr_rpg_proto_menu, spr_rpg_proto_menu_hover, spr_rpg_proto_menu_clicked, "Configurer les boutons", 150, 25);

marge_x = -30;
marge_y = 0;

// Ordre du tableau = index utilisés dans le Step
array_push(boutons, b_libre);     // 0 — Tour par tour libre
array_push(boutons, b_continuer); // 1 — Overworld
array_push(boutons, b_ia);        // 2 — Combat dresseur vs IA
array_push(boutons, b_pvp);       // 3 — Combat dresseur P1 vs P2
array_push(boutons, b_sauvage);   // 4 — Combat sauvage (capture)
array_push(boutons, b_config);    // 5 — Remap des touches

actif = true

activer()
