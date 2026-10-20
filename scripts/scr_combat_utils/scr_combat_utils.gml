// ================================================
// scr_combat_utils
// ================================================

/// @description Camp humain défini explicitement (mode libre / custom).
function combat_camp_humain_defini() {
    return variable_global_exists("combat_camp_humain")
        && is_string(global.combat_camp_humain)
        && global.combat_camp_humain != "";
}

/// @description Vrai si le humain contrôle ce camp pendant la planification.
function combat_camp_est_humain(_camp) {
    if (variable_global_exists("combat_pvp") && global.combat_pvp) return true;
    if (combat_camp_humain_defini()) return _camp == global.combat_camp_humain;
    if (variable_global_exists("combat_ia_joueur") && global.combat_ia_joueur) return _camp == "ennemi";
    return _camp == "joueur";
}

/// @description Vrai si l'IA contrôle ce camp.
function combat_camp_est_ia(_camp) {
    if (variable_global_exists("combat_pvp") && global.combat_pvp) return false;
    return !combat_camp_est_humain(_camp);
}

/// @description Poursuit la planification du camp courant (humain → menu, IA → remplissage auto).
function combat_continuer_planification_camp(_combat) {
    var _camp = _combat.tour_actuel;

    if (combat_camp_est_ia(_camp)) {
        _combat.desactiver_boutons();
        var _finir_tour = (_camp == "ennemi");
        ai_jouer_tour_camp(_combat, _camp, _finir_tour);

        if (!_finir_tour) {
            _combat.tour_actuel = "ennemi";
            _combat.sequence_index = 0;
            _combat.init_sequence();
            combat_continuer_planification_camp(_combat);
        }
    } else {
        _combat.activer();
    }
}

/// @description Début d'un cycle de planification (tour 1 ou après résolution).
function combat_demarrer_planification(_combat) {
    combat_statuts_activer_pending();
    combat_read_reset_etat(_combat);
    _combat.tour_actuel = "joueur";
    _combat.sequence_index = 0;
    _combat.planning_global = [];
    _combat.planning_global_index = 0;

    if (combat_planning_use_global()) {
        combat_planning_start_global(_combat);
        return;
    }

    _combat.actions_joueur = [];
    _combat.actions_ennemi = [];
    _combat.init_sequence();
    combat_continuer_planification_camp(_combat);
}

/// @description Acteur encore en vie (PV > 0).
function combat_acteur_est_vivant(_acteur) {
    return instance_exists(_acteur) && _acteur.hp > 0;
}

/// @description Une réserviste vivante est disponible sur le banc.
function combat_reserve_vivante_disponible(_camp) {
    if (!instance_exists(obj_combat)) return false;
    var _eq = (_camp == "joueur") ? obj_combat.equipe_joueur : obj_combat.equipe_ennemi;
    if (_eq == noone) return false;
    var _nb = obj_combat.nb_actives;
    for (var i = _nb; i < array_length(_eq.creatures); i++) {
        if (combat_acteur_est_vivant(_eq.creatures[i])) return true;
    }
    return false;
}

/// @description Retire les cibles KO d'une liste.
function combat_filtrer_cibles_vivantes(_cibles) {
    var _out = [];
    for (var i = 0; i < array_length(_cibles); i++) {
        if (combat_acteur_est_vivant(_cibles[i])) {
            array_push(_out, _cibles[i]);
        }
    }
    return _out;
}

/// @description L'attaque a besoin d'au moins une cible vivante pour s'exécuter.
function combat_move_besoin_cible_vivante(_move) {
    if (!instance_exists(_move)) return false;
    if (combat_move_is_non_offensif(_move) || combat_move_is_terrain(_move)) return false;
    return true;
}

/// @description Acteur du camp joueur (équipe ou dresseur).
function combat_acteur_est_camp_joueur(_acteur) {
    if (!instance_exists(_acteur) || !instance_exists(obj_combat)) return false;
    if (_acteur == obj_combat.dresseur_joueur) return true;
    if (obj_combat.equipe_joueur == noone) return false;
    for (var i = 0; i < array_length(obj_combat.equipe_joueur.creatures); i++) {
        if (obj_combat.equipe_joueur.creatures[i] == _acteur) return true;
    }
    return false;
}

/// @description Prépare les cibles d'une action ; retourne false si re-ciblage joueur requis.
function combat_preparer_cibles_action(_action) {
    if (_action.type_action != "capacite") return true;
    if (!is_struct(_action.data) || !variable_struct_exists(_action.data, "cibles")) return true;

    _action.data.cibles = combat_filtrer_cibles_vivantes(_action.data.cibles);
    var _move = _action.data.move;
    _action.data.cibles = combat_appliquer_taunt_cibles(_move, _action.data.cibles, _action.acteur);
    _action.data.cibles = combat_appliquer_redirection_cibles(_move, _action.data.cibles);
    if (!combat_move_besoin_cible_vivante(_move)) return true;
    if (array_length(_action.data.cibles) > 0) return true;

    if (combat_acteur_est_camp_joueur(_action.acteur)) {
        if (instance_exists(obj_combat) && instance_exists(obj_combat.menu_ciblage)) {
            obj_combat.menu_ciblage.ouvrir_retarget(_action);
            if (instance_exists(obj_turnBasedController)) {
                obj_turnBasedController.current_text = "Cible KO ! Choisissez une nouvelle cible.";
                obj_turnBasedController.current_stats = "";
            }
            obj_turnBasedController.etat_combat = "RETARGET";
            return false;
        }
    }

    _action.data.cibles = ai_choisir_cibles(_move);
    return (array_length(_action.data.cibles) > 0);
}

// Grille partagée 0-5 :
// 0=G_soi | 1=C_soi | 2=D_soi | 3=G_ennemi | 4=C_ennemi | 5=D_ennemi

/// @description Créature d'un camp par index (gère combat sauvage : index 0 = créature sauvage).
function combat_get_creature(_camp, _idx) {
    var _eq = (_camp == "joueur") ? obj_combat.equipe_joueur : obj_combat.equipe_ennemi;
    if (_eq != noone && _idx < array_length(_eq.creatures)) {
        return _eq.creatures[_idx];
    }
    if (_camp == "ennemi" && _idx == 0 && obj_combat.type_combat == "sauvage"
    && instance_exists(obj_combat.dresseur_ennemie)) {
        return obj_combat.dresseur_ennemie;
    }
    return noone;
}

/// @description Nombre de combattants créatures d'un camp (sauvage = 1).
function combat_nb_creatures_camp(_camp) {
    var _eq = (_camp == "joueur") ? obj_combat.equipe_joueur : obj_combat.equipe_ennemi;
    var _n = (_eq != noone) ? array_length(_eq.creatures) : 0;
    if (_camp == "ennemi" && _n == 0 && obj_combat.type_combat == "sauvage") return 1;
    return _n;
}

/// @description Cache les acteurs TB dans la room (dessin GUI uniquement).
function combat_prepare_acteurs_tb(_setup) {
    if (!is_struct(_setup)) return;
    var _prep = function(_inst) {
        if (!instance_exists(_inst)) return;
        _inst.combat_tb_only = true;
        _inst.x = -10000;
        _inst.y = -10000;
    };
    var _eqs = [_setup.equipe_joueur, _setup.equipe_ennemi];
    for (var e = 0; e < 2; e++) {
        var _eq = _eqs[e];
        if (_eq == noone) continue;
        for (var i = 0; i < array_length(_eq.creatures); i++) {
            _prep(_eq.creatures[i]);
        }
    }
    _prep(_setup.dresseur_joueur);
    _prep(_setup.dresseur_ennemie);
}

/// @description Synchronise case_ / slot_visual des instances avec la grille combat.
function combat_sync_acteurs_terrain() {
    if (!instance_exists(obj_combat)) return;
    var acteurs = get_tous_acteurs();
    for (var i = 0; i < array_length(acteurs); i++) {
        var a = acteurs[i];
        if (!instance_exists(a.acteur)) continue;
        a.acteur.case_ = a.case_;
        a.acteur.slot_visual = a.slot;
        if (!variable_instance_exists(a.acteur, "x_offset")) a.acteur.x_offset = 0;
        if (!variable_instance_exists(a.acteur, "y_offset")) a.acteur.y_offset = 0;
    }
}

// Fractions d'écran du 1vs1. L'aventure pose ses cases pour tomber dessus.
// voir docs/03-combat.md
function combat_terrain_frac_x(_case) {
    if (_case == 0) return 0.08;
    if (_case == 1) return 0.21;
    if (_case == 2) return 0.34;
    if (_case == 3) return 0.66;
    if (_case == 4) return 0.79;
    if (_case == 5) return 0.92;
    return 0.5;
}

function combat_terrain_frac_y(_slot) {
    if (_slot == 0) return 0.25;
    if (_slot == 2) return 0.75;
    return 0.50;
}

function combat_colonne_x(_case, _gw) {
    return _gw * combat_terrain_frac_x(_case);
}

function combat_ligne_y(_slot, _gh) {
    return _gh * combat_terrain_frac_y(_slot);
}

// Convertit une case 0-5 en position GUI
// _case   : 0-5
// _slot   : 0=creature0, 1=dresseur, 2=creature1 (ligne verticale)
// _gw/_gh : dimensions GUI
function get_pos_terrain_case(_case, _slot, _gw, _gh) {
    if (aventure_combat_sur_place()) {
        var _cell = aventure_grille_monde(_case, _slot);
        // L'horizon garde le plan large ici. L'écran vient de combat_cam_transform_pos.
        if (variable_global_exists("aventure_horizon") && global.aventure_horizon) return aventure_plan_gui(_cell.x, _cell.y);
        return aventure_monde_gui(_cell.x, _cell.y);
    }
    return { x: combat_colonne_x(_case, _gw), y: combat_ligne_y(_slot, _gh) };
}

// Retourne toutes les cases occupées sous forme de map_ case→acteur
// Utile pour vérifier si une case est libre
function get_cases_occupees() {
    var map_ = {};
    var acteurs = get_tous_acteurs();
    for (var i = 0; i < array_length(acteurs); i++) {
        var a = acteurs[i];
        var key = "c" + string(a.case_) ;
        map_[$ key] = a.acteur;
    }
    return map_;
}

// Retourne si une case est libre
function case_libre(_case) {
    var map_ = get_cases_occupees();
    return !variable_struct_exists(map_, "c" + string(_case));
}

// Retourne tous les acteurs du combat avec leur case et slot (2 slots créatures max)
function get_tous_acteurs() {
    var liste = [];
    var _slots = obj_combat.nb_actives;

    for (var i = 0; i < _slots; i++) {
        var _cj = combat_get_creature("joueur", i);
        if (instance_exists(_cj) && combat_acteur_est_vivant(_cj)) {
            array_push(liste, {
                acteur : _cj,
                case_   : obj_combat.cases_joueur[i],
                slot   : (i == 0) ? 0 : 2,
                equipe : "joueur"
            });
        }
    }
    if (instance_exists(obj_combat.dresseur_joueur) && combat_acteur_est_vivant(obj_combat.dresseur_joueur)) {
        array_push(liste, {
            acteur : obj_combat.dresseur_joueur,
            case_   : obj_combat.cases_joueur[2],
            slot   : 1,
            equipe : "joueur"
        });
    }

    var _sauvage_sans_dresseur = (obj_combat.type_combat == "sauvage"
        && array_length(obj_combat.equipe_ennemi.creatures) == 0);

    for (var j = 0; j < _slots; j++) {
        var _ce = combat_get_creature("ennemi", j);
        if (instance_exists(_ce) && combat_acteur_est_vivant(_ce)) {
            array_push(liste, {
                acteur : _ce,
                case_   : obj_combat.cases_ennemi[j],
                slot   : (j == 0) ? 0 : 2,
                equipe : "ennemi"
            });
        }
    }
    if (!_sauvage_sans_dresseur && instance_exists(obj_combat.dresseur_ennemie)
    && combat_acteur_est_vivant(obj_combat.dresseur_ennemie)) {
        array_push(liste, {
            acteur : obj_combat.dresseur_ennemie,
            case_   : obj_combat.cases_ennemi[2],
            slot   : 1,
            equipe : "ennemi"
        });
    }

    return liste;
}

// Retourne l'éventuel acteur sur une case ET un slot précis
function get_acteur_sur_case_et_ligne(_case, _slot) {
    var acteurs = get_tous_acteurs();
    for (var i = 0; i < array_length(acteurs); i++) {
        var a = acteurs[i];
        if (a.case_ == _case && a.slot == _slot) {
            if (combat_acteur_est_vivant(a.acteur)) return a.acteur;
        }
    }
    return noone;
}

// Retourne TOUS les acteurs sur une case (colonne entière)
function get_acteurs_sur_case(_case) {
    var liste = [];
    var acteurs = get_tous_acteurs();
    for (var i = 0; i < array_length(acteurs); i++) {
        if (acteurs[i].case_ == _case && combat_acteur_est_vivant(acteurs[i].acteur)) {
            array_push(liste, acteurs[i].acteur);
        }
    }
    return liste;
}

// Alias pour zone
function get_acteurs_en_case(_case) {
    return get_acteurs_sur_case(_case);
}

// Retourne les cases adjacentes à une case (±1, même camp ou pas)
function get_cases_adjacentes(_case) {
    var adj = [];
    if (_case > 0) array_push(adj, _case - 1);
    if (_case < 5) array_push(adj, _case + 1);
    return adj;
}

// Retourne le camp d'une case : "joueur" si 0-2, "ennemi" si 3-5
function get_camp_case(_case) {
    return (_case <= 2) ? "joueur" : "ennemi";
}

// Retourne les cases disponibles pour se déplacer depuis une case
// (cases libres uniquement)
function get_cases_deplacements_possibles(_case_actuelle) {
    var possibles = [];
    if (_case_actuelle > 0) array_push(possibles, _case_actuelle - 1);
    if (_case_actuelle < 5) array_push(possibles, _case_actuelle + 1);
    return possibles;
}

// Retourne l'acteur qui agit actuellement
function get_acteur_actuel(_combat_inst = noone) {
    var _c = _combat_inst;
    if (!instance_exists(_c)) {
        _c = instance_find(obj_combat, 0);
    }
    if (!instance_exists(_c)) {
        return { acteur: noone, case_: 0, slot: 0 };
    }

    var equipe_active  = (_c.tour_actuel == "joueur") ? _c.equipe_joueur  : _c.equipe_ennemi;
    var dresseur_actif = (_c.tour_actuel == "joueur") ? _c.dresseur_joueur : _c.dresseur_ennemie;
    var cases_active   = (_c.tour_actuel == "joueur") ? _c.cases_joueur   : _c.cases_ennemi;

    if (combat_planning_global_active(_c)) {
        var _act = combat_planning_queue_current_acteur(_c);
        if (!instance_exists(_act)) {
            return { acteur: noone, case_: 0, slot: 0 };
        }
        var _all = get_tous_acteurs();
        for (var gi = 0; gi < array_length(_all); gi++) {
            if (_all[gi].acteur == _act) {
                return { acteur: _act, case_: _all[gi].case_, slot: _all[gi].slot };
            }
        }
        return { acteur: _act, case_: _act.case_, slot: 0 };
    }

    if (!is_array(_c.sequence) || array_length(_c.sequence) == 0
    || _c.sequence_index < 0 || _c.sequence_index >= array_length(_c.sequence)) {
        return { acteur: noone, case_: 0, slot: 0 };
    }

    var etape = _c.sequence[_c.sequence_index];
    if (etape == "dresseur") {
        return { acteur: dresseur_actif, case_: cases_active[2], slot: 1 };
    }
    var idx = get_creature_index(etape);
    var _acteur = combat_get_creature(_c.tour_actuel, idx);
    if (!instance_exists(_acteur)) {
        return { acteur: noone, case_: 0, slot: 0 };
    }
    return {
        acteur : _acteur,
        case_   : cases_active[idx],
        slot   : (idx == 0) ? 0 : 2
    };
}

/// @description Portée soi : le coup part sur l'utilisateur, sans écran de visée.
function combat_move_range_soi(_move) {
    return instance_exists(_move) && variable_instance_exists(_move, "range") && string(_move.range) == "soi";
}

function peut_se_cibler_soi(_move, _acteur_actuel, _cible) {
    if (combat_move_range_soi(_move)) return (_cible == _acteur_actuel);
    if (variable_instance_exists(_move, "effect_id") && _move.effect_id == "redirection_poseidon") {
        if (_cible == _acteur_actuel) return false;
        return get_actor_team(_cible) == get_actor_team(_acteur_actuel);
    }
    if (_cible == _acteur_actuel) {
        return (_move.range != "solo");
    }
    return true;
}

function get_creature_index(_etape) {
    return real(string_delete(_etape, 1, string_pos(":", _etape)));
}

function get_acteurs_en_radius(_case_centre, _radius) {
    var liste = [];
    for (var c = max(0, _case_centre - _radius); c <= min(5, _case_centre + _radius); c++) {
        var acteurs_case = get_acteurs_sur_case(c); // avec le 's'
        for (var i = 0; i < array_length(acteurs_case); i++) {
            array_push(liste, acteurs_case[i]);
        }
    }
    return liste;
}

/// @description Tous les acteurs vivants sur une ligne (slot) d'un camp donné.
function get_acteurs_en_ligne(_slot, _camp = "") {
    var _out = [];
    var _all = get_tous_acteurs();
    for (var i = 0; i < array_length(_all); i++) {
        if (_all[i].slot != _slot) continue;
        if (_camp != "" && _all[i].equipe != _camp) continue;
        if (combat_acteur_est_vivant(_all[i].acteur)) {
            array_push(_out, _all[i].acteur);
        }
    }
    return _out;
}

function resolve_talent_fx_sprite(_ref) {
    if (is_real(_ref) && sprite_exists(_ref)) return _ref;
    if (is_string(_ref)) {
        if (_ref == "spr_test_buff") return spr_test_buff;
        if (_ref == "spr_test_debuff") return spr_test_debuff;
        var _idx = asset_get_index(_ref);
        if (_idx != -1 && sprite_exists(_idx)) return _idx;
    }
    return -1;
}

function get_talent_fx_duration(_spr) {
    var _frames = sprite_get_number(_spr);
    var _speed = sprite_get_speed(_spr);
    if (_speed <= 0) return max(10, _frames * 6);

    var _type = sprite_get_speed_type(_spr);
    var _dur = (_type == spritespeed_framespersecond)
        ? ceil((_frames / _speed) * room_speed)
        : ceil(_frames / _speed);

    var _anim_spd = (variable_global_exists("animation_speed") && global.animation_speed > 0)
        ? global.animation_speed
        : 1.0;
    return max(1, ceil(_dur / _anim_spd));
}

function start_talent_fx_on_actor(_actor, _spr, _duration) {
    if (!instance_exists(_actor) || _spr < 0) return;
    _actor.talent_fx_sprite = _spr;
    _actor.talent_fx_subimage = 0;
    _actor.talent_fx_timer = _duration;
}

function step_talent_fx_on_actor(_actor) {
    if (!instance_exists(_actor)) return;
    if (!variable_instance_exists(_actor, "talent_fx_timer") || _actor.talent_fx_timer <= 0) return;
    if (!variable_instance_exists(_actor, "talent_fx_sprite") || _actor.talent_fx_sprite < 0) return;

    var _spr = _actor.talent_fx_sprite;
    var _speed = sprite_get_speed(_spr);
    var _type = sprite_get_speed_type(_spr);
    var _anim_spd = (variable_global_exists("animation_speed") && global.animation_speed > 0)
        ? global.animation_speed
        : 1.0;

    if (!variable_instance_exists(_actor, "talent_fx_subimage")) {
        _actor.talent_fx_subimage = 0;
    }

    if (_type == spritespeed_framespersecond) {
        _actor.talent_fx_subimage += (_speed / room_speed) * _anim_spd;
    } else {
        _actor.talent_fx_subimage += _speed * _anim_spd;
    }

    var _max_frame = sprite_get_number(_spr) - 1;
    _actor.talent_fx_subimage = min(_actor.talent_fx_subimage, _max_frame);

    _actor.talent_fx_timer -= _anim_spd;
    if (_actor.talent_fx_timer <= 0) {
        _actor.talent_fx_timer = 0;
        _actor.talent_fx_sprite = -1;
    }
}

function get_talent_fx_draw_frame(_actor, _spr) {
    if (!variable_instance_exists(_actor, "talent_fx_subimage")) return 0;
    return clamp(floor(_actor.talent_fx_subimage), 0, sprite_get_number(_spr) - 1);
}

/// @description Équipe (obj_equipe) contenant ce combattant.
function combat_get_equipe_acteur(_acteur) {
    if (!instance_exists(obj_combat) || !instance_exists(_acteur)) return noone;
    var _c = obj_combat;
    if (_acteur == _c.dresseur_joueur) return _c.equipe_joueur;
    if (_acteur == _c.dresseur_ennemie) return _c.equipe_ennemi;
    for (var i = 0; i < array_length(_c.equipe_joueur.creatures); i++) {
        if (_c.equipe_joueur.creatures[i] == _acteur) return _c.equipe_joueur;
    }
    for (var j = 0; j < array_length(_c.equipe_ennemi.creatures); j++) {
        if (_c.equipe_ennemi.creatures[j] == _acteur) return _c.equipe_ennemi;
    }
    return noone;
}

/// @description Créature d'équipe par index banc (avec garde-fou).
function combat_get_creature_equipe_index(_eq, _index) {
    if (_eq == noone || !variable_instance_exists(_eq, "creatures")) return noone;
    if (_index < 0 || _index >= array_length(_eq.creatures)) return noone;
    return _eq.creatures[_index];
}