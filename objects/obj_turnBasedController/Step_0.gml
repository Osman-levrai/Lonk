// obj_turnBasedController — Step Event

// F9 : quitter le combat et revenir au hub debug (Home), à tout moment.
if (keyboard_check_pressed(vk_f9)) {
    combat_quitter_vers_hub();
    exit;
}

combat_debug_handle_input();
jeu_souris_tick();
data_reload_handle_input();
scenario_handle_input();
scenario_poll_launch();
combat_ordre_egalite_step(id);
combat_ordre_hud_step();
combat_analyse_step(id);
progression_evo_step();
combat_cam_update(id);

// --- Combat terminé : Continuer valide le résultat, Hub (ou F9) abandonne ---
if (etat_combat == "FIN") {
    var _fin_geom = combat_fin_geom(true, false);
    if (jeu_souris_prete() && debug_menu_button_hit(_fin_geom.hub.x1, _fin_geom.hub.y1, _fin_geom.hub.x2, _fin_geom.hub.y2, true)) {
        combat_quitter_vers_hub();
        exit;
    }
    var _fin_go = InputPressed(INPUT_VERB.ACCEPT)
        || (jeu_souris_prete() && debug_menu_button_hit(_fin_geom.continuer.x1, _fin_geom.continuer.y1, _fin_geom.continuer.x2, _fin_geom.continuer.y2, true));
    if (_fin_go) {
        global.combat_dernier_resultat = combat_resultat;

        if (aventure_combat_sur_place()) {
            aventure_reprendre_apres_combat();
            exit;
        }

        // Marque le dresseur overworld comme vaincu (mémoire persistante)
        if (combat_resultat == "victoire"
        && variable_global_exists("combat_source_dresseur") && global.combat_source_dresseur != "") {
            if (!variable_global_exists("dresseurs_vaincus")) global.dresseurs_vaincus = {};
            global.dresseurs_vaincus[$ global.combat_source_dresseur] = true;
            ow_marquer_vaincu(global.combat_source_dresseur);
        }
        if (variable_global_exists("combat_source_dresseur")) global.combat_source_dresseur = "";

        // Retour : room d'origine (overworld) si définie, sinon menu Home
        var _retour = Home;
        if (variable_global_exists("combat_retour_room") && global.combat_retour_room != -1) {
            _retour = global.combat_retour_room;
            global.combat_retour_room = -1;
        }
        room_goto(_retour);
    }
    exit;
}

var _all_for_fx = get_tous_acteurs();
for (var _fx_i = 0; _fx_i < array_length(_all_for_fx); _fx_i++) {
    var _a = _all_for_fx[_fx_i].acteur;
    step_talent_fx_on_actor(_a);
    combat_acteur_step_hurt(_a);
}

if (tours_fini && !combat_placement_terrain_en_attente()) {
    tours_fini = false;
    show_debug_message("--- TOURS FINI : Lancement résolution ---");
    resolve_turn();
}

var _debug_freeze = combat_debug_freeze_resolution(etat_combat)
    || combat_placement_terrain_en_attente();

if (combat_placement_terrain_en_attente()) {
    if (etat_combat != "RETARGET") etat_combat = "RETARGET";
}

if (!_debug_freeze) switch (etat_combat) {

    case "ORDRE_EGALITE":
        break;

    case "RETARGET":
        break;

    case "RESOLVING":
        if (combat_fin_couper(id)) break;

        if (array_length(talent_actions_queue) > 0) {
            current_action = array_shift(talent_actions_queue);
            current_text = current_action.text;
            current_stats = "";
            combat_debug_log_talent_fx(current_action.text);

            var _target = current_action.target;
            if (instance_exists(_target)) {
                start_talent_fx_on_actor(_target, current_action.sprite_index, current_action.fx_timer);
                var _shake = variable_instance_exists(_target, "vfx_shake") ? _target.vfx_shake : 0;
                _target.vfx_shake = min(24, _shake + 6);
            }

            etat_combat = "ANIM_TALENT";
            timer_resolution = current_action.pause_frames / global.animation_speed;
            break;
        }

        if (array_length(actions_queue) == 0) {
            // --- FIN DE TOUR : Mort des ressuscités ---
            var _tous = get_tous_acteurs();
            for (var i = 0; i < array_length(_tous); i++) {
                var _c = _tous[i].acteur;
                if (instance_exists(_c) && variable_instance_exists(_c, "is_temp_revive") && _c.is_temp_revive) {
                    _c.hp = 0;
                    _c.is_temp_revive = false;
                    show_debug_message("--- BALLADE DES MORTS : Fin de l'effet pour " + string(_c.name));
                }
            }

            current_action = noone;
            current_text = "";
            current_stats = "";

            if (combat_fin_couper(id)) break;

            // --- Remplace les créatures actives KO par des réservistes vivantes ---
            combat_remplacer_ko();

            combat_statuts_fin_tour();
            effects_fin_de_tour();
            if (combat_fin_couper(id)) break;

            combat_pa_debut_tour();

            etat_combat = "PLANNING";
            combat_debug_on_turn_end();
            combat_vfx_end_action(id);
            combat_demarrer_planification(combat);
            break;
        }
        
        current_action = array_shift(actions_queue);
        show_debug_message("Action en cours : " + current_action.type_action + " (Reste " + string(array_length(actions_queue)) + ")");
        combat_debug_log_action(current_action);

        if (!instance_exists(current_action.acteur)) {
            break;
        }
        if (current_action.type_action != "switch" && current_action.acteur.hp <= 0) {
            break;
        }

        if (variable_struct_exists(current_action, "combat_skip_tour") && current_action.combat_skip_tour) {
            var _skip_nom = obj_combat.langue_get(current_action.acteur.name);
            var _skip_raison = variable_struct_exists(current_action, "combat_skip_raison")
                ? current_action.combat_skip_raison : "Roi des dieux";
            current_text = _skip_nom + " — tour annulé ! (" + _skip_raison + ")";
            current_stats = "";
            etat_combat = "ANIM_TALENT";
            timer_resolution = 50 / global.animation_speed;
            break;
        }

        if (current_action.type_action == "capacite") {
            if (!combat_preparer_cibles_action(current_action)) {
                array_insert(actions_queue, 0, current_action);
                current_action = noone;
                break;
            }
        }
        
        // Reset offsets visuels pour le nouvel acteur
        current_action.acteur.x_offset = 0;
        current_action.acteur.y_offset = 0;
        
        var _nom = obj_combat.langue_get(current_action.acteur.name);
        if (current_action.type_action == "capacite") {
            combat_vfx_start_action(id, current_action.acteur, current_action.data.move, current_action.data.cibles, "capacite");
            current_text = _nom + " utilise [" + combat_move_nom(current_action.data.move) + "] !";
            current_stats = combat_action_stats_texte(current_action.acteur, current_action.data.move, current_action.data.cibles);
            combat_savoir_noter_coup(current_action.acteur, current_action.data.move, current_action.data.cibles);
            etat_combat = "ANIM_START";
            timer_resolution = 45 / global.animation_speed;
        } else if (current_action.type_action == "deplacement") {
            combat_vfx_start_action(id, current_action.acteur, undefined, [], "deplacement");
            combat_dash_vis_prepare(id, current_action.acteur, "dash_in_start", "dash");
            id.dash_sub_phase = 0;
            id.dash_sub_timer = combat_acteur_dash_phase_start_frames(current_action.acteur);
            current_text = _nom + " se déplace...";
            current_stats = "Vitesse " + combat_analyse_nombre(combat_stat_finale(current_action.acteur, "vitesse"));
            combat_savoir_noter_acteur(current_action.acteur, noone, true);
            etat_combat = "ANIM_MOVE_SIMPLE";
            timer_resolution = combat_frames_to_timer(
                combat_acteur_dash_move_frames(current_action.acteur)
            );
            id.move_timer_initial = timer_resolution;
            
            // Calcul cible pour déplacement simple
            var _p_orig = get_pos_terrain_case(current_action.acteur.case_, current_action.acteur.slot_visual, display_get_gui_width(), display_get_gui_height());
            var _p_dest = get_pos_terrain_case(current_action.data, current_action.acteur.slot_visual, display_get_gui_width(), display_get_gui_height());
            target_x_offset = _p_dest.x - _p_orig.x;
            target_y_offset = _p_dest.y - _p_orig.y;
        } else if (current_action.type_action == "switch") {
            var _eq = combat_get_equipe_acteur(current_action.acteur);
            var _in_creature = combat_get_creature_equipe_index(_eq, current_action.data.in_index);
            var _in_name = "?";
            if (instance_exists(_in_creature)) {
                _in_name = is_struct(_in_creature.name)
                    ? (_in_creature.name[$ global.langue] ?? "???")
                    : string(_in_creature.name);
            }
            
            current_text = _nom + " se retire ! " + _in_name + " entre !";
            current_stats = "";
            etat_combat = "ANIM_MOVE_SIMPLE"; 
            timer_resolution = 60 / global.animation_speed; // Un peu plus long pour laisser lire
            target_x_offset = 0; target_y_offset = 0;
        } else if (current_action.type_action == "capture") {
            current_text = _nom + " tente une capture !";
            current_stats = "";
            etat_combat = "ANIM_MOVE_SIMPLE"; // pas de déplacement, juste la bannière + pause
            timer_resolution = 60 / global.animation_speed;
            target_x_offset = 0; target_y_offset = 0;
        }
        break;

    case "ANIM_START":
        combat_vfx_follow_acteur(id);
        timer_resolution -= 1;
        if (timer_resolution <= 0) {
            var _acteur = current_action.acteur;
            var _cibles = current_action.data.cibles;
            
            var _tx = 0; var _ty = 0;
            var _found = 0;
            for (var i = 0; i < array_length(_cibles); i++) {
                if (instance_exists(_cibles[i])) {
                    var _p = get_pos_terrain_case(_cibles[i].case_, _cibles[i].slot_visual, display_get_gui_width(), display_get_gui_height());
                    _tx += _p.x; _ty += _p.y; _found++;
                }
            }
            if (_found > 0) { _tx /= _found; _ty /= _found; }
            else { _tx = display_get_gui_width()/2; _ty = display_get_gui_height()/2; }
            
            var _p_orig = get_pos_terrain_case(_acteur.case_, _acteur.slot_visual, display_get_gui_width(), display_get_gui_height());
            var _dist_stop = (array_length(_cibles) == 1) ? 80 : 0;
            var _dir = (_tx > _p_orig.x) ? -1 : 1; 
            
            target_x_offset = (_tx + (_dir * _dist_stop)) - _p_orig.x;
            target_y_offset = _ty - _p_orig.y;

            combat_dash_vis_prepare(id, _acteur, "dash_attack_start", "dash");
            id.dash_sub_phase = 0;
            id.dash_sub_timer = combat_acteur_dash_phase_start_frames(_acteur);
            etat_combat = "ANIM_DASH";
            var _dist_dash = point_distance(0, 0, target_x_offset, target_y_offset);
            timer_resolution = combat_frames_to_timer(
                combat_acteur_dash_approach_frames(_acteur, current_action.data.move, _dist_dash)
            );
            id.move_timer_initial = timer_resolution;
        }
        break;

    case "ANIM_DASH":
        combat_vfx_follow_acteur(id);
        var _acteur = current_action.acteur;
        if (current_action.type_action == "capacite") {
            if (dash_sub_phase == 0) {
                dash_sub_timer -= 1;
                if (dash_sub_timer <= 0) {
                    dash_sub_phase = 1;
                    combat_dash_vis_prepare(id, _acteur, "dash_attack_run", "dash");
                }
            } else {
                combat_dash_vis_step(id, _acteur);
            }
        }
        var _prog_d = (id.move_timer_initial > 0)
            ? clamp(1 - timer_resolution / id.move_timer_initial, 0, 1) : 1;
        _acteur.x_offset = target_x_offset * _prog_d;
        _acteur.y_offset = target_y_offset * _prog_d;
        
        timer_resolution -= 1;
        if (timer_resolution <= 0) {
            _acteur.x_offset = target_x_offset;
            _acteur.y_offset = target_y_offset;

            if (current_action.type_action == "capacite") {
                var _spr_atk = id.anim_attack_sprite;
                if (_spr_atk == -1 || !sprite_exists(_spr_atk)) {
                    _spr_atk = combat_acteur_attack_sprite(_acteur, current_action.data.move);
                    id.anim_attack_sprite = sprite_exists(_spr_atk) ? _spr_atk : -1;
                }
                if (!sprite_exists(_spr_atk)) {
                    etat_combat = "ANIM_HIT";
                    timer_resolution = combat_frames_to_timer(
                        max(4, combat_acteur_impact_hold_frames(_acteur, current_action.data.move))
                    );
                    break;
                }
                var _nb_frames = max(1, sprite_get_number(_spr_atk));
                anim_hit_frame = clamp(id.anim_hit_frame, 0, _nb_frames - 1);
                anim_hit_applied = false;
                anim_attack_frame = 0;
                anim_frame_accum = 0;
                vfx_bg_frame = 0;
                combat_dash_vis_handoff_attaque(id);
                combat_vfx_begin_attack(id);
                combat_atk_vis_set(id, _acteur, _spr_atk, 0);
                etat_combat = "ANIM_ATTACK";
            } else {
                apply_action_logic(current_action);
                if (combat_fin_couper(id)) break;
                etat_combat = "ANIM_HIT";
                timer_resolution = combat_frames_to_timer(
                    max(4, combat_acteur_impact_hold_frames(_acteur, current_action.data.move))
                );
            }
        }
        break;

    case "ANIM_ATTACK":
        var _atk = current_action.acteur;
        combat_vfx_follow_acteur(id);

        var _spr_atk = id.anim_attack_sprite;
        if (_spr_atk == -1 || !sprite_exists(_spr_atk)) {
            _spr_atk = combat_acteur_attack_sprite(_atk, current_action.data.move);
            if (!sprite_exists(_spr_atk)) break;
            id.anim_attack_sprite = _spr_atk;
        }

        var _maxf = max(0, sprite_get_number(_spr_atk) - 1);
        var _frame_aff = clamp(floor(anim_attack_frame), 0, _maxf);
        combat_atk_vis_set(id, _atk, _spr_atk, _frame_aff);
        vfx_bg_frame = _frame_aff;

        if (!anim_hit_applied && _frame_aff >= anim_hit_frame) {
            apply_action_logic(current_action);
            anim_hit_applied = true;
            if (combat_fin_couper(id)) break;
            combat_cam_punch_impact(id, vfx_cam_zoom_impact);
            var _cbs = current_action.data.cibles;
            for (var _hi = 0; _hi < array_length(_cbs); _hi++) {
                if (instance_exists(_cbs[_hi])) _cbs[_hi].vfx_shake = 12;
            }
        }

        anim_frame_accum += anim_speed_mult * global.animation_speed;
        while (anim_frame_accum >= 1) {
            anim_frame_accum -= 1;
            anim_attack_frame += 1;
        }

        if (anim_attack_frame > _maxf) {
            etat_combat = "ANIM_HIT";
            var _hold = combat_acteur_impact_hold_frames(_atk, current_action.data.move);
            timer_resolution = combat_frames_to_timer(max(4, _hold));
        }
        break;

    case "ANIM_HIT":
        if (instance_exists(current_action.acteur) && current_action.type_action == "capacite") {
            var _hold = current_action.acteur;
            var _hspr = id.anim_attack_sprite;
            if (sprite_exists(_hspr)) {
                var _hf = max(0, sprite_get_number(_hspr) - 1);
                combat_atk_vis_set(id, _hold, _hspr, clamp(floor(anim_attack_frame), 0, _hf));
            }
        }
        timer_resolution -= 1;
        if (timer_resolution <= 0) {
            etat_combat = "ANIM_RETURN";
            dash_sub_phase = 0;
            dash_sub_timer = combat_acteur_dash_phase_start_frames(current_action.acteur);
            combat_dash_vis_prepare(id, current_action.acteur, "dash_back_start", "dash");
        }
        break;

    case "ANIM_RETURN":
        combat_vfx_follow_acteur(id);
        var _acteur = current_action.acteur;
        if (dash_sub_phase == 0) {
            dash_sub_timer -= 1;
            if (dash_sub_timer <= 0) {
                dash_sub_phase = 1;
                combat_dash_vis_prepare(id, _acteur, "dash_back_run", "dash");
            }
        } else if (dash_sub_phase == 1) {
            combat_dash_vis_step(id, _acteur);
        }
        if (instance_exists(_acteur) && sprite_exists(id.anim_attack_sprite)) {
            var _rf = max(0, sprite_get_number(id.anim_attack_sprite) - 1);
            combat_atk_vis_set(id, _acteur, id.anim_attack_sprite, clamp(floor(anim_attack_frame), 0, _rf));
        }
        _acteur.x_offset = lerp(_acteur.x_offset, 0, 0.15 * global.animation_speed);
        _acteur.y_offset = lerp(_acteur.y_offset, 0, 0.15 * global.animation_speed);
        
        if (point_distance(_acteur.x_offset, _acteur.y_offset, 0, 0) < 3) {
            if (dash_sub_phase == 1) {
                dash_sub_phase = 2;
                combat_dash_vis_prepare(id, _acteur, "dash_back_arrive", "dash");
                dash_sub_timer = combat_acteur_dash_phase_start_frames(_acteur);
            } else if (dash_sub_phase == 2) {
                dash_sub_timer -= 1;
                if (dash_sub_timer > 0) break;
            }
            _acteur.x_offset = 0; _acteur.y_offset = 0;
            combat_vfx_end_action(id);
            etat_combat = "RESOLVING";
        }
        break;

    case "ANIM_MOVE_SIMPLE":
        combat_vfx_follow_acteur(id);
        var _acteur = current_action.acteur;
        if (current_action.type_action == "deplacement" && id.dash_vis_acteur == _acteur) {
            if (dash_sub_phase == 0) {
                dash_sub_timer -= 1;
                if (dash_sub_timer <= 0) {
                    dash_sub_phase = 1;
                    combat_dash_vis_prepare(id, _acteur, "dash_in_run", "dash");
                }
            } else {
                combat_dash_vis_step(id, _acteur);
            }
            var _prog_m = (id.move_timer_initial > 0)
                ? clamp(1 - timer_resolution / id.move_timer_initial, 0, 1) : 1;
            _acteur.x_offset = target_x_offset * _prog_m;
            _acteur.y_offset = target_y_offset * _prog_m;
        } else {
            _acteur.x_offset = lerp(_acteur.x_offset, target_x_offset, 0.1 * global.animation_speed);
            _acteur.y_offset = lerp(_acteur.y_offset, target_y_offset, 0.1 * global.animation_speed);
        }
        
        timer_resolution -= 1;
        if (timer_resolution <= 0) {
            if (current_action.type_action == "deplacement" && dash_sub_phase == 1) {
                combat_dash_vis_prepare(id, _acteur, "dash_in_arrive", "dash");
                dash_sub_phase = 2;
                dash_sub_timer = combat_acteur_dash_phase_start_frames(_acteur);
                timer_resolution = dash_sub_timer;
                id.move_timer_initial = timer_resolution;
                break;
            }
            apply_action_logic(current_action);
            _acteur.x_offset = 0; _acteur.y_offset = 0;
            if (combat_fin_couper(id)) break;
            if (current_action.type_action == "deplacement") {
                combat_dash_vis_end(id, _acteur, true);
            }
            combat_vfx_end_action(id);
            if (combat_placement_terrain_en_attente()) {
                etat_combat = "RETARGET";
            } else {
                etat_combat = "RESOLVING";
            }
        }
        break;

    case "ANIM_TALENT":
        timer_resolution -= 1;
        if (timer_resolution <= 0) {
            etat_combat = "RESOLVING";
        }
        break;
}