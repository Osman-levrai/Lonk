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
    // 5. LAISSE – TIRAGE DOUX ENTRE PERSONNAGES
    // ============================================================

    var d0 = point_distance(segments_x[0], segments_y[0], segments_x[1], segments_y[1]);
    var dN = point_distance(
        segments_x[nb_segments], segments_y[nb_segments],
        segments_x[nb_segments - 1], segments_y[nb_segments - 1]
    );

    if (d0 > target_len_elastique || dN > target_len_elastique) {
		
		if(!fils.actuel && !mere.record){
			var target_inst = fils
		} else {
			var target_inst = mere ;
		}


        var ax, ay;

		if (target_inst == fils) {
		    ax = segments_x[1];
		    ay = segments_y[1];
		} else { // target_inst == mere
		    ax = segments_x[nb_segments - 1];
		    ay = segments_y[nb_segments - 1];
		}


        var dir = point_direction(ax, ay, target_inst.x, target_inst.y);

        var desired_x = ax + lengthdir_x(target_len_elastique, dir);
        var desired_y = ay + lengthdir_y(target_len_elastique, dir);

        var dx = desired_x - target_inst.x;
        var dy = desired_y - target_inst.y;

        // DEADZONE (SUPPRESSION DU TREMBLEMENT)
        if (abs(dx) < 0.5) dx = 0;
        if (abs(dy) < 0.5) dy = 0;
		if(speed_factor !=1){speed_factor *= 1.11}
        var pull_strength = 0.25 * speed_factor;

        var pull_x = clamp(dx * pull_strength, -4 * speed_factor, 4 * speed_factor);
		var pull_y = clamp(dy * pull_strength, -4 * speed_factor, 4 * speed_factor);

        with (target_inst) {
			path_end()
            move_object_with_collision(id, pull_x, pull_y);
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
