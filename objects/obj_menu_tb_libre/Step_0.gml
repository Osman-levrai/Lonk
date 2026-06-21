if (!actif || timer_reset > 0) {
    event_inherited();
    exit;
}

// Défilement catalogue avant la navigation standard
if (phase < 2) {
    var _total = array_length(combat_libre_liste_ids(liste_type()));
    var _max_scroll = max(0, _total - liste_visible);
    if (keyboard_check(vk_shift) && InputPressed(INPUT_VERB.DOWN)) {
        liste_scroll = min(liste_scroll + 1, _max_scroll);
        rebuild_boutons();
        exit;
    }
    if (keyboard_check(vk_shift) && InputPressed(INPUT_VERB.UP)) {
        liste_scroll = max(liste_scroll - 1, 0);
        rebuild_boutons();
        exit;
    }
}

event_inherited();

if (!action_validee) exit;

var b = boutons[index];

if (variable_instance_exists(b, "is_slot") && b.is_slot) {
    slot_focus = b.slot_idx;
    liste_scroll = 0;
    preview_id = slot_id_actuel();
    rebuild_boutons();
    action_validee = false;
    exit;
}

if (variable_instance_exists(b, "is_pick") && b.is_pick) {
    assigner_slot(b.pick_id);
    rebuild_boutons();
    action_validee = false;
    exit;
}

if (variable_instance_exists(b, "is_clear") && b.is_clear) {
    vider_slot();
    rebuild_boutons();
    action_validee = false;
    exit;
}

if (variable_instance_exists(b, "is_mode") && b.is_mode) {
    global.combat_libre.mode = b.mode_id;
    if (b.mode_id != "p1_p2") {
        global.combat_libre.camp_humain = combat_libre_camp_humain_pour_mode(b.mode_id);
    }
    rebuild_boutons();
    action_validee = false;
    exit;
}

if (variable_instance_exists(b, "is_camp") && b.is_camp) {
    global.combat_libre.camp_humain = b.camp_id;
    rebuild_boutons();
    action_validee = false;
    exit;
}

if (variable_instance_exists(b, "is_ia") && b.is_ia) {
    global.combat_libre.ia_type = b.ia_id;
    rebuild_boutons();
    action_validee = false;
    exit;
}

if (variable_instance_exists(b, "is_back") && b.is_back) {
    if (phase > 0) {
        phase--;
        slot_focus = 0;
        liste_scroll = 0;
        rebuild_boutons();
        action_validee = false;
    } else {
        quitter();
    }
    exit;
}

if (variable_instance_exists(b, "is_next") && b.is_next) {
    if (phase < 2) {
        phase++;
        slot_focus = 0;
        liste_scroll = 0;
        rebuild_boutons();
        action_validee = false;
    } else {
        global.combat_libre_active = true;
        combat_libre_appliquer_mode(global.combat_libre);
        room_goto(rm_test_tbRPG);
    }
    exit;
}

action_validee = false;
