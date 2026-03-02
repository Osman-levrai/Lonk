// ============================================================
// CREATE EVENT - obj_viseur
// ============================================================

parent = noone;
vitesse = 8;           // Vitesse de déplacement du viseur
distance_max = 150;    // Rayon max autour du joueur
distance_base = 80;    // Distance "par défaut" devant le joueur quand on ne touche à rien
shoot_arme = noone;
image_speed = 0;       

// Position relative actuelle
rel_x = 50; 
rel_y = 0;

// ------------------------------------------------------------
// 1. MISE A JOUR DE LA POSITION (Applique les calculs)
// ------------------------------------------------------------
function update_position() 
{
    visible = true;
    
    // SÉCURITÉ
    if (!instance_exists(parent)) {
        instance_destroy(); 
        return;
    }
    
    // APPLICATION FINALE
    x = parent.x + rel_x;
    y = parent.y + rel_y;
}

// ------------------------------------------------------------
// 2. DEPLACEMENT MANUEL (Joueur contrôle)
// ------------------------------------------------------------
function deplacement_viseur()
{
    var _joue_manette = InputDeviceIsGamepad(InputPlayerGetDevice());
    
    // On marque si le joueur est en train de toucher aux contrôles
    var _input_active = false; 

    if (!_joue_manette) {
        // --- SOURIS ---
        // La souris est toujours "active" d'une certaine manière
        // Mais tu peux décider de ne pas lisser si c'est la souris
        rel_x = mouse_x - parent.x;
        rel_y = mouse_y - parent.y;
        _input_active = true;
    } 
    else {
        // --- MANETTE ---
        var _input_h = InputCheck(INPUT_VERB.RIGHT) - InputCheck(INPUT_VERB.LEFT);
        var _input_v = InputCheck(INPUT_VERB.DOWN) - InputCheck(INPUT_VERB.UP);
        
        if (_input_h != 0 || _input_v != 0) {
            rel_x += _input_h * vitesse;
            rel_y += _input_v * vitesse;
            _input_active = true;
        }
    }
	parent.entrain_viser = true;
	var _angle_regard = point_direction(0, 0, rel_x, rel_y);
	if(shoot_arme){
		shoot_arme.parent = id
		if (InputCheck(INPUT_VERB.ATTACK)){
			if (!shoot_arme.en_mouvement) {
                
                // Positionnement
                if (shoot_arme.tir_de_parent) {
                    shoot_arme.x = parent.x;
                    shoot_arme.y = parent.y;
                } else {
                    shoot_arme.x = x; 
                    shoot_arme.y = y;
                }
                
                // On donne la direction dans TOUS les cas (très important !)
                shoot_arme.direction_tir = _angle_regard; 
                
                // On déclenche le tir
                shoot_arme.shoot();
            }
            
        } else if (shoot_arme.ephemere) {
            // Si on lâche le bouton et que c'est un rayon/épée (pas éphémère), on cache
            shoot_arme.visible = false;
        }
	}
	
    parent.last_dir_x = lengthdir_x(1, _angle_regard);
    parent.last_dir_y = lengthdir_y(1, _angle_regard);
    // CLAMPING (Distance Max)
    var _dist = point_distance(0, 0, rel_x, rel_y);
    if (_dist > distance_max) {
        var _dir = point_direction(0, 0, rel_x, rel_y);
        rel_x = lengthdir_x(distance_max, _dir);
        rel_y = lengthdir_y(distance_max, _dir);
    }
    
    return _input_active; // Retourne TRUE si le joueur touche au stick
}

// ------------------------------------------------------------
// 3. RETOUR FLUIDE (NOUVELLE FONCTION)
// ------------------------------------------------------------
function revenir_position_base(_smooth_factor = 0.15)
{
    if (!instance_exists(parent)) return;

    // A. Calculer l'angle où regarde le joueur
    // last_dir_x/y donne la direction (ex: 1,0 ou 0,-1)
    var _angle_joueur = point_direction(0, 0, parent.last_dir_x, parent.last_dir_y);

    // B. Calculer la position cible relative (ex: 80px devant le nez du joueur)
    var _target_x = lengthdir_x(distance_base, _angle_joueur);
    var _target_y = lengthdir_y(distance_base, _angle_joueur);

    // C. Interpolation (Lerp) pour un mouvement fluide
    // Le smooth_factor détermine la vitesse (0.1 = lent, 0.5 = rapide)
    rel_x = lerp(rel_x, _target_x, _smooth_factor);
    rel_y = lerp(rel_y, _target_y, _smooth_factor);
    
    // Optionnel : Snap si très proche pour éviter les micro-calculs infinis
    if (point_distance(rel_x, rel_y, _target_x, _target_y) < 1) {
        rel_x = _target_x;
        rel_y = _target_y;
    }
}