// Inherit the parent event
event_inherited();

// Step Event de l'Objet Contrôleur de Menu

// --------------------------------------------------------
// 1. Déclaration des variables d'Input (Doit être dans le Step Event)
// --------------------------------------------------------
if (actif && timer_reset <= 0) {
    
    // ON UTILISE LA VARIABLE DU PARENT
    if (action_validee) {
        
        if (index == 0) {
            if (instance_exists(ennemie_choix)
            && variable_instance_exists(ennemie_choix, "creature_id")
            && ennemie_choix.creature_id != "") {
                overworld_tenter_capture(ennemie_choix);
            }
            instance_destroy(id);
        }
        else if (index == 1) {
            if (instance_exists(ennemie_choix)) instance_destroy(ennemie_choix);
            instance_destroy(id);
        }
    }
}