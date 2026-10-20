// ============================================================
// scr_combat_status — Statuts de combat + attaques non offensives
// voir docs/14-effets.md et docs/03-combat.md — un statut peut porter annule_degats ou contre
// Un move peut aussi porter contre { pct, categories, tours } et forcage { sens, blocs }.
// Provocation : toute attaque physique ou spéciale du camp adverse vise le provocateur.
// ============================================================

function combat_move_is_non_offensif(_move) {
    if (!instance_exists(_move)) return false;
    return (_move.categorie == TYPE_MOOV.NON_OFFENSIF || _move.categorie == TYPE_MOOV.STATS);
}

function combat_statut_ensure_acteur(_acteur) {
    if (!instance_exists(_acteur)) return;
    if (!variable_instance_exists(_acteur, "combat_statuts") || !is_array(_acteur.combat_statuts)) {
        _acteur.combat_statuts = [];
    }
}

function combat_statut_def(_id) {
    data_init();
    if (!variable_struct_exists(global.data_status, _id)) return undefined;
    return global.data_status[$ _id];
}

function combat_statut_nom(_id) {
    var _d = combat_statut_def(_id);
    if (_d == undefined) return string(_id);
    if (is_struct(_d.nom)) return _d.nom[$ global.langue] ?? string(_id);
    return string(_id);
}

function combat_statut_stacks(_acteur, _id) {
    combat_statut_ensure_acteur(_acteur);
    var _n = 0;
    for (var i = 0; i < array_length(_acteur.combat_statuts); i++) {
        if (_acteur.combat_statuts[i].id == _id) _n += _acteur.combat_statuts[i].stacks;
    }
    return _n;
}

function combat_statut_tours_label(_tours) {
    if (_tours < 0) return "∞";
    return string(_tours) + "t";
}

function combat_statut_popup(_acteur, _texte) {
    if (!instance_exists(_acteur)) return;
    _acteur.combat_statut_popup = _texte;
    _acteur.combat_statut_popup_timer = 90;
}

/// @description Applique ou empile un statut sur une cible.
function combat_statut_apply(_cible, _status_id, _tours, _source, _move_label = "") {
    if (!instance_exists(_cible) || _cible.hp <= 0) return false;

    if (_status_id == "taunt") {
        combat_statut_taunt_exclusive(_cible);
    }

    combat_statut_ensure_acteur(_cible);
    var _found = -1;
    for (var i = 0; i < array_length(_cible.combat_statuts); i++) {
        if (_cible.combat_statuts[i].id == _status_id) {
            _found = i;
            break;
        }
    }

    if (_found >= 0) {
        var _e = _cible.combat_statuts[_found];
        if (_tours < 0) _e.tours = -1;
        else if (_e.tours < 0) { /* garde infini */ }
        else _e.tours = max(_e.tours, _tours);
    } else {
        array_push(_cible.combat_statuts, {
            id     : _status_id,
            stacks : 1,
            tours  : _tours
        });
    }

    var _nom_c = instance_exists(obj_combat) ? obj_combat.langue_get(_cible.name) : string(_cible.name);
    var _nom_s = combat_statut_nom(_status_id);
    var _e2 = _cible.combat_statuts[_found >= 0 ? _found : array_length(_cible.combat_statuts) - 1];
    var _msg = _nom_c + " : " + _nom_s + " (" + combat_statut_tours_label(_e2.tours) + ")";
    if (_move_label != "") _msg += " [" + _move_label + "]";
    combat_statut_popup(_cible, _msg);
    queue_talent_action(_source, _cible, spr_test_debuff, _msg, -1);

    if (combat_debug_active()) {
        combat_debug_log(_msg, COMBAT_DBG_CAT_TALENT);
    }

    if (instance_exists(_source) && _move_label != "Contagion") {
        combat_talent_contagion_propager(_source, _cible, _status_id, _tours);
    }
    return true;
}

function combat_statut_remove(_acteur, _status_id) {
    if (!instance_exists(_acteur)) return;
    combat_statut_ensure_acteur(_acteur);
    for (var j = array_length(_acteur.combat_statuts) - 1; j >= 0; j--) {
        if (_acteur.combat_statuts[j].id == _status_id) {
            array_delete(_acteur.combat_statuts, j, 1);
        }
    }
}

/// @description Un seul provocateur actif par camp — les alliés perdent taunt.
function combat_statut_taunt_exclusive(_cible) {
    if (!instance_exists(_cible)) return;
    var _camp = get_actor_team(_cible);
    if (_camp == "") return;

    var _all = get_tous_acteurs();
    for (var i = 0; i < array_length(_all); i++) {
        var _a = _all[i].acteur;
        if (!instance_exists(_a) || _a == _cible) continue;
        if (_all[i].equipe != _camp) continue;
        combat_statut_remove(_a, "taunt");
    }
}

function combat_move_soumise_taunt(_move) {
    if (!instance_exists(_move)) return false;
    if (combat_move_is_non_offensif(_move)) return false;
    return (_move.categorie == TYPE_MOOV.PHYSIQUE || _move.categorie == TYPE_MOOV.SPECIAL);
}

/// @description Provocateur actif d'un camp (s'il existe).
function combat_get_taunt_acteur(_camp) {
    var _all = get_tous_acteurs();
    var _found = noone;
    for (var i = 0; i < array_length(_all); i++) {
        if (_all[i].equipe != _camp) continue;
        var _a = _all[i].acteur;
        if (!instance_exists(_a) || _a.hp <= 0) continue;
        if (combat_statut_stacks(_a, "taunt") > 0) _found = _a;
    }
    return _found;
}

/// @description Toute attaque physique ou spéciale du camp adverse vise le provocateur.
/// _attaquant : instance, ou "joueur" / "ennemi". Sans ça, on retombe sur le camp de la première cible.
function combat_appliquer_taunt_cibles(_move, _cibles, _attaquant = noone) {
    if (!combat_move_soumise_taunt(_move)) return _cibles;

    var _camp_att = "";
    if (is_string(_attaquant)) {
        _camp_att = _attaquant;
    } else if (instance_exists(_attaquant)) {
        _camp_att = get_actor_team(_attaquant);
    }

    var _camp_adv = "";
    if (_camp_att == "joueur") _camp_adv = "ennemi";
    else if (_camp_att == "ennemi") _camp_adv = "joueur";
    else if (array_length(_cibles) > 0) _camp_adv = get_actor_team(_cibles[0]);
    if (_camp_adv == "") return _cibles;

    var _taunter = combat_get_taunt_acteur(_camp_adv);
    if (!instance_exists(_taunter) || _taunter.hp <= 0) return _cibles;

    return [_taunter];
}

function combat_appliquer_redirection_cibles(_move, _cibles) {
    if (!combat_move_soumise_taunt(_move)) return _cibles;
    if (array_length(_cibles) == 0) return _cibles;

    var _out = [];
    for (var i = 0; i < array_length(_cibles); i++) {
        var _c = _cibles[i];
        if (!instance_exists(_c)) continue;
        var _redir = noone;
        if (variable_instance_exists(_c, "combat_redirige_vers")) {
            _redir = _c.combat_redirige_vers;
        }
        if (instance_exists(_redir) && _redir.hp > 0) {
            array_push(_out, _redir);
        } else {
            array_push(_out, _c);
        }
    }
    return _out;
}

/// @description Active les statuts différés (taunt, buffs) en début de tour.
function combat_statuts_activer_pending() {
    var _tous = get_tous_acteurs();
    for (var i = 0; i < array_length(_tous); i++) {
        var _acteur = _tous[i].acteur;
        if (!instance_exists(_acteur) || _acteur.hp <= 0) continue;
        combat_statut_ensure_acteur(_acteur);

        if (combat_statut_stacks(_acteur, "taunt_pending") > 0) {
            combat_statut_remove(_acteur, "taunt_pending");
            combat_statut_apply(_acteur, "taunt", 1, _acteur, "");
        }
        if (combat_statut_stacks(_acteur, "ambroisie_pending") > 0) {
            combat_statut_remove(_acteur, "ambroisie_pending");
            combat_statut_apply(_acteur, "ambroisie_buff", 1, _acteur, "Ambroisie");
        }
    }
}

function combat_reset_hits_resolution() {
    var _tous = get_tous_acteurs();
    for (var i = 0; i < array_length(_tous); i++) {
        var _a = _tous[i].acteur;
        if (instance_exists(_a)) _a.combat_hits_resolution = 0;
    }
}

/// @description Vrai si un statut du porteur annule les dégâts (champ annule_degats).
function combat_statut_annule_degats(_acteur) {
    if (!instance_exists(_acteur)) return false;
    combat_statut_ensure_acteur(_acteur);
    for (var i = 0; i < array_length(_acteur.combat_statuts); i++) {
        var _def = combat_statut_def(_acteur.combat_statuts[i].id);
        if (_def != undefined && _def[$ "annule_degats"] == true) return true;
    }
    return false;
}

/// @description PHYSIQUE ou SPECIAL. Le reste ne se contre pas quand le move a filtré les catégories.
function combat_categorie_clef(_cat) {
    if (_cat == TYPE_MOOV.PHYSIQUE) return "PHYSIQUE";
    if (_cat == TYPE_MOOV.SPECIAL) return "SPECIAL";
    return "";
}

/// @description Sans liste, le contre historique renvoie tout. Avec une liste, seulement ces catégories.
function combat_contre_categorie_ok(_entree, _def, _clef) {
    var _cats = undefined;
    var _filtre = false;
    if (is_struct(_entree) && variable_struct_exists(_entree, "contre_categories")) {
        _cats = _entree.contre_categories;
        _filtre = true;
    } else if (_def != undefined && variable_struct_exists(_def, "contre_categories")) {
        _cats = _def.contre_categories;
        _filtre = true;
    }
    if (!_filtre) return true;
    if (!is_array(_cats) || array_length(_cats) == 0) return false;
    if (_clef == "") return false;
    for (var k = 0; k < array_length(_cats); k++) {
        if (string(_cats[k]) == _clef) return true;
    }
    return false;
}

/// @description Riposte : un statut contre renvoie les dégâts reçus. Un contre n'en déclenche pas un autre.
function combat_appliquer_contre(_defenseur, _attaquant, _degats, _move = undefined) {
    if (_degats <= 0) return;
    if (!instance_exists(_defenseur) || _defenseur.hp <= 0) return;
    if (!instance_exists(_attaquant) || _attaquant.hp <= 0) return;
    if (_defenseur == _attaquant) return;
    combat_statut_ensure_acteur(_defenseur);
    var _clef = "";
    if (instance_exists(_move) && variable_instance_exists(_move, "categorie")) {
        _clef = combat_categorie_clef(_move.categorie);
    }
    var _pct = 0;
    var _trouve = false;
    for (var i = 0; i < array_length(_defenseur.combat_statuts); i++) {
        var _entree = _defenseur.combat_statuts[i];
        var _def = combat_statut_def(_entree.id);
        if (_def == undefined || _def[$ "contre"] != true) continue;
        if (!combat_contre_categorie_ok(_entree, _def, _clef)) continue;
        _trouve = true;
        var _p = _def[$ "contre_pct"];
        if (variable_struct_exists(_entree, "contre_pct") && is_real(_entree.contre_pct)) _p = _entree.contre_pct;
        if (!is_real(_p)) _p = 1;
        if (_p > _pct) _pct = _p;
    }
    if (!_trouve || _pct <= 0) return;
    var _rip = ceil(_degats * _pct);
    if (_rip <= 0) return;
    var _ctx = {
        acteur: _defenseur,
        attaquant: _defenseur,
        cible: _attaquant,
        damage: _rip,
        est_contre: true
    };
    emit_combat_hook(COMBAT_HOOK.ON_DAMAGE_DEALT, _defenseur, _ctx);
    _rip = max(0, _ctx.damage);
    if (_rip <= 0 || !instance_exists(_attaquant) || _attaquant.hp <= 0) return;
    _attaquant.hp = max(0, _attaquant.hp - _rip);
    combat_acteur_apply_damage_vfx(_attaquant, _rip);
    combat_statut_popup(_defenseur, "Contre " + string(_rip));
    if (_attaquant.hp <= 0) {
        notify_death_hooks(_attaquant, _defenseur, undefined);
        progression_gain_ko(_defenseur, _attaquant);
    }
}

/// @description Le move pose Contre sur le lanceur, avec sa part et ses catégories. voir docs/14-effets.md
function combat_move_poser_contre(_move, _lanceur) {
    if (!instance_exists(_move) || !instance_exists(_lanceur) || _lanceur.hp <= 0) return;
    if (!variable_instance_exists(_move, "contre") || !is_struct(_move.contre)) return;
    var _c = _move.contre;
    var _tours = variable_struct_exists(_c, "tours") ? _c.tours : 1;
    var _pct = variable_struct_exists(_c, "pct") ? _c.pct : 1;
    var _cats = ["PHYSIQUE", "SPECIAL"];
    if (variable_struct_exists(_c, "categories") && is_array(_c.categories) && array_length(_c.categories) > 0) {
        _cats = _c.categories;
    }
    var _nom = instance_exists(obj_combat) ? obj_combat.langue_get(_move.nom) : "";
    if (!combat_statut_apply(_lanceur, "contre", _tours, _lanceur, _nom)) return;
    combat_statut_ensure_acteur(_lanceur);
    for (var i = array_length(_lanceur.combat_statuts) - 1; i >= 0; i--) {
        if (_lanceur.combat_statuts[i].id != "contre") continue;
        _lanceur.combat_statuts[i].contre_pct = _pct;
        _lanceur.combat_statuts[i].contre_categories = _cats;
        return;
    }
}

/// @description Pousse ou tire la cible de N cases, vers ou à l'opposé du lanceur. Une case occupée arrête.
function combat_forcage_appliquer(_move, _source, _cible) {
    if (!instance_exists(_move) || !instance_exists(_source) || !instance_exists(_cible)) return;
    if (_source == _cible || _cible.hp <= 0) return;
    if (!variable_instance_exists(_move, "forcage") || !is_struct(_move.forcage)) return;
    if (!variable_instance_exists(_source, "case_") || !variable_instance_exists(_cible, "case_")) return;
    var _f = _move.forcage;
    var _n = variable_struct_exists(_f, "blocs") ? floor(_f.blocs) : 1;
    if (_n < 1) return;
    if (_n > 5) _n = 5;
    var _sens = variable_struct_exists(_f, "sens") ? string(_f.sens) : "push";
    var _dir = 0;
    if (_cible.case_ > _source.case_) _dir = 1;
    else if (_cible.case_ < _source.case_) _dir = -1;
    else _dir = (get_actor_team(_source) == "joueur") ? 1 : -1;
    if (_sens == "pull") _dir = -_dir;
    var _slot = 1;
    if (variable_instance_exists(_cible, "slot_visual")) _slot = _cible.slot_visual;
    else if (variable_instance_exists(_cible, "slot")) _slot = _cible.slot;
    var _case = _cible.case_;
    var _pas = 0;
    while (_pas < _n) {
        var _dest = _case + _dir;
        if (_dest < 0 || _dest > 5) break;
        var _occ = get_acteur_sur_case_et_ligne(_dest, _slot);
        if (_occ != noone && _occ != _cible) break;
        _case = _dest;
        _pas++;
    }
    if (_case != _cible.case_) update_actor_case(_cible, _case);
}

function combat_statut_modify_stat(_acteur, _stat_name, _val) {
    combat_statut_ensure_acteur(_acteur);
    for (var i = 0; i < array_length(_acteur.combat_statuts); i++) {
        var _e = _acteur.combat_statuts[i];
        var _def = combat_statut_def(_e.id);
        if (_def == undefined) continue;
        if (!variable_struct_exists(_def, "stat_mods")) continue;
        if (!variable_struct_exists(_def.stat_mods, _stat_name)) continue;
        var _mult = _def.stat_mods[$ _stat_name];
        _val *= power(_mult, _e.stacks);
    }
    return _val;
}

function combat_acteur_peut_deplacer(_acteur) {
    if (!instance_exists(_acteur)) return false;
    if (combat_statut_stacks(_acteur, "brulure") > 0) return false;
    if (variable_instance_exists(_acteur, "can_move") && ! _acteur.can_move) return false;
    return true;
}

/// @description Message d'avertissement si un statut rend l'action risquée / normalement bloquée.
/// @returns struct multilingue { fr, eng, jap } ou undefined
function combat_action_avertissement_message(_acteur, _type_action, _data) {
    if (!instance_exists(_acteur)) return undefined;

    if (_type_action == "deplacement") {
        if (combat_statut_stacks(_acteur, "brulure") > 0) {
            return {
                fr  : "Vous êtes brûlé(e). Êtes-vous sûr de vouloir vous déplacer ?",
                eng : "You are burned. Are you sure you want to move?",
                jap : ""
            };
        }
    }

    return undefined;
}

function combat_action_avertissement_texte(_acteur, _type_action, _data) {
    var _msg = combat_action_avertissement_message(_acteur, _type_action, _data);
    if (_msg == undefined) return "";
    if (instance_exists(obj_combat)) return obj_combat.langue_get(_msg);
    if (is_struct(_msg)) return _msg[$ global.langue] ?? "";
    return string(_msg);
}

function combat_statut_recoil_attaque(_acteur, _degats_infliges) {
    if (!instance_exists(_acteur) || _degats_infliges <= 0) return;
    var _st = combat_statut_stacks(_acteur, "reckless");
    if (_st <= 0) return;

    var _def = combat_statut_def("reckless");
    var _pct = ( _def != undefined && variable_struct_exists(_def, "recoil_degats_pct"))
        ? _def.recoil_degats_pct : 0.15;
    var _recoil = ceil(_degats_infliges * _pct * _st);
    if (_recoil <= 0) return;

    _acteur.hp = max(0, _acteur.hp - _recoil);
    combat_acteur_apply_damage_vfx(_acteur, _recoil);
    combat_statut_popup(_acteur, "Reckless -" + string(_recoil));
}

/// @description Modifs de stats (paliers) avec % de chance — depuis effets_stats ou champs legacy.
function combat_apply_move_stat_effects(_move, _source, _cible) {
    if (!instance_exists(_cible) || _cible.hp <= 0) return;

    var _effets = [];
    if (variable_instance_exists(_move, "effets_stats") && is_array(_move.effets_stats)) {
        _effets = _move.effets_stats;
    }

    if (array_length(_effets) == 0) {
        var _pairs = [
            ["attaque",       "boost_attaque",       "luck_b_attaque"],
            ["defense",       "boost_defense",       "luck_b_defense"],
            ["attaque_spe",   "boost_attaque_spe",   "luck_b_attaque_spe"],
            ["defense_spe",   "boost_defense_spe",   "luck_b_defense_spe"],
            ["vitesse",       "boost_vitesse",       "luck_b_vitesse"]
        ];
        for (var p = 0; p < array_length(_pairs); p++) {
            var _bv = _pairs[p][1];
            var _lv = _pairs[p][2];
            if (!variable_instance_exists(_move, _bv)) continue;
            var _delta = variable_instance_get(_move, _bv);
            if (_delta == 0) continue;
            var _chance = 1.0;
            if (variable_instance_exists(_move, _lv)) {
                _chance = variable_instance_get(_move, _lv);
            }
            array_push(_effets, { stat: _pairs[p][0], delta: _delta, chance: _chance });
        }
    }

    var _move_nom = instance_exists(obj_combat) ? obj_combat.langue_get(_move.nom) : "?";

    for (var i = 0; i < array_length(_effets); i++) {
        var _ef = _effets[i];
        var _stat = _ef.stat;
        var _delta = _ef.delta;
        var _chance = variable_struct_exists(_ef, "chance") ? _ef.chance : 1.0;
        if (_chance < 1 && random(1) > _chance) {
            if (combat_debug_active()) {
                combat_debug_log("Stat " + _stat + " : échec chance (" + string(_chance * 100) + "%)", COMBAT_DBG_CAT_STAT);
            }
            continue;
        }
        var _applied = apply_combat_boost(_cible, "boost_" + _stat, _delta, _source, _move_nom);
        if (_applied != 0 && combat_debug_active()) {
            combat_debug_log("Stat " + _stat + " " + string(_applied) + " palier(s) sur "
                + combat_debug_actor_name(_cible) + " (chance " + string(_chance * 100) + "%)", COMBAT_DBG_CAT_STAT);
        }
    }
}

function combat_apply_move_status_effects(_move, _source, _cible) {
    if (!instance_exists(_cible) || _cible.hp <= 0) return;
    if (!variable_instance_exists(_move, "effets_statuts") || !is_array(_move.effets_statuts)) return;

    var _move_nom = instance_exists(obj_combat) ? obj_combat.langue_get(_move.nom) : "?";

    for (var i = 0; i < array_length(_move.effets_statuts); i++) {
        var _ef = _move.effets_statuts[i];
        var _sid = _ef.statut;
        var _chance = variable_struct_exists(_ef, "chance") ? _ef.chance : 1.0;
        var _tours = variable_struct_exists(_ef, "tours") ? _ef.tours : 3;
        if (_chance < 1 && random(1) > _chance) continue;
        combat_statut_apply(_cible, _sid, _tours, _source, _move_nom);
    }
}

function combat_apply_non_offensif(_move, _source, _cibles) {
    for (var i = 0; i < array_length(_cibles); i++) {
        var _c = _cibles[i];
        if (!instance_exists(_c) || _c.hp <= 0) continue;
        combat_apply_move_stat_effects(_move, _source, _c);
        combat_apply_move_status_effects(_move, _source, _c);
        combat_apply_move_dispel_one(_move, _source, _c);
        if (_c.hp > 0) combat_forcage_appliquer(_move, _source, _c);
    }
    combat_apply_move_self_effects(_move, _source);
}

/// @description Effets sur l'utilisateur (stats + statuts) après une capacité.
function combat_apply_move_self_effects(_move, _source) {
    if (!instance_exists(_source) || _source.hp <= 0) return;
    if (!instance_exists(_move)) return;

    var _move_nom = instance_exists(obj_combat) ? obj_combat.langue_get(_move.nom) : "?";

    if (variable_instance_exists(_move, "effets_self_stats") && is_array(_move.effets_self_stats)) {
        for (var i = 0; i < array_length(_move.effets_self_stats); i++) {
            var _ef = _move.effets_self_stats[i];
            var _stat = _ef.stat;
            var _delta = _ef.delta;
            var _chance = variable_struct_exists(_ef, "chance") ? _ef.chance : 1.0;
            if (_chance < 1 && random(1) > _chance) continue;
            apply_combat_boost(_source, "boost_" + _stat, _delta, _source, _move_nom);
        }
    }

    if (variable_instance_exists(_move, "effets_self_statuts") && is_array(_move.effets_self_statuts)) {
        for (var j = 0; j < array_length(_move.effets_self_statuts); j++) {
            var _es = _move.effets_self_statuts[j];
            var _sid = _es.statut;
            var _chance2 = variable_struct_exists(_es, "chance") ? _es.chance : 1.0;
            var _tours = variable_struct_exists(_es, "tours") ? _es.tours : 3;
            if (_chance2 < 1 && random(1) > _chance2) continue;
            combat_statut_apply(_source, _sid, _tours, _source, _move_nom);
        }
    }
}

/// @description Fin de tour : poison, décompte des durées.
function combat_statuts_fin_tour() {
    combat_terrain_presence_tous();
    var _tous = get_tous_acteurs();
    for (var i = 0; i < array_length(_tous); i++) {
        var _acteur = _tous[i].acteur;
        if (!instance_exists(_acteur) || _acteur.hp <= 0) continue;
        combat_statut_ensure_acteur(_acteur);

        var _poison_st = combat_statut_stacks(_acteur, "empoisonne");
        if (_poison_st > 0 && !(combat_statut_annule_degats(_acteur) && !combat_terrain_annule_immunites(_acteur))) {
            var _def = combat_statut_def("empoisonne");
            var _pct = (_def != undefined && variable_struct_exists(_def, "fin_tour_hp_max_pct"))
                ? _def.fin_tour_hp_max_pct : 0.1;
            var _dmg = ceil(_acteur.hp_max * _pct * _poison_st);
            _acteur.hp = max(0, _acteur.hp - _dmg);
            combat_acteur_apply_damage_vfx(_acteur, _dmg);
            combat_statut_popup(_acteur, "Poison -" + string(_dmg));
        }

        var _jouv = combat_statut_stacks(_acteur, "jouvence");
        if (_jouv > 0) {
            var _defj = combat_statut_def("jouvence");
            var _heal = (_defj != undefined && variable_struct_exists(_defj, "fin_tour_hp_flat"))
                ? _defj.fin_tour_hp_flat : 4;
            _heal *= _jouv;
            var _av_hp = _acteur.hp;
            _acteur.hp = min(_acteur.hp_max, _acteur.hp + _heal);
            if (_acteur.hp > _av_hp) {
                combat_statut_popup(_acteur, "Jouvence +" + string(_acteur.hp - _av_hp));
            }
        }

        combat_terrain_soins(_acteur);

        for (var j = array_length(_acteur.combat_statuts) - 1; j >= 0; j--) {
            var _e = _acteur.combat_statuts[j];
            if (_e.tours > 0) {
                _e.tours--;
                if (_e.tours <= 0) {
                    array_delete(_acteur.combat_statuts, j, 1);
                }
            }
        }

        if (variable_instance_exists(_acteur, "can_move")) {
            _acteur.can_move = true;
        }

        if (variable_instance_exists(_acteur, "combat_redirige_vers")) {
            _acteur.combat_redirige_vers = noone;
        }
    }

    combat_terrains_fin_tour();
}

function combat_statuts_draw_sous_acteur(_acteur, _cx, _y) {
    if (!instance_exists(_acteur)) return _y;
    combat_statut_ensure_acteur(_acteur);
    if (array_length(_acteur.combat_statuts) == 0) return _y;

    draw_set_halign(fa_center);
    draw_set_font(fnt_base);
    var _yy = _y;
    for (var i = 0; i < array_length(_acteur.combat_statuts); i++) {
        var _e = _acteur.combat_statuts[i];
        var _lbl = combat_statut_nom(_e.id) + " (" + combat_statut_tours_label(_e.tours) + ")";
        if (_e.id == "taunt") {
            draw_set_color(make_color_rgb(255, 220, 80));
            draw_text(_cx, _yy, "★ " + _lbl + " ★");
        } else if (_e.id == "taunt_pending" || _e.id == "ambroisie_pending") {
            draw_set_color(make_color_rgb(180, 200, 255));
            draw_text(_cx, _yy, "◌ " + _lbl);
        } else {
            draw_set_color(make_color_rgb(255, 200, 120));
            draw_text(_cx, _yy, _lbl);
        }
        _yy += 14;
    }
    draw_set_halign(fa_left);
    draw_set_color(c_white);
    return _yy;
}
