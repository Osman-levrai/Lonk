if (!active) exit;
if (current_dialogue_pauses) global.game_paused = true;

// Mode choix (fin de dialogue)
if (choix_mode) {
    var _n = array_length(choix_list);
    if (_n > 0) {
        if (InputReleased(INPUT_VERB.UP))   choix_index = (choix_index - 1 + _n) mod _n;
        if (InputReleased(INPUT_VERB.DOWN)) choix_index = (choix_index + 1) mod _n;
        if (InputPressed(INPUT_VERB.ACCEPT)) {
            var _c = choix_list[choix_index];
            var _act = variable_struct_exists(_c, "action") ? _c.action : "rien";
            var _ref = pnj_ref;
            terminer_dialogue();
            ow_dialogue_action(_ref, _act);
            InputVerbConsume(INPUT_VERB.ACCEPT);
        }
    }
    exit;
}
// 1. INPUT (Espace ou Clic)
var _confirm_key = (InputCheck(INPUT_VERB.ACCEPT));

// 2. GESTION DU TYPEWRITER (Machine à écrire)
is_speaking = (char_index < string_length(dialogue_complet));

// --- Animation Portrait et Box (Tourne toujours) ---
portrait_frame += (is_speaking ? 0.2 : 0.05); 
box_frame += 0.1;
actor_bg_frame += 0.1;


if (is_speaking) {

    while (string_char_at(dialogue_complet, char_index + 1) == "[") {
        var _end_tag = string_pos_ext("]", dialogue_complet, char_index + 1);
        if (_end_tag > 0) char_index = _end_tag; // On saute tout le tag
        else break; // Sécurité si tag mal fermé
    }

    // B. Avancer le texte
    char_timer++;
    if (char_timer >= 1) { 
        char_timer = 0;
        char_index++;
    }

    // C. Gestion du SKIP MANUEL
    // On regarde si la ligne a "no_skip"
    var _line_data = dialogue_data.lignes[dialogue_index];
    var _forbid_skip = variable_struct_exists(_line_data, "no_skip") ? _line_data.no_skip : false;

    // Si on appuie sur espace ET qu'on a le droit de skip
    if (_confirm_key && !_forbid_skip) {
        char_index = string_length(dialogue_complet); // On finit instantanément
    }

} else {
    // QUAND LE TEXTE EST FINI...
    
    var _passer_la_suite = false;

    // A. Timer Automatique (Cinématique)
    if (line_duration > 0) {
        line_timer++;
        if (line_timer >= line_duration) {
            _passer_la_suite = true;
        }
    }

    // B. Input Manuel (Sauf si le timer force l'attente, optionnel)
    // Ici, on autorise le joueur à passer même s'il y a un timer (plus ergonomique)
    // Si tu veux bloquer le joueur pendant le timer, retire "|| _confirm_key"
    if (_confirm_key || _passer_la_suite) {
        dialogue_index++;
        InputVerbConsume(INPUT_VERB.ACCEPT)
        if (dialogue_index < array_length(dialogue_data.lignes)) {
            charger_ligne(dialogue_index);
        } else {
            if (variable_struct_exists(dialogue_data, "fin")) {
                var _fin = dialogue_data.fin;
                if (variable_struct_exists(_fin, "choix") && array_length(_fin.choix) > 0) {
                    choix_mode = true;
                    choix_list = _fin.choix;
                    choix_index = 0;
                    InputVerbConsume(INPUT_VERB.ACCEPT);
                } else {
                    var _ref = pnj_ref;
                    terminer_dialogue();
                    ow_dialogue_appliquer_fin(_ref, _fin);
                    InputVerbConsume(INPUT_VERB.ACCEPT);
                }
            } else {
                terminer_dialogue();
                InputVerbConsume(INPUT_VERB.ACCEPT);
            }
        }
    }
}