// ================================================
// scr_combat_utils
// ================================================

// Grille partagée 0-5 :
// 0=G_soi | 1=C_soi | 2=D_soi | 3=G_ennemi | 4=C_ennemi | 5=D_ennemi

// Convertit une case 0-5 en position GUI
// _case   : 0-5
// _slot   : 0=creature0, 1=dresseur, 2=creature1 (ligne verticale)
// _gw/_gh : dimensions GUI
function get_pos_terrain_case(_case, _slot, _gw, _gh) {
    // X : 6 colonnes réparties sur la largeur
    var colonnes_x = [
        _gw * 0.08,   // 0 : G_soi
        _gw * 0.21,   // 1 : C_soi
        _gw * 0.34,   // 2 : D_soi
        _gw * 0.66,   // 3 : G_ennemi
        _gw * 0.79,   // 4 : C_ennemi
        _gw * 0.92    // 5 : D_ennemi
    ];

    // Y : 3 lignes
    var lignes_y = [
        _gh * 0.25,   // slot 0 : creature 0
        _gh * 0.50,   // slot 1 : dresseur
        _gh * 0.75    // slot 2 : creature 1
    ];

    return { x: colonnes_x[_case], y: lignes_y[_slot] };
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

// Retourne tous les acteurs du combat avec leur case et slot
function get_tous_acteurs() {
    var liste = [];
    var nb_j = min(obj_combat.nb_actives, array_length(obj_combat.equipe_joueur.creatures));
    var nb_e = min(obj_combat.nb_actives, array_length(obj_combat.equipe_ennemi.creatures));

    for (var i = 0; i < nb_j; i++) {
        array_push(liste, {
            acteur : obj_combat.equipe_joueur.creatures[i],
            case_   : obj_combat.cases_joueur[i],    // 0-5
            slot   : (i == 0) ? 0 : 2,              // ligne verticale
            equipe : "joueur"
        });
    }
    array_push(liste, {
        acteur : obj_combat.dresseur_joueur,
        case_   : obj_combat.cases_joueur[2],
        slot   : 1,
        equipe : "joueur"
    });

    for (var i = 0; i < nb_e; i++) {
        array_push(liste, {
            acteur : obj_combat.equipe_ennemi.creatures[i],
            case_   : obj_combat.cases_ennemi[i],
            slot   : (i == 0) ? 0 : 2,
            equipe : "ennemi"
        });
    }
    array_push(liste, {
        acteur : obj_combat.dresseur_ennemie,
        case_   : obj_combat.cases_ennemi[2],
        slot   : 1,
        equipe : "ennemi"
    });

    return liste;
}

// Retourne l'éventuel acteur sur une case ET un slot précis
function get_acteur_sur_case_et_ligne(_case, _slot) {
    var acteurs = get_tous_acteurs();
    for (var i = 0; i < array_length(acteurs); i++) {
        var a = acteurs[i];
        if (a.case_ == _case && a.slot == _slot) return a.acteur;
    }
    return noone;
}

// Retourne TOUS les acteurs sur une case (colonne entière)
function get_acteurs_sur_case(_case) {
    var liste = [];
    var acteurs = get_tous_acteurs();
    for (var i = 0; i < array_length(acteurs); i++) {
        if (acteurs[i].case_ == _case) array_push(liste, acteurs[i].acteur);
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
function get_acteur_actuel() {
    var equipe_active  = (obj_combat.tour_actuel == "joueur") ? obj_combat.equipe_joueur  : obj_combat.equipe_ennemi;
    var dresseur_actif = (obj_combat.tour_actuel == "joueur") ? obj_combat.dresseur_joueur : obj_combat.dresseur_ennemie;
    var cases_active   = (obj_combat.tour_actuel == "joueur") ? obj_combat.cases_joueur   : obj_combat.cases_ennemi;

    var etape = obj_combat.sequence[obj_combat.sequence_index];
    if (etape == "dresseur") {
        return { acteur: dresseur_actif, case_: cases_active[2], slot: 1 };
    }
    var idx = get_creature_index(etape);
    return {
        acteur : equipe_active.creatures[idx],
        case_   : cases_active[idx],
        slot   : (idx == 0) ? 0 : 2
    };
}

function peut_se_cibler_soi(_move, _acteur_actuel, _cible) {
    // Même instance exacte → interdit seulement pour solo
    if (_cible == _acteur_actuel) {
        return (_move.range != "solo");
    }
    // Instances différentes → toujours autorisé (même si même objet/type)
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