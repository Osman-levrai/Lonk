// Inherit the parent event
event_inherited();
if (InputPressed(INPUT_VERB.PAUSE) && !actif) {
    activer();
}

if (actif && timer_reset <= 0) {

    if (action_validee) {

        if (index == 0) {
            var menu_libre = instance_create_layer(0, 0, "Instances", obj_menu_tb_libre);
            menu_libre.parent = id;
            actif = false;
            tjrs_visible = false;
        }
        else if (index == 1) {
            global.combat_libre_active = false;
            global.combat_ia_joueur = false;
            global.combat_ia_ennemi = true;
            global.combat_ia_type = "aleatoire";
            room_goto_next();
        }
        else if (index == 2) {
            global.combat_libre_active = false;
            global.combat_camp_humain = "joueur";
            global.combat_ia_joueur = false;
            global.combat_ia_ennemi = true;
            global.combat_ia_type = "aleatoire";
            global.combat_id  = "test_dresseur";
            global.combat_pvp = false;
            room_goto(rm_test_tbRPG);
        }
        else if (index == 3) {
            global.combat_libre_active = false;
            global.combat_camp_humain = "";
            global.combat_ia_joueur = false;
            global.combat_ia_ennemi = false;
            global.combat_ia_type = "aleatoire";
            global.combat_id  = "test_dresseur";
            global.combat_pvp = true;
            room_goto(rm_test_tbRPG);
        }
        else if (index == 4) {
            global.combat_libre_active = false;
            global.combat_camp_humain = "joueur";
            global.combat_ia_joueur = false;
            global.combat_ia_ennemi = true;
            global.combat_ia_type = "aleatoire";
            global.combat_id  = "test_sauvage";
            global.combat_pvp = false;
            room_goto(rm_test_tbRPG);
        }
        else if (index == 5) {
            var menu_config = instance_create_layer(0, 0, "Instances", obj_remap_menu);
            menu_config.parent = id;
            actif = false;
            tjrs_visible = false;
        }
    }
}
