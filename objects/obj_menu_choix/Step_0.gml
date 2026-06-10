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

        }
        else if (index == 1) {
			instance_destroy(ennemie_choix)
			instance_destroy(id)
        }
    }
}