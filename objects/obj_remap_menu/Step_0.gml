// ============================================================
// ÉTAT 1 : EN COURS DE REMAPPING (On attend une touche)
// ============================================================
if (is_remapping) {
    
    // La librairie Input scanne pour voir si le joueur appuie sur qqch
    // (Cela détecte Clavier, Souris ET Manette en même temps)
    var _new_binding = input_binding_scan_tick();
    
    // Si une touche valide est détectée
    if (_new_binding != undefined) {
        
        // 1. On applique la nouvelle touche au verbe en cours
        // "input_binding_set_safe" échange automatiquement si la touche est déjà prise ailleurs
        input_binding_set_safe(remapping_verb, _new_binding);
        
        // 2. On arrête le mode remapping
        is_remapping = false;
        remapping_verb = "";
    }
    
    // Optionnel : Annuler avec Echap (Hardcodé pour sécurité)
    if (keyboard_check_pressed(vk_escape)) {
        input_binding_scan_abort(); // On dit à la librairie d'arrêter de scanner
        is_remapping = false;
    }
    
    // IMPORTANT : On arrête le code ici pour ne pas bouger le menu pendant qu'on configure
    exit; 
}

// ============================================================
// ÉTAT 2 : NAVIGATION DANS LE MENU
// ============================================================

// Navigation Haut
if (input_check_pressed("up")) {
    selection_index--;
    if (selection_index < 0) selection_index = array_length(verb_list) - 1;
}

// Navigation Bas
if (input_check_pressed("down")) {
    selection_index++;
    if (selection_index >= array_length(verb_list)) selection_index = 0;
}

// Validation (Entrer en mode modification)
// On utilise "confirm" (souvent A ou Entrée)
if (input_check_pressed("confirm") || input_check_pressed("jump")) { // Adapte selon ton verbe de validation
    
    is_remapping = true;
    remapping_verb = verb_list[selection_index];
    
    // On lance le processus de scan de la librairie Input
    input_binding_scan_start(function(_binding) {
        // Filtre : On peut interdire certaines touches ici si besoin.
        // Return true = on accepte tout.
        return true; 
    });
}