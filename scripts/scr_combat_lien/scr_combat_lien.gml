// ================================================
// scr_combat_lien — points d'action (Lien) + Read du dresseur
// voir docs/15-points-action-read.md
// ================================================

// ---------- Flags & règles ----------

function combat_inst_get(_inst, _var, _defaut) {
    if (!instance_exists(_inst) || !variable_instance_exists(_inst, _var)) return _defaut;
    return variable_instance_get(_inst, _var);
}

function combat_pa_actif()     { return combat_test_mecanique_active("points_action", true); }
function combat_read_actif()   { return combat_test_mecanique_active("read", true); }
function combat_pa_partages()  { return combat_test_mecanique_active("points_action_partages", false); }
function combat_pa_max()       { return regle_get("lien.max", 3); }

/// @description Vrai si l'acteur est un vrai dresseur (pas la créature sauvage).
function combat_acteur_est_dresseur(_acteur) {
    if (!instance_exists(_acteur) || !instance_exists(obj_combat)) return false;
    if (_acteur == obj_combat.dresseur_joueur) return true;
    return (_acteur == obj_combat.dresseur_ennemie && obj_combat.type_combat != "sauvage");
}

/// @description Coût en points d'action d'une action planifiée.
function combat_pa_cout(_acteur, _type, _data) {
    switch (_type) {
        case "capacite":    return regle_get("lien.cout_attaque", 1);
        case "deplacement": return regle_get("lien.cout_deplacement", 1);
        case "switch":
            if (!combat_acteur_est_vivant(_acteur) && regle_get("lien.switch_gratuit_apres_ko", true)) return 0;
            return regle_get("lien.cout_switch", 1);
        case "capture":     return regle_get("lien.cout_capture", 3);
        case "read":        return regle_get("lien.cout_read", 1);
    }
    return 0;
}

// ---------- Réserve (propre par entité ou partagée par camp) ----------

function combat_pa_get(_acteur) {
    if (!instance_exists(obj_combat)) return 0;
    if (combat_pa_partages()) {
        var _camp = get_actor_team(_acteur);
        if (_camp == "" || !is_struct(obj_combat.pa_camp)) return 0;
        return obj_combat.pa_camp[$ _camp] ?? 0;
    }
    if (!instance_exists(_acteur)) return 0;
    if (!variable_instance_exists(_acteur, "combat_pa")) _acteur.combat_pa = regle_get("lien.depart", 1);
    return _acteur.combat_pa;
}

function combat_pa_set(_acteur, _valeur) {
    if (!instance_exists(obj_combat)) return;
    var _v = clamp(_valeur, 0, combat_pa_max());
    if (combat_pa_partages()) {
        var _camp = get_actor_team(_acteur);
        if (_camp != "") obj_combat.pa_camp[$ _camp] = _v;
        return;
    }
    if (instance_exists(_acteur)) _acteur.combat_pa = _v;
}

/// @description Tous les acteurs (créatures des deux équipes + dresseurs).
function combat_pa_tous_acteurs() {
    var _out = [];
    if (!instance_exists(obj_combat)) return _out;
    var _eqs = [obj_combat.equipe_joueur, obj_combat.equipe_ennemi];
    for (var e = 0; e < 2; e++) {
        var _eq = _eqs[e];
        if (_eq == noone || !instance_exists(_eq)) continue;
        for (var i = 0; i < array_length(_eq.creatures); i++) {
            if (instance_exists(_eq.creatures[i])) array_push(_out, _eq.creatures[i]);
        }
    }
    if (instance_exists(obj_combat.dresseur_joueur)) array_push(_out, obj_combat.dresseur_joueur);
    if (instance_exists(obj_combat.dresseur_ennemie)) array_push(_out, obj_combat.dresseur_ennemie);
    return _out;
}

/// @description Début de combat : réserve de départ pour tout le monde.
function combat_pa_init() {
    if (!instance_exists(obj_combat)) return;
    var _dep = regle_get("lien.depart", 1);
    obj_combat.pa_camp = { joueur: _dep, ennemi: _dep };
    var _all = combat_pa_tous_acteurs();
    for (var i = 0; i < array_length(_all); i++) {
        _all[i].combat_pa = _dep;
        _all[i].pa_potentiel = undefined;
        _all[i].read_feedback = -1;
    }
    combat_read_reset_etat(obj_combat);
}

/// @description Nouveau tour : +regen_par_tour, nettoyage des feedbacks de read.
function combat_pa_debut_tour() {
    var _all = combat_pa_tous_acteurs();
    for (var i = 0; i < array_length(_all); i++) {
        _all[i].read_feedback = -1;
        _all[i].pa_potentiel = undefined;
    }
    if (!combat_pa_actif() || !instance_exists(obj_combat)) return;

    var _regen = regle_get("lien.regen_par_tour", 1);
    var _max = combat_pa_max();
    if (combat_pa_partages()) {
        obj_combat.pa_camp.joueur = min(_max, (obj_combat.pa_camp.joueur ?? 0) + _regen);
        obj_combat.pa_camp.ennemi = min(_max, (obj_combat.pa_camp.ennemi ?? 0) + _regen);
    } else {
        for (var j = 0; j < array_length(_all); j++) {
            _all[j].combat_pa = min(_max, combat_pa_get(_all[j]) + _regen);
        }
    }
}

// ---------- Paiement / remboursement ----------

/// @description Vrai si l'acteur peut payer l'action (toujours vrai si PA désactivés).
function combat_pa_peut_payer(_acteur, _type, _data) {
    if (!combat_pa_actif()) return true;
    return combat_pa_get(_acteur) >= combat_pa_cout(_acteur, _type, _data);
}

/// @description Débite l'action et renseigne cout_pa / pa_source. false si fonds insuffisants.
function combat_action_payer(_action) {
    _action.cout_pa = 0;
    _action.pa_source = "reel";
    if (!combat_pa_actif()) return true;
    var _cout = combat_pa_cout(_action.acteur, _action.type_action, _action.data);
    if (combat_pa_get(_action.acteur) < _cout) return false;
    combat_pa_set(_action.acteur, combat_pa_get(_action.acteur) - _cout);
    _action.cout_pa = _cout;
    return true;
}

/// @description Après une action payée, le même acteur rejoue s'il lui reste des points.
///              Passer, ou une action gratuite, termine sa planification.
function combat_pa_doit_reprendre(_actif, _type, _cout, _reste) {
    if (!_actif) return false;
    if (_type == "passer") return false;
    if (_cout <= 0) return false;
    return _reste > 0;
}

function combat_pa_reprendre(_acteur, _type, _cout) {
    return combat_pa_doit_reprendre(combat_pa_actif(), _type, _cout, combat_pa_get(_acteur));
}

/// @description Plus aucun point : on saute l'acteur (sauf pendant une read).
function combat_pa_epuise(_acteur) {
    if (!combat_pa_actif() || !instance_exists(_acteur) || !instance_exists(obj_combat)) return false;
    var _e = obj_combat.read_etat;
    if (_e == "cible" || _e == "prediction" || _e == "bonus") return false;
    return combat_pa_get(_acteur) <= 0;
}

/// @description Libellé court d'une action déjà posée ce tour.
function combat_action_libelle(_action) {
    var _t = _action[$ "type_action"] ?? "";
    if (_t == "capacite") {
        var _m = undefined;
        if (is_struct(_action[$ "data"]) && variable_struct_exists(_action.data, "move")) _m = _action.data.move;
        if (instance_exists(_m) && variable_instance_exists(_m, "nom")) return combat_menu_texte(_m.nom);
        return "Capacité";
    }
    if (_t == "deplacement") return "Déplacement";
    if (_t == "switch") return "Changement";
    if (_t == "capture") return "Capture";
    if (_t == "read") return "Read";
    return "";
}

/// @description Actions déjà planifiées par cet acteur pendant ce tour (hors Passer).
function combat_actions_acteur(_combat, _acteur) {
    var _out = [];
    if (!instance_exists(_combat) || !instance_exists(_acteur)) return _out;
    var _camp = get_actor_team(_acteur);
    var _arr = (_camp == "ennemi") ? _combat.actions_ennemi : _combat.actions_joueur;
    if (!is_array(_arr)) return _out;
    for (var i = 0; i < array_length(_arr); i++) {
        if (_arr[i].acteur != _acteur) continue;
        if (_arr[i].type_action == "passer") continue;
        array_push(_out, _arr[i]);
    }
    return _out;
}

/// @description Rend les points d'une action annulée (réels ou potentiels).
function combat_pa_rembourser(_combat, _action) {
    var _cout = _action[$ "cout_pa"] ?? 0;
    if (_cout <= 0) return;
    if ((_action[$ "pa_source"] ?? "reel") == "potentiel") {
        _combat.read_potentiel_restant += _cout;
        if (is_struct(combat_inst_get(_action.acteur, "pa_potentiel", undefined))) {
            _action.acteur.pa_potentiel.restant = _combat.read_potentiel_restant;
        }
        return;
    }
    combat_pa_set(_action.acteur, combat_pa_get(_action.acteur) + _cout);
}

function combat_actions_camp_push(_combat, _action) {
    var _camp = get_actor_team(_action.acteur);
    if (_camp == "") _camp = _combat.tour_actuel;
    if (_camp == "joueur") array_push(_combat.actions_joueur, _action);
    else array_push(_combat.actions_ennemi, _action);
}

function combat_pa_popup_insuffisant(_acteur, _type, _data, _dispo = undefined) {
    var _cout = combat_pa_cout(_acteur, _type, _data);
    var _have = _dispo ?? combat_pa_get(_acteur);
    combat_statut_popup(_acteur, "Pas assez de points d'action (" + string(_have) + "/" + string(_cout) + ")");
}

// ---------- Read : état de planification ----------

function combat_read_reset_etat(_combat) {
    _combat.read_etat = "";
    _combat.read_cible = noone;
    _combat.read_data = undefined;
    _combat.read_dresseur = noone;
    _combat.read_potentiel_restant = 0;
}

/// @description Créatures adverses actives et vivantes qu'un dresseur peut lire.
function combat_read_cibles_possibles(_dresseur) {
    var _out = [];
    var _camp = get_actor_team(_dresseur);
    if (_camp == "" || !instance_exists(obj_combat)) return _out;
    var _adv = (_camp == "joueur") ? "ennemi" : "joueur";
    for (var i = 0; i < obj_combat.nb_actives; i++) {
        var _c = combat_get_creature(_adv, i);
        if (combat_acteur_est_vivant(_c)) array_push(_out, _c);
    }
    return _out;
}

/// @description Valide la prédiction : paie la read, pousse l'action et ouvre les actions bonus.
function combat_read_valider(_combat, _dresseur, _prediction) {
    var _data = { cible: _combat.read_cible, prediction: _prediction, reussie: undefined };
    var _act = { acteur: _dresseur, type_action: "read", data: _data };
    if (!combat_action_payer(_act)) {
        combat_pa_popup_insuffisant(_dresseur, "read", _data);
        combat_read_reset_etat(_combat);
        _combat.activer();
        return;
    }
    combat_actions_camp_push(_combat, _act);

    var _pot = regle_get("lecture.points_potentiels", 2);
    _combat.read_data = _data;
    _combat.read_dresseur = _dresseur;
    _combat.read_etat = "bonus";
    _combat.read_potentiel_restant = _pot;
    _dresseur.pa_potentiel = { total: _pot, restant: _pot };

    var _nom_c = instance_exists(_data.cible) ? _data.cible.name[$ global.langue] : "?";
    combat_debug_log("[READ] " + _dresseur.name[$ global.langue] + " lit " + _nom_c
        + " → prédit « " + _prediction + " » (" + string(_pot) + " actions potentielles)", COMBAT_DBG_CAT_ACTION);
    _combat.activer();
}

/// @description Points potentiels encore libres, ajoutés à la réserve réelle si la read est juste.
function combat_read_points_a_stacker(_data) {
    if (!is_struct(_data) || (_data[$ "reussie"] != true)) return 0;
    var _n = _data[$ "potentiel_restant"];
    if (!is_real(_n) || _n <= 0) return 0;
    return floor(_n);
}

/// @description Fin des actions bonus. Passer clôt aussi le tour. Le reste potentiel est gardé pour la résolution.
function combat_read_terminer_bonus(_combat, _passer = false) {
    if (is_struct(_combat.read_data)) {
        _combat.read_data.potentiel_restant = _combat.read_potentiel_restant;
    }
    var _dr = _combat.read_dresseur;
    combat_read_reset_etat(_combat);
    if (!_passer && instance_exists(_dr) && combat_pa_actif() && combat_pa_get(_dr) > 0) {
        _combat.activer();
        return;
    }
    if (combat_planning_use_global()) {
        _combat.planning_global_index++;
        combat_planning_suivant(_combat);
        return;
    }
    _combat.sequence_index++;
    _combat.combat_apres_entree_sequence();
}

/// @description Action bonus pendant une read (débite les points potentiels).
/// @returns {bool} true si l'action a été prise en charge
function combat_read_confirmer_bonus(_combat, _acteur, _type, _data) {
    if (_combat.read_etat != "bonus" || _acteur != _combat.read_dresseur) return false;
    var _cout = combat_pa_cout(_acteur, _type, _data);
    if (_cout > _combat.read_potentiel_restant) {
        combat_pa_popup_insuffisant(_acteur, _type, _data, _combat.read_potentiel_restant);
        _combat.activer();
        return true;
    }
    _combat.read_potentiel_restant -= _cout;
    if (is_struct(combat_inst_get(_acteur, "pa_potentiel", undefined))) _acteur.pa_potentiel.restant = _combat.read_potentiel_restant;
    combat_actions_camp_push(_combat, {
        acteur: _acteur, type_action: _type, data: _data,
        cout_pa: _cout, pa_source: "potentiel", read_ref: _combat.read_data
    });
    if (_combat.read_potentiel_restant <= 0) combat_read_terminer_bonus(_combat);
    else _combat.activer();
    return true;
}

// ---------- Read : résolution ----------

/// @description Évalue les reads, pose les feedbacks et filtre la file (reads, passes, bonus ratés).
function combat_read_resoudre(_actions) {
    for (var i = 0; i < array_length(_actions); i++) {
        var _a = _actions[i];
        if (_a.type_action != "read") continue;
        var _cible = _a.data.cible;
        var _reel = "rien";
        for (var j = 0; j < array_length(_actions); j++) {
            var _b = _actions[j];
            if (_b.acteur == _cible && _b.type_action != "read") {
                _reel = _b.type_action;
                break;
            }
        }
        _a.data.reussie = (_reel == _a.data.prediction);
        if (instance_exists(_cible)) _cible.read_feedback = _a.data.reussie ? spr_read : spr_rate_read;
        if (instance_exists(_a.acteur)) {
            var _stack = combat_read_points_a_stacker(_a.data);
            if (_stack > 0 && combat_pa_actif()) {
                combat_pa_set(_a.acteur, combat_pa_get(_a.acteur) + _stack);
                combat_debug_log("[READ] +" + string(_stack) + " point(s) d'action", COMBAT_DBG_CAT_ACTION);
            }
            _a.acteur.pa_potentiel = undefined;
            combat_statut_popup(_a.acteur, _a.data.reussie ? "Read réussie !" : "Read ratée…");
        }
        combat_debug_log("[READ] " + (_a.data.reussie ? "RÉUSSIE" : "RATÉE")
            + " — prédit « " + _a.data.prediction + " », réel « " + _reel + " »", COMBAT_DBG_CAT_ACTION);
    }

    var _out = [];
    for (var k = 0; k < array_length(_actions); k++) {
        var _c = _actions[k];
        if (_c.type_action == "read" || _c.type_action == "passer") continue;
        var _ref = _c[$ "read_ref"];
        if (is_struct(_ref) && _ref.reussie != true) {
            combat_debug_log("[READ] Action bonus annulée (" + _c.type_action + ")", COMBAT_DBG_CAT_ACTION);
            continue;
        }
        array_push(_out, _c);
    }
    return _out;
}

// ---------- Affichage ----------

/// @description Jauge affichée sur cet acteur ? (partagé : sur le dresseur du camp, sinon la 1re créature).
function combat_pa_affiche_pour(_acteur) {
    if (!combat_pa_actif()) return false;
    if (!combat_pa_partages()) return true;
    var _camp = get_actor_team(_acteur);
    if (_camp == "") return false;
    var _dr = (_camp == "joueur") ? obj_combat.dresseur_joueur : obj_combat.dresseur_ennemie;
    if (combat_acteur_est_dresseur(_dr)) return _acteur == _dr;
    return _acteur == combat_get_creature(_camp, 0);
}

/// @description 3 slots (lien.max) : pleins, potentiels animés (read), vides.
function combat_pa_draw_jauge(_acteur, _cx, _y) {
    var _n = combat_pa_get(_acteur);
    var _pot = 0;
    var _pot_rest = 0;
    var _pp = combat_inst_get(_acteur, "pa_potentiel", undefined);
    if (is_struct(_pp)) {
        _pot = _pp.total;
        _pot_rest = _pp.restant;
    }
    var _slots = max(combat_pa_max(), _n + _pot);
    var _sw = 16;
    var _gap = 2;
    var _x0 = _cx - (_slots * _sw + (_slots - 1) * _gap) / 2;
    var _nb_frames = sprite_get_number(spr_point_action_potentielle);
    var _frame = floor(current_time / 1000 * sprite_get_speed(spr_point_action_potentielle)) mod max(1, _nb_frames);

    for (var i = 0; i < _slots; i++) {
        var _xx = _x0 + i * (_sw + _gap);
        if (i < _n) {
            draw_sprite(spr_point_action, 0, _xx, _y);
        } else if (i < _n + _pot) {
            var _k = i - _n;
            if (_k < _pot_rest) draw_sprite(spr_point_action_potentielle, _frame, _xx, _y);
            else draw_sprite_ext(spr_point_action_potentielle, 0, _xx, _y, 1, 1, 0, c_white, 0.3);
        } else {
            draw_sprite(spr_point_action_vide, 0, _xx, _y);
        }
    }
}

/// @description spr_read / spr_rate_read au-dessus du sprite lu (jusqu'au tour suivant).
function combat_read_draw_feedback(_acteur, _cx, _top_y) {
    var _spr = combat_inst_get(_acteur, "read_feedback", -1);
    if (!sprite_exists(_spr)) return;
    var _w = sprite_get_width(_spr);
    var _h = sprite_get_height(_spr);
    var _nb = sprite_get_number(_spr);
    var _fps = max(1, sprite_get_speed(_spr));
    var _frame = (_nb > 1) ? floor(current_time / 1000 * _fps) mod _nb : 0;
    draw_sprite(_spr, _frame, _cx - _w / 2, _top_y - _h - 4);
}

/// @description Consigne en haut d'écran pendant les étapes de read.
function combat_read_draw_hint(_combat) {
    var _txt = "";
    switch (_combat.read_etat) {
        case "cible":      _txt = "READ — choisis la créature adverse à lire"; break;
        case "prediction":
            var _n = instance_exists(_combat.read_cible) ? _combat.read_cible.name[$ global.langue] : "?";
            _txt = "READ — que va faire " + _n + " ? (Capacités / Déplacement / Changer / Passer)";
            break;
        case "bonus":
            _txt = "READ — " + string(_combat.read_potentiel_restant)
                + " action(s) potentielle(s). Terminer ou Passer : si la read est juste, le reste s'ajoute aux points";
            break;
    }
    if (_txt == "") return;
    draw_set_halign(fa_center);
    draw_set_valign(fa_top);
    var _x = display_get_gui_width() / 2;
    var _y = 64;
    var _w = string_width(_txt) + 24;
    draw_set_alpha(0.75);
    draw_set_color(c_black);
    draw_rectangle(_x - _w / 2, _y - 4, _x + _w / 2, _y + 20, false);
    draw_set_alpha(1);
    draw_set_color(make_color_rgb(255, 220, 120));
    draw_text(_x, _y, _txt);
    draw_set_halign(fa_left);
}

// ---------- Menu principal dynamique ----------

/// @description Reconstruit obj_combat.boutons selon l'acteur et l'étape de read.
function combat_menu_construire(_combat) {
    with (_combat) {
        var _acteur = combat_get_acteur_planification();
        var _dr = combat_acteur_est_dresseur(_acteur);
        var _P = bouton_pool;
        var _list = [];
        switch (read_etat) {
            case "cible":
                var _cs = combat_read_cibles_possibles(_acteur);
                for (var i = 0; i < min(array_length(_cs), array_length(boutons_cibles_read)); i++) {
                    var _b = boutons_cibles_read[i];
                    var _nm = _cs[i].name;
                    _b.texte = { fr: "Read : " + (_nm[$ "fr"] ?? ""), eng: "Read: " + (_nm[$ "eng"] ?? ""), jap: "読み: " + (_nm[$ "jap"] ?? "") };
                    _b.read_cible = _cs[i];
                    array_push(_list, _b);
                }
                break;
            case "prediction":
                _list = [_P.capacites, _P.deplacement, _P.changer, _P.passer];
                break;
            case "bonus":
                _list = [_P.capacites, _P.deplacement, _P.passer, _P.terminer];
                break;
            default:
                array_push(_list, _P.capacites, _P.deplacement);
                if (!_dr) array_push(_list, _P.changer);
                if (type_combat == "sauvage" && instance_exists(_P.capturer)) array_push(_list, _P.capturer);
                if (_dr && combat_read_actif() && array_length(combat_read_cibles_possibles(_acteur)) > 0) {
                    array_push(_list, _P.read);
                }
                if (combat_pa_actif()) array_push(_list, _P.passer);
                break;
        }
        boutons = _list;
    }
}

/// @description Type d'action planifiée correspondant à un bouton du menu principal.
function combat_menu_type_action(_action_id) {
    switch (_action_id) {
        case "capacites":   return "capacite";
        case "deplacement": return "deplacement";
        case "changer":     return "switch";
        case "capturer":    return "capture";
        case "read":        return "read";
    }
    return _action_id;
}

/// @description Ancien point d'entrée (bouton instance). Délègue au menu dessiné.
function combat_menu_executer(_combat, _bouton) {
    var _extra = undefined;
    if (variable_instance_exists(_bouton, "read_cible")) _extra = _bouton.read_cible;
    combat_menu_activer_id(_combat, _bouton.action_id, _extra);
}

// ---------- Menu souris : racine visible pendant un sous-menu ----------

/// @description Rectangle centré (tests + même convention que bouton_rect).
function menu_rect_depuis_centre(_cx, _cy, _w, _h, _pad = 8) {
    return {
        x1: _cx - _w / 2 - _pad,
        y1: _cy - _h / 2 - _pad,
        x2: _cx + _w / 2 + _pad,
        y2: _cy + _h / 2 + _pad
    };
}

function menu_rect_contient(_r, _x, _y) {
    return point_in_rectangle(_x, _y, _r.x1, _r.y1, _r.x2, _r.y2);
}

/// @description Clic sur le menu racine alors qu'un sous-menu est ouvert ?
function combat_menu_bascule_autorisee(_avertissement, _enfant, _hit, _clic, _verrou, _planning, _switch_ko) {
    if (!_planning || _switch_ko || _avertissement || !_enfant || _verrou) return false;
    return _clic && (_hit >= 0);
}

/// @description Colonne à gauche : le menu racine reste cliquable sans couvrir le terrain.
function combat_menu_dock_racine(_combat) {
    _combat.gui_x = 118;
    _combat.gui_y = 96;
    var _pas = 46;
    var _n = array_length(_combat.boutons);
    for (var i = 0; i < _n; i++) {
        if (!instance_exists(_combat.boutons[i])) continue;
        _combat.boutons[i].x_offset = 0;
        _combat.boutons[i].y_offset = i * _pas;
    }
}

/// @description Ferme capacités, déplacement, switch, ciblage, résumé, sans rouvrir le parent.
function combat_fermer_sous_menus(_c) {
    if (instance_exists(_c.menu_creatures) && variable_instance_exists(_c.menu_creatures, "menu_actions")) {
        var _ma = _c.menu_creatures.menu_actions;
        if (instance_exists(_ma)) {
            if (variable_instance_exists(_ma, "menu_resume") && instance_exists(_ma.menu_resume)) {
                _ma.menu_resume.actif = false;
                _ma.menu_resume.visible = false;
                _ma.menu_resume.depth = 0;
            }
            _ma.actif = false;
            _ma.visible = false;
            _ma.depth = 0;
        }
    }
    var _menus = [_c.menu_capacites, _c.menu_deplacement, _c.menu_creatures, _c.menu_resume, _c.menu_ciblage, _c.menu_avertissement];
    for (var i = 0; i < array_length(_menus); i++) {
        var _m = _menus[i];
        if (!instance_exists(_m)) continue;
        _m.actif = false;
        _m.visible = false;
        _m.depth = 0;
    }
    _c.mode_switch_ko = false;
}

/// @description Survol + clic du menu racine pendant un sous-menu. Appelé chaque step d'obj_combat.
function combat_menu_racine_souris(_combat) {
    global.combat_souris_sur_racine = false;
    if (!instance_exists(_combat)) return;
    _combat.forcer_dessin_boutons = false;

    var _planning = true;
    var _ctrl = instance_find(obj_turnBasedController, 0);
    if (instance_exists(_ctrl)) _planning = (_ctrl.etat_combat == "PLANNING");

    var _enfant = _combat.menu_enfant_actif();
    var _avert = combat_avertissement_ouvert();
    if (!_enfant || !_planning || _combat.mode_switch_ko || _avert) return;
    if (combat_placement_terrain_en_attente()) return;

    combat_menu_dock_racine(_combat);

    if (_combat.souris_verrou && !device_mouse_check_button(0, mb_left)) {
        _combat.souris_verrou = false;
    }

    var _mx = device_mouse_x_to_gui(0);
    var _my = device_mouse_y_to_gui(0);
    var _hit = _combat.bouton_sous_souris(_mx, _my);
    global.combat_souris_sur_racine = (_hit != -1);

    var _bouge = point_distance(_mx, _my, _combat.mouse_last_x, _combat.mouse_last_y) > 2;
    if (_hit != -1) _combat.index = _hit;
    else if (_bouge) _combat.index = -1;
    _combat.mouse_last_x = _mx;
    _combat.mouse_last_y = _my;

    var _clic = mouse_check_button_pressed(mb_left);
    if (combat_menu_bascule_autorisee(_avert, _enfant, _hit, _clic, _combat.souris_verrou, _planning, _combat.mode_switch_ko)) {
        combat_fermer_sous_menus(_combat);
        _combat.actif = true;
        _combat.index = _hit;
        combat_menu_executer(_combat, _combat.boutons[_hit]);
        _combat.souris_verrou = device_mouse_check_button(0, mb_left);
    }

    _combat.forcer_dessin_boutons = _combat.menu_enfant_actif()
        && !combat_avertissement_ouvert()
        && !_combat.mode_switch_ko;
    if (_combat.forcer_dessin_boutons) combat_menu_dock_racine(_combat);
}

/// @description F9 — abandonne le combat et revient au hub (room Home).
function combat_quitter_vers_hub() {
    global.game_paused = false;
    jeu_souris_relacher();
    if (variable_global_exists("combat_retour_room")) global.combat_retour_room = -1;
    if (variable_global_exists("aventure_sur_place")) global.aventure_sur_place = false;
    room_goto(Home);
}

/// @description Rappel discret, en haut à droite.
function combat_draw_hint_hub() {
    draw_set_font(fnt_base);
    draw_set_halign(fa_right);
    draw_set_valign(fa_top);
    draw_set_alpha(0.9);
    draw_set_color(make_color_rgb(190, 200, 230));
    draw_text(display_get_gui_width() - 14, 10, "F9 : menu debug");
    draw_set_alpha(1);
    draw_set_halign(fa_left);
    draw_set_color(c_white);
}

function combat_menu_test_check(_fail, _cond, _msg) {
    if (_cond) return _fail;
    show_debug_message("[menu] FAIL: " + _msg);
    return _fail + 1;
}

/// @description Tests menu / read / coûts. Affiche le résultat dans la sortie GameMaker.
function combat_menu_run_self_tests() {
    var _fail = 0;

    _fail = combat_menu_test_check(_fail, combat_menu_type_action("capacites") == "capacite", "capacites");
    _fail = combat_menu_test_check(_fail, combat_menu_type_action("deplacement") == "deplacement", "deplacement");
    _fail = combat_menu_test_check(_fail, combat_menu_type_action("changer") == "switch", "changer");
    _fail = combat_menu_test_check(_fail, combat_menu_type_action("capturer") == "capture", "capturer");
    _fail = combat_menu_test_check(_fail, combat_menu_type_action("read") == "read", "read");
    _fail = combat_menu_test_check(_fail, combat_menu_type_action("passer") == "passer", "passer");

    _fail = combat_menu_test_check(_fail, combat_menu_bascule_autorisee(false, true, 1, true, false, true, false), "bascule ok");
    _fail = combat_menu_test_check(_fail, !combat_menu_bascule_autorisee(true, true, 1, true, false, true, false), "avertissement bloque");
    _fail = combat_menu_test_check(_fail, !combat_menu_bascule_autorisee(false, true, 1, true, true, true, false), "verrou bloque");
    _fail = combat_menu_test_check(_fail, !combat_menu_bascule_autorisee(false, false, 1, true, false, true, false), "sans sous-menu");
    _fail = combat_menu_test_check(_fail, !combat_menu_bascule_autorisee(false, true, -1, true, false, true, false), "pas de hit");
    _fail = combat_menu_test_check(_fail, !combat_menu_bascule_autorisee(false, true, 0, false, false, true, false), "pas de clic");
    _fail = combat_menu_test_check(_fail, !combat_menu_bascule_autorisee(false, true, 0, true, false, false, false), "hors planning");
    _fail = combat_menu_test_check(_fail, !combat_menu_bascule_autorisee(false, true, 0, true, false, true, true), "switch ko");

    var _r = menu_rect_depuis_centre(100, 200, 80, 40, 8);
    _fail = combat_menu_test_check(_fail, menu_rect_contient(_r, 100, 200), "centre");
    _fail = combat_menu_test_check(_fail, !menu_rect_contient(_r, 0, 0), "loin");
    _fail = combat_menu_test_check(_fail, menu_rect_contient(_r, 100 + 40 + 8, 200), "bord inclus");
    _fail = combat_menu_test_check(_fail, !menu_rect_contient(_r, 100 + 40 + 9, 200), "hors bord");

    _fail = combat_menu_test_check(_fail, combat_pa_cout(noone, "capacite", {}) == regle_get("lien.cout_attaque", 1), "cout attaque");
    _fail = combat_menu_test_check(_fail, combat_pa_cout(noone, "deplacement", {}) == regle_get("lien.cout_deplacement", 1), "cout depl");
    _fail = combat_menu_test_check(_fail, combat_pa_cout(noone, "read", {}) == regle_get("lien.cout_read", 1), "cout read");
    _fail = combat_menu_test_check(_fail, combat_pa_cout(noone, "passer", {}) == 0, "passer gratuit");
    _fail = combat_menu_test_check(_fail, regle_get("lecture.points_potentiels", 2) == 2, "points potentiels");
    _fail = combat_menu_test_check(_fail, regle_get("lien.max", 3) == 3, "max lien");

    var _data_ok = { cible: noone, prediction: "capacite", reussie: undefined };
    var _bonus_ok = { acteur: noone, type_action: "deplacement", data: {}, read_ref: _data_ok };
    var _out_ok = combat_read_resoudre([
        { acteur: noone, type_action: "read", data: _data_ok },
        { acteur: noone, type_action: "capacite", data: {} },
        _bonus_ok,
        { acteur: noone, type_action: "passer", data: {} }
    ]);
    _fail = combat_menu_test_check(_fail, _data_ok.reussie == true, "read reussie");
    _fail = combat_menu_test_check(_fail, array_length(_out_ok) == 2, "bonus garde");

    var _data_ko = { cible: noone, prediction: "switch", reussie: undefined };
    var _bonus_ko = { acteur: noone, type_action: "deplacement", data: {}, read_ref: _data_ko };
    var _out_ko = combat_read_resoudre([
        { acteur: noone, type_action: "read", data: _data_ko },
        { acteur: noone, type_action: "capacite", data: {} },
        _bonus_ko
    ]);
    _fail = combat_menu_test_check(_fail, _data_ko.reussie == false, "read ratee");
    _fail = combat_menu_test_check(_fail, array_length(_out_ko) == 1 && _out_ko[0].type_action == "capacite", "bonus retire");

    var _data_skip = { cible: noone, prediction: "passer", reussie: undefined, potentiel_restant: 2 };
    combat_read_resoudre([
        { acteur: noone, type_action: "read", data: _data_skip },
        { acteur: noone, type_action: "passer", data: {} }
    ]);
    _fail = combat_menu_test_check(_fail, _data_skip.reussie == true, "read d'un skip");
    _fail = combat_menu_test_check(_fail, combat_read_points_a_stacker(_data_skip) == 2, "points empiles");
    _data_skip.reussie = false;
    _fail = combat_menu_test_check(_fail, combat_read_points_a_stacker(_data_skip) == 0, "read ratee n'empile pas");

    _fail = combat_menu_run_ui_tests(_fail);
    _fail += progression_run_self_tests();

    if (_fail == 0) show_debug_message("[menu] All self-tests passed.");
    else show_debug_message("[menu] " + string(_fail) + " test(s) failed.");
    return _fail;
}
