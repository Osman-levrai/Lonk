// Create Event de obj_menu_item_parent

// --- 1. Variables d'États Visuels et Textuels ---
item_state = "NORMAL"; // États possibles: "NORMAL", "HOVER", "CLICKED"
action_locked = false; // Empêche l'activation si true (pour les transitions)

// Les sprites doivent être définis dans l'éditeur d'objets ou par l'enfant.
// Assurez-vous que le sprite_index a au moins 3 sous-images:
// SubImage 0: NORMAL
// SubImage 1: HOVER (Visionner)
// SubImage 2: CLICKED (Cliquer)
image_speed = 0; // L'animation sera gérée manuellement par l'état

// --- 2. Configuration de l'Action ---
// Script ou fonction à exécuter lors du clic
action_script = undefined; 
// Menu à ouvrir après l'action (doit être l'ID de l'objet du sous-menu)
target_menu = noone; 
// Arguments optionnels à passer au script d'action
action_arguments = [];
