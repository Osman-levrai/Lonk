event_inherited();

if (actif && timer_reset <= 0 && action_validee) {
    var b = boutons[index];
    if (variable_instance_exists(b, "is_info") && b.is_info
    && !(variable_instance_exists(b, "is_back") && b.is_back)) {
        action_validee = false;
        exit;
    }
    if (variable_instance_exists(b, "is_back") && b.is_back) {
        quitter();
    }
}
