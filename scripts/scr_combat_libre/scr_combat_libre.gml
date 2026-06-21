// ============================================================
// scr_combat_libre — configuration libre des combats TB
// ============================================================

/// @description Valeurs par défaut pour un combat libre.
function combat_libre_defaults() {
    return {
        joueur: {
            dresseur: "dresseur_test",
            equipe: ["zouglou", "basilic", ""]
        },
        ennemi: {
            dresseur: "hades",
            equipe: ["octolus", "pegase", ""]
        },
        mode: "p1_ia",
        ia_type: "aleatoire",
        camp_humain: "joueur"
    };
}

/// @description Réinitialise la config globale (avant le menu libre).
function combat_libre_reset() {
    global.combat_libre = combat_libre_defaults();
}

/// @description Liste triée des ids valides (creatures ou dresseurs).
function combat_libre_liste_ids(_type) {
    data_init();
    var _src = (_type == "dresseur") ? global.data_dresseurs : global.data_creatures;
    if (!is_struct(_src)) return [];

    var _raw = variable_struct_get_names(_src);
    var _out = [];
    for (var i = 0; i < array_length(_raw); i++) {
        var _id = _raw[i];
        if (!is_string(_id) || string_length(_id) < 2) continue;
        array_push(_out, _id);
    }
    array_sort(_out, true);
    return _out;
}

/// @description Nom localisé d'une entrée data.
function combat_libre_nom(_type, _id) {
    if (_id == "" || !is_string(_id)) return "—";
    data_init();
    var _src = (_type == "dresseur") ? global.data_dresseurs : global.data_creatures;
    if (!is_struct(_src) || !variable_struct_exists(_src, _id)) return _id;
    var _def = _src[$ _id];
    if (variable_struct_exists(_def, "nom") && is_struct(_def.nom)) {
        return variable_struct_get(_def.nom, global.langue) ?? _id;
    }
    return _id;
}

/// @description Type élémentaire affiché sous le nom (créatures).
function combat_libre_type_aff(_id) {
    if (_id == "" || !is_string(_id)) return "";
    data_init();
    if (!variable_struct_exists(global.data_creatures, _id)) return "";
    var _def = global.data_creatures[$ _id];
    return variable_struct_exists(_def, "type") ? string(_def.type) : "";
}

/// @description Sprite de prévisualisation (créature ou dresseur).
function combat_libre_sprite(_type, _id) {
    if (_id == "" || !is_string(_id)) return -1;
    data_init();
    var _src = (_type == "dresseur") ? global.data_dresseurs : global.data_creatures;
    if (!is_struct(_src) || !variable_struct_exists(_src, _id)) return -1;
    var _def = _src[$ _id];
    if (!variable_struct_exists(_def, "sprite")) return -1;
    return asset_get_index(string(_def.sprite));
}

/// @description Applique mode + IA + camp humain aux globals consommés par obj_combat.
function combat_libre_appliquer_mode(_cfg) {
    global.combat_ia_type = _cfg.ia_type;

    if (_cfg.mode == "p1_p2") {
        global.combat_pvp = true;
        global.combat_camp_humain = "";
        global.combat_ia_joueur = false;
        global.combat_ia_ennemi = false;
        return;
    }

    global.combat_pvp = false;
    global.combat_camp_humain = _cfg.camp_humain;
    var _camp_ia = (_cfg.camp_humain == "joueur") ? "ennemi" : "joueur";
    global.combat_ia_joueur = (_camp_ia == "joueur");
    global.combat_ia_ennemi = (_camp_ia == "ennemi");
}

/// @description Construit un combat depuis global.combat_libre.
function combat_construire_libre(_layer = "Instances") {
    data_init();
    var _cfg = global.combat_libre;
    combat_libre_appliquer_mode(_cfg);

    var _eq_j = instance_create_layer(0, 0, _layer, obj_equipe);
    for (var i = 0; i < array_length(_cfg.joueur.equipe); i++) {
        __combat_equipe_ajouter_creature(_eq_j, _cfg.joueur.equipe[i], _layer);
    }
    var _dr_j = noone;
    if (_cfg.joueur.dresseur != "") {
        _dr_j = dresseur_create(_cfg.joueur.dresseur, 200, 0, _layer);
    }
    if (!instance_exists(_dr_j)) {
        _dr_j = dresseur_create("dresseur_test", 200, 0, _layer);
    }

    var _eq_e = instance_create_layer(0, 0, _layer, obj_equipe);
    for (var j = 0; j < array_length(_cfg.ennemi.equipe); j++) {
        __combat_equipe_ajouter_creature(_eq_e, _cfg.ennemi.equipe[j], _layer);
    }
    var _dr_e = noone;
    if (_cfg.ennemi.dresseur != "") {
        _dr_e = dresseur_create(_cfg.ennemi.dresseur, 600, 0, _layer);
    }
    if (!instance_exists(_dr_e) && array_length(_eq_e.creatures) == 0) {
        show_debug_message("[COMBAT LIBRE] Camp ennemi vide");
        return undefined;
    }
    if (!instance_exists(_dr_j) && array_length(_eq_j.creatures) == 0) {
        show_debug_message("[COMBAT LIBRE] Camp joueur vide");
        return undefined;
    }

    return {
        type             : "dresseur",
        equipe_joueur    : _eq_j,
        equipe_ennemi    : _eq_e,
        dresseur_joueur  : _dr_j,
        dresseur_ennemie : _dr_e
    };
}

/// @description Libellés des modes et types d'IA (menu).
function combat_libre_libelle_mode(_mode) {
    switch (_mode) {
        case "p1_ia":  return { fr: "P1 vs IA", eng: "P1 vs AI", jap: "P1 vs AI" };
        case "ia_p1":  return { fr: "IA vs P1", eng: "AI vs P1", jap: "AI vs P1" };
        case "p1_p2":  return { fr: "P1 vs P2", eng: "P1 vs P2", jap: "P1 vs P2" };
    }
    return { fr: "?", eng: "?", jap: "?" };
}

function combat_libre_libelle_ia(_type) {
    switch (_type) {
        case "aleatoire":  return { fr: "IA aléatoire", eng: "Random AI", jap: "ランダムAI" };
        case "agressive":  return { fr: "IA agressive", eng: "Aggressive AI", jap: "攻撃的AI" };
        case "defensive":  return { fr: "IA défensive", eng: "Defensive AI", jap: "防御的AI" };
    }
    return { fr: "?", eng: "?", jap: "?" };
}

function combat_libre_libelle_camp(_camp) {
    switch (_camp) {
        case "joueur": return { fr: "Gauche (Joueur)", eng: "Left (Player)", jap: "左（プレイヤー）" };
        case "ennemi": return { fr: "Droite (Ennemi)", eng: "Right (Enemy)", jap: "右（敵）" };
    }
    return { fr: "?", eng: "?", jap: "?" };
}

function combat_libre_camp_humain_pour_mode(_mode) {
    switch (_mode) {
        case "ia_p1": return "ennemi";
        case "p1_ia": return "joueur";
    }
    return "joueur";
}
