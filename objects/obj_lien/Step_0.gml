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
    // 4.5. INTERACTION CORDE <-> BOÎTES (PHYSIQUE RÉELLE)
    // ============================================================

    // 1. CALCUL PRÉALABLE DE LA LONGUEUR RÉELLE (CRUCIAL)
    // On doit savoir MAINTENANT quelle est la longueur de la corde pour savoir si elle est tendue.
    var _longueur_physique_totale = 0;
    for (var k = 0; k < nb_segments; k++) {
        _longueur_physique_totale += point_distance(segments_x[k], segments_y[k], segments_x[k+1], segments_y[k+1]);
    }

    // 2. CALCUL DU RATIO DE TENSION
    // On compare la longueur réelle (qui contourne les obstacles) à la longueur max
    var _taux_tension = _longueur_physique_totale / longueur_max_lien;

    // 3. PARAMÈTRES PHYSIQUES
    // Seuil bas : Dès que la corde dépasse 50% de sa longueur, elle commence à interagir
    var _seuil_activation = 0.5; 
    
    // Poids combiné pour "autoriser" la boîte à bouger
    var _poids_total = 0;
    if (instance_exists(fils)) _poids_total += fils.poid; 
    if (instance_exists(mere)) _poids_total += mere.poid;
    
    // Si la corde est un minimum tendue (ou si elle contourne un objet)
    if (_taux_tension > _seuil_activation) {

        var _force_base = (_taux_tension - _seuil_activation) * 25.0; // Multiplicateur de force
        var _poids_transmis = _poids_total * (_taux_tension * 1.5);

        // --- BOUCLE SUR LES SEGMENTS ---
        for (var i = 0; i < nb_segments; i++) {
            
            var _x1 = segments_x[i];
            var _y1 = segments_y[i];
            var _x2 = segments_x[i+1];
            var _y2 = segments_y[i+1];

            // Detection collision
            var _liste_box = ds_list_create();
            var _nb_box = collision_line_list(_x1, _y1, _x2, _y2, obj_box, false, true, _liste_box, false);
            
            if (_nb_box > 0) {
                
                var _mid_x = (_x1 + _x2) / 2;
                var _mid_y = (_y1 + _y2) / 2;

                // Calcul vitesse du segment (Fouet)
                var _vx_seg = segments_x[i] - prev_segments_x[i];
                var _vy_seg = segments_y[i] - prev_segments_y[i];
                var _vitesse_fouet = point_distance(0, 0, _vx_seg, _vy_seg);

                for (var k = 0; k < _nb_box; k++) {
                    var _box = _liste_box[| k];

                    // --- FORCE A : EFFET "SQUEEZE" (Tension) ---
                    // Pousse du milieu de la corde vers le centre de la boîte
                    var _dir_push = point_direction(_mid_x, _mid_y, _box.x, _box.y);
                    
                    _box.pousser_x += lengthdir_x(_force_base, _dir_push);
                    _box.pousser_y += lengthdir_y(_force_base, _dir_push);

                    // --- FORCE B : EFFET "FOUET" (Vitesse) ---
                    // Si la corde bouge vite, elle tape
                    if (_vitesse_fouet > 1.0) {
                         _box.pousser_x += _vx_seg * 2.0;
                         _box.pousser_y += _vy_seg * 2.0;
                    }
                    
                    // --- DÉBLOCAGE DU POIDS ---
                    _box.poids_pousser += _poids_transmis;
                }
            }
            ds_list_destroy(_liste_box);
        }
    }


// ============================================================
    // 5. LAISSE – TRACTION PHYSIQUE (LONGUEUR RÉELLE + DIRECTION)
    // ============================================================

    // 1. Calcul de la longueur RÉELLE de la corde (somme des segments)
    // On ne regarde plus la distance à vol d'oiseau, mais la longueur du chemin de la corde.
    var longueur_corde_actuelle = 0;
    for (var k = 0; k < nb_segments; k++) {
        longueur_corde_actuelle += point_distance(segments_x[k], segments_y[k], segments_x[k+1], segments_y[k+1]);
    }

    // 2. Seuil d'activation (basé sur la longueur de la corde)
    var dist_activation = longueur_max_lien * 0.9; 

    // 3. Application de la force si la corde est trop longue
    if (longueur_corde_actuelle > dist_activation) {
        
        var depassement = longueur_corde_actuelle - dist_activation;
        var force_pull = depassement * 0.15; // Facteur de tension

        // --- DIRECTION : On vise le segment adjacent pour contourner les murs ---
        
        // Pour le FILS : On vise le segment 1 (le segment 0 est sur lui)
        var dir_pull_fils = point_direction(fils.x, fils.y, segments_x[1], segments_y[1]);
        var fx_fils = lengthdir_x(force_pull, dir_pull_fils);
        var fy_fils = lengthdir_y(force_pull, dir_pull_fils);

        // Pour la MERE : On vise l'avant-dernier segment (le dernier est sur elle)
        var dir_pull_mere = point_direction(mere.x, mere.y, segments_x[nb_segments - 1], segments_y[nb_segments - 1]);
        var fx_mere = lengthdir_x(force_pull, dir_pull_mere);
        var fy_mere = lengthdir_y(force_pull, dir_pull_mere);

        // --- POIDS (INCHANGÉ) ---
        var p_fils = 0.5;
        var p_mere = 0.5;

        if (fils.actuel) {if(mere.enclumed){p_fils = 0.9; p_mere = 0.1; } else{ p_fils = 0.1; p_mere = 0.9;}} 
        else if (mere.actuel) {if(fils.enclumed){p_fils = 0.1; p_mere = 0.9; }else{ p_fils = 0.9; p_mere = 0.1;}}

        if (fils.state == "DODGE" || fils.in_knockback) p_fils = 1.0;
        if (mere.state == "DODGE" || mere.in_knockback) p_mere = 1.0;

        // --- APPLICATION ---
        if (p_fils > 0) {
            with (fils) {
                move_with_collision(fx_fils * p_fils, fy_fils * p_fils);
            }
        }

        if (p_mere > 0) {
            with (mere) {
                move_with_collision(fx_mere * p_mere, fy_mere * p_mere);
            }
        }
    }



    // ============================================================
    // 6. COULEUR DU LIEN
    // ============================================================
// ============================================================
    // 6. COULEUR DU LIEN (CORRIGÉ : Tension Physique)
    // ============================================================

    // A. Calcul de la distance directe pour la détente (Logique Bleue conservée)
    var dist_directe = point_distance(fils.x, fils.y, mere.x, mere.y);

    // B. Utilisation de la longueur PHYSIQUE (déjà calculée en section 5) pour la tension
    // Rappel : longueur_corde_actuelle = somme des segments
    
    // CAS 1 : Corde Détendue (Bleu) -> On regarde si les persos sont proches
    if (dist_directe < longueur_normale_min) {
        var a = (longueur_normale_min - dist_directe) / longueur_normale_min;
        lien_couleur = merge_color(couleur_normal, couleur_detendu, a);
    }
    // CAS 2 : Corde Tendue (Rouge) -> On regarde la longueur RÉELLE du fil
    else {
        // On calcule à quel point la corde est étirée par rapport à sa longueur max
        // Si la corde contourne un mur, longueur_corde_actuelle sera GRANDE même si dist_directe est petite.
        
        var a = (longueur_corde_actuelle - longueur_normale_min) / (longueur_max_lien - longueur_normale_min);
        
        // On borne 'a' entre 0 et 1 (Si on dépasse la longueur max, on reste bloqué sur rouge alerte)
        a = clamp(a, 0, 1);
        
        lien_couleur = merge_color(couleur_normal, couleur_alerte, a);
    }

    // C. Epaisseur basée sur la tension physique réelle
    // Plus la corde est physiquement longue, plus elle s'affine
    var tension_physique = clamp(longueur_corde_actuelle / longueur_max_lien, 0, 1);
    lien_epaisseur = lerp(epaisseur_min, epaisseur_max, tension_physique);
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
