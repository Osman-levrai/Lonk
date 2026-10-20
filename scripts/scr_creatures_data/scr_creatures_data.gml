// ============================================================
// scr_creatures_data — Base de données du jeu (data-driven)
//
// Les créatures, attaques et dresseurs sont définis dans des
// fichiers JSON éditables sans toucher au code :
//   datafiles/data/creatures.json
//   datafiles/data/moves.json
//   datafiles/data/dresseurs.json
//
// Ce script charge ces données et fournit des "factories" pour
// créer les instances de jeu correspondantes.
// ============================================================

/// @description Dossier source des données. En lancement depuis l'IDE (Run/Debug), si le sandbox
/// est désactivé, on lit directement `datafiles/` du projet : l'engine écrit là et F5 recharge
/// sans recompiler. Sinon (build exporté, sandbox actif) : fichiers inclus. Voir docs/14-effets.md §Rechargement.
function data_source_dir() {
    static _dir = undefined;
    if (_dir != undefined) return _dir;
    _dir = "";
    if (GM_build_type == "run") {
        var _proj = filename_dir(GM_project_filename) + "/datafiles/";
        if (file_exists(_proj + "data/moves.json")) _dir = _proj;
    }
    show_debug_message("[DATA] Source : " + (_dir == "" ? "fichiers inclus" : _dir));
    return _dir;
}

/// @description Charge un fichier JSON inclus dans le projet et retourne son contenu.
/// @param {string} _path Chemin relatif du fichier (ex: "data/moves.json")
/// @returns {struct|undefined} Le struct issu du JSON, ou undefined si introuvable
function data_load_json(_path) {
    var _src = data_source_dir();
    var _buffer = -1;
    if (_src != "" && file_exists(_src + _path)) _buffer = buffer_load(_src + _path);
    if (_buffer == -1) _buffer = buffer_load(_path);
    if (_buffer == -1) {
        show_debug_message("[DATA] Fichier introuvable : " + _path);
        return undefined;
    }
    var _texte = buffer_read(_buffer, buffer_text);
    buffer_delete(_buffer);

    var _resultat = undefined;
    try {
        _resultat = json_parse(_texte);
    } catch (_e) {
        show_debug_message("[DATA] JSON invalide dans " + _path + " : " + string(_e));
    }
    return _resultat;
}

/// @description Charge toutes les bases de données du jeu (une seule fois).
/// @returns {undefined}
function data_init() {
    if (variable_global_exists("data_loaded") && global.data_loaded) return;
    global.data_loaded = true;
    global.data_moves     = data_load_json("data/moves.json");
    global.data_status    = data_load_json("data/status.json");
    global.data_creatures = data_load_json("data/creatures.json");
    global.data_dresseurs = data_load_json("data/dresseurs.json");
    global.data_talents   = data_load_json("data/talents.json");
    global.data_combats   = data_load_json("data/combats.json");
    global.data_zones        = data_load_json("data/zones.json");
    global.data_dialogues    = data_load_json("data/dialogues.json");
    global.data_cinematiques = data_load_json("data/cinematiques.json");
    global.data_acteurs      = data_load_json("data/acteurs.json");
    global.data_terrain      = data_load_json("data/terrain.json");
    global.data_types        = data_load_json("data/types.json");
    global.data_regles           = data_load_json("data/regles.json") ?? {};
    global.data_effects_registry = data_load_json("data/effects_registry.json") ?? {};
    global.data_scenarios        = data_load_json("data/scenarios.json") ?? {};
    global.data_aventure         = data_load_json("data/aventure.json") ?? {};
    if (!variable_global_exists("ow_equipe")) global.ow_equipe = [];
    if (!variable_global_exists("ow_dresseur")) global.ow_dresseur = "dresseur_test";
    data_validate();
}

/// @description Relit tous les JSON (F5). Les instances déjà créées (créatures, moves en combat)
/// gardent leurs valeurs : relancer le combat / scénario pour tout appliquer.
function data_reload() {
    global.data_loaded = false;
    data_init();
    var _n = array_length(global.data_validation);
    var _msg = "Données rechargées" + (_n > 0 ? " — " + string(_n) + " problème(s), voir sortie" : "");
    data_toast(_msg);
    show_debug_message("[DATA] " + _msg);
}

function data_reload_handle_input() {
    if (keyboard_check_pressed(vk_f5)) data_reload();
}

function data_toast(_texte) {
    global.data_toast_texte = string(_texte);
    global.data_toast_timer = 150;
}

/// @description Affiche le toast data (à appeler dans un Draw GUI).
function data_toast_draw() {
    if (!variable_global_exists("data_toast_timer") || global.data_toast_timer <= 0) return;
    global.data_toast_timer--;
    var _a = min(1, global.data_toast_timer / 30);
    var _w = display_get_gui_width();
    draw_set_alpha(0.85 * _a);
    draw_set_color(c_black);
    var _tw = string_width(global.data_toast_texte) + 24;
    draw_rectangle(_w * 0.5 - _tw * 0.5, 8, _w * 0.5 + _tw * 0.5, 36, false);
    draw_set_alpha(_a);
    draw_set_color(c_yellow);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_text(_w * 0.5, 22, global.data_toast_texte);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_alpha(1);
    draw_set_color(c_white);
}

/// @description Lit une règle dans regles.json par chemin pointé ("lien.depart").
function regle_get(_chemin, _defaut) {
    data_init();
    var _cur = global.data_regles;
    var _parts = string_split(_chemin, ".");
    for (var i = 0; i < array_length(_parts); i++) {
        if (!is_struct(_cur) || !variable_struct_exists(_cur, _parts[i])) return _defaut;
        _cur = _cur[$ _parts[i]];
    }
    return _cur ?? _defaut;
}

/// @description Vérifie les références croisées des JSON. Résultat dans global.data_validation
/// (tableau de chaînes) et sortie debug. N'arrête jamais le jeu.
function data_validate() {
    global.data_validation = [];
    var _err = global.data_validation;

    var _check_moves = function(_err, _owner, _list) {
        if (!is_array(_list) || !is_struct(global.data_moves)) return;
        for (var i = 0; i < array_length(_list); i++) {
            if (!variable_struct_exists(global.data_moves, _list[i])) {
                array_push(_err, _owner + " : move inconnu « " + string(_list[i]) + " »");
            }
        }
    };

    if (is_struct(global.data_creatures)) {
        var _ck = variable_struct_get_names(global.data_creatures);
        for (var i = 0; i < array_length(_ck); i++) {
            var _c = global.data_creatures[$ _ck[i]];
            if (!is_struct(_c)) continue;
            _check_moves(_err, "creatures." + _ck[i], _c[$ "moves"]);
            var _tal = _c[$ "talent"];
            if (is_string(_tal) && _tal != "" && _tal != "none" && is_struct(global.data_talents) && !variable_struct_exists(global.data_talents, _tal)) {
                array_push(_err, "creatures." + _ck[i] + " : talent inconnu « " + _tal + " »");
            }
            var _evo = _c[$ "evolution"];
            if (is_struct(_evo) && string(_evo[$ "methode"] ?? "") == "niveau") {
                var _vers = string(_evo[$ "vers"] ?? "");
                if (_vers != "" && !variable_struct_exists(global.data_creatures, _vers)) {
                    array_push(_err, "creatures." + _ck[i] + " : évolution vers une créature inconnue « " + _vers + " »");
                }
            }
        }
    }

    if (is_struct(global.data_dresseurs)) {
        var _dk = variable_struct_get_names(global.data_dresseurs);
        for (var i = 0; i < array_length(_dk); i++) {
            var _eq = global.data_dresseurs[$ _dk[i]][$ "equipe"];
            if (!is_array(_eq)) continue;
            for (var j = 0; j < array_length(_eq); j++) {
                var _cid = is_struct(_eq[j]) ? (_eq[j][$ "creature"] ?? _eq[j][$ "id"]) : _eq[j];
                if (is_string(_cid) && _cid != "" && !variable_struct_exists(global.data_creatures, _cid)) {
                    array_push(_err, "dresseurs." + _dk[i] + " : créature inconnue « " + _cid + " »");
                }
            }
        }
    }

    var _check_effets = function(_err, _owner, _effets) {
        if (!is_array(_effets)) return;
        for (var i = 0; i < array_length(_effets); i++) {
            if (!effects_is_dsl(_effets[i])) continue;
            var _pb = effects_validate_entry(_effets[i]);
            for (var k = 0; k < array_length(_pb); k++) array_push(_err, _owner + "[" + string(i) + "] : " + _pb[k]);
        }
    };

    if (is_struct(global.data_talents)) {
        var _tk = variable_struct_get_names(global.data_talents);
        for (var i = 0; i < array_length(_tk); i++) {
            _check_effets(_err, "talents." + _tk[i], global.data_talents[$ _tk[i]][$ "effets"]);
        }
    }
    if (is_struct(global.data_moves)) {
        var _mk = variable_struct_get_names(global.data_moves);
        for (var i = 0; i < array_length(_mk); i++) {
            _check_effets(_err, "moves." + _mk[i], global.data_moves[$ _mk[i]][$ "effets"]);
        }
    }

    if (is_struct(global.data_scenarios)) {
        var _sk = variable_struct_get_names(global.data_scenarios);
        for (var i = 0; i < array_length(_sk); i++) {
            var _s = global.data_scenarios[$ _sk[i]];
            var _camps = ["joueur", "ennemi"];
            for (var c = 0; c < 2; c++) {
                var _camp = _s[$ _camps[c]];
                if (!is_struct(_camp)) continue;
                var _eq = _camp[$ "equipe"];
                if (!is_array(_eq)) continue;
                for (var j = 0; j < array_length(_eq); j++) {
                    if (_eq[j] == "") continue;
                    if (!variable_struct_exists(global.data_creatures, _eq[j])) {
                        array_push(_err, "scenarios." + _sk[i] + "." + _camps[c] + " : créature inconnue « " + string(_eq[j]) + " »");
                    }
                }
            }
        }
    }

    if (is_struct(global.data_aventure) && variable_struct_exists(global.data_aventure, "registre") && is_array(global.data_aventure.registre)) {
        var _av = global.data_aventure.registre;
        for (var i = 0; i < array_length(_av); i++) {
            if (_av[i] == "") continue;
            if (!variable_struct_exists(global.data_creatures, _av[i])) {
                array_push(_err, "aventure.registre : créature inconnue « " + string(_av[i]) + " »");
            }
        }
    }

    for (var i = 0; i < array_length(_err); i++) show_debug_message("[VALIDATION] " + _err[i]);
}

/// @description Convertit un nom de type JSON (ex: "OCEAN") vers l'enum TYPE.
/// @param {string} _str Nom du type en majuscules
/// @returns {real} Valeur de l'enum TYPE (TYPE.NOTHING si inconnu)
function data_type_from_string(_str) {
    static _lookup = undefined;
    if (_lookup == undefined) {
        _lookup = {
            ENFER:      TYPE.ENFER,
            ZODIAQUE:   TYPE.ZODIAQUE,
            CELESTE:    TYPE.CELESTE,
            TENEBRES:   TYPE.TENEBRES,
            HEROIQUE:   TYPE.HEROIQUE,
            CHAOS:      TYPE.CHAOS,
            OCEAN:      TYPE.OCEAN,
            MAUDIT:     TYPE.MAUDIT,
            ARCANE:     TYPE.ARCANE,
            SYLVESTRE:  TYPE.SYLVESTRE,
            TELLURIQUE: TYPE.TELLURIQUE,
            BRASIER:    TYPE.BRASIER
        };
    }
    if (variable_struct_exists(_lookup, _str)) return _lookup[$ _str];
    show_debug_message("[DATA] Type inconnu : " + string(_str));
    return TYPE.NOTHING;
}

/// @description Libellé affichage des types ("OCEAN / HEROIQUE") depuis données JSON créature/dresseur.
function data_creature_types_label(_data) {
    if (!is_struct(_data)) return "";
    if (variable_struct_exists(_data, "types") && is_array(_data.types)) {
        var _n = array_length(_data.types);
        if (_n <= 0) return "";
        var _out = string(_data.types[0]);
        for (var i = 1; i < _n; i++) {
            _out += " / " + string(_data.types[i]);
        }
        return _out;
    }
    if (variable_struct_exists(_data, "type")) {
        if (is_string(_data.type) && _data.type != "") return _data.type;
        if (is_array(_data.type) && array_length(_data.type) > 0) {
            var _out2 = string(_data.type[0]);
            for (var j = 1; j < array_length(_data.type); j++) {
                _out2 += " / " + string(_data.type[j]);
            }
            return _out2;
        }
    }
    return "";
}

/// @description Corps texte fiche : les 6 stats sur des lignes distinctes.
function data_fiche_format_stats_body(_stats) {
    if (!is_struct(_stats)) return "";
    var _rows = [
        ["PV", "hp"],
        ["Attaque", "attaque"],
        ["Défense", "defense"],
        ["Att. spé.", "attaque_spe"],
        ["Déf. spé.", "defense_spe"],
        ["Vitesse", "vitesse"]
    ];
    var _lines = "";
    for (var i = 0; i < array_length(_rows); i++) {
        var _label = _rows[i][0];
        var _key = _rows[i][1];
        var _val = variable_struct_exists(_stats, _key) ? string(_stats[$ _key]) : "—";
        if (_lines != "") _lines += "\n";
        _lines += _label + " : " + _val;
    }
    return _lines;
}

/// @description Lit un tableau de types depuis le JSON (types[] ou type legacy).
function data_types_from_json(_data) {
    var _arr = [];
    if (variable_struct_exists(_data, "types") && is_array(_data.types)) {
        for (var i = 0; i < array_length(_data.types); i++) {
            array_push(_arr, data_type_from_string(_data.types[i]));
        }
    } else if (variable_struct_exists(_data, "type")) {
        if (is_array(_data.type)) {
            for (var j = 0; j < array_length(_data.type); j++) {
                array_push(_arr, data_type_from_string(_data.type[j]));
            }
        } else {
            array_push(_arr, data_type_from_string(_data.type));
        }
    }
    if (array_length(_arr) == 0) array_push(_arr, TYPE.NOTHING);
    return _arr;
}

/// @description Convertit une catégorie JSON (ex: "PHYSIQUE") vers l'enum TYPE_MOOV.
/// @param {string} _str Nom de la catégorie en majuscules
/// @returns {real} Valeur de l'enum TYPE_MOOV (TYPE_MOOV.NOTHING si inconnue)
function data_categorie_from_string(_str) {
    switch (_str) {
        case "PHYSIQUE":     return TYPE_MOOV.PHYSIQUE;
        case "SPECIAL":      return TYPE_MOOV.SPECIAL;
        case "NON_OFFENSIF": return TYPE_MOOV.NON_OFFENSIF;
        case "STATS":        return TYPE_MOOV.NON_OFFENSIF;
        case "TERRAIN":      return TYPE_MOOV.TERRAIN;
    }
    show_debug_message("[DATA] Catégorie inconnue : " + string(_str));
    return TYPE_MOOV.NOTHING;
}

/// @description Résout un nom de sprite JSON vers son index d'asset.
/// @param {string} _nom Nom du sprite (ex: "spr_sandbag_idle_sd")
/// @returns {Asset.GMSprite} L'index du sprite, ou -1 si introuvable
function data_sprite_from_string(_nom) {
    var _spr = asset_get_index(_nom);
    if (_spr == -1) show_debug_message("[DATA] Sprite introuvable : " + string(_nom));
    return _spr;
}

/// @description Crée une instance d'attaque (move) à partir de son id dans moves.json.
/// @param {string} _move_id Id de l'attaque (ex: "charge")
/// @param {string} _layer Layer de création (défaut "Instances")
/// @returns {Id.Instance} L'instance obj_creature_moov configurée, ou noone si id inconnu
function move_create(_move_id, _layer = "Instances") {
    data_init();
    if (!variable_struct_exists(global.data_moves, _move_id)) {
        show_debug_message("[DATA] Move inconnu : " + string(_move_id));
        return noone;
    }
    var _data = global.data_moves[$ _move_id];
    var _move = instance_create_layer(0, 0, _layer, obj_creature_moov);

    _move.move_id     = _move_id;
    var _nom_mv = { fr: "", eng: "", jap: "" };
    var _desc_mv = { fr: "", eng: "", jap: "" };
    if (is_struct(_data.nom)) {
        if (variable_struct_exists(_data.nom, "fr")) _nom_mv.fr = string(_data.nom.fr);
        if (variable_struct_exists(_data.nom, "eng")) _nom_mv.eng = string(_data.nom.eng);
        if (variable_struct_exists(_data.nom, "jap")) _nom_mv.jap = string(_data.nom.jap);
    } else if (is_string(_data.nom)) {
        _nom_mv.fr = _data.nom;
    }
    if (is_struct(_data.description)) {
        if (variable_struct_exists(_data.description, "fr")) _desc_mv.fr = string(_data.description.fr);
        if (variable_struct_exists(_data.description, "eng")) _desc_mv.eng = string(_data.description.eng);
        if (variable_struct_exists(_data.description, "jap")) _desc_mv.jap = string(_data.description.jap);
    } else if (is_string(_data.description)) {
        _desc_mv.fr = _data.description;
    }
    _move.nom = _nom_mv;
    _move.description = _desc_mv;
    _move.type        = data_type_from_string(_data.type);
    _move.categorie   = data_categorie_from_string(_data.categorie);
    _move.attaque     = _data.attaque;
    _move.pp_max      = _data.pp_max;
    _move.priorite    = _data.priorite;
    _move.range       = _data.range;
    if (variable_struct_exists(_data, "radius"))    _move.radius    = _data.radius;
    if (variable_struct_exists(_data, "effect_id") && _data.effect_id != "") {
        _move.effect_id = _data.effect_id;
    }

    _move.effets_stats        = [];
    _move.effets_statuts      = [];
    _move.effets_self_stats   = [];
    _move.effets_self_statuts = [];
    _move.effets_triggers     = [];
    if (variable_struct_exists(_data, "effets_stats") && is_array(_data.effets_stats)) {
        for (var _si = 0; _si < array_length(_data.effets_stats); _si++) {
            array_push(_move.effets_stats, _data.effets_stats[_si]);
        }
    }
    if (variable_struct_exists(_data, "effets_statuts") && is_array(_data.effets_statuts)) {
        for (var _ti = 0; _ti < array_length(_data.effets_statuts); _ti++) {
            array_push(_move.effets_statuts, _data.effets_statuts[_ti]);
        }
    }
    if (variable_struct_exists(_data, "effets_self_stats") && is_array(_data.effets_self_stats)) {
        for (var _ssi = 0; _ssi < array_length(_data.effets_self_stats); _ssi++) {
            array_push(_move.effets_self_stats, _data.effets_self_stats[_ssi]);
        }
    }
    if (variable_struct_exists(_data, "effets_self_statuts") && is_array(_data.effets_self_statuts)) {
        for (var _sti = 0; _sti < array_length(_data.effets_self_statuts); _sti++) {
            array_push(_move.effets_self_statuts, _data.effets_self_statuts[_sti]);
        }
    }
    if (variable_struct_exists(_data, "effets_triggers") && is_array(_data.effets_triggers)) {
        for (var _tri = 0; _tri < array_length(_data.effets_triggers); _tri++) {
            array_push(_move.effets_triggers, json_parse(json_stringify(_data.effets_triggers[_tri])));
        }
    }

    if (variable_struct_exists(_data, "terrain") && is_struct(_data.terrain)) {
        if (variable_struct_exists(_data.terrain, "id")) _move.terrain_id = _data.terrain.id;
        _move.terrain_w = variable_struct_exists(_data.terrain, "w") ? _data.terrain.w : 1;
        _move.terrain_h = variable_struct_exists(_data.terrain, "h") ? _data.terrain.h : 1;
        _move.terrain_tours = variable_struct_exists(_data.terrain, "tours") ? _data.terrain.tours : 3;
    }
    if (variable_struct_exists(_data, "terrain_id")) _move.terrain_id = _data.terrain_id;
    if (variable_struct_exists(_data, "terrain_w")) _move.terrain_w = _data.terrain_w;
    if (variable_struct_exists(_data, "terrain_h")) _move.terrain_h = _data.terrain_h;
    if (variable_struct_exists(_data, "terrain_tours")) _move.terrain_tours = _data.terrain_tours;
    if (variable_struct_exists(_data, "vampirisme_pct")) _move.vampirisme_pct = _data.vampirisme_pct;
    if (variable_struct_exists(_data, "contre") && is_struct(_data.contre)) {
        _move.contre = json_parse(json_stringify(_data.contre));
    }
    if (variable_struct_exists(_data, "forcage") && is_struct(_data.forcage)) {
        _move.forcage = json_parse(json_stringify(_data.forcage));
    }
    if (variable_struct_exists(_data, "effets_dispel")) _move.effets_dispel = _data.effets_dispel;
    _move.effets = (variable_struct_exists(_data, "effets") && is_array(_data.effets)) ? _data.effets : [];

    var _legacy_stats = [
        ["boost_attaque",     "luck_b_attaque",     "attaque"],
        ["boost_defense",     "luck_b_defense",     "defense"],
        ["boost_attaque_spe", "luck_b_attaque_spe", "attaque_spe"],
        ["boost_defense_spe", "luck_b_defense_spe", "defense_spe"],
        ["boost_vitesse",     "luck_b_vitesse",     "vitesse"]
    ];
    for (var _li = 0; _li < array_length(_legacy_stats); _li++) {
        var _bk = _legacy_stats[_li][0];
        var _lk = _legacy_stats[_li][1];
        var _sn = _legacy_stats[_li][2];
        if (variable_struct_exists(_data, _bk)) {
            variable_instance_set(_move, _bk, _data[$ _bk]);
        }
        if (variable_struct_exists(_data, _lk)) {
            variable_instance_set(_move, _lk, _data[$ _lk]);
        }
    }

    return _move;
}

/// @description Applique les données communes (stats, sprite, moves...) à un acteur de combat.
/// @param {Id.Instance} _inst Instance cible (obj_creature ou obj_dresseur)
/// @param {struct} _data Données JSON de l'acteur
/// @param {string} _id Id de l'acteur dans la base
/// @param {string} _layer Layer pour la création des moves
/// @returns {undefined}
function __data_appliquer_acteur(_inst, _data, _id, _layer) {
    _inst.data_id     = _id;
    var _nom_act = { fr: "", eng: "", jap: "" };
    var _desc_act = { fr: "", eng: "", jap: "" };
    if (is_struct(_data.nom)) {
        if (variable_struct_exists(_data.nom, "fr")) _nom_act.fr = string(_data.nom.fr);
        if (variable_struct_exists(_data.nom, "eng")) _nom_act.eng = string(_data.nom.eng);
        if (variable_struct_exists(_data.nom, "jap")) _nom_act.jap = string(_data.nom.jap);
    } else if (is_string(_data.nom)) {
        _nom_act.fr = _data.nom;
    }
    if (is_struct(_data.description)) {
        if (variable_struct_exists(_data.description, "fr")) _desc_act.fr = string(_data.description.fr);
        if (variable_struct_exists(_data.description, "eng")) _desc_act.eng = string(_data.description.eng);
        if (variable_struct_exists(_data.description, "jap")) _desc_act.jap = string(_data.description.jap);
    } else if (is_string(_data.description)) {
        _desc_act.fr = _data.description;
    }
    _inst.name = _nom_act;
    _inst.description = _desc_act;
    _inst.types       = data_types_from_json(_data);
    _inst.type        = _inst.types[0];

    var _spr = data_sprite_from_string(_data.sprite);
    if (_spr != -1) _inst.sprite_index = _spr;
    if (variable_struct_exists(_data, "scale")) {
        _inst.image_xscale = _data.scale;
        _inst.image_yscale = _data.scale;
    }

    var _stats = _data.stats;
    _inst.hp          = _stats.hp;
    _inst.hp_max      = _stats.hp;
    _inst.attaque     = _stats.attaque;
    _inst.defense     = _stats.defense;
    _inst.attaque_spe = _stats.attaque_spe;
    _inst.defense_spe = _stats.defense_spe;
    _inst.vitesse     = _stats.vitesse;

    _inst.combat_statuts = [];

    _inst.combat_sprite_idle = -1;
    _inst.combat_sprite_idle_saved = false;
    _inst.combat_hurt_active = false;
    _inst.combat_hurt_timer = 0;
    _inst.combat_hurt_return_spr = -1;
    _inst.combat_hurt_return_sub = 0;
    _inst.combat_tb_only = true;
    _inst.x = -10000;
    _inst.y = -10000;

    _inst.move_pool_act = [];
    for (var i = 0; i < array_length(_data.moves); i++) {
        var _move = move_create(_data.moves[i], _layer);
        if (_move != noone) array_push(_inst.move_pool_act, _move);
    }

    if (variable_struct_exists(_data, "taux_capture")) _inst.taux_capture = _data.taux_capture;

    _inst.talent = talent_create(_data.talent, _inst, _layer);
    progression_init_creature(_inst, _data);
}

/// @description Crée une créature à partir de son id dans creatures.json.
/// @param {string} _creature_id Id de la créature (ex: "zouglou")
/// @param {real} _x Position x
/// @param {real} _y Position y
/// @param {string} _layer Layer de création (défaut "Instances")
/// @returns {Id.Instance} L'instance obj_creature configurée, ou noone si id inconnu
function creature_create(_creature_id, _x = 0, _y = 0, _layer = "Instances") {
    data_init();
    if (!variable_struct_exists(global.data_creatures, _creature_id)) {
        show_debug_message("[DATA] Créature inconnue : " + string(_creature_id));
        return noone;
    }
    var _data = global.data_creatures[$ _creature_id];
    var _creature = instance_create_layer(_x, _y, _layer, obj_creature);
    __data_appliquer_acteur(_creature, _data, _creature_id, _layer);
    return _creature;
}

/// @description Crée un dresseur à partir de son id dans dresseurs.json.
/// @param {string} _dresseur_id Id du dresseur (ex: "dresseur_test")
/// @param {real} _x Position x
/// @param {real} _y Position y
/// @param {string} _layer Layer de création (défaut "Instances")
/// @returns {Id.Instance} L'instance obj_dresseur configurée, ou noone si id inconnu
function dresseur_create(_dresseur_id, _x = 0, _y = 0, _layer = "Instances") {
    data_init();
    if (!variable_struct_exists(global.data_dresseurs, _dresseur_id)) {
        show_debug_message("[DATA] Dresseur inconnu : " + string(_dresseur_id));
        return noone;
    }
    var _data = global.data_dresseurs[$ _dresseur_id];
    var _dresseur = instance_create_layer(_x, _y, _layer, obj_dresseur);
    __data_appliquer_acteur(_dresseur, _data, _dresseur_id, _layer);
    return _dresseur;
}

// NOTE : talent_create() vit désormais dans scr_talents (moteur de talents data-driven).
