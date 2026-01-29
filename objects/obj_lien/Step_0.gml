if (instance_exists(mere) && instance_exists(fils)) {

    // ============================================================
    // 1. ANCRAGE DES EXTRÉMITÉS
    // ============================================================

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

    // ============================================================
    // 2. INERTIE + FRICTION (VERLET)
    // ============================================================

    for (var i = 1; i < nb_segments; i++) {
        var cx = segments_x[i];
        var cy = segments_y[i];

        var vx = (cx - prev_segments_x[i]) * friction_factor;
        var vy = (cy - prev_segments_y[i]) * friction_factor;

        prev_segments_x[i] = cx;
        prev_segments_y[i] = cy;

        segments_x[i] += vx;
        segments_y[i] += vy;
    }

    // ============================================================
    // 3. PARAMÈTRES DE CONTRAINTES
    // ============================================================

    var num_iterations = 20;

    var max_len_physique = longueur_max_lien / nb_segments;

    var dist_reelle_actuelle = point_distance(fils.x, fils.y, mere.x, mere.y);

    var target_len_elastique = clamp(
        dist_reelle_actuelle / nb_segments,
        segment_ideal_length * 0.8,
        segment_ideal_length * segment_max_stretch
    );

    var safe_offset = epaisseur_max * 1.5;

    // ============================================================
    // 4. RÉSOLUTION DES CONTRAINTES
    // ============================================================

    repeat (num_iterations) {

        // --- A. CONTRAINTE DE LONGUEUR (AMORTIE) ---

        for (var i = 0; i < nb_segments; i++) {

            var x1 = segments_x[i];
            var y1 = segments_y[i];
            var x2 = segments_x[i + 1];
            var y2 = segments_y[i + 1];

            var dx = x2 - x1;
            var dy = y2 - y1;
            var dist = point_distance(x1, y1, x2, y2);
            if (dist == 0) dist = 0.001;

            var correction = 0;

            // LIMITE ABSOLUE (AMORTIE POUR ÉVITER LE DÉCROCHAGE)
            if (dist > max_len_physique) {
                correction = (dist - max_len_physique) / dist * 0.6;
            }
            // RÉTRACTION DOUCE
            else if (dist > target_len_elastique) {
                correction = (dist - target_len_elastique) / dist * 0.1;
            }

            if (correction != 0) {
                var mf = 0.5;

                if (i != 0) {
                    segments_x[i] += dx * correction * mf;
                    segments_y[i] += dy * correction * mf;
                }
                if (i + 1 != nb_segments) {
                    segments_x[i + 1] -= dx * correction * mf;
                    segments_y[i + 1] -= dy * correction * mf;
                }
            }
        }

        // --- B. CONTRAINTE DE COLLISION ---

        for (var i = 1; i < nb_segments; i++) {

            var px = segments_x[i];
            var py = segments_y[i];

            var hit = collision_line(
                segments_x[i - 1], segments_y[i - 1],
                px, py,
                obj_collision_parent,
                true, true
            );

            if (hit != noone) {

                var dl = abs(px - hit.bbox_left);
                var dr = abs(px - hit.bbox_right);
                var dt = abs(py - hit.bbox_top);
                var db = abs(py - hit.bbox_bottom);

                var m = min(dl, dr, dt, db);

                if (m == dl) segments_x[i] = hit.bbox_left - safe_offset;
                else if (m == dr) segments_x[i] = hit.bbox_right + safe_offset;
                else if (m == dt) segments_y[i] = hit.bbox_top - safe_offset;
                else segments_y[i] = hit.bbox_bottom + safe_offset;

                // COUPE L'ÉLAN (ANTI-TREMBLEMENT / ANTI-REBOND)
                prev_segments_x[i] = segments_x[i];
                prev_segments_y[i] = segments_y[i];
            }
        }
    }

// ============================================================
    // 5. LAISSE – PHYSIQUE DE TRACTION (CORRIGÉ)
    // ============================================================

    var dist_reelle = point_distance(fils.x, fils.y, mere.x, mere.y);
    
    // On définit une zone de "Tension" avant la limite dure
    // Ex: ça commence à tirer doucement à 90% de la longueur max
    var dist_activation = longueur_max_lien * 0.9; 

    if (dist_reelle > dist_activation) {
        
        // 1. Calcul du vecteur de force (Direction et Intensité)
        var dir_vers_mere = point_direction(fils.x, fils.y, mere.x, mere.y);
        var depassement = dist_reelle - dist_activation;
        
        // Force élastique (plus on s'éloigne, plus ça tire fort)
        // 0.05 est un bon facteur de "ressort", ajustable.
        var force_pull = depassement * 0.15; 
        
        var fx = lengthdir_x(force_pull, dir_vers_mere);
        var fy = lengthdir_y(force_pull, dir_vers_mere);

        // 2. Gestion du "Poids" (Qui tire qui ?)
        // Par défaut, le poids est équilibré (0.5 chacun)
        var p_fils = 0.5;
        var p_mere = 0.5;

        // Si le FILS est contrôlé ("actuel"), il est l'ancrage (lourd), la mère suit (légère)
        if (fils.actuel) {
            p_fils = 0.1; // Résistance forte
            p_mere = 0.9; // Se fait tirer facilement
        } 
        // Si la MERE est contrôlée
        else if (mere.actuel) {
            p_fils = 0.9;
            p_mere = 0.1;
        }
        // Cas spécial : Si l'un est en "DODGE" ou "KNOCKBACK", il est très léger
        if (fils.state == "DODGE" || fils.in_knockback) p_fils = 1.0;
        if (mere.state == "DODGE" || mere.in_knockback) p_mere = 1.0;

        // 3. Application du mouvement (Tirage)
        // On utilise "with" pour appliquer le mouvement depuis le point de vue de l'objet
        // On inverse le vecteur pour le fils (car dir est vers la mère)
        
        if (p_fils > 0) {
            with (fils) {
                // move_with_collision gère déjà les murs, on lui envoie le vecteur de traction
                move_with_collision(fx * p_fils, fy * p_fils);
            }
        }

        if (p_mere > 0) {
            with (mere) {
                // On inverse fx/fy car on tire vers le fils (opposé de dir_vers_mere)
                move_with_collision(-fx * p_mere, -fy * p_mere);
            }
        }
    }



    // ============================================================
    // 6. COULEUR DU LIEN
    // ============================================================

    var dist_reelle = point_distance(fils.x, fils.y, mere.x, mere.y);

    if (dist_reelle < longueur_normale_min) {
        var a = (longueur_normale_min - dist_reelle) / longueur_normale_min;
        lien_couleur = merge_color(couleur_normal, couleur_detendu, a);
    }
    else if (dist_reelle < longueur_max_lien) {
        var a = (dist_reelle - longueur_normale_min) /
                (longueur_max_lien - longueur_normale_min);
        lien_couleur = merge_color(couleur_normal, couleur_alerte, a);
    }
    else {
        lien_couleur = couleur_alerte;
    }

    lien_epaisseur = lerp(epaisseur_min, epaisseur_max, tension_actuelle);
}

// ============================================================
// 7. SPHÈRE D’ÉNERGIE (INCHANGÉ)
// ============================================================

if (fusee_active) {
    fusee_progress += fusee_speed * fusee_direction;
    if (fusee_progress >= nb_segments || fusee_progress <= 0) {
        fusee_active = false;
        fusee_progress = clamp(fusee_progress, 0, nb_segments);
    }
} else {
    fusee_speed = fusee_speed_initial;
}
