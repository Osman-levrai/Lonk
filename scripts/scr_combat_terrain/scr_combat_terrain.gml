/// @description Patches de terrain rectangulaires sur la grille 6×3 (colonnes × lignes).
// Règles data (terrain.json → regles[]) : voir docs/02-data-json.md.
// Horizon : les quatre coins monde sont projetés, le trait suit le sol. Les combats plats gardent le rectangle rempli.

function combat_terrain_init() {
    if (!instance_exists(obj_combat)) return;
    if (!variable_instance_exists(obj_combat, "combat_terrain_patches")
        || !is_array(obj_combat.combat_terrain_patches)) {
        obj_combat.combat_terrain_patches = [];
    }
}

/// @description Le joueur doit encore placer un terrain (talent marin, etc.)
function combat_placement_terrain_en_attente() {
    if (!instance_exists(obj_combat) || !instance_exists(obj_combat.menu_ciblage)) return false;
    var _mc = obj_combat.menu_ciblage;
    return _mc.actif && variable_instance_exists(_mc, "mode_ciblage") && _mc.mode_ciblage == "terrain_place";
}

function combat_terrain_def(_id) {
    if (!variable_global_exists("data_terrain") || !is_struct(global.data_terrain)) return undefined;
    if (!variable_struct_exists(global.data_terrain, _id)) return undefined;
    return global.data_terrain[$ _id];
}

function combat_terrain_nom(_id) {
    var _def = combat_terrain_def(_id);
    if (_def == undefined) return _id;
    if (instance_exists(obj_combat) && variable_struct_exists(_def, "nom")) {
        return obj_combat.langue_get(_def.nom);
    }
    return _id;
}

function combat_terrain_cell_couvre(_patch, _case, _slot) {
    return (_case >= _patch.case0 && _case < _patch.case0 + _patch.w)
        && (_slot >= _patch.slot0 && _slot < _patch.slot0 + _patch.h);
}

function combat_acteur_case_slot(_acteur) {
    if (!instance_exists(_acteur)) return { case_: -1, slot: -1 };
    var _case = variable_instance_exists(_acteur, "case_") ? _acteur.case_ : -1;
    var _slot = -1;
    if (variable_instance_exists(_acteur, "slot_visual")) {
        _slot = _acteur.slot_visual;
    } else if (variable_instance_exists(_acteur, "slot")) {
        _slot = _acteur.slot;
    }
    return { case_: _case, slot: _slot };
}

function combat_acteur_dans_terrain_id(_acteur, _terrain_id) {
    if (!instance_exists(_acteur) || !instance_exists(obj_combat)) return false;
    combat_terrain_init();
    var _pos = combat_acteur_case_slot(_acteur);
    for (var i = 0; i < array_length(obj_combat.combat_terrain_patches); i++) {
        var _p = obj_combat.combat_terrain_patches[i];
        if (_p.id != _terrain_id) continue;
        if (combat_terrain_cell_couvre(_p, _pos.case_, _pos.slot)) return true;
    }
    return false;
}

function combat_acteur_dans_terrain_effet(_acteur, _effet) {
    if (!instance_exists(_acteur) || !instance_exists(obj_combat)) return false;
    combat_terrain_init();
    var _pos = combat_acteur_case_slot(_acteur);
    for (var i = 0; i < array_length(obj_combat.combat_terrain_patches); i++) {
        var _p = obj_combat.combat_terrain_patches[i];
        var _def = combat_terrain_def(_p.id);
        if (_def == undefined || !variable_struct_exists(_def, "effet") || _def.effet != _effet) continue;
        if (combat_terrain_cell_couvre(_p, _pos.case_, _pos.slot)) return true;
    }
    return false;
}

/// @description Inverse noms de stats attaque/défense phys ↔ spé si l'acteur est dans l'antre du chaos.
function combat_terrain_swap_stat_query(_acteur, _stat_name) {
    if (!combat_acteur_dans_terrain_effet(_acteur, "swap_atk_def")) return _stat_name;
    switch (_stat_name) {
        case "attaque": return "attaque_spe";
        case "attaque_spe": return "attaque";
        case "defense": return "defense_spe";
        case "defense_spe": return "defense";
    }
    return _stat_name;
}

function combat_terrain_move_dims(_move) {
    var _w = 1;
    var _h = 1;
    var _tid = "";
    if (!instance_exists(_move)) return { id: _tid, w: _w, h: _h };
    if (variable_instance_exists(_move, "terrain_id")) _tid = _move.terrain_id;
    if (variable_instance_exists(_move, "terrain_w")) _w = _move.terrain_w;
    if (variable_instance_exists(_move, "terrain_h")) _h = _move.terrain_h;
    return { id: _tid, w: max(1, _w), h: max(1, _h) };
}

function combat_terrain_clamp_anchor(_case0, _slot0, _w, _h) {
    return {
        case0: clamp(_case0, 0, max(0, 6 - _w)),
        slot0: clamp(_slot0, 0, max(0, 3 - _h))
    };
}

/// @description Rectangle monde qui entoure les cases du patch. Le carré est plus large que les points d'ancrage.
function aventure_zone_rect(_case0, _slot0, _w, _h) {
    var _x0 = 1000000;
    var _y0 = 1000000;
    var _x1 = -1000000;
    var _y1 = -1000000;
    var _n = 0;
    var _wc = max(1, _w);
    var _hc = max(1, _h);
    for (var _c = _case0; _c < _case0 + _wc; _c++) {
        for (var _s = _slot0; _s < _slot0 + _hc; _s++) {
            var _p = aventure_grille_monde(_c, _s);
            _x0 = min(_x0, _p.x);
            _y0 = min(_y0, _p.y);
            _x1 = max(_x1, _p.x);
            _y1 = max(_y1, _p.y);
            _n++;
        }
    }
    if (_n < 1) return undefined;
    var _dx = 56;
    var _dy = 40;
    if (instance_exists(obj_aventure) && variable_instance_exists(obj_aventure, "vue_w") && obj_aventure.vue_w > 1) {
        _dx = obj_aventure.vue_w * 0.055;
        _dy = obj_aventure.vue_h * 0.08;
    }
    return { x0: _x0 - _dx, y0: _y0 - _dy, x1: _x1 + _dx, y1: _y1 + _dy };
}

function combat_terrain_draw_patch(_case0, _slot0, _w, _h, _terrain_id, _alpha_mult, _label_suffix) {
    var _def = combat_terrain_def(_terrain_id);
    if (_def == undefined) return;

    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();

    var _fc = [80, 40, 120];
    var _bc = [200, 100, 255];
    var _alpha = 0.35;
    if (variable_struct_exists(_def, "fill_color") && is_array(_def.fill_color) && array_length(_def.fill_color) >= 3) {
        _fc = _def.fill_color;
    }
    if (variable_struct_exists(_def, "border_color") && is_array(_def.border_color) && array_length(_def.border_color) >= 3) {
        _bc = _def.border_color;
    }
    if (variable_struct_exists(_def, "alpha")) _alpha = _def.alpha;
    _alpha = clamp(_alpha * _alpha_mult, 0.1, 1);

    if (variable_global_exists("aventure_horizon") && global.aventure_horizon) {
        var _zone = aventure_zone_rect(_case0, _slot0, _w, _h);
        if (is_struct(_zone)) {
            var _coins = [
                aventure_monde_gui(_zone.x0, _zone.y0),
                aventure_monde_gui(_zone.x1, _zone.y0),
                aventure_monde_gui(_zone.x1, _zone.y1),
                aventure_monde_gui(_zone.x0, _zone.y1)
            ];
            draw_set_alpha(1);
            draw_set_color(make_color_rgb(_bc[0], _bc[1], _bc[2]));
            draw_line_width(_coins[0].x, _coins[0].y, _coins[1].x, _coins[1].y, 3);
            draw_line_width(_coins[1].x, _coins[1].y, _coins[2].x, _coins[2].y, 3);
            draw_line_width(_coins[2].x, _coins[2].y, _coins[3].x, _coins[3].y, 3);
            draw_line_width(_coins[3].x, _coins[3].y, _coins[0].x, _coins[0].y, 3);
            var _mid = aventure_monde_gui((_zone.x0 + _zone.x1) * 0.5, (_zone.y0 + _zone.y1) * 0.5);
            draw_set_halign(fa_center);
            draw_set_font(fnt_base);
            draw_set_color(c_white);
            draw_text(_mid.x, _mid.y - 18, combat_terrain_nom(_terrain_id) + _label_suffix);
            draw_set_halign(fa_left);
        }
        return;
    }

    var _x0 = 9999; var _y0 = 9999; var _x1 = -9999; var _y1 = -9999;
    for (var _c = _case0; _c < _case0 + _w; _c++) {
        for (var _s = _slot0; _s < _slot0 + _h; _s++) {
            var _pos = get_pos_terrain_case(_c, _s, _gw, _gh);
            var _xf = combat_cam_transform_pos(_pos.x, _pos.y);
            var _sc = variable_struct_exists(_xf, "scale") ? _xf.scale : 1;
            if (_sc < 0.35) _sc = 0.35;
            _x0 = min(_x0, _xf.x - 40 * _sc);
            _y0 = min(_y0, _xf.y - 30 * _sc);
            _x1 = max(_x1, _xf.x + 40 * _sc);
            _y1 = max(_y1, _xf.y + 30 * _sc);
        }
    }

    draw_set_alpha(_alpha);
    draw_set_color(make_color_rgb(_fc[0], _fc[1], _fc[2]));
    draw_rectangle(_x0, _y0, _x1, _y1, false);
    draw_set_alpha(1);
    draw_set_color(make_color_rgb(_bc[0], _bc[1], _bc[2]));
    draw_rectangle(_x0, _y0, _x1, _y1, true);

    draw_set_halign(fa_center);
    draw_set_font(fnt_base);
    draw_set_color(c_white);
    var _lbl = combat_terrain_nom(_terrain_id) + _label_suffix;
    draw_text((_x0 + _x1) * 0.5, _y0 - 16, _lbl);
    draw_set_halign(fa_left);
}

function combat_terrain_draw_preview(_case0, _slot0, _w, _h, _terrain_id) {
    var _pulse = 0.85 + sin(current_time / 120) * 0.15;
    combat_terrain_draw_patch(_case0, _slot0, _w, _h, _terrain_id, _pulse * 1.35, "  ·  Aperçu");
}

function combat_terrain_placer(_move, _source, _cibles, _anchor) {
    if (!instance_exists(obj_combat)) return;
    combat_terrain_init();

    var _tid = variable_instance_exists(_move, "terrain_id") ? _move.terrain_id : "";
    var _w = variable_instance_exists(_move, "terrain_w") ? _move.terrain_w : 1;
    var _h = variable_instance_exists(_move, "terrain_h") ? _move.terrain_h : 1;
    var _tours = variable_instance_exists(_move, "terrain_tours") ? _move.terrain_tours : 3;
    if (_tid == "") return;

    _w = max(1, _w);
    _h = max(1, _h);

    var _case0 = 0;
    var _slot0 = 0;
    if (_anchor != undefined && is_struct(_anchor)) {
        _case0 = _anchor.case0;
        _slot0 = _anchor.slot0;
    } else if (array_length(_cibles) > 0 && instance_exists(_cibles[0])) {
        _case0 = _cibles[0].case_;
        _slot0 = variable_instance_exists(_cibles[0], "slot_visual") ? _cibles[0].slot_visual : _cibles[0].slot;
    } else if (instance_exists(_source)) {
        _case0 = _source.case_;
        _slot0 = variable_instance_exists(_source, "slot_visual") ? _source.slot_visual : _source.slot;
    }

    var _cl = combat_terrain_clamp_anchor(_case0, _slot0, _w, _h);
    _case0 = _cl.case0;
    _slot0 = _cl.slot0;

    array_push(obj_combat.combat_terrain_patches, {
        id: _tid,
        case0: _case0,
        slot0: _slot0,
        w: _w,
        h: _h,
        tours: _tours,
        source: _source
    });

    var _nom = combat_terrain_nom(_tid);
    if (instance_exists(obj_combat) && variable_instance_exists(obj_combat, "combat_log_add")) {
        obj_combat.combat_log_add(_nom + " (" + string(_w) + "×" + string(_h) + ")");
    }
}

function combat_terrains_fin_tour() {
    if (!instance_exists(obj_combat)) return;
    combat_terrain_init();
    for (var i = array_length(obj_combat.combat_terrain_patches) - 1; i >= 0; i--) {
        var _p = obj_combat.combat_terrain_patches[i];
        if (_p.tours > 0) {
            _p.tours--;
            if (_p.tours <= 0) {
                array_delete(obj_combat.combat_terrain_patches, i, 1);
            }
        }
    }
}

function combat_terrain_draw() {
    if (!combat_test_graphique_active("terrain_visuel", true)) return;
    if (!instance_exists(obj_combat)) return;
    combat_terrain_init();
    if (array_length(obj_combat.combat_terrain_patches) == 0) return;

    for (var i = 0; i < array_length(obj_combat.combat_terrain_patches); i++) {
        var _p = obj_combat.combat_terrain_patches[i];
        combat_terrain_draw_patch(_p.case0, _p.slot0, _p.w, _p.h, _p.id, 1.0,
            (_p.tours > 0 ? " (" + string(_p.tours) + ")" : ""));
    }
    draw_set_alpha(1);
    draw_set_color(c_white);
}

function combat_apply_terrain_move(_move, _source, _cibles, _anchor) {
    combat_terrain_placer(_move, _source, _cibles, _anchor);
    combat_apply_move_dispel_targets(_move, _source, _cibles);
    combat_apply_move_self_effects(_move, _source);
}

function combat_move_is_terrain(_move) {
    if (!instance_exists(_move)) return false;
    return _move.categorie == TYPE_MOOV.TERRAIN;
}

function combat_move_puissance_effective(_move, _acteur) {
    if (!instance_exists(_move)) return 0;
    var _p = _move.attaque;
    if (variable_instance_exists(_move, "effect_id") && _move.effect_id == "deferlement_chaotique") {
        if (combat_acteur_dans_terrain_id(_acteur, "antre_chaos")) _p = 30;
    }
    return _p;
}

function combat_apply_vampirisme(_move, _source, _degats) {
    if (_degats <= 0 || !instance_exists(_source) || _source.hp <= 0) return;
    if (!instance_exists(_move)) return;

    var _pct = 0;
    if (variable_instance_exists(_move, "vampirisme_pct")) _pct = _move.vampirisme_pct;
    if (_pct <= 0) return;

    if (instance_exists(_source.talent) && variable_instance_exists(_source.talent, "talent_id")
        && _source.talent.talent_id == "sang_ancien") {
        _pct *= 2;
    }

    var _heal = ceil(_degats * _pct);
    if (_heal <= 0) return;
    _source.hp = min(_source.hp_max, _source.hp + _heal);
    combat_statut_popup(_source, "Vampirisme +" + string(_heal));
}

function combat_statut_clear_all(_acteur) {
    if (!instance_exists(_acteur)) return;
    combat_statut_ensure_acteur(_acteur);
    _acteur.combat_statuts = [];
}

function combat_apply_move_dispel_one(_move, _source, _cible) {
    if (!instance_exists(_cible) || _cible.hp <= 0) return;
    if (!instance_exists(_move)) return;
    if (!variable_instance_exists(_move, "effets_dispel")) return;

    var _chance = 1.0;
    if (is_struct(_move.effets_dispel) && variable_struct_exists(_move.effets_dispel, "chance")) {
        _chance = _move.effets_dispel.chance;
    } else if (is_real(_move.effets_dispel)) {
        _chance = _move.effets_dispel;
    }
    if (_chance < 1 && random(1) > _chance) return;

    combat_statut_clear_all(_cible);
    combat_statut_popup(_cible, "Statuts dissipés");
}

function combat_apply_move_dispel_targets(_move, _source, _cibles) {
    for (var i = 0; i < array_length(_cibles); i++) {
        combat_apply_move_dispel_one(_move, _source, _cibles[i]);
    }
}

function combat_talent_contagion_propager(_source, _cible_originale, _status_id, _tours) {
    if (!instance_exists(_source) || !instance_exists(_cible_originale)) return;
    if (!instance_exists(_source.talent) || !variable_instance_exists(_source.talent, "talent_id")) return;
    if (_source.talent.talent_id != "contagion") return;

    var _case = _cible_originale.case_;
    var _all = get_tous_acteurs();
    for (var i = 0; i < array_length(_all); i++) {
        var _a = _all[i].acteur;
        if (_a == _cible_originale || !instance_exists(_a) || _a.hp <= 0) continue;
        if (_all[i].case_ != _case) continue;
        combat_statut_apply(_a, _status_id, _tours, _source, "Contagion");
    }
}

function combat_terrain_existe(_terrain_id) {
    if (!instance_exists(obj_combat)) return false;
    combat_terrain_init();
    for (var i = 0; i < array_length(obj_combat.combat_terrain_patches); i++) {
        if (obj_combat.combat_terrain_patches[i].id == _terrain_id) return true;
    }
    return false;
}

function combat_terrain_placer_direct(_terrain_id, _case0, _slot0, _w, _h, _tours, _source) {
    if (!instance_exists(obj_combat) || _terrain_id == "") return;
    combat_terrain_init();
    var _cl = combat_terrain_clamp_anchor(_case0, _slot0, _w, _h);
    array_push(obj_combat.combat_terrain_patches, {
        id: _terrain_id,
        case0: _cl.case0,
        slot0: _cl.slot0,
        w: _w,
        h: _h,
        tours: _tours,
        source: _source
    });
    var _nom = combat_terrain_nom(_terrain_id);
    combat_statut_popup(_source, _nom + " posé");
    combat_terrain_presence_tous();
}

function combat_acteur_est_type_ocean(_acteur) {
    if (!instance_exists(_acteur)) return false;
    var _types = combat_get_defender_types(_acteur);
    for (var i = 0; i < array_length(_types); i++) {
        if (_types[i] == TYPE.OCEAN) return true;
    }
    return false;
}

function combat_dresseur_talent_marin(_camp) {
    if (!instance_exists(obj_combat)) return noone;
    var _dr = (_camp == "joueur") ? obj_combat.dresseur_joueur : obj_combat.dresseur_ennemie;
    if (!instance_exists(_dr) || !instance_exists(_dr.talent)) return noone;
    if (_dr.talent.talent_id == "environnement_marin") return _dr;
    return noone;
}

function combat_talent_environnement_marin_entree(_entrant) {
    if (!instance_exists(_entrant) || _entrant.hp <= 0) return;
    if (combat_terrain_existe("environnement_marin")) return;

    var _camp = get_actor_team(_entrant);
    if (_camp == "") return;
    var _poseidon = combat_dresseur_talent_marin(_camp);
    if (!instance_exists(_poseidon)) return;
    if (!combat_acteur_est_type_ocean(_entrant)) return;

    var _slot = variable_instance_exists(_entrant, "slot_visual") ? _entrant.slot_visual : _entrant.slot;
    var _w = 2;
    var _h = 2;
    var _tours = 3;

    if (combat_camp_est_humain(_camp)) {
        if (instance_exists(obj_combat) && instance_exists(obj_combat.menu_ciblage)) {
            obj_combat.menu_ciblage.ouvrir_placement_terrain("environnement_marin", _w, _h, _tours, _poseidon);
        }
        return;
    }

    combat_terrain_placer_direct("environnement_marin", _entrant.case_, _slot, _w, _h, _tours, _poseidon);
}

function combat_terrain_modifie_degats_ocean(_attaquant, _cible, _move, _degats) {
    if (_degats <= 0 || !instance_exists(_move)) return _degats;

    var _in_zone = combat_acteur_dans_terrain_effet(_attaquant, "ocean_resist")
        || combat_acteur_dans_terrain_effet(_cible, "ocean_resist");
    if (!_in_zone) return _degats;

    if (get_type_multiplier(_move.type, TYPE.OCEAN) >= 1) return _degats;

    var _reduc = 0.2;
    var _def = combat_terrain_def("ocean");
    if (_def != undefined && variable_struct_exists(_def, "resist_reduction")) {
        _reduc = _def.resist_reduction;
    }
    return max(0, floor(_degats * (1 - _reduc)));
}

function combat_acteur_a_type(_acteur, _nom) {
    if (!instance_exists(_acteur) || !is_string(_nom) || _nom == "") return false;
    var _voulu = data_type_from_string(_nom);
    var _types = combat_get_defender_types(_acteur);
    for (var i = 0; i < array_length(_types); i++) {
        if (_types[i] == _voulu) return true;
    }
    return false;
}

function combat_terrain_type_dans(_type_enum, _liste) {
    if (!is_array(_liste)) return false;
    for (var i = 0; i < array_length(_liste); i++) {
        if (data_type_from_string(_liste[i]) == _type_enum) return true;
    }
    return false;
}

function combat_terrain_regles(_id) {
    var _def = combat_terrain_def(_id);
    if (_def == undefined || !variable_struct_exists(_def, "regles") || !is_array(_def.regles)) return [];
    return _def.regles;
}

function combat_terrain_ids_sous(_acteur) {
    var _out = [];
    if (!instance_exists(_acteur) || !instance_exists(obj_combat)) return _out;
    combat_terrain_init();
    var _pos = combat_acteur_case_slot(_acteur);
    for (var i = 0; i < array_length(obj_combat.combat_terrain_patches); i++) {
        var _p = obj_combat.combat_terrain_patches[i];
        if (combat_terrain_cell_couvre(_p, _pos.case_, _pos.slot)) array_push(_out, _p.id);
    }
    return _out;
}

function combat_terrain_regle_mult(_regle) {
    if (variable_struct_exists(_regle, "div") && is_real(_regle.div) && _regle.div != 0) return 1 / _regle.div;
    if (variable_struct_exists(_regle, "mult") && is_real(_regle.mult)) return _regle.mult;
    return 1;
}

function combat_terrain_appliquer_mult(_degats, _mult) {
    if (_mult == 1) return _degats;
    if (_mult < 1) return max(0, floor(_degats * _mult));
    return max(0, ceil(_degats * _mult));
}

/// @description Affinité après les règles de la zone sous le défenseur.
function combat_terrain_affinite(_move_type, _defender, _mult) {
    if (!instance_exists(_defender)) return _mult;
    var _ids = combat_terrain_ids_sous(_defender);
    var _i, _k, _regles, _r;
    for (var _passe = 0; _passe < 3; _passe++) {
        for (_i = 0; _i < array_length(_ids); _i++) {
            _regles = combat_terrain_regles(_ids[_i]);
            for (_k = 0; _k < array_length(_regles); _k++) {
                _r = _regles[_k];
                if (_passe == 0 && _r[$ "type"] == "immunite_types") {
                    var _si = string(_r[$ "si_type"] ?? "");
                    if (_si != "" && !combat_acteur_a_type(_defender, _si)) continue;
                    if (combat_terrain_type_dans(_move_type, _r[$ "types"])) _mult = 0;
                }
                if (_passe == 1 && _r[$ "type"] == "annule_faiblesses" && _mult > 1) {
                    var _sf = string(_r[$ "si_type"] ?? "");
                    if (_sf == "" || combat_acteur_a_type(_defender, _sf)) _mult = 1;
                }
                if (_passe == 2 && _r[$ "type"] == "annule_immunites" && _mult == 0) _mult = 1;
            }
        }
    }
    return _mult;
}

function combat_terrain_annule_immunites(_acteur) {
    var _ids = combat_terrain_ids_sous(_acteur);
    for (var i = 0; i < array_length(_ids); i++) {
        var _regles = combat_terrain_regles(_ids[i]);
        for (var k = 0; k < array_length(_regles); k++) {
            if (_regles[k][$ "type"] == "annule_immunites") return true;
        }
    }
    return false;
}

function combat_terrain_modifie_degats(_attaquant, _cible, _move, _degats) {
    _degats = combat_terrain_modifie_degats_ocean(_attaquant, _cible, _move, _degats);
    if (_degats <= 0 || !instance_exists(_move)) return _degats;
    var _ids = combat_terrain_ids_sous(_attaquant);
    var _cibles = combat_terrain_ids_sous(_cible);
    for (var c = 0; c < array_length(_cibles); c++) {
        if (!array_contains(_ids, _cibles[c])) array_push(_ids, _cibles[c]);
    }
    for (var i = 0; i < array_length(_ids); i++) {
        var _id = _ids[i];
        var _sur_att = combat_acteur_dans_terrain_id(_attaquant, _id);
        var _sur_cib = combat_acteur_dans_terrain_id(_cible, _id);
        var _regles = combat_terrain_regles(_id);
        for (var k = 0; k < array_length(_regles); k++) {
            var _r = _regles[k];
            var _typ = _r[$ "type"];
            if (_typ == "degats_type_move" && (_sur_att || _sur_cib) && combat_terrain_type_dans(_move.type, _r[$ "types"])) {
                _degats = combat_terrain_appliquer_mult(_degats, combat_terrain_regle_mult(_r));
            }
            if (_typ == "degats_attaquant_type" && _sur_att) {
                var _liste = _r[$ "types"];
                var _ok = false;
                if (is_array(_liste)) {
                    for (var t = 0; t < array_length(_liste); t++) {
                        if (combat_acteur_a_type(_attaquant, _liste[t])) { _ok = true; break; }
                    }
                }
                if (_ok) _degats = combat_terrain_appliquer_mult(_degats, combat_terrain_regle_mult(_r));
            }
        }
    }
    return max(0, _degats);
}

function combat_terrain_modifie_stat(_acteur, _stat_name, _val) {
    var _ids = combat_terrain_ids_sous(_acteur);
    for (var i = 0; i < array_length(_ids); i++) {
        var _regles = combat_terrain_regles(_ids[i]);
        for (var k = 0; k < array_length(_regles); k++) {
            var _r = _regles[k];
            if (_r[$ "type"] != "stat" || string(_r[$ "stat"] ?? "") != _stat_name) continue;
            var _si = string(_r[$ "si_type"] ?? "");
            var _sauf = string(_r[$ "sauf_type"] ?? "");
            if (_si != "" && !combat_acteur_a_type(_acteur, _si)) continue;
            if (_sauf != "" && combat_acteur_a_type(_acteur, _sauf)) continue;
            _val *= combat_terrain_regle_mult(_r);
        }
    }
    return _val;
}

function combat_terrain_presence(_acteur) {
    if (!instance_exists(_acteur) || _acteur.hp <= 0) return;
    var _ids = combat_terrain_ids_sous(_acteur);
    var _soigne = false;
    var _poison = false;
    for (var i = 0; i < array_length(_ids); i++) {
        var _regles = combat_terrain_regles(_ids[i]);
        for (var k = 0; k < array_length(_regles); k++) {
            var _typ = _regles[k][$ "type"];
            if (_typ == "soigne_poison") _soigne = true;
            if (_typ == "empoisonne") _poison = true;
        }
    }
    if (_soigne) combat_statut_remove(_acteur, "empoisonne");
    if (_poison) {
        if (combat_statut_stacks(_acteur, "empoisonne") <= 0) {
            combat_statut_apply(_acteur, "empoisonne", 2, _acteur, "Terrain");
        } else {
            combat_statut_ensure_acteur(_acteur);
            for (var j = 0; j < array_length(_acteur.combat_statuts); j++) {
                var _st = _acteur.combat_statuts[j];
                if (_st.id != "empoisonne") continue;
                if (_st.tours >= 0 && _st.tours < 2) _st.tours = 2;
            }
        }
    }
}

function combat_terrain_presence_tous() {
    if (!instance_exists(obj_combat)) return;
    var _tous = get_tous_acteurs();
    for (var i = 0; i < array_length(_tous); i++) combat_terrain_presence(_tous[i].acteur);
}

function combat_terrain_soins(_acteur) {
    if (!instance_exists(_acteur) || _acteur.hp <= 0) return;
    var _ids = combat_terrain_ids_sous(_acteur);
    var _soin = 0;
    for (var i = 0; i < array_length(_ids); i++) {
        var _regles = combat_terrain_regles(_ids[i]);
        for (var k = 0; k < array_length(_regles); k++) {
            var _r = _regles[k];
            var _typ = _r[$ "type"];
            var _si = string(_r[$ "si_type"] ?? "");
            var _sauf = string(_r[$ "sauf_type"] ?? "");
            if (_si != "" && !combat_acteur_a_type(_acteur, _si)) continue;
            if (_sauf != "" && combat_acteur_a_type(_acteur, _sauf)) continue;
            if (_typ == "fin_tour_soin_pct") _soin += ceil(_acteur.hp_max * (_r[$ "pct"] ?? 0) / 100);
            if (_typ == "fin_tour_soin_plat") _soin += (_r[$ "plat"] ?? 0);
        }
    }
    if (_soin <= 0) return;
    var _av = _acteur.hp;
    _acteur.hp = min(_acteur.hp_max, _acteur.hp + _soin);
    if (_acteur.hp > _av) combat_statut_popup(_acteur, "+" + string(_acteur.hp - _av));
}

function combat_terrain_poser_pour(_acteur) {
    if (!instance_exists(_acteur) || _acteur.hp <= 0) return;
    if (!variable_global_exists("data_terrain") || !is_struct(global.data_terrain)) return;
    var _ids = variable_struct_get_names(global.data_terrain);
    var _pos = combat_acteur_case_slot(_acteur);
    for (var i = 0; i < array_length(_ids); i++) {
        if (combat_terrain_existe(_ids[i])) continue;
        var _regles = combat_terrain_regles(_ids[i]);
        for (var k = 0; k < array_length(_regles); k++) {
            var _r = _regles[k];
            if (_r[$ "type"] != "poser_si_type") continue;
            if (!combat_acteur_a_type(_acteur, string(_r[$ "type_creature"] ?? ""))) continue;
            combat_terrain_placer_direct(_ids[i], _pos.case_, _pos.slot, _r[$ "w"] ?? 2, _r[$ "h"] ?? 2, _r[$ "tours"] ?? -1, _acteur);
            break;
        }
    }
}

function combat_terrain_poser_entrees() {
    if (!instance_exists(obj_combat)) return;
    var _tous = get_tous_acteurs();
    for (var i = 0; i < array_length(_tous); i++) combat_terrain_poser_pour(_tous[i].acteur);
}
