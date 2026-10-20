// ============================================================
// scr_combat_camera — Caméra de combat (zoom + suivi TB)
// Même focus dans le test rapide, le test libre et le test aventure.
// Rapide / libre : le plateau est en HUD, combat_cam_transform_pos.
// Aventure : le sol est dans la room, combat_cam_vue_monde recadre la vue 0.
// voir docs/03-combat.md (caméra d'action et dérive au repos)
// Analyse : docs/17-analyse.md — zoom 2,15, le panneau occupe le côté extérieur
// ============================================================

/// @description Position monde GUI d'un acteur (case + offsets).
function combat_cam_acteur_pos(_acteur) {
    if (!instance_exists(_acteur)) {
        var _gw = display_get_gui_width();
        var _gh = display_get_gui_height();
        return { x: _gw * 0.5, y: _gh * 0.5 };
    }
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _slot = variable_instance_exists(_acteur, "slot_visual") ? _acteur.slot_visual : 1;
    var _p = get_pos_terrain_case(_acteur.case_, _slot, _gw, _gh);
    var _ox = variable_instance_exists(_acteur, "x_offset") ? _acteur.x_offset : 0;
    var _oy = variable_instance_exists(_acteur, "y_offset") ? _acteur.y_offset : 0;
    if (aventure_combat_sur_place() && variable_global_exists("aventure_horizon") && global.aventure_horizon) {
        return { x: _p.x + _ox, y: _p.y + _oy };
    }
    if (aventure_combat_sur_place() && instance_exists(obj_turnBasedController)) {
        var _z = obj_turnBasedController.cam_zoom;
        if (_z < 0.05) _z = 1;
        _ox *= _z;
        _oy *= _z;
    }
    return { x: _p.x + _ox, y: _p.y + _oy };
}

/// @description La caméra zoome-t-elle activement ?
function combat_cam_is_active(_ctrl = undefined) {
    if (_ctrl == undefined) _ctrl = obj_turnBasedController;
    if (!instance_exists(_ctrl)) return false;
    return _ctrl.cam_zoom > 1.01;
}

/// @description Transforme une position terrain → écran (pan + zoom autour du focus).
/// Rapide, libre et aventure lisent le même cam_x / cam_y / cam_zoom.
function combat_cam_transform_pos(_wx, _wy) {
    if (aventure_combat_sur_place() && variable_global_exists("aventure_horizon") && global.aventure_horizon) {
        var _sol = aventure_plan_monde(_wx, _wy);
        var _ecran = aventure_monde_gui(_sol.x, _sol.y);
        var _s = 1;
        if (variable_struct_exists(_ecran, "scale")) _s = _ecran.scale;
        return { x: _ecran.x, y: _ecran.y, scale: _s };
    }
    if (aventure_combat_sur_place()) return { x: _wx, y: _wy, scale: 1 };
    var _ctrl = obj_turnBasedController;
    if (!instance_exists(_ctrl) || !combat_cam_is_active(_ctrl)) {
        return { x: _wx, y: _wy, scale: 1 };
    }
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    return {
        x: (_wx - _ctrl.cam_x) * _ctrl.cam_zoom + _gw * 0.5,
        y: (_wy - _ctrl.cam_y) * _ctrl.cam_zoom + _gh * 0.5,
        scale: _ctrl.cam_zoom
    };
}

/// @description Même projection, à partir du struct renvoyé par get_pos_terrain_case.
function combat_cam_transform_pos_struct(_pos) {
    var _t = combat_cam_transform_pos(_pos.x, _pos.y);
    if (!variable_struct_exists(_t, "scale")) _t.scale = 1;
    return _t;
}

/// @description Vue monde qui reproduit ce zoom. _base est le plan zoom 1 : coin haut-gauche, largeur, hauteur.
/// Hors horizon, à zoom 1 la vue reste ce cadre. Livre ouvert, le regard suit cam_x / cam_y même à zoom 1.
function combat_cam_vue_monde(_base) {
    var _ctrl = obj_turnBasedController;
    // Horizon : le regard suit cam_x / cam_y même à zoom 1. Sinon le défilement ne part qu'après le zoom.
    var _horizon = aventure_popup_ouverture() >= 0.02;
    if (!instance_exists(_ctrl) || (!_horizon && !combat_cam_is_active(_ctrl))) {
        return { x: _base.x, y: _base.y, w: _base.w, h: _base.h };
    }
    var _zoom = _ctrl.cam_zoom;
    if (_zoom < 0.05) _zoom = 0.05;
    var _gw = max(1, display_get_gui_width());
    var _gh = max(1, display_get_gui_height());
    return {
        x: _base.x + (_ctrl.cam_x - _gw / (2 * _zoom)) * _base.w / _gw,
        y: _base.y + (_ctrl.cam_y - _gh / (2 * _zoom)) * _base.h / _gh,
        w: _base.w / _zoom,
        h: _base.h / _zoom
    };
}

/// @description Une animation de coup tient déjà la caméra.
function combat_cam_en_action(_ctrl) {
    if (!instance_exists(_ctrl)) return false;
    if (instance_exists(_ctrl.vfx_acteur)) return true;
    return string_pos("ANIM_", _ctrl.etat_combat) == 1;
}

/// @description Page Déplacement ouverte : la vue doit montrer les cases.
function combat_cam_page_deplacement() {
    return instance_exists(obj_combat)
        && variable_instance_exists(obj_combat, "menu_page")
        && obj_combat.menu_page == "deplacement";
}

/// @description Visée ouverte (capacité, retarget, placement) : la grille doit rester lisible.
function combat_cam_ciblage_ouvert() {
    return instance_exists(obj_combat)
        && variable_instance_exists(obj_combat, "menu_ciblage")
        && instance_exists(obj_combat.menu_ciblage)
        && obj_combat.menu_ciblage.actif;
}

/// @description Choix sur la grille : même vue large que le déplacement.
function combat_cam_visee() {
    if (combat_cam_page_deplacement()) return true;
    if (combat_placement_terrain_en_attente()) return true;
    if (combat_cam_ciblage_ouvert()) return true;
    return instance_exists(obj_combat)
        && variable_instance_exists(obj_combat, "read_etat")
        && obj_combat.read_etat == "cible";
}

/// @description Créature dont c'est le tour de choisir.
function combat_cam_plan_acteur() {
    if (!instance_exists(obj_combat)) return noone;
    return obj_combat.combat_get_acteur_planification();
}

/// @description Le repos ne joue qu'en planification, hors visée et hors déplacement.
function combat_cam_idle_autorise(_ctrl) {
    if (!instance_exists(_ctrl) || _ctrl.etat_combat != "PLANNING") return false;
    if (combat_analyse_ouverte()) return false;
    if (combat_cam_en_action(_ctrl)) return false;
    if (combat_cam_visee()) return false;
    return true;
}

/// @description Souris, clic ou touche : le joueur est là.
function combat_cam_joueur_actif(_ctrl) {
    var _mx = device_mouse_x_to_gui(0);
    var _my = device_mouse_y_to_gui(0);
    // La perspective fait dériver la souris GUI : ça remettait le repos à zéro à chaque image.
    var _horizon = aventure_popup_ouverture() >= 0.02;
    if (!_horizon) {
        var _moved = point_distance(_mx, _my, _ctrl.cam_mouse_x, _ctrl.cam_mouse_y) > 6;
        if (_moved) {
            _ctrl.cam_mouse_x = _mx;
            _ctrl.cam_mouse_y = _my;
            return true;
        }
    }
    _ctrl.cam_mouse_x = _mx;
    _ctrl.cam_mouse_y = _my;
    if (mouse_check_button(mb_left) || mouse_check_button(mb_right)) return true;
    if (keyboard_check(vk_anykey)) return true;
    return false;
}

/// @description Combattants vivants, case de terrain comprise (les deux camps).
function combat_cam_vivants() {
    combat_sync_acteurs_terrain();
    var _liste = get_tous_acteurs();
    var _viv = [];
    for (var i = 0; i < array_length(_liste); i++) {
        var _a = _liste[i].acteur;
        if (!instance_exists(_a)) continue;
        if (variable_instance_exists(_a, "hp") && _a.hp <= 0) continue;
        array_push(_viv, {
            acteur: _a,
            case_: _liste[i].case_,
            slot: _liste[i].slot,
            camp: _liste[i].equipe
        });
    }
    return _viv;
}

/// @description Camp du prochain gros plan. Les deux camps vivants alternent.
/// Premier plan : l'autre camp que la créature qui choisit, pour ne pas recadrer le zoom du tour.
function combat_cam_mob_camp(_a_joueur, _a_ennemi, _dernier, _plan_camp) {
    if (_a_joueur && _a_ennemi) {
        if (_dernier == "joueur") return "ennemi";
        if (_dernier == "ennemi") return "joueur";
        if (_plan_camp == "joueur") return "ennemi";
        if (_plan_camp == "ennemi") return "joueur";
        return (irandom(1) == 0) ? "joueur" : "ennemi";
    }
    if (_a_ennemi) return "ennemi";
    return "joueur";
}

/// @description Choisit l'un des trois plans de repos : defile, mob, tour.
function combat_cam_idle_choisir(_ctrl) {
    var _modes = ["defile", "mob", "tour"];
    var _pick = _modes[irandom(array_length(_modes) - 1)];
    if (_pick == _ctrl.cam_idle_mode) {
        var _idx = _ctrl.cam_idle_i;
        if (_idx < 0) _idx = 0;
        _pick = _modes[(_idx + 1) mod 3];
    }
    _ctrl.cam_idle_mode = _pick;
    _ctrl.cam_idle_i = (_ctrl.cam_idle_mode == "defile") ? 0 : ((_ctrl.cam_idle_mode == "mob") ? 1 : 2);
    _ctrl.cam_idle_t = 0;
    if (_ctrl.cam_idle_mode == "mob") {
        _ctrl.cam_idle_hold = 3.8;
        combat_cam_idle_mob(_ctrl);
    } else if (_ctrl.cam_idle_mode == "tour") {
        _ctrl.cam_idle_hold = 9;
    } else {
        _ctrl.cam_idle_hold = 8;
    }
}

/// @description Gros plan sur un combattant vivant, case réelle, camp qui change.
function combat_cam_idle_mob(_ctrl) {
    var _viv = combat_cam_vivants();
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    _ctrl.cam_idle_bx = _gw * 0.5;
    _ctrl.cam_idle_by = _gh * 0.48;
    if (array_length(_viv) <= 0) return;

    var _aj = false;
    var _ae = false;
    for (var i = 0; i < array_length(_viv); i++) {
        if (_viv[i].camp == "ennemi") _ae = true;
        else _aj = true;
    }
    var _plan = combat_cam_plan_acteur();
    var _plan_camp = "";
    if (instance_exists(_plan)) _plan_camp = get_actor_team(_plan);
    var _dernier = variable_instance_exists(_ctrl, "cam_idle_camp") ? _ctrl.cam_idle_camp : "";
    var _camp = combat_cam_mob_camp(_aj, _ae, _dernier, _plan_camp);

    var _pool = [];
    for (var j = 0; j < array_length(_viv); j++) {
        if (_viv[j].camp == _camp) array_push(_pool, _viv[j]);
    }
    if (array_length(_pool) <= 0) _pool = _viv;

    var _garde = _pool;
    var _prec = variable_instance_exists(_ctrl, "cam_idle_acteur") ? _ctrl.cam_idle_acteur : noone;
    if (array_length(_pool) > 1) {
        var _filtre = [];
        for (var k = 0; k < array_length(_pool); k++) {
            if (_pool[k].acteur != _prec) array_push(_filtre, _pool[k]);
        }
        if (array_length(_filtre) > 0) _garde = _filtre;
    }
    var _choix = _garde[irandom(array_length(_garde) - 1)];
    _ctrl.cam_idle_camp = _choix.camp;
    _ctrl.cam_idle_acteur = _choix.acteur;
    var _p = get_pos_terrain_case(_choix.case_, _choix.slot, _gw, _gh);
    var _ox = variable_instance_exists(_choix.acteur, "x_offset") ? _choix.acteur.x_offset : 0;
    var _oy = variable_instance_exists(_choix.acteur, "y_offset") ? _choix.acteur.y_offset : 0;
    _ctrl.cam_idle_bx = _p.x + _ox;
    _ctrl.cam_idle_by = _p.y + _oy - 8;
}

/// @description Applique le plan de repos en cours.
function combat_cam_idle_appliquer(_ctrl) {
    if (!combat_test_graphique_active("camera_zoom", true)) {
        combat_cam_vue_large(_ctrl, 1);
        return;
    }
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _u = 0;
    if (_ctrl.cam_idle_hold > 0) _u = clamp(_ctrl.cam_idle_t / _ctrl.cam_idle_hold, 0, 1);

    var _horizon = variable_global_exists("aventure_horizon") && global.aventure_horizon;
    if (_ctrl.cam_idle_mode == "mob") {
        var _w = current_time / 1000;
        if (_horizon) {
            _ctrl.cam_tx = _ctrl.cam_idle_bx + sin(_w * 0.55) * 8;
            _ctrl.cam_ty = _ctrl.cam_idle_by - _gh * 0.05 + cos(_w * 0.4) * 5;
        } else {
            _ctrl.cam_tx = _ctrl.cam_idle_bx + sin(_w * 0.55) * 10;
            _ctrl.cam_ty = _ctrl.cam_idle_by + cos(_w * 0.4) * 6;
        }
        _ctrl.cam_tz = 1.88;
    } else if (_ctrl.cam_idle_mode == "tour") {
        var _ang = _u * pi * 2;
        if (_horizon) {
            _ctrl.cam_tx = _gw * 0.5 + cos(_ang) * (_gw * 0.14);
            _ctrl.cam_ty = _gh * 0.46 + sin(_ang) * (_gh * 0.06);
        } else {
            _ctrl.cam_tx = _gw * 0.5 + cos(_ang) * (_gw * 0.22);
            _ctrl.cam_ty = _gh * 0.5 + sin(_ang) * (_gh * 0.12);
        }
        _ctrl.cam_tz = 1.16;
    } else {
        if (_horizon) {
            _ctrl.cam_tx = lerp(_gw * 0.30, _gw * 0.70, _u);
            _ctrl.cam_ty = lerp(_gh * 0.64, _gh * 0.40, _u);
        } else {
            _ctrl.cam_tx = lerp(_gw * 0.12, _gw * 0.88, _u);
            _ctrl.cam_ty = _gh * 0.48 + sin(_u * pi * 2) * (_gh * 0.06);
        }
        _ctrl.cam_tz = 1.55;
    }
}

/// @description En horizon, la perspective grossit déjà le premier plan. On garde 85 % de l'écart au-dessus de 1.
function combat_cam_zoom_scene(_z) {
    var _horizon = aventure_popup_ouverture() >= 0.02;
    if (!_horizon && !(variable_global_exists("aventure_horizon") && global.aventure_horizon)) return _z;
    if (_z <= 1.02) return 1;
    return 1 + (_z - 1) * 0.85;
}

/// @description Vue large (déplacement, ou retour neutre).
function combat_cam_vue_large(_ctrl, _zoom = 1.12) {
    if (!instance_exists(_ctrl)) return;
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    _ctrl.cam_tx = _gw * 0.5;
    _ctrl.cam_ty = _gh * 0.5;
    _ctrl.cam_tz = _zoom;
}

/// @description Prise de décision : plan global, tout le terrain au centre.
/// Poser, viser, ou toucher un bouton ne resserre pas. Le gros plan reste l'analyse et les coups.
function combat_cam_appliquer_tour(_ctrl) {
    combat_cam_vue_large(_ctrl, 1);
}

/// @description Interpolation fluide du focus et du zoom. Au repos, dérive cinématique.
function combat_cam_update(_ctrl) {
    if (!instance_exists(_ctrl)) return;

    var _dt = delta_time / 1000000;
    if (_dt <= 0 || _dt > 0.1) _dt = 1 / 60;

    if (combat_analyse_ouverte() && !combat_cam_en_action(_ctrl) && _ctrl.etat_combat != "FIN") {
        _ctrl.cam_idle_on = false;
        _ctrl.cam_idle_ms = 0;
        combat_analyse_cadrer(_ctrl);
    } else if (combat_cam_en_action(_ctrl)) {
        _ctrl.cam_idle_on = false;
        _ctrl.cam_idle_ms = 0;
    } else if (_ctrl.etat_combat == "PLANNING") {
        var _actif = combat_cam_joueur_actif(_ctrl);
        if (!combat_cam_idle_autorise(_ctrl)) {
            _ctrl.cam_idle_on = false;
            _ctrl.cam_idle_ms = 0;
            combat_cam_appliquer_tour(_ctrl);
        } else if (_actif) {
            _ctrl.cam_idle_on = false;
            _ctrl.cam_idle_ms = 0;
            combat_cam_appliquer_tour(_ctrl);
        } else {
            _ctrl.cam_idle_ms += _dt;
            if (!_ctrl.cam_idle_on && _ctrl.cam_idle_ms >= 2.6) {
                _ctrl.cam_idle_on = true;
                _ctrl.cam_idle_t = 0;
                _ctrl.cam_idle_hold = 0;
            }
            if (_ctrl.cam_idle_on) {
                _ctrl.cam_idle_t += _dt;
                if (_ctrl.cam_idle_hold <= 0 || _ctrl.cam_idle_t >= _ctrl.cam_idle_hold) {
                    combat_cam_idle_choisir(_ctrl);
                    _ctrl.cam_idle_t = 0;
                }
                combat_cam_idle_appliquer(_ctrl);
            } else {
                combat_cam_appliquer_tour(_ctrl);
            }
        }
    } else if (_ctrl.cam_idle_on) {
        _ctrl.cam_idle_on = false;
        _ctrl.cam_idle_ms = 0;
    }

    var _en_action = combat_cam_en_action(_ctrl);
    var _spd = 0.14 * global.animation_speed;
    var _zspd = 0.10 * global.animation_speed;
    if (_en_action) {
        _spd = 0.10 * global.animation_speed;
        _zspd = 0.055 * global.animation_speed;
    } else if (_ctrl.cam_idle_on) {
        var _horizon_idle = variable_global_exists("aventure_horizon") && global.aventure_horizon;
        _spd = (_horizon_idle ? 0.12 : 0.03) * global.animation_speed;
        _zspd = (_horizon_idle ? 0.10 : 0.035) * global.animation_speed;
    } else if (combat_analyse_ouverte()) {
        _spd = 0.12 * global.animation_speed;
        _zspd = 0.09 * global.animation_speed;
    } else {
        _spd = 0.065 * global.animation_speed;
        _zspd = 0.04 * global.animation_speed;
    }
    _ctrl.cam_x = lerp(_ctrl.cam_x, _ctrl.cam_tx, _spd);
    _ctrl.cam_y = lerp(_ctrl.cam_y, _ctrl.cam_ty, _spd);
    _ctrl.cam_zoom = lerp(_ctrl.cam_zoom, combat_cam_zoom_scene(_ctrl.cam_tz), _zspd);
}

/// @description Retour progressif à la vue d'ensemble.
function combat_cam_reset(_ctrl, _instant = false) {
    if (!instance_exists(_ctrl)) return;
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    _ctrl.cam_tx = _gw * 0.5;
    _ctrl.cam_ty = _gh * 0.5;
    _ctrl.cam_tz = 1;
    _ctrl.cam_idle_on = false;
    _ctrl.cam_idle_ms = 0;
    _ctrl.cam_idle_mode = "";
    _ctrl.cam_idle_camp = "";
    _ctrl.cam_idle_acteur = noone;
    if (_instant) {
        _ctrl.cam_x = _ctrl.cam_tx;
        _ctrl.cam_y = _ctrl.cam_ty;
        _ctrl.cam_zoom = 1;
    }
}

/// @description Cadre un acteur. _camp décale le cadre pour laisser le menu sur le côté extérieur.
function combat_cam_focus_acteur(_ctrl, _acteur, _zoom = 1.38, _camp = "") {
    if (!instance_exists(_ctrl) || !instance_exists(_acteur)) return;
    var _p = combat_cam_acteur_pos(_acteur);
    var _gw = display_get_gui_width();
    var _biais = 0;
    if (_camp == "joueur") _biais = _gw * 0.10 / max(_zoom, 1);
    else if (_camp == "ennemi") _biais = -_gw * 0.10 / max(_zoom, 1);
    _ctrl.cam_tx = _p.x - _biais;
    _ctrl.cam_ty = _p.y - 8;
    _ctrl.cam_tz = _zoom;
}

/// @description Cadre le milieu acteur ↔ cibles.
function combat_cam_focus_action(_ctrl, _acteur, _cibles, _zoom = 1.4) {
    if (!instance_exists(_ctrl) || !instance_exists(_acteur)) return;
    var _p0 = combat_cam_acteur_pos(_acteur);
    var _tx = _p0.x;
    var _ty = _p0.y;
    var _n = 0;
    if (is_array(_cibles)) {
        for (var i = 0; i < array_length(_cibles); i++) {
            if (!instance_exists(_cibles[i])) continue;
            var _pc = combat_cam_acteur_pos(_cibles[i]);
            _tx += _pc.x;
            _ty += _pc.y;
            _n++;
        }
    }
    if (_n > 0) {
        _ctrl.cam_tx = lerp(_p0.x, _tx / _n, 0.45);
        _ctrl.cam_ty = lerp(_p0.y, _ty / _n, 0.45) - 12;
    } else {
        _ctrl.cam_tx = _p0.x;
        _ctrl.cam_ty = _p0.y - 10;
    }
    _ctrl.cam_tz = _zoom;
}

/// @description Punch zoom à l'impact.
function combat_cam_punch_impact(_ctrl, _zoom_impact = 1.58) {
    if (!instance_exists(_ctrl)) return;
    _ctrl.cam_tz = _zoom_impact;
    if (instance_exists(_ctrl.vfx_acteur)) {
        _ctrl.vfx_acteur.vfx_shake = max(
            variable_instance_exists(_ctrl.vfx_acteur, "vfx_shake") ? _ctrl.vfx_acteur.vfx_shake : 0,
            14
        );
    }
}

/// @description Vignette fixe (overlay écran, le fond HUD ne bouge pas).
function combat_cam_draw_vignette() {
    var _ctrl = obj_turnBasedController;
    if (!instance_exists(_ctrl) || _ctrl.cam_zoom <= 1.02) return;
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _intens = clamp((_ctrl.cam_zoom - 1) * 0.22, 0, 0.22);
    draw_set_alpha(_intens);
    draw_set_color(c_black);
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1);
    draw_set_color(c_white);
}
