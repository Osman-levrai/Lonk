// Inherit the parent event
event_inherited();
if(InputCheck(INPUT_VERB.PAUSE)){
	activer();
}

if (actif && timer_reset <= 0) {

    if (action_validee) {

        if (index == 0) {
            // Continuer — Overworld
            room_goto_next()
        }
        else if (index == 1) {
            // Combat de dresseur contre l'IA
            global.combat_id  = "test_dresseur";
            global.combat_pvp = false;
            room_goto(rm_test_tbRPG);
        }
        else if (index == 2) {
            // Combat de dresseur en P1 vs P2 (hot-seat)
            global.combat_id  = "test_dresseur";
            global.combat_pvp = true;
            room_goto(rm_test_tbRPG);
        }
        else if (index == 3) {
            // Rencontre sauvage : créature capturable
            global.combat_id  = "test_sauvage";
            global.combat_pvp = false;
            room_goto(rm_test_tbRPG);
        }
        else if (index == 4) {
            var menu_config = instance_create_layer(0, 0, "Instances", obj_remap_menu);
            menu_config.parent = id;
            actif = false;
            tjrs_visible = false;
        }
    }
}
