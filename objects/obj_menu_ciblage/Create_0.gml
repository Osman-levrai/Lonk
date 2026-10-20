event_inherited();
pause_le_jeu = false;

move_ref             = noone;
cibles_selectionnees = [];
// Curseur : équipe + ligne (slot 0=haut, 1=milieu/dresseur, 2=bas) + colonne G/C/D
curseur = { equipe: "ennemi", slot: 0, col: 1 };

sous_index = 0;
actif = false;
curseur_zone = 4;
cooldown_switch_timer = 0;
ciblage_nav_cooldown = 0;
mode_ciblage = "planning";
action_retarget = noone;
placement_terrain_source = noone;
terrain_preview = { case0: 0, slot0: 0 };

ciblage_terrain_init_preview = function() {
    var _dims = combat_terrain_move_dims(move_ref);
    terrain_preview = { case0: 1, slot0: 0 };
    var _act = get_acteur_actuel();
    if (_act != undefined && instance_exists(_act.acteur)) {
        terrain_preview.case0 = _act.acteur.case_;
        terrain_preview.slot0 = variable_instance_exists(_act.acteur, "slot_visual")
            ? _act.acteur.slot_visual : _act.acteur.slot;
    }
    var _cl = combat_terrain_clamp_anchor(terrain_preview.case0, terrain_preview.slot0, _dims.w, _dims.h);
    terrain_preview.case0 = _cl.case0;
    terrain_preview.slot0 = _cl.slot0;
};

ciblage_terrain_nav = function(_dcol, _dslot) {
    var _dims = combat_terrain_move_dims(move_ref);
    var _cl = combat_terrain_clamp_anchor(
        terrain_preview.case0 + _dcol,
        terrain_preview.slot0 + _dslot,
        _dims.w, _dims.h
    );
    terrain_preview.case0 = _cl.case0;
    terrain_preview.slot0 = _cl.slot0;
};

ciblage_souris_terrain = function(_mx, _my, _gw, _gh) {
    var _dims = combat_terrain_move_dims(move_ref);
    var _best_case = terrain_preview.case0;
    var _best_slot = terrain_preview.slot0;
    var _best_dist = infinity;
    for (var sl = 0; sl < 3; sl++) {
        if (sl == 1 && obj_combat.type_combat == "sauvage") continue;
        for (var c = 0; c < 6; c++) {
            var pos_g = combat_cam_transform_pos_struct(get_pos_terrain_case(c, sl, _gw, _gh));
            var d_g = point_distance(_mx, _my, pos_g.x, pos_g.y);
            if (d_g < _best_dist) {
                _best_dist = d_g;
                _best_case = c;
                _best_slot = sl;
            }
        }
    }
    var _cl = combat_terrain_clamp_anchor(_best_case, _best_slot, _dims.w, _dims.h);
    terrain_preview.case0 = _cl.case0;
    terrain_preview.slot0 = _cl.slot0;
    return true;
};

ciblage_terrain_label = function() {
    var _dims = combat_terrain_move_dims(move_ref);
    var labels_cases = ["G Soi", "C Soi", "D Soi", "G Ennemi", "C Ennemi", "D Ennemi"];
    var _lbl = combat_terrain_nom(_dims.id) + "  " + string(_dims.w) + "×" + string(_dims.h);
    _lbl += "  ·  coin " + labels_cases[terrain_preview.case0] + " / " + _slot_label(terrain_preview.slot0);
    return _lbl;
};

ciblage_camp_adv = function() {
    return (obj_combat.tour_actuel == "joueur") ? "ennemi" : "joueur";
};

ciblage_camp_joueur = function() {
    return obj_combat.tour_actuel;
};

ciblage_case_from_col = function(_equipe, _col) {
    return (_equipe == "joueur") ? _col : (_col + 3);
};

ciblage_col_from_case = function(_case) {
    return _case mod 3;
};

ciblage_info_at = function(_equipe, _slot) {
    var _all = get_tous_acteurs();
    for (var i = 0; i < array_length(_all); i++) {
        var _a = _all[i];
        if (_a.equipe == _equipe && _a.slot == _slot && instance_exists(_a.acteur)
        && combat_acteur_est_vivant(_a.acteur)) {
            return _a;
        }
    }
    return undefined;
};

ciblage_sync_zone = function() {
    var _info = ciblage_info_at(curseur.equipe, curseur.slot);
    if (_info != undefined) {
        curseur_zone = _info.case_;
        curseur.col  = ciblage_col_from_case(_info.case_);
        sous_index   = 0;
    } else {
        curseur_zone = ciblage_case_from_col(curseur.equipe, curseur.col);
    }
};

ciblage_init_defaut = function() {
    var _adv = ciblage_camp_adv();
    // Premier mob adverse : créature du haut (slot 0), puis milieu, puis bas
    for (var s = 0; s < 3; s++) {
        if (s == 1 && obj_combat.type_combat == "sauvage" && _adv == "ennemi") continue;
        var _info = ciblage_info_at(_adv, s);
        if (_info != undefined) {
            curseur.equipe = _adv;
            curseur.slot   = s;
            curseur.col    = ciblage_col_from_case(_info.case_);
            ciblage_sync_zone();
            return;
        }
    }
    curseur.equipe = _adv;
    curseur.slot   = 0;
    curseur.col    = 1;
    ciblage_sync_zone();
};

ciblage_nav_vertical = function(_dir) {
    // Haut/bas : même équipe, suit l'ordre haut → milieu → bas
    if (_dir < 0) {
        for (var s = curseur.slot - 1; s >= 0; s--) {
            curseur.slot = s;
            ciblage_sync_zone();
            return;
        }
    } else {
        for (var s = curseur.slot + 1; s <= 2; s++) {
            curseur.slot = s;
            ciblage_sync_zone();
            return;
        }
    }
};

ciblage_nav_horizontal = function() {
    // Gauche/droite : équipe adverse, même ligne (slot)
    var _other = (curseur.equipe == "joueur") ? "ennemi" : "joueur";
    curseur.equipe = _other;
    ciblage_sync_zone();
};

ciblage_nav_colonne = function(_dir) {
    var _next = curseur_zone + _dir;
    if (_next < 0 || _next > 5) return;
    curseur_zone = _next;
    curseur.col    = ciblage_col_from_case(_next);
    curseur.equipe = (_next <= 2) ? "joueur" : "ennemi";
};

ciblage_souris_survol_zone = function(_mx, _my, _gw, _gh, _range) {
    if (_range == "ligne") {
        var _adv = ciblage_camp_adv();
        var _col_ref = (_adv == "ennemi") ? 4 : 1;
        var _best_slot = curseur.slot;
        var _best_dist = infinity;
        for (var s = 0; s < 3; s++) {
            if (s == 1 && obj_combat.type_combat == "sauvage" && _adv == "ennemi") continue;
            var pos = combat_cam_transform_pos_struct(get_pos_terrain_case(_col_ref, s, _gw, _gh));
            var d = abs(_my - pos.y);
            if (d < _best_dist) {
                _best_dist = d;
                _best_slot = s;
            }
        }
        curseur.equipe = _adv;
        curseur.slot   = _best_slot;
        curseur_zone   = ciblage_case_from_col(_adv, curseur.col);
        return true;
    }

    // Zone / double_colle : cellule de grille la plus proche (évite le flicker des rects qui se chevauchent)
    var _best_case = curseur_zone;
    var _best_slot = curseur.slot;
    var _best_dist = infinity;
    for (var sl = 0; sl < 3; sl++) {
        if (sl == 1 && obj_combat.type_combat == "sauvage") continue;
        for (var c = 0; c < 6; c++) {
            var pos_g = combat_cam_transform_pos_struct(get_pos_terrain_case(c, sl, _gw, _gh));
            var d_g = point_distance(_mx, _my, pos_g.x, pos_g.y);
            if (d_g < _best_dist) {
                _best_dist = d_g;
                _best_case = c;
                _best_slot = sl;
            }
        }
    }

    curseur_zone = _best_case;
    curseur.slot = _best_slot;
    curseur.col  = ciblage_col_from_case(_best_case);
    curseur.equipe = (_best_case <= 2) ? "joueur" : "ennemi";
    return true;
};

ciblage_depuis_acteur = function(_info) {
    curseur.equipe = _info.equipe;
    curseur.slot   = _info.slot;
    curseur.col    = ciblage_col_from_case(_info.case_);
    ciblage_sync_zone();
};

_slot_label = function(_slot) {
    if (_slot == 0) return "Haut";
    if (_slot == 1) return "Milieu";
    return "Bas";
};

_acteur_du_curseur = function() {
    var _info = ciblage_info_at(curseur.equipe, curseur.slot);
    if (_info != undefined) return _info.acteur;
    return noone;
};

function ouvrir(_move) {
    // Portée soi : le coup part tout de suite sur l'utilisateur (abri, provocation).
    if (combat_move_range_soi(_move)) {
        var _soi = noone;
        if (instance_exists(obj_combat)) _soi = obj_combat.combat_get_acteur_planification();
        if (!instance_exists(_soi)) {
            var _info_soi = get_acteur_actuel();
            if (is_struct(_info_soi)) _soi = _info_soi.acteur;
        }
        if (instance_exists(_soi) && instance_exists(obj_combat)) {
            obj_combat.confirmer_action("capacite", { move: _move, cibles: [_soi] });
            return;
        }
    }

    move_ref             = _move;
    cibles_selectionnees = [];
    mode_ciblage         = "planning";
    action_retarget      = noone;
    placement_terrain_source = noone;
    ciblage_init_defaut();
    if (combat_move_is_terrain(_move)) {
        ciblage_terrain_init_preview();
    } else if (variable_instance_exists(_move, "effect_id") && _move.effect_id == "redirection_poseidon") {
        curseur.equipe = obj_combat.tour_actuel;
        ciblage_sync_zone();
    }

    actif   = true;
    visible = true;
    image_alpha = 1;
    depth   = -10000;
    timer_reset = 0;
    index = 0;
    action_validee = false;
    entree_bloquee = 12;
    input_attente_relachement = InputCheck(INPUT_VERB.ACCEPT) || InputCheck(INPUT_VERB.PAUSE);
    mouse_attente_relachement = device_mouse_check_button(0, mb_left);
    if (mouse_attente_relachement) input_attente_relachement = true;
    ciblage_nav_cooldown = 0;
}

function ouvrir_placement_terrain(_terrain_id, _w, _h, _tours, _source) {
    move_ref = instance_create_layer(0, 0, "Instances", obj_creature_moov);
    move_ref.categorie   = TYPE_MOOV.TERRAIN;
    move_ref.terrain_id  = _terrain_id;
    move_ref.terrain_w   = _w;
    move_ref.terrain_h   = _h;
    move_ref.terrain_tours = _tours;
    var _def = combat_terrain_def(_terrain_id);
    move_ref.nom = (_def != undefined && variable_struct_exists(_def, "nom")) ? _def.nom : { fr: _terrain_id, eng: _terrain_id, jap: "" };

    placement_terrain_source = _source;
    mode_ciblage           = "terrain_place";
    pause_le_jeu           = true;
    global.game_paused     = true;
    cibles_selectionnees   = [];
    action_retarget        = noone;
    ciblage_terrain_init_preview();

    actif   = true;
    visible = true;
    image_alpha = 1;
    depth   = -10000;
    timer_reset = 0;
    index = 0;
    action_validee = false;
    entree_bloquee = 12;
    input_attente_relachement = InputCheck(INPUT_VERB.ACCEPT) || InputCheck(INPUT_VERB.PAUSE);
    mouse_attente_relachement = device_mouse_check_button(0, mb_left);
    if (mouse_attente_relachement) input_attente_relachement = true;
    ciblage_nav_cooldown = 0;

    if (instance_exists(obj_turnBasedController)) {
        obj_turnBasedController.etat_combat = "RETARGET";
        var _tnom = combat_terrain_nom(_terrain_id);
        obj_turnBasedController.current_text = "Placez : " + _tnom + " (←→↑↓ / souris, Entrée)";
        obj_turnBasedController.current_stats = "";
    }
    if (instance_exists(obj_combat)) {
        obj_combat.desactiver_boutons();
    }
}

function ouvrir_retarget(_action) {
    if (!is_struct(_action) || !variable_struct_exists(_action, "data")) return;
    move_ref        = _action.data.move;
    action_retarget = _action;
    mode_ciblage    = "retarget";
    cibles_selectionnees = [];
    ciblage_init_defaut();

    if (instance_exists(obj_turnBasedController)) {
        obj_turnBasedController.current_text = "Cible KO ! Choisissez une nouvelle cible.";
        obj_turnBasedController.current_stats = "";
    }

    actif   = true;
    visible = true;
    image_alpha = 1;
    depth   = -10000;
    timer_reset = 0;
    index = 0;
    action_validee = false;
    entree_bloquee = 12;
    input_attente_relachement = InputCheck(INPUT_VERB.ACCEPT) || InputCheck(INPUT_VERB.PAUSE);
    mouse_attente_relachement = device_mouse_check_button(0, mb_left);
    if (mouse_attente_relachement) input_attente_relachement = true;
    ciblage_nav_cooldown = 0;
}

function confirmer_retarget(_cibles) {
    if (action_retarget != noone) {
        action_retarget.data.cibles = combat_filtrer_cibles_vivantes(_cibles);
    }
    mode_ciblage    = "planning";
    action_retarget = noone;
    actif   = false;
    visible = false;
    depth   = 0;
    if (instance_exists(obj_turnBasedController)) {
        obj_turnBasedController.current_text = "";
    }
    obj_turnBasedController.etat_combat = "RESOLVING";
}

function fin_ciblage_terrain() {
    if (mode_ciblage == "terrain_place") {
        var _dims = combat_terrain_move_dims(move_ref);
        combat_terrain_placer_direct(_dims.id, terrain_preview.case0, terrain_preview.slot0,
            _dims.w, _dims.h,
            variable_instance_exists(move_ref, "terrain_tours") ? move_ref.terrain_tours : 3,
            placement_terrain_source);
        mode_ciblage = "planning";
        placement_terrain_source = noone;
        pause_le_jeu = false;
        global.game_paused = false;
        actif   = false;
        visible = false;
        if (instance_exists(obj_turnBasedController) && obj_turnBasedController.etat_combat == "RETARGET") {
            obj_turnBasedController.etat_combat = "RESOLVING";
            obj_turnBasedController.current_text = "";
        }
        return;
    }
    obj_combat.confirmer_action("capacite", {
        move: move_ref,
        cibles: [],
        terrain_anchor: { case0: terrain_preview.case0, slot0: terrain_preview.slot0 }
    });
    actif   = false;
    visible = false;
}

function fin_ciblage(_cibles) {
    _cibles = combat_filtrer_cibles_vivantes(_cibles);
    if (mode_ciblage == "retarget") {
        confirmer_retarget(_cibles);
    } else {
        obj_combat.confirmer_action("capacite", { move: move_ref, cibles: _cibles });
        actif   = false;
        visible = false;
    }
}
