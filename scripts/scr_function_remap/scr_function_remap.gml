/// @desc Renvoie l'index de l'image (frame) à afficher pour un input donné
/// @param {string} _name  Le nom renvoyé par la librairie Input (ex: "space", "face bottom")
/// @param {bool}   _is_gamepad  True si c'est une manette, False si clavier/souris
function scr_get_icon_index(_name, _is_gamepad) {
    
    // ============================================================
    // SI C'EST UNE MANETTE (Gamepad)
    // ============================================================
    if (_is_gamepad) {
        switch (_name) {
            // --- BOUTONS DE FACE (ABXY / Croix-Rond-Carré-Triangle) ---
            case "face bottom": return 0;  // Xbox: A | PS: Croix | Switch: B
            case "face right":  return 1;  // Xbox: B | PS: Rond  | Switch: A
            case "face left":   return 2;  // Xbox: X | PS: Carré | Switch: Y
            case "face top":    return 3;  // Xbox: Y | PS: Triangle | Switch: X
            
            // --- GACHETTES & ÉPAULES ---
            case "shoulder l":  return 4;  // L1 / LB
            case "shoulder r":  return 5;  // R1 / RB
            case "trigger l":   return 6;  // L2 / LT (Gachette analogique)
            case "trigger r":   return 7;  // R2 / RT (Gachette analogique)
            
            // --- SYSTÈME ---
            case "select":      return 8;  // Share / Select / Back / -
            case "start":       return 9;  // Options / Start / Menu / +
            case "guide":       return 10; // Bouton Home / PS / Xbox
            
            // --- STICKS ANALOGIQUES (Clics) ---
            case "thumbstick l click": return 11; // L3 (Clic stick gauche)
            case "thumbstick r click": return 12; // R3 (Clic stick droit)
            
            // --- CROIX DIRECTIONNELLE (D-PAD) ---
            case "dpad up":     return 13;
            case "dpad down":   return 14;
            case "dpad left":   return 15;
            case "dpad right":  return 16;
            
            // --- DIRECTIONS STICKS (Si utilisés comme boutons) ---
            case "thumbstick l up":    return 17; // Stick Gauche Haut
            case "thumbstick l down":  return 18; // Stick Gauche Bas
            case "thumbstick l left":  return 19; // Stick Gauche Gauche
            case "thumbstick l right": return 20; // Stick Gauche Droite
            
            // Par défaut (si icône inconnue), on renvoie une frame vide ou un "?"
            default: return 21; 
        }
    }
    
    // ============================================================
    // SI C'EST CLAVIER / SOURIS
    // ============================================================
    else {
        switch (_name) {
            // --- SOURIS ---
            case "mouse button left":   return 0; // Clic Gauche
            case "mouse button right":  return 1; // Clic Droit
            case "mouse button middle": return 2; // Clic Molette
            
            // --- TOUCHES DE JEU CLASSIQUES ---
            case "space":   return 3;  // Espace
            case "enter":   return 4;  // Entrée
            case "escape":  return 5;  // Echap
            case "backspace": return 6; // Retour arrière
            
            // --- FLÈCHES ---
            case "up":      return 7;
            case "down":    return 8;
            case "left":    return 9;
            case "right":   return 10;
            
            // --- LETTRES (ZQSD / WASD) ---
            case "w": case "z": return 11; // Frame générique "Z/W" ou juste Z
            case "a": case "q": return 12; // Frame générique "Q/A"
            case "s": return 13;
            case "d": return 14;
            case "e": return 15;
            case "f": return 16;
            case "r": return 17; // Souvent Reload
            case "shift": return 18; // Majuscule
            case "ctrl":  return 19; // Control
            case "alt":   return 20; 
            case "tab":   return 21; 
            
            // Par défaut (touche inconnue ou lettre simple)
            default: return 22; // Une frame vide ou générique "KEY"
        }
    }
}