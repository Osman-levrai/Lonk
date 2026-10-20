// ============================================================
// scr_combat_ai — IA ennemie, fin de combat, gestion des KO
// voir docs/03-combat.md (écran de fin immédiat, IA optimale)
//
// Boucle de combat tour par tour :
//   - L'IA remplit automatiquement les actions du camp ennemi
//   - On vérifie victoire/défaite (KO d'un dresseur)
//   - combat_fin_couper ouvre l'écran dès que le résultat est connu
//   - On remplace les créatures actives KO par des réservistes
//
// ia_type "optimal" : glouton. Chaque action maximise les dégâts
// réels (formule, affinité, STAB, combo), le K.O. du dresseur,
// puis le K.O. de la plus grosse menace. Les coups déjà posés
// et les adversaires plus rapides sont lus avant de choisir.
// ============================================================

/// @description Retourne la liste des acteurs vivants d'un camp (créatures actives + dresseur).
/// @param {string} _camp "joueur" ou "ennemi"
/// @returns {array<Id.Instance>} Acteurs vivants ciblables
function ai_cibles_vivantes(_camp) {
    var _combat = obj_combat;
    var _equipe   = (_camp == "joueur") ? _combat.equipe_joueur  : _combat.equipe_ennemi;
    var _dresseur = (_camp == "joueur") ? _combat.dresseur_joueur : _combat.dresseur_ennemie;

    var _liste = [];
    var _nb = obj_combat.nb_actives;
    for (var i = 0; i < _nb; i++) {
        var _c = combat_get_creature(_camp, i);
        if (instance_exists(_c) && _c.hp > 0) array_push(_liste, _c);
    }
    if (instance_exists(_dresseur) && _dresseur.hp > 0) array_push(_liste, _dresseur);
    return _liste;
}

/// @description Choisit les cibles d'une attaque selon sa portée (adversaire du camp acteur).
/// @param {struct|Id.Instance} _move Le move choisi (possède .range)
/// @param {string} _camp_acteur "joueur" ou "ennemi"
/// @param {string} [_ia_type] Type d'IA (aleatoire, agressive, defensive)
/// @returns {array<Id.Instance>} Les cibles
function ai_choisir_cibles(_move, _camp_acteur = "ennemi", _ia_type = "aleatoire") {
    var _adv = (_camp_acteur == "joueur") ? "ennemi" : "joueur";
    var _adversaires = ai_cibles_vivantes(_adv);
    if (array_length(_adversaires) == 0) return [];

    var _result = [];

    switch (_move.range) {
        case "solo":
            if (_ia_type == "agressive") {
                var _low = _adversaires[0];
                for (var _li = 1; _li < array_length(_adversaires); _li++) {
                    if (_adversaires[_li].hp < _low.hp) _low = _adversaires[_li];
                }
                _result = [_low];
            } else {
                _result = [_adversaires[irandom(array_length(_adversaires) - 1)]];
            }
            break;

        case "ligne":
            _result = get_acteurs_en_ligne(1, _adv);
            break;

        case "double":
            if (array_length(_adversaires) <= 2) _result = _adversaires;
            else {
                var _i1 = irandom(array_length(_adversaires) - 1);
                var _i2 = _i1;
                while (_i2 == _i1) _i2 = irandom(array_length(_adversaires) - 1);
                _result = [_adversaires[_i1], _adversaires[_i2]];
            }
            break;

        default:
            _result = _adversaires;
            break;
    }

    return combat_appliquer_taunt_cibles(_move, _result, _camp_acteur);
}

/// @description Choisit une capacité selon le profil d'IA.
function ai_choisir_move(_acteur, _ia_type = "aleatoire") {
    var _pool = _acteur.move_pool_act;
    if (!is_array(_pool) || array_length(_pool) == 0) return noone;

    if (_ia_type == "defensive") {
        for (var _di = 0; _di < array_length(_pool); _di++) {
            var _md = _pool[_di];
            if (instance_exists(_md) && combat_move_is_non_offensif(_md)) return _md;
        }
        var _min = _pool[0];
        var _min_val = infinity;
        for (var _mi = 0; _mi < array_length(_pool); _mi++) {
            var _mm = _pool[_mi];
            if (!instance_exists(_mm)) continue;
            if (_mm.attaque < _min_val) { _min_val = _mm.attaque; _min = _mm; }
        }
        return _min;
    }

    if (_ia_type == "agressive") {
        var _best = _pool[0];
        var _best_val = -1;
        for (var _ai = 0; _ai < array_length(_pool); _ai++) {
            var _ma = _pool[_ai];
            if (!instance_exists(_ma)) continue;
            var _val = combat_move_is_non_offensif(_ma) ? 0 : _ma.attaque;
            if (_val > _best_val) { _best_val = _val; _best = _ma; }
        }
        return _best;
    }

    return _pool[irandom(array_length(_pool) - 1)];
}

// ---------------------------------------------------------------
//  IA optimale (glouton) — voir docs/03-combat.md
// ---------------------------------------------------------------

function ai_optimal_actif() {
    return variable_global_exists("combat_ia_type") && global.combat_ia_type == "optimal";
}

function ai_optimal_adv(_camp) {
    return (_camp == "joueur") ? "ennemi" : "joueur";
}

function ai_optimal_nom(_inst) {
    if (!instance_exists(_inst)) return "?";
    if (instance_exists(obj_combat) && variable_instance_exists(_inst, "name")) {
        return obj_combat.langue_get(_inst.name);
    }
    if (variable_instance_exists(_inst, "nom")) {
        if (instance_exists(obj_combat)) return obj_combat.langue_get(_inst.nom);
        return string(_inst.nom);
    }
    return "?";
}

function ai_optimal_pool(_acteur) {
    if (!instance_exists(_acteur) || !variable_instance_exists(_acteur, "move_pool_act")) return [];
    if (!is_array(_acteur.move_pool_act)) return [];
    return _acteur.move_pool_act;
}

function ai_optimal_move_jouable(_move) {
    if (!instance_exists(_move)) return false;
    if (variable_instance_exists(_move, "pp") && _move.pp <= 0) return false;
    return true;
}

function ai_optimal_file(_combat) {
    var _out = [];
    if (!instance_exists(_combat)) return _out;
    if (is_array(_combat.actions_joueur)) {
        for (var i = 0; i < array_length(_combat.actions_joueur); i++) array_push(_out, _combat.actions_joueur[i]);
    }
    if (is_array(_combat.actions_ennemi)) {
        for (var j = 0; j < array_length(_combat.actions_ennemi); j++) array_push(_out, _combat.actions_ennemi[j]);
    }
    return _out;
}

function ai_optimal_passe_avant(_prio_a, _vit_a, _prio_b, _vit_b) {
    if (_prio_a > _prio_b) return true;
    if (_prio_a < _prio_b) return false;
    return _vit_a > _vit_b;
}

/// @description Dégâts prévus, sans modifier l'état. Même formule que la résolution.
function ai_optimal_degats(_lanceur, _cible, _move, _hits_avant = 0) {
    if (!instance_exists(_lanceur) || !instance_exists(_cible) || !instance_exists(_move)) return 0;
    if (_cible.hp <= 0) return 0;
    if (combat_move_is_non_offensif(_move) || combat_move_is_terrain(_move)) return 0;
    var _prev = combat_debug_compute_damage(_lanceur, _cible, _move);
    var _d = _prev.damage;
    var _stab = combat_talent_maitrise_type_mult(_lanceur, _move);
    if (_stab != 1) _d = ceil(_d * _stab);
    var _combo = combat_combo_heroique_mult(_lanceur, _move, _cible);
    if (_combo != 1) _d = ceil(_d * _combo);
    if (_hits_avant > 0) {
        var _decay = regle_get("formule.multi_decay", 0.5);
        _d = ceil(_d * power(_decay, _hits_avant));
    }
    return max(0, _d);
}

function ai_optimal_menace_sur(_lanceur, _cible) {
    if (!instance_exists(_lanceur) || !instance_exists(_cible) || _cible.hp <= 0) return 0;
    if (!variable_global_exists("ai_opt_menace") || !is_struct(global.ai_opt_menace)) global.ai_opt_menace = {};
    var _k = string(_lanceur) + ":" + string(_cible);
    if (variable_struct_exists(global.ai_opt_menace, _k)) return global.ai_opt_menace[$ _k];
    var _best = 0;
    var _pool = ai_optimal_pool(_lanceur);
    for (var i = 0; i < array_length(_pool); i++) {
        var _mv = _pool[i];
        if (!ai_optimal_move_jouable(_mv)) continue;
        var _d = ai_optimal_degats(_lanceur, _cible, _mv, 0);
        if (_d > _best) _best = _d;
    }
    global.ai_opt_menace[$ _k] = _best;
    return _best;
}

function ai_optimal_paquets(_move, _acteur, _camp) {
    var _out = [];
    var _adv = ai_optimal_adv(_camp);
    var _ennemis = ai_cibles_vivantes(_adv);
    var _range = variable_instance_exists(_move, "range") ? string(_move.range) : "solo";
    var _off = !combat_move_is_non_offensif(_move);

    if (_range == "soi") {
        array_push(_out, [_acteur]);
        return _out;
    }

    if (_range == "solo") {
        var _liste = _ennemis;
        if (!_off) {
            var _allies = ai_cibles_vivantes(_camp);
            for (var a = 0; a < array_length(_allies); a++) array_push(_liste, _allies[a]);
        }
        for (var i = 0; i < array_length(_liste); i++) {
            if (!peut_se_cibler_soi(_move, _acteur, _liste[i])) continue;
            array_push(_out, [_liste[i]]);
        }
        return _out;
    }

    if (_range == "double") {
        if (array_length(_ennemis) <= 1) {
            if (array_length(_ennemis) == 1) array_push(_out, [_ennemis[0]]);
            return _out;
        }
        for (var i1 = 0; i1 < array_length(_ennemis); i1++) {
            for (var i2 = i1 + 1; i2 < array_length(_ennemis); i2++) {
                array_push(_out, [_ennemis[i1], _ennemis[i2]]);
            }
        }
        return _out;
    }

    if (_range == "zone") {
        for (var c = 0; c <= 5; c++) {
            var _sur = get_acteurs_en_case(c);
            var _pack = [];
            for (var z = 0; z < array_length(_sur); z++) {
                if (!combat_acteur_est_vivant(_sur[z])) continue;
                if (!peut_se_cibler_soi(_move, _acteur, _sur[z])) continue;
                array_push(_pack, _sur[z]);
            }
            if (array_length(_pack) > 0) array_push(_out, _pack);
        }
        return _out;
    }

    if (_range == "double_colle") {
        var _rad = variable_instance_exists(_move, "radius") ? _move.radius : 1;
        for (var c2 = 0; c2 <= 5; c2++) {
            var _rad_l = get_acteurs_en_radius(c2, _rad);
            var _pack2 = [];
            for (var r = 0; r < array_length(_rad_l); r++) {
                if (!combat_acteur_est_vivant(_rad_l[r])) continue;
                if (!peut_se_cibler_soi(_move, _acteur, _rad_l[r])) continue;
                array_push(_pack2, _rad_l[r]);
            }
            if (array_length(_pack2) > 0) array_push(_out, _pack2);
        }
        return _out;
    }

    if (_range == "ligne") {
        for (var s = 0; s <= 2; s++) {
            var _ligne = get_acteurs_en_ligne(s, _adv);
            if (array_length(_ligne) > 0) array_push(_out, _ligne);
        }
        return _out;
    }

    if (_range == "all") {
        var _tous = [];
        var _j = ai_cibles_vivantes("joueur");
        var _e = ai_cibles_vivantes("ennemi");
        for (var tj = 0; tj < array_length(_j); tj++) array_push(_tous, _j[tj]);
        for (var te = 0; te < array_length(_e); te++) array_push(_tous, _e[te]);
        if (array_length(_tous) > 0) array_push(_out, _tous);
        return _out;
    }

    if (array_length(_ennemis) > 0) array_push(_out, _ennemis);
    return _out;
}

function ai_optimal_utilite(_move, _acteur, _cibles) {
    var _score = 0;
    var _camp = get_actor_team(_acteur);

    var _stats = [];
    if (variable_instance_exists(_move, "effets_stats") && is_array(_move.effets_stats)) _stats = _move.effets_stats;
    for (var i = 0; i < array_length(_cibles); i++) {
        var _c = _cibles[i];
        if (!instance_exists(_c) || _c.hp <= 0) continue;
        var _allie = get_actor_team(_c) == _camp;
        var _signe = _allie ? 1 : -1;
        for (var s = 0; s < array_length(_stats); s++) {
            var _ef = _stats[s];
            if (!is_struct(_ef) || !variable_struct_exists(_ef, "stat") || !variable_struct_exists(_ef, "delta")) continue;
            var _chance = variable_struct_exists(_ef, "chance") ? _ef.chance : 1;
            var _poids = (_ef.stat == "defense" || _ef.stat == "defense_spe") ? 12 : 16;
            var _cur = 0;
            var _bv = "boost_" + string(_ef.stat);
            if (variable_instance_exists(_c, _bv)) _cur = variable_instance_get(_c, _bv);
            var _val = _ef.delta * _poids * _chance * _signe;
            if (_ef.delta > 0 && _cur >= 4) _val *= 0.25;
            _score += _val;
        }
        if (variable_instance_exists(_move, "effets_statuts") && is_array(_move.effets_statuts)) {
            for (var t = 0; t < array_length(_move.effets_statuts); t++) {
                var _st = _move.effets_statuts[t];
                if (!is_struct(_st) || !variable_struct_exists(_st, "statut")) continue;
                var _ch = variable_struct_exists(_st, "chance") ? _st.chance : 1;
                var _tours = variable_struct_exists(_st, "tours") ? _st.tours : 2;
                var _sid = string(_st.statut);
                var _v = 10;
                if (_sid == "empoisonne") _v = ceil(_c.hp_max * 0.08 * min(2, max(1, _tours)));
                else if (_sid == "brulure") _v = 24;
                else if (_sid == "taunt" || _sid == "taunt_pending") _v = 22;
                else if (_sid == "ensorcele") _v = 18;
                else if (_sid == "reckless") _v = 14;
                if (combat_statut_stacks(_c, _sid) > 0) _v *= 0.2;
                _score += (_allie ? -_v : _v) * _ch;
            }
        }
    }

    if (variable_instance_exists(_move, "effets_self_stats") && is_array(_move.effets_self_stats)) {
        for (var g = 0; g < array_length(_move.effets_self_stats); g++) {
            var _ss = _move.effets_self_stats[g];
            if (!is_struct(_ss) || !variable_struct_exists(_ss, "delta")) continue;
            var _ch2 = variable_struct_exists(_ss, "chance") ? _ss.chance : 1;
            var _p2 = 16;
            if (variable_struct_exists(_ss, "stat") && (_ss.stat == "defense" || _ss.stat == "defense_spe")) _p2 = 12;
            var _cur2 = 0;
            if (variable_struct_exists(_ss, "stat")) {
                var _bv2 = "boost_" + string(_ss.stat);
                if (variable_instance_exists(_acteur, _bv2)) _cur2 = variable_instance_get(_acteur, _bv2);
            }
            var _add = _ss.delta * _p2 * _ch2;
            if (_ss.delta > 0 && _cur2 >= 4) _add *= 0.25;
            _score += _add;
        }
    }

    if (variable_instance_exists(_move, "effets_self_statuts") && is_array(_move.effets_self_statuts)) {
        for (var _sg = 0; _sg < array_length(_move.effets_self_statuts); _sg++) {
            var _st_s = _move.effets_self_statuts[_sg];
            if (!is_struct(_st_s) || !variable_struct_exists(_st_s, "statut")) continue;
            var _sid_s = string(_st_s.statut);
            if (_sid_s == "taunt") _score += 28;
            else if (_sid_s == "intouchable") _score += 36;
        }
    }
    if (variable_instance_exists(_move, "effets") && is_array(_move.effets)) {
        for (var _eg = 0; _eg < array_length(_move.effets); _eg++) {
            var _bloc = _move.effets[_eg];
            if (!is_struct(_bloc) || !variable_struct_exists(_bloc, "actions") || !is_array(_bloc.actions)) continue;
            if ((_bloc[$ "cibles"] ?? "") != "owner") continue;
            for (var _ag = 0; _ag < array_length(_bloc.actions); _ag++) {
                var _ac = _bloc.actions[_ag];
                if (!is_struct(_ac)) continue;
                if (string(_ac[$ "type"] ?? "") == "appliquer_statut" && string(_ac[$ "statut"] ?? "") == "intouchable") {
                    _score += 36;
                }
            }
        }
    }
    return _score;
}

function ai_optimal_prevus(_camp) {
    var _out = [];
    var _adv = ai_optimal_adv(_camp);
    var _ennemis = ai_cibles_vivantes(_adv);
    var _file = ai_optimal_file(obj_combat);
    for (var i = 0; i < array_length(_ennemis); i++) {
        var _e = _ennemis[i];
        var _deja = false;
        for (var f = 0; f < array_length(_file); f++) {
            if (_file[f].acteur == _e) { _deja = true; break; }
        }
        if (_deja) continue;
        var _pool = ai_optimal_pool(_e);
        var _best_s = 0;
        var _best = undefined;
        for (var m = 0; m < array_length(_pool); m++) {
            var _mv = _pool[m];
            if (!ai_optimal_move_jouable(_mv)) continue;
            if (combat_move_is_non_offensif(_mv) || combat_move_is_terrain(_mv)) continue;
            var _packs = ai_optimal_paquets(_mv, _e, _adv);
            for (var p = 0; p < array_length(_packs); p++) {
                var _sc = 0;
                var _dmgs = [];
                var _pk = _packs[p];
                for (var c = 0; c < array_length(_pk); c++) {
                    var _d = ai_optimal_degats(_e, _pk[c], _mv, 0);
                    var _infl = min(_d, _pk[c].hp);
                    _sc += _infl;
                    if (_d >= _pk[c].hp && _pk[c].hp > 0) {
                        if (_pk[c] == obj_combat.dresseur_joueur || _pk[c] == obj_combat.dresseur_ennemie) _sc += 100000;
                        else _sc += 280;
                    }
                    array_push(_dmgs, _d);
                }
                var _prio = variable_instance_exists(_mv, "priorite") ? _mv.priorite : 0;
                _sc += _prio * 3;
                if (_sc > _best_s) {
                    _best_s = _sc;
                    _best = {
                        acteur: _e,
                        prio: _prio,
                        vit: combat_planning_vitesse_effective(_e),
                        cibles: _pk,
                        dmgs: _dmgs
                    };
                }
            }
        }
        if (_best != undefined) array_push(_out, _best);
    }
    return _out;
}

/// @description Le coup déjà posé part avant le nôtre (le nôtre, ou plus prioritaire / plus rapide).
function ai_optimal_frappe_avant(_act, _moi, _prio, _vit) {
    if (!is_struct(_act) || _act.acteur == _moi) return true;
    if (!is_struct(_act.data) || !variable_struct_exists(_act.data, "move")) return false;
    var _mv = _act.data.move;
    var _pl = variable_instance_exists(_mv, "priorite") ? _mv.priorite : 0;
    var _vl = combat_planning_vitesse_effective(_act.acteur);
    return ai_optimal_passe_avant(_pl, _vl, _prio, _vit);
}

/// @description PV encore là au moment où notre coup part.
function ai_optimal_hp(_cible, _camp, _prio, _vit, _prevus, _moi = noone) {
    if (!instance_exists(_cible)) return 0;
    var _hp = _cible.hp;
    var _a_nous = get_actor_team(_cible) == _camp;
    var _file = ai_optimal_file(obj_combat);
    var _vus = 0;
    for (var i = 0; i < array_length(_file); i++) {
        var _act = _file[i];
        if (_act.type_action != "capacite" || !is_struct(_act.data)) continue;
        if (!variable_struct_exists(_act.data, "move") || !variable_struct_exists(_act.data, "cibles")) continue;
        if (!is_array(_act.data.cibles) || !array_contains(_act.data.cibles, _cible)) continue;
        var _mv = _act.data.move;
        var _d = ai_optimal_degats(_act.acteur, _cible, _mv, _vus);
        _vus++;
        var _camp_l = get_actor_team(_act.acteur);
        if (_camp_l == _camp) {
            if (!_a_nous && ai_optimal_frappe_avant(_act, _moi, _prio, _vit)) _hp -= _d;
        } else if (_a_nous) {
            var _pl = variable_instance_exists(_mv, "priorite") ? _mv.priorite : 0;
            var _vl = combat_planning_vitesse_effective(_act.acteur);
            if (ai_optimal_passe_avant(_pl, _vl, _prio, _vit)) _hp -= _d;
        }
    }
    if (_a_nous && is_array(_prevus)) {
        for (var p = 0; p < array_length(_prevus); p++) {
            var _pr = _prevus[p];
            if (!ai_optimal_passe_avant(_pr.prio, _pr.vit, _prio, _vit)) continue;
            for (var c = 0; c < array_length(_pr.cibles); c++) {
                if (_pr.cibles[c] != _cible) continue;
                _hp -= _pr.dmgs[c];
            }
        }
    }
    return max(0, _hp);
}

function ai_optimal_score_frappe(_acteur, _move, _cibles, _camp, _prevus) {
    var _prio = variable_instance_exists(_move, "priorite") ? _move.priorite : 0;
    var _vit = combat_planning_vitesse_effective(_acteur);
    var _hp_nous = ai_optimal_hp(_acteur, _camp, _prio, _vit, _prevus, _acteur);
    if (_hp_nous <= 0) return 0;

    var _dr_adv = (_camp == "joueur") ? obj_combat.dresseur_ennemie : obj_combat.dresseur_joueur;
    var _dr_nous = (_camp == "joueur") ? obj_combat.dresseur_joueur : obj_combat.dresseur_ennemie;
    var _score = 0;

    for (var i = 0; i < array_length(_cibles); i++) {
        var _c = _cibles[i];
        if (!instance_exists(_c) || _c.hp <= 0) continue;
        var _avant = ai_optimal_hits_file(_c, _acteur, _prio, _vit);
        var _d = ai_optimal_degats(_acteur, _c, _move, _avant);
        var _hp = ai_optimal_hp(_c, _camp, _prio, _vit, _prevus, _acteur);
        if (get_actor_team(_c) == _camp) {
            var _infl_a = min(_d, _hp);
            _score -= _infl_a * 2;
            if (_d >= _hp && _hp > 0 && _c == _dr_nous) _score -= 100000;
            else if (_d >= _hp && _hp > 0) _score -= 400;
            continue;
        }
        if (_hp <= 0) continue;
        var _infl = min(_d, _hp);
        _score += _infl;
        if (variable_instance_exists(_move, "vampirisme_pct") && _move.vampirisme_pct > 0) {
            var _soin = min(_acteur.hp_max - _acteur.hp, ceil(_infl * _move.vampirisme_pct));
            if (_soin > 0) _score += _soin * 0.6;
        }
        if (_d >= _hp) {
            if (_c == _dr_adv) _score += 100000;
            else {
                _score += 280 + min(220, ai_optimal_menace_sur(_c, _dr_nous));
                if (instance_exists(_dr_nous) && _dr_nous.hp > 0
                && ai_optimal_menace_sur(_c, _dr_nous) >= _dr_nous.hp) {
                    _score += 4000;
                }
            }
        }
    }
    _score += _prio * 3 + _vit * 0.001;
    _score += ai_optimal_utilite(_move, _acteur, _cibles) * 0.35;
    return _score;
}

function ai_optimal_hits_file(_cible, _moi, _prio, _vit) {
    var _n = 0;
    var _file = ai_optimal_file(obj_combat);
    for (var i = 0; i < array_length(_file); i++) {
        var _act = _file[i];
        if (_act.type_action != "capacite" || !is_struct(_act.data)) continue;
        if (!variable_struct_exists(_act.data, "cibles") || !is_array(_act.data.cibles)) continue;
        if (!array_contains(_act.data.cibles, _cible)) continue;
        if (get_actor_team(_act.acteur) != get_actor_team(_moi)) continue;
        if (ai_optimal_frappe_avant(_act, _moi, _prio, _vit)) _n++;
    }
    return _n;
}

function ai_optimal_noter(_best, _score, _type, _data, _label) {
    if (_score <= _best.score) return _best;
    _best.score = _score;
    _best.type = _type;
    _best.data = _data;
    _best.label = _label;
    return _best;
}

function ai_optimal_score_attaques(_acteur, _camp, _prevus) {
    var _best = { score: 0, type: "", data: undefined, label: "" };
    var _pool = ai_optimal_pool(_acteur);
    for (var i = 0; i < array_length(_pool); i++) {
        var _mv = _pool[i];
        if (!ai_optimal_move_jouable(_mv)) continue;
        if (combat_move_is_terrain(_mv)) {
            _best = ai_optimal_noter(_best, 6, "capacite", ai_optimal_data_terrain(_acteur, _mv, _camp), ai_optimal_nom(_mv));
            continue;
        }
        if (combat_move_is_non_offensif(_mv)) {
            var _packs_u = ai_optimal_paquets(_mv, _acteur, _camp);
            for (var u = 0; u < array_length(_packs_u); u++) {
                var _su = ai_optimal_utilite(_mv, _acteur, _packs_u[u]);
                _best = ai_optimal_noter(_best, _su, "capacite", { move: _mv, cibles: _packs_u[u] }, ai_optimal_nom(_mv));
            }
            continue;
        }
        var _packs = ai_optimal_paquets(_mv, _acteur, _camp);
        for (var p = 0; p < array_length(_packs); p++) {
            var _sc = ai_optimal_score_frappe(_acteur, _mv, _packs[p], _camp, _prevus);
            _best = ai_optimal_noter(_best, _sc, "capacite", { move: _mv, cibles: _packs[p] }, ai_optimal_nom(_mv));
        }
    }
    return _best;
}

function ai_optimal_data_terrain(_acteur, _move, _camp) {
    var _dims = combat_terrain_move_dims(_move);
    var _case0 = _acteur.case_;
    var _slot0 = variable_instance_exists(_acteur, "slot_visual") ? _acteur.slot_visual : _acteur.slot;
    var _adv = ai_cibles_vivantes(ai_optimal_adv(_camp));
    if (array_length(_adv) > 0) {
        _case0 = _adv[0].case_;
        _slot0 = variable_instance_exists(_adv[0], "slot_visual") ? _adv[0].slot_visual : _adv[0].slot;
    }
    return {
        move: _move,
        cibles: [],
        terrain_anchor: combat_terrain_clamp_anchor(_case0, _slot0, _dims.w, _dims.h)
    };
}

function ai_optimal_case_planifiee(_acteur) {
    var _origine = _acteur.case_;
    var _c = _origine;
    if (!instance_exists(obj_combat)) return _c;
    var _acts = combat_actions_acteur(obj_combat, _acteur);
    for (var i = 0; i < array_length(_acts); i++) {
        if (_acts[i].type_action != "deplacement" || !is_real(_acts[i].data)) continue;
        _acteur.case_ = _c;
        _c = combat_deplacement_case_effective(_acteur, _acts[i].data);
    }
    _acteur.case_ = _origine;
    return _c;
}

function ai_optimal_peut_enchainer(_acteur) {
    if (!combat_pa_actif()) return false;
    var _cout = regle_get("lien.cout_deplacement", 1) + regle_get("lien.cout_attaque", 1);
    return combat_pa_get(_acteur) >= _cout;
}

function ai_optimal_choisir(_acteur, _camp) {
    global.ai_opt_menace = {};
    var _prevus = ai_optimal_prevus(_camp);
    var _best = ai_optimal_score_attaques(_acteur, _camp, _prevus);
    var _decay = regle_get("formule.multi_decay", 0.5);
    var _attaque = _best.score;

    if (_attaque < 200 && combat_test_mecanique_active("deplacement", true)) {
        var _poss = get_cases_deplacements_possibles(_acteur.case_);
        var _origine = _acteur.case_;
        var _enchaine = ai_optimal_peut_enchainer(_acteur);
        for (var i = 0; i < array_length(_poss); i++) {
            var _dest = combat_deplacement_case_effective(_acteur, _poss[i]);
            if (_dest == _origine) continue;
            _acteur.case_ = _dest;
            var _la = ai_optimal_score_attaques(_acteur, _camp, _prevus);
            _acteur.case_ = _origine;
            var _ms = 0;
            if (_enchaine && _la.score >= 200) _ms = _la.score;
            else if (_enchaine) _ms = _la.score - _attaque * _decay;
            else _ms = max(0, _la.score - _attaque) * 3;
            if (_ms > _best.score) {
                _best = ai_optimal_noter(_best, _ms, "deplacement", _poss[i], "case " + string(_poss[i]));
            }
        }
    }

    if (_best.score < 50000 && !combat_acteur_est_dresseur(_acteur) && instance_exists(obj_combat)) {
        var _eq = (_camp == "joueur") ? obj_combat.equipe_joueur : obj_combat.equipe_ennemi;
        var _out = -1;
        for (var ci = 0; ci < obj_combat.nb_actives; ci++) {
            if (combat_get_creature(_camp, ci) == _acteur) { _out = ci; break; }
        }
        if (_out >= 0 && instance_exists(_eq)) {
            var _case_act = _acteur.case_;
            var _attaque = _best.score;
            var _ratio = (_acteur.hp_max > 0) ? _acteur.hp / _acteur.hp_max : 1;
            for (var r = obj_combat.nb_actives; r < array_length(_eq.creatures); r++) {
                var _bench = _eq.creatures[r];
                if (!combat_acteur_est_vivant(_bench)) continue;
                var _bc = _bench.case_;
                _bench.case_ = _case_act;
                var _sb = ai_optimal_score_attaques(_bench, _camp, _prevus);
                _bench.case_ = _bc;
                var _ratio_b = (_bench.hp_max > 0) ? _bench.hp / _bench.hp_max : 1;
                var _sortir = false;
                if (_attaque < 12 && _sb.score > 40) _sortir = true;
                if (_ratio < 0.28 && _ratio_b > 0.5 && _attaque < 200 && _sb.score > _attaque) _sortir = true;
                if (_sortir) {
                    _best = ai_optimal_noter(_best, _attaque + _sb.score * 0.001, "switch", { out_index: _out, in_index: r }, "switch " + ai_optimal_nom(_bench));
                }
            }
        }
    }

    if (_best.type == "" || _best.score <= 0) return undefined;
    return _best;
}

function ai_optimal_meilleur(_acteur) {
    var _camp = get_actor_team(_acteur);
    if (_camp == "") return undefined;
    var _vue = ai_optimal_case_planifiee(_acteur);
    var _reel = _acteur.case_;
    _acteur.case_ = _vue;
    var _choix = ai_optimal_choisir(_acteur, _camp);
    _acteur.case_ = _reel;
    return _choix;
}

function ai_optimal_log(_acteur, _choix) {
    var _msg = "[IA optimale] " + ai_optimal_nom(_acteur) + " → " + _choix.label
        + " (" + string(floor(_choix.score)) + ")";
    show_debug_message(_msg);
    if (combat_debug_active()) combat_debug_log(_msg, COMBAT_DBG_CAT_ACTION);
}

/// @description Une action gloutonne, file dynamique.
function ai_optimal_planifier(_combat, _acteur) {
    var _choix = ai_optimal_meilleur(_acteur);
    if (_choix == undefined) return false;
    ai_optimal_log(_acteur, _choix);
    combat_planning_commit_action(_combat, _acteur, _choix.type, _choix.data);
    return true;
}

/// @description Une action gloutonne, planification par camp. true = il reste des points.
function ai_optimal_poser_statique(_combat, _acteur) {
    var _choix = ai_optimal_meilleur(_acteur);
    if (_choix == undefined) return false;
    var _act = { acteur: _acteur, type_action: _choix.type, data: _choix.data };
    if (!combat_action_payer(_act)) return false;
    combat_actions_camp_push(_combat, _act);
    ai_optimal_log(_acteur, _choix);
    return combat_pa_reprendre(_acteur, _choix.type, _act.cout_pa);
}

/// @description Planifie une action pour un acteur (file globale dynamique).
/// @returns {bool} true si une action a été enregistrée (la file avance via commit)
function ai_planifier_un_acteur(_combat, _acteur) {
    if (!instance_exists(_acteur)) return false;
    var _camp = get_actor_team(_acteur);
    if (_camp == "") return false;

    var _ia_type = (variable_global_exists("combat_ia_type")) ? global.combat_ia_type : "aleatoire";
    var _equipe = (_camp == "joueur") ? _combat.equipe_joueur : _combat.equipe_ennemi;

    if (!combat_acteur_est_vivant(_acteur)) {
        if (combat_reserve_vivante_disponible(_camp)) {
            var _out_idx = -1;
            for (var ci = 0; ci < _combat.nb_actives; ci++) {
                if (combat_get_creature(_camp, ci) == _acteur) {
                    _out_idx = ci;
                    break;
                }
            }
            if (_out_idx >= 0) {
                for (var r = _combat.nb_actives; r < array_length(_equipe.creatures); r++) {
                    if (combat_acteur_est_vivant(_equipe.creatures[r])) {
                        combat_planning_commit_action(_combat, _acteur, "switch", {
                            out_index: _out_idx,
                            in_index: r
                        });
                        return true;
                    }
                }
            }
        }
        return false;
    }

    if (ai_optimal_actif()) return ai_optimal_planifier(_combat, _acteur);

    var _move = ai_choisir_move(_acteur, _ia_type);
    if (!instance_exists(_move)) return false;

    if (combat_move_is_terrain(_move)) {
        var _dims = combat_terrain_move_dims(_move);
        var _case0 = _acteur.case_;
        var _slot0 = variable_instance_exists(_acteur, "slot_visual") ? _acteur.slot_visual : _acteur.slot;
        var _adv = ai_cibles_vivantes((_camp == "joueur") ? "ennemi" : "joueur");
        if (array_length(_adv) > 0) {
            _case0 = _adv[0].case_;
            _slot0 = variable_instance_exists(_adv[0], "slot_visual") ? _adv[0].slot_visual : _adv[0].slot;
        }
        var _anc = combat_terrain_clamp_anchor(_case0, _slot0, _dims.w, _dims.h);
        combat_planning_commit_action(_combat, _acteur, "capacite", {
            move: _move,
            cibles: [],
            terrain_anchor: _anc
        });
        return true;
    }

    if (combat_move_range_soi(_move)) {
        combat_planning_commit_action(_combat, _acteur, "capacite", {
            move: _move,
            cibles: [_acteur]
        });
        return true;
    }

    var _cibles = ai_choisir_cibles(_move, _camp, _ia_type);
    if (array_length(_cibles) == 0) return false;

    combat_planning_commit_action(_combat, _acteur, "capacite", {
        move: _move,
        cibles: _cibles
    });
    return true;
}

/// @description Remplit les actions d'un camp (joueur ou ennemi) selon l'IA.
/// @param {Id.Instance} _combat Instance obj_combat
/// @param {string} _camp "joueur" ou "ennemi"
/// @param {bool} _finir_tour Si true, déclenche la résolution après planification
function ai_jouer_tour_camp(_combat, _camp, _finir_tour = true) {
    _combat.tour_actuel = _camp;
    _combat.init_sequence();

    if (_camp == "joueur") {
        _combat.actions_joueur = [];
    } else {
        _combat.actions_ennemi = [];
    }

    var _ia_type = (variable_global_exists("combat_ia_type")) ? global.combat_ia_type : "aleatoire";
    var _dresseur = (_camp == "joueur") ? _combat.dresseur_joueur : _combat.dresseur_ennemie;
    var _equipe   = (_camp == "joueur") ? _combat.equipe_joueur : _combat.equipe_ennemi;

    var _seq = _combat.sequence;
    for (var s = 0; s < array_length(_seq); s++) {
        var _etape = _seq[s];
        var _acteur = noone;

        if (string_pos("creature", _etape) > 0) {
            var _idx = get_creature_index(_etape);
            _acteur = combat_get_creature(_camp, _idx);
        } else if (instance_exists(_dresseur) && _combat.type_combat != "sauvage") {
            _acteur = _dresseur;
        }

        if (!instance_exists(_acteur) || _acteur.hp <= 0) {
            if (string_pos("creature", _etape) > 0 && combat_reserve_vivante_disponible(_camp)) {
                var _out_idx = get_creature_index(_etape);
                for (var r = _combat.nb_actives; r < array_length(_equipe.creatures); r++) {
                    if (combat_acteur_est_vivant(_equipe.creatures[r])) {
                        var _sw = {
                            acteur      : _acteur,
                            type_action : "switch",
                            data        : { out_index: _out_idx, in_index: r }
                        };
                        if (combat_action_payer(_sw)) combat_actions_camp_push(_combat, _sw);
                        break;
                    }
                }
            }
            continue;
        }

        var _tours_ia = 0;
        while (_tours_ia < 8) {
            _tours_ia++;
            if (combat_pa_actif() && combat_pa_get(_acteur) <= 0) break;

            if (ai_optimal_actif()) {
                if (!ai_optimal_poser_statique(_combat, _acteur)) break;
                continue;
            }

            var _move = ai_choisir_move(_acteur, _ia_type);
            if (!instance_exists(_move)) break;

            var _cout_paye = 0;
            var _paye = false;
            if (combat_move_is_terrain(_move)) {
                var _dims = combat_terrain_move_dims(_move);
                var _case0 = _acteur.case_;
                var _slot0 = variable_instance_exists(_acteur, "slot_visual") ? _acteur.slot_visual : _acteur.slot;
                var _adv = ai_cibles_vivantes((_camp == "joueur") ? "ennemi" : "joueur");
                if (array_length(_adv) > 0) {
                    _case0 = _adv[0].case_;
                    _slot0 = variable_instance_exists(_adv[0], "slot_visual") ? _adv[0].slot_visual : _adv[0].slot;
                }
                var _anc = combat_terrain_clamp_anchor(_case0, _slot0, _dims.w, _dims.h);
                var _act_t = {
                    acteur      : _acteur,
                    type_action : "capacite",
                    data        : { move: _move, cibles: [], terrain_anchor: _anc }
                };
                if (combat_action_payer(_act_t)) {
                    combat_actions_camp_push(_combat, _act_t);
                    _paye = true;
                    _cout_paye = _act_t.cout_pa;
                }
            } else if (combat_move_range_soi(_move)) {
                var _act_soi = {
                    acteur      : _acteur,
                    type_action : "capacite",
                    data        : { move: _move, cibles: [_acteur] }
                };
                if (combat_action_payer(_act_soi)) {
                    combat_actions_camp_push(_combat, _act_soi);
                    _paye = true;
                    _cout_paye = _act_soi.cout_pa;
                }
            } else {
                var _cibles = ai_choisir_cibles(_move, _camp, _ia_type);
                if (array_length(_cibles) == 0) break;
                var _act = {
                    acteur      : _acteur,
                    type_action : "capacite",
                    data        : { move: _move, cibles: _cibles }
                };
                if (combat_action_payer(_act)) {
                    combat_actions_camp_push(_combat, _act);
                    _paye = true;
                    _cout_paye = _act.cout_pa;
                }
            }
            if (!_paye || !combat_pa_reprendre(_acteur, "capacite", _cout_paye)) break;
        }
    }

    if (_finir_tour) {
        obj_turnBasedController.tours_fini = true;
    }
}

/// @description Fait jouer tout le tour du camp ennemi puis lance la résolution.
function ai_jouer_tour_ennemi(_combat) {
    ai_jouer_tour_camp(_combat, "ennemi", true);
}

/// @description Ajoute une créature valide à une équipe (ignore ids vides / inconnus).
function __combat_equipe_ajouter_creature(_eq, _creature_id, _layer) {
    if (_creature_id == "" || !is_string(_creature_id)) return;
    data_init();
    if (!variable_struct_exists(global.data_creatures, _creature_id)) return;
    var _c = creature_create(_creature_id, 0, 0, _layer);
    if (instance_exists(_c)) _eq.ajout(_c);
}

/// @description Résout la liste de créatures joueur : OW si dispo, sinon JSON du combat.
function __combat_ids_joueur(_def_joueur) {
    if (variable_global_exists("ow_equipe") && array_length(global.ow_equipe) > 0) {
        return global.ow_equipe;
    }
    if (variable_struct_exists(_def_joueur, "equipe") && is_array(_def_joueur.equipe)) {
        return _def_joueur.equipe;
    }
    return [];
}

/// @description Construit un combat complet depuis sa définition dans combats.json.
///              Type "dresseur" : équipe + dresseur ennemis.
///              Type "sauvage"  : la créature sauvage occupe le slot central ennemi
///              (slot dresseur) et peut être capturée.
/// @param {string} _combat_id Id du combat (ex: "test_dresseur")
/// @param {string} _layer Layer de création (défaut "Instances")
/// @returns {struct|undefined} { type, equipe_joueur, equipe_ennemi, dresseur_joueur, dresseur_ennemie }
function combat_construire(_combat_id, _layer = "Instances") {
    data_init();
    if (!is_struct(global.data_combats) || !variable_struct_exists(global.data_combats, _combat_id)) {
        show_debug_message("[DATA] Combat inconnu : " + string(_combat_id) + " — repli sur le premier combat");
        var _ids = variable_struct_get_names(global.data_combats);
        if (array_length(_ids) == 0) {
            progression_files_vider();
            return undefined;
        }
        _combat_id = _ids[0];
    }
    var _def = global.data_combats[$ _combat_id];

    // Camp joueur — équipe overworld si dispo, sinon equipe JSON
    var _eq_j = instance_create_layer(0, 0, _layer, obj_equipe);
    var _ids_j = __combat_ids_joueur(_def.joueur);
    for (var i = 0; i < array_length(_ids_j); i++) {
        __combat_equipe_ajouter_creature(_eq_j, _ids_j[i], _layer);
    }
    var _dr_j = noone;
    var _did_j = (variable_global_exists("ow_dresseur") && string(global.ow_dresseur) != "")
        ? global.ow_dresseur
        : ((variable_struct_exists(_def.joueur, "dresseur")) ? string(_def.joueur.dresseur) : "");
    if (_did_j != "") {
        _dr_j = dresseur_create(_did_j, 200, 0, _layer);
    }
    if (!instance_exists(_dr_j)) {
        _dr_j = dresseur_create("dresseur_test", 200, 0, _layer);
    }

    // Camp ennemi
    var _eq_e = instance_create_layer(0, 0, _layer, obj_equipe);
    var _dr_e = noone;
    if (_def.type == "dresseur") {
        var _ids_e = (variable_struct_exists(_def.ennemi, "equipe") && is_array(_def.ennemi.equipe))
            ? _def.ennemi.equipe : [];
        for (var j = 0; j < array_length(_ids_e); j++) {
            __combat_equipe_ajouter_creature(_eq_e, _ids_e[j], _layer);
        }
        if (variable_struct_exists(_def.ennemi, "dresseur") && string(_def.ennemi.dresseur) != "") {
            _dr_e = dresseur_create(_def.ennemi.dresseur, 600, 0, _layer);
        }
    } else {
        // Combat sauvage : créature seule (slot central ennemi, capturable)
        var _wild = (variable_struct_exists(_def.ennemi, "creature")) ? string(_def.ennemi.creature) : "";
        if (_wild != "") {
            _dr_e = creature_create(_wild, 600, 0, _layer);
        }
    }

    if (!instance_exists(_dr_e) && array_length(_eq_e.creatures) == 0) {
        show_debug_message("[COMBAT] Camp ennemi vide pour : " + string(_combat_id));
        progression_files_vider();
        return undefined;
    }
    if (!instance_exists(_dr_j) && array_length(_eq_j.creatures) == 0) {
        show_debug_message("[COMBAT] Camp joueur vide pour : " + string(_combat_id));
        progression_files_vider();
        return undefined;
    }

    progression_arrimer(_dr_j, _eq_j.creatures, "joueur");
    progression_arrimer(_dr_e, _eq_e.creatures, "ennemi");
    progression_files_vider();
    return {
        type             : _def.type,
        equipe_joueur    : _eq_j,
        equipe_ennemi    : _eq_e,
        dresseur_joueur  : _dr_j,
        dresseur_ennemie : _dr_e
    };
}

/// @description Tente de capturer la créature sauvage (combat type "sauvage" uniquement).
///              Chance = taux_capture de la créature + bonus selon ses PV manquants.
///              Succès : fin de combat ("capture"). Overworld : PC. Aventure : l'emplacement (équipe ou boîte).
/// @param {Id.Instance} _acteur L'acteur qui lance la capture
/// @returns {undefined}
function combat_tenter_capture(_acteur) {
    var _ctrl = obj_turnBasedController;
    var _cible = obj_combat.dresseur_ennemie; // créature sauvage (slot central)

    if (obj_combat.type_combat != "sauvage" || !instance_exists(_cible) || _cible.hp <= 0) return;

    var _taux = variable_instance_exists(_cible, "taux_capture") ? _cible.taux_capture : 0.3;
    var _chance = capture_chance(_taux, _cible.hp, _cible.hp_max); // même formule qu'en overworld
    show_debug_message("[CAPTURE] Chance : " + string(_chance));

    if (random(1) < _chance) {
        // Succès : PC de l'overworld, ou emplacement aventure si on y retourne.
        if (variable_instance_exists(_cible, "data_id")) {
            if (variable_global_exists("combat_retour_room") && global.combat_retour_room == aventure_room_cible()) {
                global.aventure_capture_id = string(_cible.data_id);
                global.aventure_capture_gen = progression_exporter(_cible);
                global.aventure_capture_hp = _cible.hp;
            } else {
                ow_capturer_creature(_cible.data_id);
            }
        }
        _ctrl.combat_resultat = "capture";
        _ctrl.actions_queue = []; // le combat s'arrête immédiatement
    } else {
        queue_talent_action(_acteur, _cible, spr_test_debuff, "La capture a échoué !", 45);
    }
}

/// @description Vérifie la condition de fin de combat (KO d'un dresseur).
/// @returns {string} "victoire" (dresseur ennemi KO), "defaite" (dresseur joueur KO), ou "" (combat en cours)
function combat_check_fin() {
    if (!instance_exists(obj_combat)) return "";
    var _dj = obj_combat.dresseur_joueur;
    var _de = obj_combat.dresseur_ennemie;

    if (instance_exists(_de) && _de.hp <= 0) return "victoire";
    if (instance_exists(_dj) && _dj.hp <= 0) return "defaite";
    return "";
}

/// @description Passe en FIN dès que le combat est décidé (KO ou capture).
///              Vide les files : le coup décisif a déjà été appliqué, les actions suivantes ne jouent pas.
///              voir docs/03-combat.md
/// @param {Id.Instance} _ctrl obj_turnBasedController
/// @returns {bool} true si l'écran de fin est affiché
function combat_fin_couper(_ctrl) {
    if (!instance_exists(_ctrl) || _ctrl.etat_combat == "FIN") return instance_exists(_ctrl);
    if (_ctrl.combat_resultat == "") _ctrl.combat_resultat = combat_check_fin();
    if (_ctrl.combat_resultat == "") return false;

    _ctrl.actions_queue = [];
    _ctrl.talent_actions_queue = [];
    _ctrl.current_text = "";
    _ctrl.current_stats = "";
    _ctrl.etat_combat = "FIN";
    combat_debug_log("Fin immédiate : " + _ctrl.combat_resultat, COMBAT_DBG_CAT_INFO);
    return true;
}

/// @description Remplace les créatures actives KO par une réserviste vivante (si disponible).
///              Permet de garder le terrain rempli entre deux tours.
/// @returns {undefined}
function combat_remplacer_ko() {
    if (!instance_exists(obj_combat)) return;
    __combat_remplacer_ko_equipe(obj_combat.equipe_joueur, obj_combat.cases_joueur);
    __combat_remplacer_ko_equipe(obj_combat.equipe_ennemi, obj_combat.cases_ennemi);
}

/// @description Pour une équipe, échange chaque créature active KO avec une réserviste vivante.
/// @param {Id.Instance} _equipe Instance obj_equipe
/// @param {array} _cases Tableau des cases de l'équipe (référence)
/// @returns {undefined}
function __combat_remplacer_ko_equipe(_equipe, _cases) {
    var _nb_actives = obj_combat.nb_actives;
    var _total = array_length(_equipe.creatures);
    var _is_ennemi = (_equipe == obj_combat.equipe_ennemi);
    var _is_joueur = (_equipe == obj_combat.equipe_joueur);

    for (var i = 0; i < min(_nb_actives, _total); i++) {
        var _active = _equipe.creatures[i];
        if (instance_exists(_active) && _active.hp > 0) continue;

        // Joueur : choix manuel au prochain tour de planification (pas d'auto-switch)
        if (_is_joueur) continue;

        // IA : remplace automatiquement par une réserviste vivante
        for (var r = _nb_actives; r < _total; r++) {
            var _reserve = _equipe.creatures[r];
            if (instance_exists(_reserve) && _reserve.hp > 0) {
                _equipe.creatures[i] = _reserve;
                _equipe.creatures[r] = _active;

                _reserve.case_       = _cases[i];
                _reserve.slot_visual = (i == 0) ? 0 : 2;
                _reserve.x_offset    = 0;
                _reserve.y_offset    = 0;
                _reserve.image_alpha = 1;
                _reserve.image_xscale = _is_ennemi ? -abs(_reserve.image_xscale) : abs(_reserve.image_xscale);
                break;
            }
        }
    }
}
