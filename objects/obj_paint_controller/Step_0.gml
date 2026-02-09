// S'il n'y a aucun feu actif, on ne fait rien
if (array_length(active_burns_list) == 0) exit;

// ---------------------------------------------------------
// 1. PRÉPARATION VISUELLE
// ---------------------------------------------------------
if (surface_exists(paint_surface)) {
    surface_set_target(paint_surface);
    gpu_set_blendmode(bm_subtract);
    draw_set_color(c_white);
}

// ---------------------------------------------------------
// 2. BOUCLE SUR TOUS LES FEUX ACTIFS
// ---------------------------------------------------------
for (var i = array_length(active_burns_list) - 1; i >= 0; i--) {
    
    var _burn = active_burns_list[i];
    
    // --- A. GESTION DU TIMER ---
    if (_burn.timer > 0) {
        _burn.timer--;
        continue; 
    }
    _burn.timer = _burn.speed_max; // Reset timer

    // --- B. NETTOYAGE RETARDÉ (C'est ici la magie !) ---
    // On efface MAINTENANT les tuiles qui ont brûlé au tour PRÉCÉDENT
    if (variable_struct_exists(_burn, "wave_to_clean")) {
        var _list_clean = _burn.wave_to_clean;
        for (var m = 0; m < array_length(_list_clean); m++) {
            var _old_cell = _list_clean[m];
            
            // 1. Effacement Visuel (Surface)
            if (surface_exists(paint_surface)) {
                draw_rectangle(
                    _old_cell.gx * tile_size, 
                    _old_cell.gy * tile_size, 
                    _old_cell.gx * tile_size + tile_size, 
                    _old_cell.gy * tile_size + tile_size, 
                    false
                );
            }
            
            // 2. Effacement Logique (Grille)
            // On passe de -2 (en feu) à -1 (vide)
            grid[# _old_cell.gx, _old_cell.gy] = -1;
        }
    }

    // --- C. VÉRIFICATION FIN ---
    // Si plus de nouvelle vague à propager, on supprime le feu
    if (array_length(_burn.wave) == 0) {
        array_delete(active_burns_list, i, 1);
        continue;
    }

    // --- D. TRAITEMENT DE LA NOUVELLE VAGUE (Propagation) ---
    var _next_wave = []; 

    for (var k = 0; k < array_length(_burn.wave); k++) {
        var _cell = _burn.wave[k];
        var _cx = _cell.gx;
        var _cy = _cell.gy;

        // NOTE : On NE touche PAS à la surface ici, ni à la grid[#] = -1
        // La case reste à -2 (verrouillée) et la peinture reste visible.
        
        // 1. Hitbox & Effets
        // C'est le moment de créer ton objet feu ou ta hitbox
        scr_create_hitboxs_at(list_hitbox_attack, _cx * tile_size, _cy * tile_size, _burn.owner, spr_feu_blanc, true);
        
        // (Optionnel) Créer un sprite de feu ici
        // instance_create_layer(_cx * tile_size, _cy * tile_size, "Instances", obj_fx_fire);

        // 2. Propagation (Voisins)
        var _vx = [1, -1, 0, 0];
        var _vy = [0, 0, 1, -1];

        for (var j = 0; j < 4; j++) {
            var _nx = _cx + _vx[j];
            var _ny = _cy + _vy[j];

            if (_nx >= 0 && _ny >= 0 && _nx < grid_w && _ny < grid_h) {
                // Si peinture présente (-1 vide) et pas déjà prise (-2 en cours)
                if (grid[# _nx, _ny] != -1 && grid[# _nx, _ny] != -2) {
                    
                    grid[# _nx, _ny] = -2; // On verrouille la case pour qu'elle ne soit pas prise 2 fois
                    array_push(_next_wave, {gx: _nx, gy: _ny});
                }
            }
        }
    }
    
    // --- E. PASSAGE DE RELAIS ---
    // La vague actuelle devient la vague à nettoyer au prochain tour
    _burn.wave_to_clean = _burn.wave;
    
    // La prochaine vague devient la vague actuelle
    _burn.wave = _next_wave;
}

// ---------------------------------------------------------
// 3. FERMETURE VISUELLE
// ---------------------------------------------------------
if (surface_exists(paint_surface)) {
    gpu_set_blendmode(bm_normal);
    surface_reset_target();
}