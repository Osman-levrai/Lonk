if (instance_exists(mere) && instance_exists(fils)) {
    
    // ==========================================================================================
    // DOCUMENTATION DU SYSTÈME DE CORDE (Verlet Integration - Top Down - Rétractable)
    // ==========================================================================================
    // 1. ANCRAGE : La corde est attachée au Fils (index 0) et à la Mère (index nb_segments).
    // 2. RETRACTION : La corde avale le "mou" doucement pour rester tendue, sans traverser les murs.
    // 3. LAISSE : Si la corde est au max, le joueur (Fils) est bloqué physiquement.
    // ==========================================================================================

    // --- 1. Initialisation des ancres ---
    segments_x[0] = fils.x;
    segments_y[0] = fils.y;
    segments_x[nb_segments] = mere.x;
    segments_y[nb_segments] = mere.y;
	if (!rope_initialized) {
    for (var i = 0; i <= nb_segments; i++) {
        var t = i / nb_segments;
        
        segments_x[i] = lerp(fils.x, mere.x, t);
        segments_y[i] = lerp(fils.y, mere.y, t);
        
        prev_segments_x[i] = segments_x[i];
        prev_segments_y[i] = segments_y[i];
    }
    
    rope_initialized = true;
}

    // Initialisation sécurité (première frame)
    if (prev_segments_x[0] == 0 && prev_segments_y[0] == 0) {
        for (var i = 0; i <= nb_segments; i++) {
            prev_segments_x[i] = segments_x[i];
            prev_segments_y[i] = segments_y[i];
        }
    }

    // --- 2. Simulation Physique (Mouvement & Friction) ---
    // Pas de gravité Y ici. Juste de l'inertie et du frottement au sol.
    for (var i = 1; i < nb_segments; i++) {
        var current_x = segments_x[i];
        var current_y = segments_y[i];

        // Calcul de la vitesse basé sur la position précédente
        var vel_x = (current_x - prev_segments_x[i]) * friction_factor; 
        var vel_y = (current_y - prev_segments_y[i]) * friction_factor;

        prev_segments_x[i] = current_x;
        prev_segments_y[i] = current_y;

        segments_x[i] += vel_x;
        segments_y[i] += vel_y;
    }

    // --- 3. Variables pour les contraintes ---
    var num_iterations = 20; // Plus ce chiffre est haut, plus la corde est "dure"
    
    // LIMITES DE LONGUEUR :
    // A. La limite PHYSIQUE absolue (Indépassable)
    var max_len_physique = longueur_max_lien / nb_segments; 
    
    // B. La cible ÉLASTIQUE (Pour la rétraction automatique)
    // C'est la distance actuelle à vol d'oiseau. Si les persos sont proches, cette valeur baisse.
    var dist_reelle_actuelle = point_distance(fils.x, fils.y, mere.x, mere.y);
    // On s'assure qu'elle ne soit pas trop petite (évite les bugs graphiques)
    var target_len_elastique = max(epaisseur_max, dist_reelle_actuelle / nb_segments);

    // MARGE DE SÉCURITÉ (Seasoning Margin)
    var safe_offset = epaisseur_max * 1.5; 


    // --- 4. Résolution des Contraintes (La boucle magique) ---
    repeat(num_iterations) {
        
        // --- A. Contrainte de Longueur (Dual Mode) ---
        for (var i = 0; i < nb_segments; i++) {
            var p1_x = segments_x[i];
            var p1_y = segments_y[i];
            var p2_x = segments_x[i+1];
            var p2_y = segments_y[i+1];

            var dist = point_distance(p1_x, p1_y, p2_x, p2_y);
            if (dist == 0) dist = 0.001; 

            var diff_x = p2_x - p1_x;
            var diff_y = p2_y - p1_y;
            var correction = 0;

            // CAS 1 : CATASTROPHE - On dépasse la longueur maximale du fil
            // Action : Correction brutale (100% force)
            if (dist > max_len_physique) {
                correction = (dist - max_len_physique) / dist; 
            }
            // CAS 2 : RETRACTION - On a du "mou" (la distance est plus grande que nécessaire)
            // Action : Correction douce (force faible, ex: 0.1).
            // Cela tire doucement la corde pour qu'elle soit jolie, MAIS si un mur bloque,
            // la force du mur (collision) sera plus forte que cette petite force.
            else if (dist > target_len_elastique) {
                correction = (dist - target_len_elastique) / dist * 0.1; 
            }

            // Application de la correction aux points (sauf s'ils sont ancrés)
            if (correction != 0) {
                var move_factor = 0.5; 
                
                if (i != 0) { 
                    segments_x[i] += diff_x * correction * move_factor;
                    segments_y[i] += diff_y * correction * move_factor;
                }
                if (i+1 != nb_segments) { 
                    segments_x[i+1] -= diff_x * correction * move_factor;
                    segments_y[i+1] -= diff_y * correction * move_factor;
                }
            }
        }

        // --- B. Contrainte de Collision (Murs) ---
        for (var i = 1; i < nb_segments; i++) {
            var px = segments_x[i];
            var py = segments_y[i];

            // On vérifie si le segment traverse un mur
            var inst = collision_line(segments_x[i-1], segments_y[i-1], segments_x[i], segments_y[i], obj_collision_parent, true, true);
            
            if (inst != noone) {
                // On repousse le point hors de la boite de collision (bbox)
                // On utilise safe_offset (seasoning margin) pour ne pas coller au pixel près
                
                var d_left = abs(px - inst.bbox_left);
                var d_right = abs(px - inst.bbox_right);
                var d_top = abs(py - inst.bbox_top);
                var d_bottom = abs(py - inst.bbox_bottom);
                
                var min_dist = min(d_left, d_right, d_top, d_bottom);
                
                if (min_dist == d_left) segments_x[i] = inst.bbox_left - safe_offset;
                else if (min_dist == d_right) segments_x[i] = inst.bbox_right + safe_offset;
                else if (min_dist == d_top) segments_y[i] = inst.bbox_top - safe_offset;
                else segments_y[i] = inst.bbox_bottom + safe_offset;
                
                // On coupe l'élan pour éviter le rebond
                prev_segments_x[i] = segments_x[i];
                prev_segments_y[i] = segments_y[i];
            }
        }
    }
    // --- 5. BLOQUER LE JOUEUR (La laisse) ---
    // Si malgré tout, le premier segment est trop étiré, c'est que le joueur tire trop fort.
    // On ramène le joueur en arrière.
    
    var dist_fils_seg1 = point_distance(segments_x[0], segments_y[0], segments_x[1], segments_y[1]);
    
    if (dist_fils_seg1 > max_len_physique) {
        var dir = point_direction(segments_x[1], segments_y[1], segments_x[0], segments_y[0]);
        
        // Position maximale autorisée pour le fils
        var clamped_x = segments_x[1] + lengthdir_x(max_len_physique, dir);
        var clamped_y = segments_y[1] + lengthdir_y(max_len_physique, dir);
        
        
        
        // 2. corrige L'OBJET FILS (C'est ça qui bloque le perso)
		if(!fils.actuel){
			// 1. On corrige la corde
			segments_x[0] = clamped_x;
			segments_y[0] = clamped_y;
			var dx = clamped_x - fils.x;
			var dy = clamped_y - fils.y;

			// limite de correction par frame (anti jitter)
			var max_correction = 6;

			dx = clamp(dx, -max_correction, max_correction);
			dy = clamp(dy, -max_correction, max_correction);

			move_object_with_collision(fils, dx, dy);

		} else{
			var dir2 = point_direction(segments_x[nb_segments-1], segments_y[nb_segments-1], segments_x[nb_segments-2], segments_y[nb_segments-2]);
        
	        // Position maximale autorisée pour le fils
	        clamped_x = segments_x[nb_segments-2] - lengthdir_x(max_len_physique, dir2);
	        clamped_y = segments_y[nb_segments-2] - lengthdir_y(max_len_physique, dir2);
			segments_x[nb_segments-1] = clamped_x;
			segments_y[nb_segments-1] = clamped_y;
			var dx = clamped_x - mere.x;
			var dy = clamped_y - mere.y;

			// limite de correction par frame (anti jitter)
			var max_correction = 6;

			dx = clamp(dx, -max_correction, max_correction);
			dy = clamp(dy, -max_correction, max_correction);

			move_object_with_collision(mere, dx, dy);
		}
    }

     // --- 5. Mise à jour de la couleur (Basée sur dist_reelle) ---
    var current_color_to_draw = c_white;
    // --- 2. Calcul de la distance et mise à jour de la tension ---
    var dist_reelle = point_distance(fils.x, fils.y, mere.x, mere.y);
    if (dist_reelle < longueur_normale_min) { 
        var amount = (longueur_normale_min - dist_reelle) / longueur_normale_min;
        if (amount > 0.5) { 
            current_color_to_draw = merge_color(couleur_normal, couleur_detendu, amount);
        } else {
            current_color_to_draw = couleur_normal;
        }

    } else if (dist_reelle >= longueur_normale_min && dist_reelle < longueur_max_lien) { 
        var dist_zone_jouable = longueur_max_lien - longueur_normale_min;
        var dist_dans_la_zone = dist_reelle - longueur_normale_min;
        var amount_tendu = dist_dans_la_zone / dist_zone_jouable;
        
        current_color_to_draw = merge_color(couleur_normal, couleur_alerte, amount_tendu);

    } else {
        current_color_to_draw = couleur_alerte; 
    }

    lien_couleur = current_color_to_draw;
    
    // Épaisseur (augmente avec la tension)
    lien_epaisseur = lerp(epaisseur_min, epaisseur_max, tension_actuelle);
}

//--------------------------------------
// Déplacement de la sphère d'énergie (inchangé)
//--------------------------------------
if (fusee_active)
{
    fusee_progress += fusee_speed * fusee_direction;
    if (fusee_progress >= nb_segments || fusee_progress <= 0)
    {
        fusee_active = false;
        fusee_progress = clamp(fusee_progress, 0, nb_segments);
    }
} else{
	fusee_speed = fusee_speed_initial;
}