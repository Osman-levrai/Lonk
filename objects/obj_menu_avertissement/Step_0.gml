if (!actif || timer_reset > 0) exit;

if (input_attente_relachement) {
    if (!InputCheck(INPUT_VERB.ACCEPT) && !InputCheck(INPUT_VERB.PAUSE)) {
        input_attente_relachement = false;
    }
}

if (InputPressed(INPUT_VERB.PAUSE) && !input_attente_relachement) {
    input_attente_relachement = true;
    annuler();
    exit;
}

event_inherited();

if (action_validee) {
    action_validee = false;
    if (index == 0) {
        annuler();
    } else if (index == 1) {
        valider();
    }
}
