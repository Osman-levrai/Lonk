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
        difficulte: "normal",
        camp_humain: "joueur",
        preset: "custom",
        test: {
            preset: "custom",
            ordre_equipes: "statique",
            debug_combat: true,
            graphismes: {
                vfx_anim: true,
                camera_zoom: true,
                terrain_visuel: true
            },
            mecaniques: {
                talents: true,
                statuts: true,
                terrain: true,
                triggers: true,
                types: true,
                deplacement: true,
                capture: true,
                priorite_report_vitesse: false,
                points_action: true,
                read: true,
                points_action_partages: false
            }
        }
    };
}

function combat_libre_texte_data(_champ) {
    if (!is_struct(_champ)) return is_string(_champ) ? _champ : "";
    if (variable_struct_exists(_champ, global.langue)) return string(_champ[$ global.langue]);
    return "";
}

/// @description Applique preset d'équipes (menu debug).
function combat_libre_appliquer_preset(_preset_id) {
    var _base = combat_libre_defaults();
    switch (_preset_id) {
        case "pokemon":
            global.combat_libre.joueur = _base.joueur;
            global.combat_libre.ennemi = _base.ennemi;
            global.combat_libre.preset = "pokemon";
            global.combat_libre.test.preset = "pokemon";
            break;
        case "dynamique":
            global.combat_libre.joueur = _base.joueur;
            global.combat_libre.ennemi = _base.ennemi;
            combat_libre_trier_camp_vitesse("joueur");
            combat_libre_trier_camp_vitesse("ennemi");
            global.combat_libre.preset = "dynamique";
            global.combat_libre.test.preset = "dynamique";
            global.combat_libre.test.ordre_equipes = "dynamique";
            if (!variable_struct_exists(global.combat_libre.test, "mecaniques")) {
                global.combat_libre.test.mecaniques = {};
            }
            global.combat_libre.test.mecaniques.priorite_report_vitesse = true;
            break;
        default:
            global.combat_libre.preset = "custom";
            global.combat_libre.test.preset = "custom";
            break;
    }
}

/// @description Mode tri priorité/vitesse à resolve_turn — voir docs/09-combat-ordre-dynamique.md
function combat_ordre_dynamique_active() {
    return variable_global_exists("combat_ordre_dynamique") && global.combat_ordre_dynamique;
}

function combat_libre_dresseur_vitesse(_dresseur_id) {
    if (_dresseur_id == "" || !is_string(_dresseur_id)) return 0;
    data_init();
    if (!variable_struct_exists(global.data_dresseurs, _dresseur_id)) return 0;
    var _d = global.data_dresseurs[$ _dresseur_id];
    if (variable_struct_exists(_d, "stats") && is_struct(_d.stats) && variable_struct_exists(_d.stats, "vitesse")) {
        return real(_d.stats.vitesse);
    }
    return 0;
}

function combat_libre_creature_vitesse(_creature_id) {
    if (_creature_id == "" || !is_string(_creature_id)) return -1;
    data_init();
    if (!variable_struct_exists(global.data_creatures, _creature_id)) return 0;
    var _c = global.data_creatures[$ _creature_id];
    if (variable_struct_exists(_c, "stats") && is_struct(_c.stats) && variable_struct_exists(_c.stats, "vitesse")) {
        return real(_c.stats.vitesse);
    }
    return 0;
}

/// @description Trie les slots créature du plus rapide au plus lent (vides en fin).
function combat_libre_trier_camp_vitesse(_camp) {
    var _cd = (_camp == "joueur") ? global.combat_libre.joueur : global.combat_libre.ennemi;
    var _filled = [];
    for (var i = 0; i < array_length(_cd.equipe); i++) {
        var _id = _cd.equipe[i];
        if (is_string(_id) && _id != "") array_push(_filled, _id);
    }
    if (array_length(_filled) <= 1) return;
    array_sort(_filled, function(_a, _b) {
        var _va = combat_libre_creature_vitesse(_a);
        var _vb = combat_libre_creature_vitesse(_b);
        if (_va > _vb) return -1;
        if (_va < _vb) return 1;
        return 0;
    });
    for (var j = 0; j < array_length(_cd.equipe); j++) {
        _cd.equipe[j] = (j < array_length(_filled)) ? _filled[j] : "";
    }
}

function combat_libre_appliquer_ordre_equipes(_cfg) {
    if (!variable_struct_exists(_cfg, "test")) return;
    var _ordre = variable_struct_exists(_cfg.test, "ordre_equipes") ? _cfg.test.ordre_equipes : "statique";
    var _preset = variable_struct_exists(_cfg.test, "preset") ? _cfg.test.preset : "custom";
    if (_preset == "dynamique" || _ordre == "dynamique") {
        combat_libre_trier_camp_vitesse("joueur");
        combat_libre_trier_camp_vitesse("ennemi");
    }
}

function combat_libre_liste_graphismes_test() {
    return [
        { key: "vfx_anim",       fr: "Animations combat",     hint: "Dash, hurt, sprites d'attaque" },
        { key: "camera_zoom",    fr: "Zoom caméra",           hint: "Focus acteur pendant l'action" },
        { key: "terrain_visuel", fr: "Affichage terrain",     hint: "Patches de cases au combat" }
    ];
}

function combat_libre_preset_labels() {
    return ["Personnalisé", "Pokémon", "Dyn. vitesse"];
}

function combat_libre_ordre_labels() {
    return ["Ordre statique", "Ordre dynamique"];
}

function combat_test_graphique_active(_key, _default = true) {
    if (!variable_global_exists("combat_test_graphismes") || !is_struct(global.combat_test_graphismes)) return _default;
    if (variable_struct_exists(global.combat_test_graphismes, _key)) return global.combat_test_graphismes[$ _key];
    return _default;
}

function combat_libre_liste_mecaniques_test() {
    return [
        { key: "talents",     fr: "Talents",              hint: "Effets passifs et hooks" },
        { key: "statuts",     fr: "Statuts",              hint: "Brûlure, entrave, héroïque…" },
        { key: "terrain",     fr: "Cases terrain",        hint: "Patches et placement" },
        { key: "triggers",    fr: "Triggers de moves",    hint: "Marques effets_triggers" },
        { key: "types",       fr: "Types & efficacité",   hint: "Matrice types.json" },
        { key: "deplacement", fr: "Déplacement grille",   hint: "Poussée, cases, switch" },
        { key: "capture",     fr: "Capture",              hint: "Action capture en combat" },
        { key: "priorite_report_vitesse", fr: "Report priorité → vitesse", hint: "Tour suivant : vit × (1 − priorité/10) après le coup choisi" },
        { key: "points_action", fr: "Points d'action (Lien)", hint: "Chaque action coûte des points (regles.json → lien), +1 par tour" },
        { key: "read",          fr: "Read du dresseur",       hint: "Le dresseur prédit l'action d'un adversaire → 2 actions potentielles" },
        { key: "points_action_partages", fr: "Points d'action partagés", hint: "ON : une réserve par camp — OFF : chaque entité a ses propres points", defaut: false }
    ];
}

function combat_test_mecanique_active(_key, _default = true) {
    if (!variable_global_exists("combat_test_flags") || !is_struct(global.combat_test_flags)) return _default;
    if (variable_struct_exists(global.combat_test_flags, _key)) return global.combat_test_flags[$ _key];
    return _default;
}

/// @description Globals consommés en combat (debug F8 + flags mécaniques).
function combat_libre_appliquer_test_options(_cfg) {
    if (!variable_struct_exists(_cfg, "test")) return;
    var _t = _cfg.test;
    global.combat_test_flags = {};
    if (variable_struct_exists(_t, "mecaniques") && is_struct(_t.mecaniques)) {
        var _keys = variable_struct_get_names(_t.mecaniques);
        for (var i = 0; i < array_length(_keys); i++) {
            var _k = _keys[i];
            global.combat_test_flags[$ _k] = _t.mecaniques[$ _k];
        }
    }
    global.combat_test_graphismes = {};
    if (variable_struct_exists(_t, "graphismes") && is_struct(_t.graphismes)) {
        var _gk = variable_struct_get_names(_t.graphismes);
        for (var g = 0; g < array_length(_gk); g++) {
            var _gk0 = _gk[g];
            global.combat_test_graphismes[$ _gk0] = _t.graphismes[$ _gk0];
        }
    }
    combat_debug_init();
    global.combat_debug.enabled = variable_struct_exists(_t, "debug_combat") ? _t.debug_combat : false;
    if (global.combat_debug.enabled) global.combat_debug.pin_bottom = true;
    global.combat_ordre_dynamique = variable_struct_exists(_t, "ordre_equipes") && _t.ordre_equipes == "dynamique";
    combat_ordre_hud_reset();
}

/// @description Aperçu menu : tous les combattants triés par vitesse (données JSON).
function combat_libre_speed_order_preview() {
    var _out = [];
    var _camps = ["joueur", "ennemi"];
    for (var c = 0; c < array_length(_camps); c++) {
        var _camp = _camps[c];
        var _cd = (_camp == "joueur") ? global.combat_libre.joueur : global.combat_libre.ennemi;
        if (_cd.dresseur != "") {
            array_push(_out, {
                camp: _camp,
                kind: "dresseur",
                id: _cd.dresseur,
                nom: combat_libre_nom("dresseur", _cd.dresseur),
                vit: combat_libre_dresseur_vitesse(_cd.dresseur)
            });
        }
        for (var i = 0; i < array_length(_cd.equipe); i++) {
            var _cid = _cd.equipe[i];
            if (!is_string(_cid) || _cid == "") continue;
            array_push(_out, {
                camp: _camp,
                kind: "creature",
                id: _cid,
                nom: combat_libre_nom("creature", _cid),
                vit: combat_libre_creature_vitesse(_cid)
            });
        }
    }
    var _n = array_length(_out);
    for (var a = 0; a < _n - 1; a++) {
        for (var b = 0; b < _n - a - 1; b++) {
            if (_out[b].vit < _out[b + 1].vit) {
                var _tmp = _out[b];
                _out[b] = _out[b + 1];
                _out[b + 1] = _tmp;
            }
        }
    }
    return _out;
}

/// @description Délègue à data_fiche (rétrocompat).
function combat_libre_fiche_lignes(_type, _id) {
    var _w = 280;
    var _f = data_fiche_build_rows(_type, _id, _w);
    var _state = data_fiche_state_create();
    var _out = [];
    array_push(_out, _f.title);
    if (_f.subtitle != "") array_push(_out, _f.subtitle);
    for (var r = 0; r < array_length(_f.rows); r++) {
        var _row = _f.rows[r];
        if (_row.kind == "title") array_push(_out, _row.text);
        else {
            var _vis = data_fiche_row_visible_lines(_row, _state);
            for (var i = 0; i < array_length(_vis); i++) array_push(_out, _vis[i]);
        }
    }
    return _out;
}

/// @description Applique difficulté → type d'IA (menu debug).
function combat_libre_appliquer_difficulte(_cfg) {
    var _d = variable_struct_exists(_cfg, "difficulte") ? _cfg.difficulte : "normal";
    switch (_d) {
        case "facile":    global.combat_ia_type = "defensive"; break;
        case "difficile": global.combat_ia_type = "agressive"; break;
        default:          global.combat_ia_type = "aleatoire"; break;
    }
    if (variable_struct_exists(_cfg, "ia_type") && _cfg.ia_type != "") {
        global.combat_ia_type = _cfg.ia_type;
    }
    global.debug_combat_difficulte = _d;
}

function combat_libre_libelle_difficulte(_dif) {
    switch (_dif) {
        case "facile":    return { fr: "Facile", eng: "Easy", jap: "易しい" };
        case "difficile": return { fr: "Difficile", eng: "Hard", jap: "難しい" };
    }
    return { fr: "Normal", eng: "Normal", jap: "普通" };
}

function combat_libre_liste_difficultes() {
    return ["facile", "normal", "difficile"];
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
    return data_creature_types_label(global.data_creatures[$ _id]);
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
    combat_libre_appliquer_difficulte(_cfg);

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
    progression_files_vider();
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

    progression_arrimer(_dr_j, _eq_j.creatures, "joueur");
    progression_arrimer(_dr_e, _eq_e.creatures, "ennemi");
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
        case "p1_p2":  return { fr: "Joueur vs joueur", eng: "P1 vs P2", jap: "P1 vs P2" };
    }
    return { fr: "?", eng: "?", jap: "?" };
}

function combat_libre_liste_ia() {
    return ["aleatoire", "agressive", "defensive", "optimal"];
}

function combat_libre_libelle_ia(_type) {
    switch (_type) {
        case "aleatoire":  return { fr: "Aléatoire", eng: "Random", jap: "ランダム" };
        case "agressive":  return { fr: "Agressive", eng: "Aggressive", jap: "攻撃" };
        case "defensive":  return { fr: "Défensive", eng: "Defensive", jap: "防御" };
        case "optimal":    return { fr: "Optimale", eng: "Optimal", jap: "最適" };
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
