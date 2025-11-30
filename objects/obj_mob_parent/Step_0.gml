// Step Event de obj_mob_parent

// 1. DÉTECTION ET GESTION DE LA CIBLE (Hors état de poursuite)
if (state != "CHASE") {
    
    var _mere = instance_find(maman, 0);
    var _enfant = instance_find(enfant, 0);
    
    var _cible_proche = noone;
    var _dist_min = agro_range;
    
    // Logique pour trouver la cible la plus proche dans la zone d'agro
    if (instance_exists(_mere) && distance_to_object(_mere) < _dist_min) {
        _cible_proche = _mere;
        _dist_min = distance_to_object(_mere);
    }
    if (instance_exists(_enfant) && distance_to_object(_enfant) < _dist_min) {
        _cible_proche = _enfant;
    }
    
    // Si une cible est détectée
    if (_cible_proche != noone) {
        target = _cible_proche;
        state = "CHASE";
    }
}

// 2. MACHINE À ÉTATS
switch (state) {
    
    case "IDLE":
        // Reste sur place
        speed = 0;
        break;
        
    case "CHASE":
        // Mouvement vers la cible et vérification de collision
        if (target != noone) {
            
            // Poursuite de la cible
            move_towards_point(target.x, target.y, speed_base);
            
            // Vérifier si la cible est toujours à portée d'agro
            if (distance_to_object(target) > agro_range * 1.5) { 
                target = noone;
                state = "IDLE";
            }
            
            // 3. VÉRIFICATION DE LA COLLISION (DÉCLENCHEMENT DU COMBAT)
            if (place_meeting(x, y, target)) {
                
                // Arrêter le mouvement et geler le mob
                speed = 0; 
                state = "COMBAT_TRIGGERED";
                
                // Lancer la fonction de transition vers le combat
                // Vous devez créer ce script "scr_start_combat" (voir section 3)
                scr_start_combat(target, encounter_mob_list, encounter_pos_list);
            }
            
        } else {
            // Si la cible a disparu, revenir à IDLE
            state = "IDLE";
        }
        break;
        
    case "COMBAT_TRIGGERED":
        // Le mob est figé en attendant le changement de salle
        speed = 0;
        break;
}