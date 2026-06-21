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

/// @description Charge un fichier JSON inclus dans le projet et retourne son contenu.
/// @param {string} _path Chemin relatif du fichier (ex: "data/moves.json")
/// @returns {struct|undefined} Le struct issu du JSON, ou undefined si introuvable
function data_load_json(_path) {
    var _buffer = buffer_load(_path);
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
    if (variable_global_exists("data_moves")) return;
    global.data_moves     = data_load_json("data/moves.json");
    global.data_status    = data_load_json("data/status.json");
    global.data_creatures = data_load_json("data/creatures.json");
    global.data_dresseurs = data_load_json("data/dresseurs.json");
    global.data_talents   = data_load_json("data/talents.json");
    global.data_combats   = data_load_json("data/combats.json");
    global.data_zones        = data_load_json("data/zones.json");
    global.data_dialogues    = data_load_json("data/dialogues.json");
    global.data_cinematiques = data_load_json("data/cinematiques.json");
    global.data_terrain      = data_load_json("data/terrain.json");
    global.data_types        = data_load_json("data/types.json");
    if (!variable_global_exists("ow_equipe")) global.ow_equipe = [];
    if (!variable_global_exists("ow_dresseur")) global.ow_dresseur = "dresseur_test";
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

/// @description Lit un tableau de types depuis le JSON (types[] ou type legacy).
function data_types_from_json(_data) {
    var _arr = [];
    if (variable_struct_exists(_data, "types") && is_array(_data.types)) {
        for (var i = 0; i < array_length(_data.types); i++) {
            array_push(_arr, data_type_from_string(_data.types[i]));
        }
    } else if (variable_struct_exists(_data, "type")) {
        array_push(_arr, data_type_from_string(_data.type));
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
    _move.nom         = _data.nom;
    _move.description = _data.description;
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
    if (variable_struct_exists(_data, "effets_dispel")) _move.effets_dispel = _data.effets_dispel;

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
    _inst.name        = _data.nom;
    _inst.description = _data.description;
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
