// ============================================================
// scr_combat_analyse — inspection d'un combattant (zoom + panneau)
// voir docs/17-analyse.md
// ============================================================

function combat_analyse_ouverte() {
    var _c = obj_turnBasedController;
    return instance_exists(_c) && variable_instance_exists(_c, "analyse_on") && _c.analyse_on;
}

/// @description Vrai la frame où l'analyse a mangé une touche ou un clic (Échap ne recule pas le menu).
function combat_analyse_a_mange() {
    var _c = obj_turnBasedController;
    return instance_exists(_c) && variable_instance_exists(_c, "analyse_mange") && _c.analyse_mange;
}

function combat_analyse_assurer(_ctrl) {
    if (!instance_exists(_ctrl)) return;
    if (variable_instance_exists(_ctrl, "analyse_on")) return;
    _ctrl.analyse_on = false;
    _ctrl.analyse_camp = "joueur";
    _ctrl.analyse_acteur = noone;
    _ctrl.analyse_focus_id = "";
    _ctrl.analyse_scroll = 0;
    _ctrl.analyse_ouvert = "";
    _ctrl.analyse_coup_i = 0;
    _ctrl.analyse_hover = noone;
    _ctrl.analyse_mange = false;
    _ctrl.analyse_stats = [];
    _ctrl.analyse_cache_acteur = noone;
    _ctrl.analyse_cache_id = "";
    _ctrl.analyse_gros_plan = false;
    _ctrl.analyse_detail = false;
    _ctrl.analyse_hover_cible = noone;
    _ctrl.analyse_hover_temps = 0;
    _ctrl.analyse_hover_fait = false;
    _ctrl.analyse_mx = 0;
    _ctrl.analyse_my = 0;
}

/// @description Secondes de survol avant d'afficher la fiche, en steps.
function combat_analyse_hover_seuil() {
    var _s = room_speed;
    if (_s < 1) _s = 60;
    return _s * 2;
}

function combat_analyse_zoom() {
    return 2.15;
}

/// @description Plan de toute une zone (les trois colonnes), avant le clic sur quelqu'un.
function combat_analyse_zoom_zone() {
    return 1.32;
}

/// @description Centre horizontal de la zone. Joueur : colonnes 0-2. Ennemi : colonnes 3-5.
function combat_analyse_zone_x(_camp) {
    if (_camp == "ennemi") return 0.79;
    return 0.21;
}

/// @description Centre caméra (0 à 1) qui pose la zone à côté du panneau.
function combat_analyse_zone_cam_x(_camp) {
    var _zoom = combat_analyse_zoom_zone();
    var _milieu = combat_analyse_zone_x(_camp);
    var _ecran = (_camp == "ennemi") ? 0.28 : 0.72;
    return _milieu - (_ecran - 0.5) / _zoom;
}

/// @description Part de largeur d'écran dont on décale le combattant vers l'extérieur du panneau.
function combat_analyse_cam_part() {
    return 0.13;
}

function combat_analyse_cam_decal(_gw, _zoom) {
    return _gw * combat_analyse_cam_part() / max(_zoom, 1);
}

/// @description Fraction d'écran (0 à 1) où le combattant se pose. Gauche = panneau joueur, droite = ennemi.
function combat_analyse_ecran_acteur(_camp) {
    if (_camp == "ennemi") return 0.5 - combat_analyse_cam_part();
    return 0.5 + combat_analyse_cam_part();
}

function combat_analyse_largeur(_gw) {
    var _large = floor(_gw * 0.44);
    if (_large < 360) _large = min(_gw - 32, 360);
    return _large;
}

/// @description Grand rectangle laissé libre à côté de l'entité. Joueur : à gauche. Ennemi : à droite.
function combat_analyse_panneau(_gw, _gh, _camp) {
    var _marge = 16;
    var _large = combat_analyse_largeur(_gw);
    if (_camp == "ennemi") {
        return { x1: _gw - _marge - _large, y1: 20, x2: _gw - _marge, y2: _gh - 16 };
    }
    return { x1: _marge, y1: 20, x2: _marge + _large, y2: _gh - 16 };
}

function combat_analyse_montre_capacites(_camp) {
    return _camp == "ennemi";
}

function combat_analyse_zone_nom(_camp) {
    if (_camp == "ennemi") return "Zone droite";
    return "Zone gauche";
}

function combat_analyse_mod(_i, _n) {
    if (_n <= 0) return 0;
    var _m = _i mod _n;
    if (_m < 0) _m += _n;
    return _m;
}

function combat_analyse_nombre(_v) {
    if (!is_real(_v)) return string(_v);
    var _arr = round(_v);
    if (abs(_v - _arr) < 0.001) return string(_arr);
    return string(floor(_v * 100 + 0.5) / 100);
}

function combat_analyse_tours_texte(_tours) {
    if (_tours < 0) return "sans limite de tours";
    if (_tours <= 1) return string(_tours) + " tour restant";
    return string(_tours) + " tours restants";
}

function combat_analyse_terme_label(_nom) {
    var _qui = "";
    var _reste = string(_nom);
    if (string_pos("lanceur.", _reste) == 1) {
        _qui = "Lanceur · ";
        _reste = string_delete(_reste, 1, 8);
    } else if (string_pos("receveur.", _reste) == 1) {
        _qui = "Cible · ";
        _reste = string_delete(_reste, 1, 9);
    }
    if (string_pos("zone.", _reste) == 1) {
        _qui += "zone ";
        _reste = string_delete(_reste, 1, 5);
    }
    if (_reste == "attaque") return _qui + "Attaque";
    if (_reste == "defense") return _qui + "Défense";
    if (_reste == "attaque_spe") return _qui + "Attaque spéciale";
    if (_reste == "defense_spe") return _qui + "Défense spéciale";
    if (_reste == "vitesse") return _qui + "Vitesse";
    if (_reste == "hp") return _qui + "PV";
    if (_nom == "puissance") return "Puissance";
    if (_nom == "affinite") return "Affinité";
    if (_nom == "diviseur") return "Diviseur";
    return string(_nom);
}

function combat_analyse_stat_label(_id) {
    if (_id == "hp") return "PV";
    if (_id == "attaque") return "Attaque";
    if (_id == "defense") return "Défense";
    if (_id == "attaque_spe") return "Attaque spéciale";
    if (_id == "defense_spe") return "Défense spéciale";
    if (_id == "vitesse") return "Vitesse";
    return string(_id);
}

function combat_analyse_stats_ids() {
    return ["hp", "attaque", "defense", "attaque_spe", "defense_spe", "vitesse"];
}

function combat_analyse_type_nom(_t) {
    if (_t == TYPE.ENFER) return "Enfer";
    if (_t == TYPE.ZODIAQUE) return "Zodiaque";
    if (_t == TYPE.CELESTE) return "Céleste";
    if (_t == TYPE.TENEBRES) return "Ténèbres";
    if (_t == TYPE.HEROIQUE) return "Héroïque";
    if (_t == TYPE.CHAOS) return "Chaos";
    if (_t == TYPE.OCEAN) return "Océan";
    if (_t == TYPE.MAUDIT) return "Maudit";
    if (_t == TYPE.ARCANE) return "Arcane";
    if (_t == TYPE.SYLVESTRE) return "Sylvestre";
    if (_t == TYPE.TELLURIQUE) return "Tellurique";
    if (_t == TYPE.BRASIER) return "Brasier";
    return "—";
}

function combat_analyse_categorie_nom(_c) {
    if (_c == TYPE_MOOV.PHYSIQUE) return "Physique";
    if (_c == TYPE_MOOV.SPECIAL) return "Spécial";
    if (_c == TYPE_MOOV.NON_OFFENSIF || _c == TYPE_MOOV.STATS) return "Non offensif";
    if (_c == TYPE_MOOV.TERRAIN) return "Terrain";
    return "—";
}

function combat_analyse_nom(_acteur) {
    if (!instance_exists(_acteur) || !variable_instance_exists(_acteur, "name")) return "—";
    var _n = combat_menu_texte(_acteur.name);
    if (_n != "") return _n;
    if (variable_instance_exists(_acteur, "data_id")) return string(_acteur.data_id);
    return "—";
}

/// @description Nom d'un coup : texte de l'instance, sinon moves.json via move_id.
function combat_move_nom(_mv) {
    if (!instance_exists(_mv)) return "Coup";
    var _n = "";
    if (variable_instance_exists(_mv, "nom")) _n = combat_menu_texte(_mv.nom);
    if (_n != "") return _n;
    if (variable_instance_exists(_mv, "move_id")) {
        data_init();
        var _id = string(_mv.move_id);
        if (_id != "" && variable_struct_exists(global.data_moves, _id)) {
            var _d = global.data_moves[$ _id];
            if (is_struct(_d) && variable_struct_exists(_d, "nom")) {
                var _j = combat_menu_texte(_d.nom);
                if (_j != "") return _j;
            }
            return _id;
        }
    }
    return "Coup";
}

/// @description Valeur brute d'une stat (instance, sinon le JSON de la créature ou du dresseur).
function combat_stat_brute(_acteur, _id) {
    if (instance_exists(_acteur) && variable_instance_exists(_acteur, _id)) {
        var _v = variable_instance_get(_acteur, _id);
        if (is_real(_v)) return _v;
    }
    var _data = combat_acteur_json_data(_acteur);
    if (is_struct(_data) && variable_struct_exists(_data, "stats") && is_struct(_data.stats)
    && variable_struct_exists(_data.stats, _id) && is_real(_data.stats[$ _id])) {
        return _data.stats[$ _id];
    }
    return undefined;
}

function combat_savoir_entree(_esp) {
    if (!variable_global_exists("combat_savoir") || !is_struct(global.combat_savoir)) {
        global.combat_savoir = {};
    }
    var _id = string(_esp);
    if (_id == "") return undefined;
    if (!variable_struct_exists(global.combat_savoir, _id) || !is_struct(global.combat_savoir[$ _id])) {
        global.combat_savoir[$ _id] = { moves: [], stats: [] };
    }
    var _e = global.combat_savoir[$ _id];
    if (!variable_struct_exists(_e, "moves") || !is_array(_e.moves)) _e.moves = [];
    if (!variable_struct_exists(_e, "stats") || !is_array(_e.stats)) _e.stats = [];
    return _e;
}

function combat_savoir_contient_id(_esp, _champ, _val) {
    var _e = combat_savoir_entree(_esp);
    if (!is_struct(_e)) return false;
    var _arr = _e[$ _champ];
    if (!is_array(_arr)) return false;
    var _s = string(_val);
    for (var i = 0; i < array_length(_arr); i++) {
        if (string(_arr[i]) == _s) return true;
    }
    return false;
}

/// @description Ajoute un coup ou une stat découverts. Écrit la sauvegarde aventure si le combat en vient.
function combat_savoir_pousser(_esp, _champ, _val) {
    var _s = string(_val);
    if (string(_esp) == "" || _s == "") return false;
    if (combat_savoir_contient_id(_esp, _champ, _s)) return false;
    var _e = combat_savoir_entree(_esp);
    if (!is_struct(_e)) return false;
    var _liste = _e[$ _champ];
    array_push(_liste, _s);
    if (!variable_global_exists("combat_retour_room") || global.combat_retour_room != aventure_room_cible()) return true;
    var _slot = aventure_savoir_slot();
    if (!is_struct(_slot)) return true;
    aventure_slot_assurer(_slot);
    var _sid = string(_esp);
    if (!variable_struct_exists(_slot.savoir, _sid) || !is_struct(_slot.savoir[$ _sid])) {
        _slot.savoir[$ _sid] = { moves: [], stats: [] };
    }
    var _mem = _slot.savoir[$ _sid];
    if (!variable_struct_exists(_mem, _champ) || !is_array(_mem[$ _champ])) _mem[$ _champ] = [];
    var _arr = _mem[$ _champ];
    var _deja = false;
    for (var i = 0; i < array_length(_arr); i++) {
        if (string(_arr[i]) == _s) _deja = true;
    }
    if (!_deja) array_push(_arr, _s);
    aventure_ecrire_saves();
    return true;
}

function combat_savoir_charger() {
    global.combat_savoir = {};
    var _slot = aventure_savoir_slot();
    if (!is_struct(_slot)) return;
    aventure_slot_assurer(_slot);
    var _noms = variable_struct_get_names(_slot.savoir);
    for (var i = 0; i < array_length(_noms); i++) {
        var _src = _slot.savoir[$ _noms[i]];
        if (!is_struct(_src)) continue;
        var _moves = [];
        var _stats = [];
        if (variable_struct_exists(_src, "moves") && is_array(_src.moves)) {
            for (var m = 0; m < array_length(_src.moves); m++) array_push(_moves, string(_src.moves[m]));
        }
        if (variable_struct_exists(_src, "stats") && is_array(_src.stats)) {
            for (var s = 0; s < array_length(_src.stats); s++) array_push(_stats, string(_src.stats[s]));
        }
        global.combat_savoir[$ _noms[i]] = { moves: _moves, stats: _stats };
    }
}

function combat_savoir_ennemi(_acteur) {
    return instance_exists(_acteur) && get_actor_team(_acteur) == "ennemi"
        && variable_instance_exists(_acteur, "data_id") && string(_acteur.data_id) != "";
}

function combat_savoir_stat_visible(_acteur, _id) {
    if (_id == "hp" || _id == "hp_max") return true;
    if (!combat_savoir_ennemi(_acteur)) return true;
    return combat_savoir_contient_id(_acteur.data_id, "stats", _id);
}

function combat_savoir_move_visible(_acteur, _mv) {
    if (!combat_savoir_ennemi(_acteur)) return true;
    if (!instance_exists(_mv) || !variable_instance_exists(_mv, "move_id")) return false;
    return combat_savoir_contient_id(_acteur.data_id, "moves", _mv.move_id);
}

function combat_savoir_noter_acteur(_acteur, _move, _seulement_vitesse) {
    if (!combat_savoir_ennemi(_acteur)) return;
    var _esp = string(_acteur.data_id);
    if (_seulement_vitesse) {
        combat_savoir_pousser(_esp, "stats", "vitesse");
        return;
    }
    if (instance_exists(_move) && variable_instance_exists(_move, "move_id")) {
        combat_savoir_pousser(_esp, "moves", string(_move.move_id));
    }
    var _cat = TYPE_MOOV.NOTHING;
    if (instance_exists(_move) && variable_instance_exists(_move, "categorie")) _cat = _move.categorie;
    var _p = combat_coup_paire(_cat);
    if (_p.off != "") combat_savoir_pousser(_esp, "stats", _p.off);
    combat_savoir_pousser(_esp, "stats", "vitesse");
}

function combat_savoir_noter_defense(_acteur, _def) {
    if (!combat_savoir_ennemi(_acteur) || _def == "") return;
    combat_savoir_pousser(string(_acteur.data_id), "stats", _def);
    combat_savoir_pousser(string(_acteur.data_id), "stats", "vitesse");
}

/// @description Le coup joué et les stats qu'il interroge entrent dans le savoir de l'espèce.
function combat_savoir_noter_coup(_acteur, _move, _cibles) {
    combat_savoir_noter_acteur(_acteur, _move, false);
    var _cat = TYPE_MOOV.NOTHING;
    if (instance_exists(_move) && variable_instance_exists(_move, "categorie")) _cat = _move.categorie;
    var _p = combat_coup_paire(_cat);
    if (_p.def == "" || !is_array(_cibles)) return;
    for (var i = 0; i < array_length(_cibles); i++) {
        combat_savoir_noter_defense(_cibles[i], _p.def);
    }
}

function combat_stat_finale(_acteur, _id) {
    if (instance_exists(_acteur) && variable_instance_exists(_acteur, _id) && is_real(variable_instance_get(_acteur, _id))) {
        return get_final_stat(_acteur, _id);
    }
    var _b = combat_stat_brute(_acteur, _id);
    if (_b == undefined) return 0;
    return _b;
}

/// @description Attaque ou attaque spéciale, et la défense qui lui répond. Vide si le coup ne frappe pas.
function combat_coup_paire(_categorie) {
    if (_categorie == TYPE_MOOV.PHYSIQUE) return { off: "attaque", def: "defense" };
    if (_categorie == TYPE_MOOV.SPECIAL) return { off: "attaque_spe", def: "defense_spe" };
    return { off: "", def: "" };
}

function combat_nombre_ou_tiret(_v) {
    if (_v == undefined || !is_real(_v)) return "-";
    return combat_analyse_nombre(_v);
}

/// @description Ligne lue dans l'analyse : stats du porteur que ce coup utilise.
function combat_analyse_move_stats(_acteur, _mv) {
    var _cat = TYPE_MOOV.NOTHING;
    if (instance_exists(_mv) && variable_instance_exists(_mv, "categorie")) _cat = _mv.categorie;
    var _p = combat_coup_paire(_cat);
    var _vit = combat_savoir_stat_visible(_acteur, "vitesse")
        ? combat_nombre_ou_tiret(combat_stat_brute(_acteur, "vitesse")) : "??";
    var _txt = "Vitesse " + _vit;
    if (_p.off == "") return _txt;
    var _off = combat_savoir_stat_visible(_acteur, _p.off)
        ? combat_nombre_ou_tiret(combat_stat_brute(_acteur, _p.off)) : "??";
    _txt = combat_analyse_stat_label(_p.off) + " " + _off + "   ·   " + _txt;
    return _txt + "    contre " + combat_analyse_stat_label(_p.def);
}

/// @description Ligne du bandeau : stats du lanceur, puis défense et vitesse de chaque cible. Voir docs/17-analyse.md.
function combat_action_stats_texte(_acteur, _move, _cibles) {
    if (!instance_exists(_acteur)) return "";
    var _cat = TYPE_MOOV.NOTHING;
    if (instance_exists(_move) && variable_instance_exists(_move, "categorie")) _cat = _move.categorie;
    var _p = combat_coup_paire(_cat);
    var _txt = "";
    if (_p.off != "") {
        _txt = combat_analyse_stat_label(_p.off) + " " + combat_analyse_nombre(combat_stat_finale(_acteur, _p.off)) + "   ·   ";
    }
    _txt += "Vitesse " + combat_analyse_nombre(combat_stat_finale(_acteur, "vitesse"));
    if (_p.def == "" || !is_array(_cibles)) return _txt;
    var _defs = "";
    for (var c = 0; c < array_length(_cibles); c++) {
        var _cib = _cibles[c];
        if (!instance_exists(_cib)) continue;
        if (_defs != "") _defs += "    ";
        _defs += combat_analyse_nom(_cib) + "  " + combat_analyse_stat_label(_p.def) + " "
            + combat_analyse_nombre(combat_stat_finale(_cib, _p.def))
            + "   ·   Vitesse " + combat_analyse_nombre(combat_stat_finale(_cib, "vitesse"));
    }
    if (_defs == "") return _txt;
    return _txt + "    →    " + _defs;
}

function combat_analyse_talent(_acteur) {
    if (!instance_exists(_acteur)) return "";
    if (!variable_instance_exists(_acteur, "talent") || !instance_exists(_acteur.talent)) return "";
    if (variable_instance_exists(_acteur.talent, "nom")) return combat_menu_texte(_acteur.talent.nom);
    if (variable_instance_exists(_acteur.talent, "talent_id")) return string(_acteur.talent.talent_id);
    return "";
}

/// @description Vivants du camp, de la gauche vers la droite, puis de haut en bas.
function combat_analyse_vivants(_camp) {
    if (!instance_exists(obj_combat)) return [];
    var _tous = get_tous_acteurs();
    var _out = [];
    for (var i = 0; i < array_length(_tous); i++) {
        if (_tous[i].equipe != _camp) continue;
        if (!combat_acteur_est_vivant(_tous[i].acteur)) continue;
        array_push(_out, _tous[i]);
    }
    for (var a = 1; a < array_length(_out); a++) {
        var _item = _out[a];
        var _b = a - 1;
        while (_b >= 0) {
            var _autre = _out[_b];
            var _avant = (_item.case_ != _autre.case_) ? (_item.case_ < _autre.case_) : (_item.slot < _autre.slot);
            if (!_avant) break;
            _out[_b + 1] = _autre;
            _b -= 1;
        }
        _out[_b + 1] = _item;
    }
    var _acts = [];
    for (var k = 0; k < array_length(_out); k++) array_push(_acts, _out[k].acteur);
    return _acts;
}

function combat_analyse_camp_autre(_camp) {
    if (_camp == "ennemi") return "joueur";
    return "ennemi";
}

/// @description +1 vers la droite du terrain, -1 vers la gauche. Au bout du camp, on entre dans l'autre.
function combat_analyse_deplacer(_ctrl, _dir) {
    if (!instance_exists(_ctrl) || _dir == 0) return;
    var _detail = combat_analyse_en_detail(_ctrl);
    var _camp = _ctrl.analyse_camp;
    var _liste = combat_analyse_vivants(_camp);
    var _n = array_length(_liste);
    var _idx = 0;
    var _vu = false;
    for (var i = 0; i < _n; i++) {
        if (_liste[i] == _ctrl.analyse_acteur) {
            _idx = i;
            _vu = true;
        }
    }
    if (!_vu) _idx = (_dir > 0) ? -1 : _n;
    var _prochain = _idx + _dir;
    if (_prochain >= 0 && _prochain < _n) {
        combat_analyse_poser(_ctrl, _liste[_prochain], _detail);
        return;
    }
    var _adv = combat_analyse_vivants(combat_analyse_camp_autre(_camp));
    var _na = array_length(_adv);
    if (_na <= 0) {
        if (_n <= 0) return;
        var _boucle = (_dir > 0) ? 0 : (_n - 1);
        if (_liste[_boucle] != _ctrl.analyse_acteur) combat_analyse_poser(_ctrl, _liste[_boucle], _detail);
        return;
    }
    var _entree = (_dir > 0) ? 0 : (_na - 1);
    combat_analyse_poser(_ctrl, _adv[_entree], _detail);
}

function combat_analyse_defaut(_camp) {
    var _plan = combat_cam_plan_acteur();
    if (instance_exists(_plan) && get_actor_team(_plan) == _camp && combat_acteur_est_vivant(_plan)) return _plan;
    var _liste = combat_analyse_vivants(_camp);
    if (array_length(_liste) > 0) return _liste[0];
    return noone;
}

function combat_analyse_gachette(_gauche) {
    var _btn = _gauche ? gp_shoulderlb : gp_shoulderrb;
    var _n = gamepad_get_device_count();
    for (var i = 0; i < _n; i++) {
        if (!gamepad_is_connected(i)) continue;
        if (gamepad_button_check_pressed(i, _btn)) return true;
    }
    return false;
}

/// @description A clavier ou gâchette gauche (LT). La touche A est aussi un alias de Gauche : l'analyse la prend.
function combat_analyse_touche_gauche() {
    if (keyboard_check_pressed(ord("A"))) return true;
    return combat_analyse_gachette(true);
}

/// @description E clavier ou gâchette droite (RT).
function combat_analyse_touche_droite() {
    if (keyboard_check_pressed(ord("E"))) return true;
    return combat_analyse_gachette(false);
}

function combat_analyse_en_detail(_ctrl) {
    return instance_exists(_ctrl) && variable_instance_exists(_ctrl, "analyse_detail") && _ctrl.analyse_detail;
}

function combat_analyse_ouvrir(_ctrl, _camp, _acteur, _gros = false) {
    combat_analyse_assurer(_ctrl);
    _ctrl.analyse_on = true;
    _ctrl.analyse_camp = _camp;
    _ctrl.analyse_gros_plan = _gros && instance_exists(_acteur);
    if (!_ctrl.analyse_gros_plan) _acteur = noone;
    _ctrl.analyse_acteur = _acteur;
    _ctrl.analyse_detail = false;
    _ctrl.analyse_focus_id = "";
    _ctrl.analyse_scroll = 0;
    _ctrl.analyse_ouvert = "";
    _ctrl.analyse_coup_i = 0;
    _ctrl.analyse_cache_id = "";
    if (instance_exists(obj_combat) && variable_instance_exists(obj_combat, "menu_ciblage")
    && instance_exists(obj_combat.menu_ciblage) && obj_combat.menu_ciblage.actif) {
        obj_combat.menu_ciblage.actif = false;
        obj_combat.menu_ciblage.visible = false;
    }
}

/// @description Fiche de cet acteur. _detail faux : lecture seule. Vrai : lignes dépliables.
function combat_analyse_poser(_ctrl, _acteur, _detail) {
    if (!instance_exists(_ctrl) || !instance_exists(_acteur)) return;
    var _camp = get_actor_team(_acteur);
    if (_camp == "") _camp = _ctrl.analyse_camp;
    var _change = (!_ctrl.analyse_on) || (_ctrl.analyse_acteur != _acteur);
    _ctrl.analyse_on = true;
    _ctrl.analyse_gros_plan = true;
    _ctrl.analyse_acteur = _acteur;
    _ctrl.analyse_camp = _camp;
    _ctrl.analyse_detail = _detail;
    if (_change || !_detail) {
        _ctrl.analyse_ouvert = "";
        _ctrl.analyse_focus_id = "";
        _ctrl.analyse_scroll = 0;
        _ctrl.analyse_coup_i = 0;
        _ctrl.analyse_cache_id = "";
    }
}

function combat_analyse_cadrer(_ctrl) {
    if (!instance_exists(_ctrl)) return;
    if (!combat_test_graphique_active("camera_zoom", true)) {
        combat_cam_vue_large(_ctrl, 1);
        return;
    }
    var _camp = _ctrl.analyse_camp;
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _detail = combat_analyse_en_detail(_ctrl) && instance_exists(_ctrl.analyse_acteur);
    if (!_detail) {
        _ctrl.cam_tx = _gw * combat_analyse_zone_cam_x(_camp);
        _ctrl.cam_ty = _gh * 0.50;
        _ctrl.cam_tz = combat_analyse_zoom_zone();
        return;
    }
    var _zoom = combat_analyse_zoom();
    var _px = (_camp == "ennemi") ? _gw * 0.70 : _gw * 0.30;
    var _py = _gh * 0.48;
    if (instance_exists(_ctrl.analyse_acteur)) {
        var _p = combat_cam_acteur_pos(_ctrl.analyse_acteur);
        _px = _p.x;
        _py = _p.y;
    }
    var _decal = combat_analyse_cam_decal(_gw, _zoom);
    if (_camp == "ennemi") _ctrl.cam_tx = _px + _decal;
    else _ctrl.cam_tx = _px - _decal;
    _ctrl.cam_ty = _py - 12;
    _ctrl.cam_tz = _zoom;
}

function combat_analyse_acteur_sous(_mx, _my) {
    if (!instance_exists(obj_combat)) return noone;
    var _tous = get_tous_acteurs();
    var _best = noone;
    var _best_d = 100000;
    for (var i = 0; i < array_length(_tous); i++) {
        var _a = _tous[i].acteur;
        if (!combat_acteur_est_vivant(_a)) continue;
        var _p = combat_cam_acteur_pos(_a);
        var _t = combat_cam_transform_pos(_p.x, _p.y);
        var _ray = 36 * max(1.15, _t.scale);
        var _d = point_distance(_mx, _my, _t.x, _t.y);
        if (_d <= _ray && _d < _best_d) {
            _best = _a;
            _best_d = _d;
        }
    }
    return _best;
}

function combat_analyse_souris_sur_panneau() {
    if (!combat_analyse_ouverte()) return false;
    var _c = obj_turnBasedController;
    if (!instance_exists(_c)) return false;
    var _pan = combat_analyse_panneau(display_get_gui_width(), display_get_gui_height(), _c.analyse_camp);
    return point_in_rectangle(device_mouse_x_to_gui(0), device_mouse_y_to_gui(0), _pan.x1, _pan.y1, _pan.x2, _pan.y2);
}

function combat_analyse_pack(_ctrl, _id) {
    if (!variable_instance_exists(_ctrl, "analyse_stats") || !is_array(_ctrl.analyse_stats)) return undefined;
    for (var i = 0; i < array_length(_ctrl.analyse_stats); i++) {
        if (_ctrl.analyse_stats[i].id == _id) return _ctrl.analyse_stats[i];
    }
    return undefined;
}

/// @description Le détail (hooks compris) n'est lu qu'à l'ouverture d'une stat, pas à chaque frame.
function combat_analyse_rafraichir(_ctrl) {
    var _a = _ctrl.analyse_acteur;
    if (!instance_exists(_a)) {
        _ctrl.analyse_stats = [];
        _ctrl.analyse_cache_acteur = noone;
        _ctrl.analyse_cache_id = "";
        return;
    }
    var _ouvert = _ctrl.analyse_ouvert;
    if (string_length(_ouvert) < 6 || string_copy(_ouvert, 1, 5) != "stat:") return;
    if (!variable_instance_exists(_ctrl, "analyse_cache_id")) _ctrl.analyse_cache_id = "";
    if (_ctrl.analyse_cache_acteur == _a && _ctrl.analyse_cache_id == _ouvert && is_array(_ctrl.analyse_stats)) return;
    var _id = string_copy(_ouvert, 6, string_length(_ouvert) - 5);
    if (!combat_savoir_stat_visible(_a, _id)) {
        _ctrl.analyse_stats = [{ id: _id, final: 0, base: 0, lines: ["Pas encore découverte."] }];
        _ctrl.analyse_cache_acteur = _a;
        _ctrl.analyse_cache_id = _ouvert;
        return;
    }
    var _d = get_final_stat_detail(_a, _id);
    _ctrl.analyse_stats = [{ id: _id, final: _d.final, base: _d.base, lines: _d.lines }];
    _ctrl.analyse_cache_acteur = _a;
    _ctrl.analyse_cache_id = _ouvert;
}

function combat_analyse_ajouter(_rows, _id, _kind, _role, _texte) {
    array_push(_rows, { id: _id, kind: _kind, role: _role, texte: _texte });
}

function combat_analyse_rows_coup(_rows, _ctrl, _acteur, _index) {
    combat_analyse_ajouter(_rows, "sec_coup", "section", "", "Dernier coup reçu");
    if (!variable_instance_exists(_acteur, "analyse_coups") || !is_array(_acteur.analyse_coups)
    || array_length(_acteur.analyse_coups) <= 0) {
        combat_analyse_ajouter(_rows, "coup_vide", "detail", "", "Pas encore touché ce combat.");
        return;
    }
    var _n = array_length(_acteur.analyse_coups);
    var _i = combat_analyse_mod(_index, _n);
    var _c = _acteur.analyse_coups[_i];
    if (_n > 1) {
        var _lib = "Coup " + string(_i + 1) + " / " + string(_n);
        if (combat_analyse_en_detail(_ctrl)) {
            combat_analyse_ajouter(_rows, "coup_nav", "choix", "nav", _lib + "    Entrée : le précédent");
        } else {
            combat_analyse_ajouter(_rows, "coup_nav", "detail", "", _lib);
        }
    }
    combat_analyse_ajouter(_rows, "coup_qui", "detail", "", _c.attaquant + "  a frappé avec  " + _c.move);
    if (variable_struct_exists(_c, "stats_ligne") && is_string(_c.stats_ligne) && _c.stats_ligne != "") {
        combat_analyse_ajouter(_rows, "coup_stats", "detail", "", _c.stats_ligne);
    }
    if (_c.expression != "") {
        combat_analyse_ajouter(_rows, "coup_expr", "detail", "", _c.expression);
    }
    if (!_c.ok) {
        combat_analyse_ajouter(_rows, "coup_err", "detail", "", "Formule illisible : " + _c.err);
    }
    var _termes = _c.termes;
    for (var t = 0; t < array_length(_termes); t++) {
        combat_analyse_ajouter(_rows, "coup_t" + string(t), "detail", "",
            combat_analyse_terme_label(_termes[t].nom) + "  =  " + combat_analyse_nombre(_termes[t].valeur));
    }
    var _etapes = _c.etapes;
    for (var e = 0; e < array_length(_etapes); e++) {
        combat_analyse_ajouter(_rows, "coup_e" + string(e), "detail", "", _etapes[e]);
    }
    combat_analyse_ajouter(_rows, "coup_fin", "detail", "",
        "Dégâts retenus  " + combat_analyse_nombre(_c.final)
        + "     PV  " + combat_analyse_nombre(_c.hp_avant) + " → " + combat_analyse_nombre(_c.hp_apres));
}

function combat_analyse_rows_moves(_rows, _ctrl, _acteur) {
    if (!combat_analyse_montre_capacites(_ctrl.analyse_camp)) return;
    combat_analyse_ajouter(_rows, "sec_moves", "section", "", "Capacités");
    if (!variable_instance_exists(_acteur, "move_pool_act") || !is_array(_acteur.move_pool_act)
    || array_length(_acteur.move_pool_act) <= 0) {
        combat_analyse_ajouter(_rows, "move_vide", "detail", "", "Aucune capacité.");
        return;
    }
    for (var i = 0; i < array_length(_acteur.move_pool_act); i++) {
        var _mv = _acteur.move_pool_act[i];
        if (!instance_exists(_mv)) continue;
        var _id = "move:" + string(i);
        if (!combat_savoir_move_visible(_acteur, _mv)) {
            if (!combat_analyse_en_detail(_ctrl)) {
                combat_analyse_ajouter(_rows, _id, "detail", "", "??");
            } else {
                var _masque = (_ctrl.analyse_ouvert == _id) ? "–" : "+";
                combat_analyse_ajouter(_rows, _id, "choix", "move", _masque + "  ??");
                if (_ctrl.analyse_ouvert == _id) {
                    combat_analyse_ajouter(_rows, _id + ":desc", "detail", "", "Pas encore utilisée.");
                }
            }
            continue;
        }
        var _nom = combat_move_nom(_mv);
        var _typ = variable_instance_exists(_mv, "type") ? combat_analyse_type_nom(_mv.type) : "—";
        var _cat = variable_instance_exists(_mv, "categorie") ? combat_analyse_categorie_nom(_mv.categorie) : "—";
        var _puis = variable_instance_exists(_mv, "attaque") ? _mv.attaque : 0;
        var _ligne = _nom + "    " + _typ + " · " + _cat + " · puissance " + string(_puis);
        if (!combat_analyse_en_detail(_ctrl)) {
            combat_analyse_ajouter(_rows, _id, "detail", "", _ligne);
            combat_analyse_ajouter(_rows, _id + ":stats", "detail", "", combat_analyse_move_stats(_acteur, _mv));
            continue;
        }
        var _marque = (_ctrl.analyse_ouvert == _id) ? "–" : "+";
        combat_analyse_ajouter(_rows, _id, "choix", "move", _marque + "  " + _ligne);
        combat_analyse_ajouter(_rows, _id + ":stats", "detail", "", combat_analyse_move_stats(_acteur, _mv));
        if (_ctrl.analyse_ouvert != _id) continue;
        var _desc = "Pas de description.";
        if (variable_instance_exists(_mv, "description")) {
            var _d = combat_menu_texte(_mv.description);
            if (_d != "") _desc = _d;
        }
        combat_analyse_ajouter(_rows, _id + ":desc", "detail", "", _desc);
        var _prio = variable_instance_exists(_mv, "priorite") ? string(_mv.priorite) : "0";
        var _range = variable_instance_exists(_mv, "range") ? string(_mv.range) : "—";
        var _pp = "—";
        if (variable_instance_exists(_mv, "pp") && variable_instance_exists(_mv, "pp_max")) {
            _pp = string(_mv.pp) + " / " + string(_mv.pp_max);
        } else if (variable_instance_exists(_mv, "pp_max")) {
            _pp = string(_mv.pp_max);
        }
        combat_analyse_ajouter(_rows, _id + ":meta", "detail", "",
            "Priorité " + _prio + "    Portée " + _range + "    PP " + _pp);
        if (variable_instance_exists(_mv, "effets_statuts") && is_array(_mv.effets_statuts) && array_length(_mv.effets_statuts) > 0) {
            combat_analyse_ajouter(_rows, _id + ":st", "detail", "", "Peut poser un statut.");
        }
        if (variable_instance_exists(_mv, "effets_stats") && is_array(_mv.effets_stats) && array_length(_mv.effets_stats) > 0) {
            combat_analyse_ajouter(_rows, _id + ":ss", "detail", "", "Peut modifier une stat.");
        }
    }
}

function combat_analyse_rows(_ctrl) {
    var _rows = [];
    var _acteur = _ctrl.analyse_acteur;
    if (!instance_exists(_acteur)) {
        combat_analyse_ajouter(_rows, "vide", "detail", "", "Personne à analyser sur cette zone.");
        combat_analyse_ajouter(_rows, "fermer", "choix", "fermer", "Fermer");
        return _rows;
    }

    if (_acteur.object_index == obj_creature) {
    combat_analyse_ajouter(_rows, "sec_fiche", "section", "", "Fiche");
    var _evo_txt = progression_evolution_texte(progression_data_espece(_acteur));
    combat_analyse_ajouter(_rows, "fiche_evo", "detail", "", _evo_txt);
    if (variable_instance_exists(_acteur, "pt") && variable_instance_exists(_acteur, "pe")) {
        var _ids_f = progression_stats_ids();
        var _labs_f = ["PV", "ATQ", "DEF", "ASP", "DSP", "VIT"];
        var _pt_l = "PT";
        var _pe_l = "PE";
        for (var f = 0; f < array_length(_ids_f); f++) {
            var _fk = _ids_f[f];
            _pt_l += "  " + _labs_f[f] + " " + string(_acteur.pt[$ _fk] ?? 0);
            _pe_l += "  " + _labs_f[f] + " " + string(_acteur.pe[$ _fk] ?? 0);
        }
        combat_analyse_ajouter(_rows, "fiche_pt", "detail", "", _pt_l);
        combat_analyse_ajouter(_rows, "fiche_pe", "detail", "", _pe_l);
    }
    if (variable_instance_exists(_acteur, "courbe_xp")) {
        combat_analyse_ajouter(_rows, "fiche_courbe", "detail", "", "Courbe  " + progression_courbe_nom(_acteur.courbe_xp));
    }
    }
    if (_acteur.object_index == obj_dresseur) {
        combat_analyse_ajouter(_rows, "sec_fiche", "section", "", "Fiche");
        if (variable_instance_exists(_acteur, "courbe_xp")) {
            combat_analyse_ajouter(_rows, "fiche_courbe", "detail", "", "Courbe  " + progression_courbe_nom(_acteur.courbe_xp));
        }
        var _barre = progression_barre_xp(_acteur);
        if (is_struct(_barre) && !_barre.plein) {
            combat_analyse_ajouter(_rows, "fiche_xp", "detail", "", "XP  " + string(_barre.xp) + " / " + string(_barre.cout));
        } else if (is_struct(_barre) && _barre.plein) {
            combat_analyse_ajouter(_rows, "fiche_xp", "detail", "", "XP  niveau maximum");
        }
    }

    combat_analyse_ajouter(_rows, "sec_stats", "section", "", "Stats");
    var _ids = combat_analyse_stats_ids();
    for (var i = 0; i < array_length(_ids); i++) {
        var _id = _ids[i];
        var _sid = "stat:" + _id;
        var _pack = combat_analyse_pack(_ctrl, _id);
        var _connue = combat_savoir_stat_visible(_acteur, _id);
        var _valeur = "??";
        if (_connue) {
            var _brut = combat_stat_brute(_acteur, _id);
            if (_id == "hp" && _brut != undefined) {
                var _mx = combat_stat_brute(_acteur, "hp_max");
                if (_mx == undefined) _mx = _brut;
                _valeur = combat_analyse_nombre(_brut) + " / " + combat_analyse_nombre(_mx);
            } else if (_brut != undefined) {
                _valeur = combat_analyse_nombre(_brut);
            } else {
                _valeur = "-";
            }
            if (_id != "hp" && _ctrl.analyse_ouvert == _sid && _pack != undefined) {
                _valeur = combat_analyse_nombre(_pack.final);
            }
        }
        var _libelle = combat_analyse_stat_label(_id) + "    " + _valeur;
        if (!combat_analyse_en_detail(_ctrl)) {
            combat_analyse_ajouter(_rows, _sid, "detail", "", _libelle);
            continue;
        }
        var _marque = (_ctrl.analyse_ouvert == _sid) ? "–" : "+";
        combat_analyse_ajouter(_rows, _sid, "choix", "stat", _marque + "  " + _libelle);
        if (_ctrl.analyse_ouvert != _sid) continue;
        if (!_connue) {
            combat_analyse_ajouter(_rows, _sid + ":secret", "detail", "", "Pas encore découverte.");
            continue;
        }
        if (_pack == undefined || array_length(_pack.lines) <= 0) {
            var _lu = (_pack == undefined) ? "…" : combat_analyse_nombre(_pack.final);
            combat_analyse_ajouter(_rows, _sid + ":vide", "detail", "", "Aucun modificateur. Valeur lue : " + _lu);
        } else {
            for (var L = 0; L < array_length(_pack.lines); L++) {
                combat_analyse_ajouter(_rows, _sid + ":" + string(L), "detail", "", _pack.lines[L]);
            }
        }
        if (_id == "hp") {
            combat_analyse_ajouter(_rows, "stat:hp:note", "detail", "",
                "Le bandeau affiche les PV actuels / max. Les lignes au-dessus sont ce que la formule lit.");
        }
    }

    combat_analyse_ajouter(_rows, "sec_statuts", "section", "", "Statuts");
    var _sts = [];
    if (variable_instance_exists(_acteur, "combat_statuts") && is_array(_acteur.combat_statuts)) _sts = _acteur.combat_statuts;
    if (array_length(_sts) <= 0) {
        combat_analyse_ajouter(_rows, "statut_vide", "detail", "", "Aucun statut.");
    } else {
        for (var s = 0; s < array_length(_sts); s++) {
            var _e = _sts[s];
            var _eid = variable_struct_exists(_e, "id") ? _e.id : "";
            var _tours = variable_struct_exists(_e, "tours") ? _e.tours : 0;
            var _stacks = variable_struct_exists(_e, "stacks") ? _e.stacks : 1;
            var _uid = "statut:" + string(s) + ":" + string(_eid);
            var _slib = combat_statut_nom(_eid) + "    ×" + string(_stacks)
                + "    " + combat_analyse_tours_texte(_tours);
            if (!combat_analyse_en_detail(_ctrl)) {
                combat_analyse_ajouter(_rows, _uid, "detail", "", _slib);
                continue;
            }
            var _sm = (_ctrl.analyse_ouvert == _uid) ? "–" : "+";
            combat_analyse_ajouter(_rows, _uid, "choix", "statut", _sm + "  " + _slib);
            if (_ctrl.analyse_ouvert != _uid) continue;
            var _def = combat_statut_def(_eid);
            var _desc = "Pas de description.";
            if (is_struct(_def) && variable_struct_exists(_def, "description")) {
                var _tx = combat_menu_texte(_def.description);
                if (_tx != "") _desc = _tx;
            }
            combat_analyse_ajouter(_rows, _uid + ":desc", "detail", "", _desc);
        }
    }

    combat_analyse_rows_coup(_rows, _ctrl, _acteur, _ctrl.analyse_coup_i);
    combat_analyse_rows_moves(_rows, _ctrl, _acteur);
    if (combat_analyse_en_detail(_ctrl)) {
        combat_analyse_ajouter(_rows, "fermer", "choix", "fermer", "Fermer");
    }
    return _rows;
}

function combat_analyse_mesurer(_rows, _w) {
    draw_set_font(fnt_base);
    var _y = 0;
    var _out = [];
    for (var i = 0; i < array_length(_rows); i++) {
        var _r = _rows[i];
        var _indent = (_r.kind == "detail") ? 16 : 0;
        var _h = string_height_ext(_r.texte, 18, max(40, _w - _indent));
        if (_r.kind == "section") _h = max(20, _h);
        else _h = max(26, _h + 8);
        array_push(_out, {
            id: _r.id,
            kind: _r.kind,
            role: _r.role,
            texte: _r.texte,
            y: _y,
            h: _h,
            indent: _indent
        });
        _y += _h + 3;
    }
    return _out;
}

function combat_analyse_chips(_ctrl, _pan) {
    draw_set_font(fnt_base);
    var _liste = combat_analyse_vivants(_ctrl.analyse_camp);
    var _rects = [];
    var _x = _pan.x1 + 16;
    var _y = _pan.y1 + 104;
    var _max_x = _pan.x2 - 16;
    for (var i = 0; i < array_length(_liste); i++) {
        var _nom = combat_analyse_nom(_liste[i]);
        var _w = min(168, max(76, string_width(_nom) + 22));
        if (_x + _w > _max_x && _x > _pan.x1 + 16) {
            _x = _pan.x1 + 16;
            _y += 30;
        }
        array_push(_rects, {
            acteur: _liste[i],
            x1: _x,
            y1: _y,
            x2: _x + _w,
            y2: _y + 24,
            nom: _nom
        });
        _x += _w + 6;
    }
    return _rects;
}

function combat_analyse_geom(_ctrl) {
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _pan = combat_analyse_panneau(_gw, _gh, _ctrl.analyse_camp);
    var _chips = combat_analyse_chips(_ctrl, _pan);
    var _body = _pan.y1 + 92;
    if (array_length(_chips) > 0) _body = _chips[array_length(_chips) - 1].y2 + 12;
    var _bas = _pan.y2 - 48;
    if (_bas < _body + 40) _bas = _body + 40;
    var _wrap = (_pan.x2 - _pan.x1) - 36;
    var _rows = combat_analyse_mesurer(combat_analyse_rows(_ctrl), _wrap);
    var _total = 0;
    if (array_length(_rows) > 0) {
        var _last = _rows[array_length(_rows) - 1];
        _total = _last.y + _last.h;
    }
    return {
        pan: _pan,
        chips: _chips,
        rows: _rows,
        body_y: _body,
        body_h: _bas - _body,
        body_x1: _pan.x1 + 12,
        body_x2: _pan.x2 - 12,
        wrap: _wrap,
        total: _total
    };
}

function combat_analyse_nb_choix(_rows) {
    var _n = 0;
    for (var i = 0; i < array_length(_rows); i++) {
        if (_rows[i].kind == "choix") _n++;
    }
    return _n;
}

function combat_analyse_focus_pos(_rows, _id) {
    var _n = 0;
    var _at = 0;
    var _seen = false;
    for (var i = 0; i < array_length(_rows); i++) {
        if (_rows[i].kind != "choix") continue;
        if (_rows[i].id == _id) {
            _at = _n;
            _seen = true;
        }
        _n++;
    }
    if (!_seen) return 0;
    return _at;
}

function combat_analyse_focus_id_at(_rows, _pos) {
    var _n = 0;
    var _last = "";
    for (var i = 0; i < array_length(_rows); i++) {
        if (_rows[i].kind != "choix") continue;
        if (_n == _pos) return _rows[i].id;
        _last = _rows[i].id;
        _n++;
    }
    return _last;
}

function combat_analyse_row_id(_rows, _id) {
    for (var i = 0; i < array_length(_rows); i++) {
        if (_rows[i].id == _id) return _rows[i];
    }
    return undefined;
}

function combat_analyse_clamp_scroll(_ctrl, _total, _view_h) {
    var _maxs = max(0, _total - _view_h);
    if (_ctrl.analyse_scroll < 0) _ctrl.analyse_scroll = 0;
    if (_ctrl.analyse_scroll > _maxs) _ctrl.analyse_scroll = _maxs;
}

function combat_analyse_suivre(_ctrl, _geom) {
    var _rows = _geom.rows;
    for (var i = 0; i < array_length(_rows); i++) {
        if (_rows[i].id != _ctrl.analyse_focus_id) continue;
        var _top = _rows[i].y;
        var _bot = _top + _rows[i].h;
        if (_top < _ctrl.analyse_scroll) _ctrl.analyse_scroll = _top;
        else if (_bot > _ctrl.analyse_scroll + _geom.body_h) _ctrl.analyse_scroll = _bot - _geom.body_h;
        break;
    }
    combat_analyse_clamp_scroll(_ctrl, _geom.total, _geom.body_h);
}

function combat_analyse_hit_row(_geom, _scroll, _mx, _my) {
    if (_mx < _geom.body_x1 || _mx > _geom.body_x2) return -1;
    if (_my < _geom.body_y || _my > _geom.body_y + _geom.body_h) return -1;
    var _ly = _my - _geom.body_y + _scroll;
    var _rows = _geom.rows;
    for (var i = 0; i < array_length(_rows); i++) {
        if (_ly >= _rows[i].y && _ly < _rows[i].y + _rows[i].h) return i;
    }
    return -1;
}

function combat_analyse_hit_chip(_chips, _mx, _my) {
    for (var i = 0; i < array_length(_chips); i++) {
        var _c = _chips[i];
        if (point_in_rectangle(_mx, _my, _c.x1, _c.y1, _c.x2, _c.y2)) return i;
    }
    return -1;
}

function combat_analyse_activer(_ctrl, _row) {
    if (_row == undefined) return;
    if (_row.role == "fermer") {
        _ctrl.analyse_on = false;
        _ctrl.analyse_mange = true;
        return;
    }
    if (_row.role == "nav") {
        _ctrl.analyse_coup_i += 1;
        return;
    }
    if (_row.role == "stat" || _row.role == "statut" || _row.role == "move") {
        if (_ctrl.analyse_ouvert == _row.id) _ctrl.analyse_ouvert = "";
        else {
            _ctrl.analyse_ouvert = _row.id;
            _ctrl.analyse_cache_id = "";
        }
    }
}

function combat_analyse_valider_acteur(_ctrl) {
    if (instance_exists(_ctrl.analyse_acteur) && combat_acteur_est_vivant(_ctrl.analyse_acteur)) {
        _ctrl.analyse_gros_plan = true;
        return;
    }
    var _liste = combat_analyse_vivants(_ctrl.analyse_camp);
    _ctrl.analyse_acteur = (array_length(_liste) > 0) ? _liste[0] : noone;
    _ctrl.analyse_gros_plan = instance_exists(_ctrl.analyse_acteur);
    _ctrl.analyse_ouvert = "";
    _ctrl.analyse_focus_id = "";
    _ctrl.analyse_cache_id = "";
    if (!instance_exists(_ctrl.analyse_acteur)) _ctrl.analyse_detail = false;
}

/// @description Sous-menu ou visée : le clic sur un combattant reste au menu, il n'ouvre pas la fiche.
function combat_analyse_souris_au_menu() {
    if (!instance_exists(obj_combat)) return false;
    var _ctrl = instance_find(obj_turnBasedController, 0);
    if (!instance_exists(_ctrl) || _ctrl.etat_combat != "PLANNING") return false;
    var _c = obj_combat;
    if (variable_instance_exists(_c, "menu_ciblage") && instance_exists(_c.menu_ciblage) && _c.menu_ciblage.actif) return true;
    if (variable_instance_exists(_c, "menu_page") && is_string(_c.menu_page) && _c.menu_page != "") return true;
    return false;
}

function combat_analyse_step(_ctrl) {
    if (!instance_exists(_ctrl)) return;
    combat_analyse_assurer(_ctrl);
    if (!variable_instance_exists(_ctrl, "analyse_gros_plan")) _ctrl.analyse_gros_plan = false;
    if (!variable_instance_exists(_ctrl, "analyse_detail")) _ctrl.analyse_detail = false;
    if (!variable_instance_exists(_ctrl, "analyse_hover_temps")) _ctrl.analyse_hover_temps = 0;
    if (!variable_instance_exists(_ctrl, "analyse_hover_fait")) _ctrl.analyse_hover_fait = false;
    if (!variable_instance_exists(_ctrl, "analyse_hover_cible")) _ctrl.analyse_hover_cible = noone;
    _ctrl.analyse_mange = false;
    var _vise = variable_global_exists("combat_clic_vise") && global.combat_clic_vise;
    if (_vise) global.combat_clic_vise = false;
    _ctrl.analyse_clic_vise = _vise;
    if (_ctrl.etat_combat == "FIN" || _ctrl.etat_combat == "ORDRE_EGALITE") {
        _ctrl.analyse_on = false;
    } else {
        combat_analyse_step_corps(_ctrl);
    }
    if (_ctrl.analyse_on || _ctrl.analyse_mange) jeu_souris_relacher();
}

function combat_analyse_suivre_hover(_ctrl, _sous) {
    if (instance_exists(_sous) && _sous == _ctrl.analyse_hover_cible) {
        _ctrl.analyse_hover_temps += 1;
    } else {
        _ctrl.analyse_hover_cible = _sous;
        _ctrl.analyse_hover_temps = instance_exists(_sous) ? 1 : 0;
        _ctrl.analyse_hover_fait = false;
    }
    if (!instance_exists(_sous) || _ctrl.analyse_hover_fait) return;
    if (_ctrl.analyse_hover_temps < combat_analyse_hover_seuil()) return;
    _ctrl.analyse_hover_fait = true;
    if (_ctrl.analyse_on && _ctrl.analyse_acteur == _sous) return;
    combat_analyse_poser(_ctrl, _sous, false);
    _ctrl.analyse_mange = true;
}

function combat_analyse_clic_acteur(_ctrl, _acteur) {
    if (!instance_exists(_acteur)) return;
    if (_ctrl.analyse_on && _ctrl.analyse_acteur == _acteur) {
        if (!combat_analyse_en_detail(_ctrl)) {
            _ctrl.analyse_detail = true;
            _ctrl.analyse_ouvert = "";
            _ctrl.analyse_focus_id = "";
            _ctrl.analyse_cache_id = "";
        }
        return;
    }
    combat_analyse_poser(_ctrl, _acteur, false);
}

function combat_analyse_step_corps(_ctrl) {
    var _mx = device_mouse_x_to_gui(0);
    var _my = device_mouse_y_to_gui(0);
    var _cote = false;
    if (combat_analyse_touche_gauche()) {
        if (_ctrl.analyse_on) combat_analyse_deplacer(_ctrl, -1);
        else combat_analyse_ouvrir(_ctrl, "joueur", combat_analyse_defaut("joueur"), true);
        _ctrl.analyse_mange = true;
        _cote = true;
    } else if (combat_analyse_touche_droite()) {
        if (_ctrl.analyse_on) combat_analyse_deplacer(_ctrl, 1);
        else combat_analyse_ouvrir(_ctrl, "ennemi", combat_analyse_defaut("ennemi"), true);
        _ctrl.analyse_mange = true;
        _cote = true;
    }

    var _sur = false;
    if (_ctrl.analyse_on) {
        var _pan0 = combat_analyse_panneau(display_get_gui_width(), display_get_gui_height(), _ctrl.analyse_camp);
        _sur = point_in_rectangle(_mx, _my, _pan0.x1, _pan0.y1, _pan0.x2, _pan0.y2);
    }
    var _sous = noone;
    if (!_sur) _sous = combat_analyse_acteur_sous(_mx, _my);
    _ctrl.analyse_hover = _sous;
    if (!_ctrl.analyse_on && combat_analyse_souris_au_menu()) {
        _ctrl.analyse_hover = noone;
        _ctrl.analyse_hover_cible = noone;
        _ctrl.analyse_hover_temps = 0;
        _ctrl.analyse_hover_fait = false;
        return;
    }
    combat_analyse_suivre_hover(_ctrl, _sous);

    // Le clic sur un combattant ouvre l'analyse même pendant le verrou souris.
    // Un clic qui vient de confirmer une visée ne compte pas : il a déjà lancé le coup.
    var _clic = mouse_check_button_pressed(mb_left);
    if (_ctrl.analyse_clic_vise || combat_analyse_souris_au_menu()) _clic = false;

    if (!_ctrl.analyse_on) {
        if (_clic && instance_exists(_sous)) {
            combat_analyse_poser(_ctrl, _sous, false);
            _ctrl.analyse_mange = true;
        }
        return;
    }

    if (keyboard_check_pressed(vk_escape) || InputPressed(INPUT_VERB.PAUSE) || InputPressed(INPUT_VERB.CANCEL)) {
        if (combat_analyse_en_detail(_ctrl)) {
            _ctrl.analyse_detail = false;
            _ctrl.analyse_ouvert = "";
            _ctrl.analyse_focus_id = "";
            _ctrl.analyse_cache_id = "";
        } else {
            _ctrl.analyse_on = false;
        }
        _ctrl.analyse_mange = true;
        return;
    }

    combat_analyse_valider_acteur(_ctrl);

    if (!_cote) {
        var _dir = 0;
        if (InputPressed(INPUT_VERB.RIGHT)) _dir = 1;
        else if (InputPressed(INPUT_VERB.LEFT)) _dir = -1;
        if (_dir != 0) {
            combat_analyse_deplacer(_ctrl, _dir);
            _ctrl.analyse_mange = true;
        }
    }

    combat_analyse_rafraichir(_ctrl);
    var _geom = combat_analyse_geom(_ctrl);
    var _detail = combat_analyse_en_detail(_ctrl);

    var _wheel = mouse_wheel_up() - mouse_wheel_down();
    if (_wheel != 0 && _sur) {
        _ctrl.analyse_scroll -= _wheel * 42;
        _ctrl.analyse_mange = true;
    }

    var _nb = combat_analyse_nb_choix(_geom.rows);
    if (_detail && _nb > 0 && !_cote) {
        var _pos = combat_analyse_focus_pos(_geom.rows, _ctrl.analyse_focus_id);
        var _bouge = false;
        if (InputRepeat(INPUT_VERB.UP, 0, 8, 16)) {
            _pos = combat_analyse_mod(_pos - 1, _nb);
            _bouge = true;
        } else if (InputRepeat(INPUT_VERB.DOWN, 0, 8, 16)) {
            _pos = combat_analyse_mod(_pos + 1, _nb);
            _bouge = true;
        }
        if (_bouge) {
            _ctrl.analyse_focus_id = combat_analyse_focus_id_at(_geom.rows, _pos);
            _ctrl.analyse_mange = true;
        }
    }

    if (!variable_instance_exists(_ctrl, "analyse_mx")) {
        _ctrl.analyse_mx = _mx;
        _ctrl.analyse_my = _my;
    }
    var _souris_bouge = point_distance(_mx, _my, _ctrl.analyse_mx, _ctrl.analyse_my) > 2;
    _ctrl.analyse_mx = _mx;
    _ctrl.analyse_my = _my;
    var _hit = combat_analyse_hit_row(_geom, _ctrl.analyse_scroll, _mx, _my);
    if (_detail && _souris_bouge && _hit >= 0 && _geom.rows[_hit].kind == "choix") {
        _ctrl.analyse_focus_id = _geom.rows[_hit].id;
    }
    var _chip = combat_analyse_hit_chip(_geom.chips, _mx, _my);

    var _valider = InputPressed(INPUT_VERB.ACCEPT) || keyboard_check_pressed(vk_enter);
    if (_valider) {
        if (!_detail) {
            if (instance_exists(_ctrl.analyse_acteur)) {
                _ctrl.analyse_detail = true;
                _ctrl.analyse_ouvert = "";
                _ctrl.analyse_focus_id = "";
                _ctrl.analyse_cache_id = "";
                _ctrl.analyse_mange = true;
            }
        } else if (_nb > 0) {
            var _idv = _ctrl.analyse_focus_id;
            if (_idv == "") _idv = combat_analyse_focus_id_at(_geom.rows, 0);
            combat_analyse_activer(_ctrl, combat_analyse_row_id(_geom.rows, _idv));
            _ctrl.analyse_mange = true;
            combat_analyse_rafraichir(_ctrl);
        }
    }

    if (_clic) {
        if (_chip >= 0) {
            combat_analyse_clic_acteur(_ctrl, _geom.chips[_chip].acteur);
            _ctrl.analyse_mange = true;
        } else if (_detail && _hit >= 0 && _geom.rows[_hit].kind == "choix") {
            combat_analyse_activer(_ctrl, _geom.rows[_hit]);
            _ctrl.analyse_mange = true;
            combat_analyse_rafraichir(_ctrl);
        } else if (instance_exists(_sous)) {
            combat_analyse_clic_acteur(_ctrl, _sous);
            _ctrl.analyse_mange = true;
        }
    }

    if (!_ctrl.analyse_on) return;
    combat_analyse_rafraichir(_ctrl);
    _geom = combat_analyse_geom(_ctrl);
    if (combat_analyse_en_detail(_ctrl) && _ctrl.analyse_focus_id == "" && combat_analyse_nb_choix(_geom.rows) > 0) {
        _ctrl.analyse_focus_id = combat_analyse_focus_id_at(_geom.rows, 0);
    }
    combat_analyse_suivre(_ctrl, _geom);
}

/// @description Mémorise le coup sur la cible (les 4 derniers, le plus récent en premier).
function combat_analyse_noter_coup(_cible, _fiche) {
    if (!instance_exists(_cible) || !is_struct(_fiche)) return;
    var _old = [];
    if (variable_instance_exists(_cible, "analyse_coups") && is_array(_cible.analyse_coups)) {
        _old = _cible.analyse_coups;
    }
    var _nxt = [_fiche];
    var _garde = min(3, array_length(_old));
    for (var i = 0; i < _garde; i++) array_push(_nxt, _old[i]);
    _cible.analyse_coups = _nxt;
}

/// @description Fiche lisible du coup. Les termes viennent de la même expression que formule_eval.
function combat_analyse_fiche_coup(_attaquant, _move, _expr, _ctx, _ev, _etapes, _final, _hp_avant) {
    var _ok = is_struct(_ev) && variable_struct_exists(_ev, "ok") && _ev.ok;
    var _err = "";
    var _brut = 0;
    if (is_struct(_ev)) {
        if (variable_struct_exists(_ev, "err")) _err = string(_ev.err);
        if (_ok && variable_struct_exists(_ev, "value")) _brut = _ev.value;
    }
    var _termes = [];
    var _noms = formule_noms();
    var _expr_s = string(_expr);
    for (var i = 0; i < array_length(_noms); i++) {
        var _nom = _noms[i];
        if (!formule_nom_present(_expr_s, _nom)) continue;
        var _v = 0;
        if (is_struct(_ctx) && variable_struct_exists(_ctx, _nom)) _v = _ctx[$ _nom];
        array_push(_termes, { nom: _nom, valeur: _v });
    }
    var _move_nom = combat_move_nom(_move);
    if (!is_array(_etapes)) _etapes = [];
    var _cat = TYPE_MOOV.NOTHING;
    if (instance_exists(_move) && variable_instance_exists(_move, "categorie")) _cat = _move.categorie;
    var _paire = combat_coup_paire(_cat);
    var _stats_ligne = "";
    if (is_struct(_ctx)) {
        var _vit_l = variable_struct_exists(_ctx, "lanceur.vitesse") ? _ctx[$ "lanceur.vitesse"] : 0;
        _stats_ligne = "Vitesse " + combat_analyse_nombre(_vit_l);
        if (_paire.off != "") {
            var _cle_off = "lanceur." + _paire.off;
            var _cle_def = "receveur." + _paire.def;
            var _ov = variable_struct_exists(_ctx, _cle_off) ? _ctx[$ _cle_off] : 0;
            var _dv = variable_struct_exists(_ctx, _cle_def) ? _ctx[$ _cle_def] : 0;
            var _vit_r = variable_struct_exists(_ctx, "receveur.vitesse") ? _ctx[$ "receveur.vitesse"] : 0;
            _stats_ligne = combat_analyse_stat_label(_paire.off) + " " + combat_analyse_nombre(_ov)
                + "   ·   Vitesse " + combat_analyse_nombre(_vit_l)
                + "    →    " + combat_analyse_stat_label(_paire.def) + " " + combat_analyse_nombre(_dv)
                + "   ·   Vitesse " + combat_analyse_nombre(_vit_r);
        }
    }
    return {
        attaquant: combat_analyse_nom(_attaquant),
        move: _move_nom,
        stats_ligne: _stats_ligne,
        expression: _expr_s,
        ok: _ok,
        err: _err,
        brut: _brut,
        termes: _termes,
        etapes: _etapes,
        final: _final,
        hp_avant: _hp_avant,
        hp_apres: max(0, _hp_avant - _final)
    };
}

function combat_analyse_anneau(_acteur, _col) {
    if (!instance_exists(_acteur)) return;
    var _p = combat_cam_acteur_pos(_acteur);
    var _t = combat_cam_transform_pos(_p.x, _p.y);
    var _ray = 26 * max(1.2, _t.scale);
    draw_set_alpha(0.95);
    draw_set_color(_col);
    draw_circle(_t.x, _t.y - 6 * _t.scale, _ray, true);
    draw_set_alpha(1);
    draw_set_color(c_white);
}

function combat_analyse_draw() {
    var _ctrl = obj_turnBasedController;
    if (!instance_exists(_ctrl) || _ctrl.etat_combat == "FIN") return;
    combat_analyse_assurer(_ctrl);

    if (instance_exists(_ctrl.analyse_hover) && _ctrl.analyse_hover != _ctrl.analyse_acteur) {
        combat_analyse_anneau(_ctrl.analyse_hover, c_white);
    }
    if (_ctrl.analyse_on && instance_exists(_ctrl.analyse_acteur)) {
        combat_analyse_anneau(_ctrl.analyse_acteur, make_color_rgb(255, 209, 102));
    }
    if (!_ctrl.analyse_on) return;

    draw_set_font(fnt_base);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_alpha(1);

    var _geom = combat_analyse_geom(_ctrl);
    var _pan = _geom.pan;
    var _camp = _ctrl.analyse_camp;
    var _bord = (_camp == "ennemi") ? make_color_rgb(176, 86, 86) : make_color_rgb(86, 140, 196);
    combat_hud_panel(_pan.x1, _pan.y1, _pan.x2, _pan.y2, _bord);
    draw_set_color(make_color_rgb(255, 209, 102));
    if (_camp == "ennemi") draw_rectangle(_pan.x1, _pan.y1, _pan.x1 + 3, _pan.y2, false);
    else draw_rectangle(_pan.x2 - 3, _pan.y1, _pan.x2, _pan.y2, false);

    draw_set_color(make_color_rgb(255, 209, 102));
    draw_text(_pan.x1 + 16, _pan.y1 + 10, "Analyse  ·  " + combat_analyse_zone_nom(_camp));

    var _acteur = _ctrl.analyse_acteur;
    draw_set_color(c_white);
    if (!instance_exists(_acteur)) {
        draw_text(_pan.x1 + 16, _pan.y1 + 36, "Personne sur cette zone.");
    } else {
        draw_text(_pan.x1 + 16, _pan.y1 + 34, combat_analyse_nom(_acteur));
        var _role = combat_acteur_est_dresseur(_acteur) ? "Dresseur" : "Créature";
        var _talent = combat_analyse_talent(_acteur);
        if (variable_instance_exists(_acteur, "niveau")) _role += "   ·   Nv " + string(_acteur.niveau);
        if (variable_instance_exists(_acteur, "nature_id")) _role += "   ·   " + progression_nature_nom(_acteur.nature_id);
        if (_talent != "") _role += "   ·   " + _talent;
        if (variable_instance_exists(_acteur, "case_")) _role += "   ·   " + combat_menu_label_case(_acteur.case_);
        draw_set_color(make_color_rgb(180, 196, 220));
        draw_text(_pan.x1 + 16, _pan.y1 + 56, _role);
        var _hp = variable_instance_exists(_acteur, "hp") ? _acteur.hp : 0;
        var _hm = variable_instance_exists(_acteur, "hp_max") ? _acteur.hp_max : _hp;
        var _bw = min(220, (_pan.x2 - _pan.x1) - 150);
        combat_hud_barre_hp(_pan.x1 + 16 + _bw * 0.5, _pan.y1 + 78, _hp, max(1, _hm), _bw);
        draw_set_color(c_white);
        draw_text(_pan.x1 + 24 + _bw, _pan.y1 + 74, combat_analyse_nombre(_hp) + " / " + combat_analyse_nombre(_hm));
    }

    for (var c = 0; c < array_length(_geom.chips); c++) {
        var _ch = _geom.chips[c];
        var _sel = (_ch.acteur == _acteur);
        if (_sel) {
            draw_set_color(make_color_rgb(48, 64, 96));
            draw_rectangle(_ch.x1, _ch.y1, _ch.x2, _ch.y2, false);
            draw_set_color(make_color_rgb(255, 209, 102));
        } else {
            draw_set_color(make_color_rgb(36, 44, 68));
            draw_rectangle(_ch.x1, _ch.y1, _ch.x2, _ch.y2, false);
            draw_set_color(make_color_rgb(150, 168, 198));
        }
        draw_rectangle(_ch.x1, _ch.y1, _ch.x2, _ch.y2, true);
        draw_set_color(_sel ? c_white : make_color_rgb(210, 218, 232));
        draw_text(_ch.x1 + 8, _ch.y1 + 4, _ch.nom);
    }

    var _rows = _geom.rows;
    for (var i = 0; i < array_length(_rows); i++) {
        var _r = _rows[i];
        var _y = _geom.body_y + _r.y - _ctrl.analyse_scroll;
        if (_y < _geom.body_y - 1 || _y > _geom.body_y + _geom.body_h) continue;
        var _x = _geom.body_x1 + _r.indent;
        if (_r.kind == "choix" && _r.id == _ctrl.analyse_focus_id) {
            draw_set_alpha(1);
            draw_set_color(make_color_rgb(36, 54, 92));
            draw_rectangle(_geom.body_x1, _y, _geom.body_x2, _y + _r.h, false);
        }
        if (_r.kind == "section") draw_set_color(make_color_rgb(255, 209, 102));
        else if (_r.id == "coup_fin") draw_set_color(make_color_rgb(255, 220, 140));
        else if (_r.id == "coup_expr") draw_set_color(make_color_rgb(186, 214, 255));
        else if (_r.kind == "detail") draw_set_color(make_color_rgb(168, 186, 214));
        else draw_set_color(c_white);
        draw_text_ext(_x, _y + 2, _r.texte, 18, max(40, _geom.wrap - _r.indent));
    }

    draw_set_color(make_color_rgb(140, 156, 180));
    var _aide = "A ←  ·  E →    au bout du camp, l'autre    ·    Entrée : spécifications    ·    Échap ferme";
    if (combat_analyse_en_detail(_ctrl)) {
        _aide = "↑ ↓ une ligne    ·    Entrée déplie    ·    A ←  E → l'autre camp    ·    Échap revient";
    }
    draw_text_ext(_pan.x1 + 16, _pan.y2 - 42, _aide, 16, max(80, _pan.x2 - _pan.x1 - 32));
    draw_set_alpha(1);
    draw_set_color(c_white);
}

function combat_analyse_test() {
    var _ok = true;
    var _p = combat_analyse_panneau(1280, 720, "joueur");
    if (!(_p.x2 < 640 && _p.x1 < 40)) _ok = false;
    var _e = combat_analyse_panneau(1280, 720, "ennemi");
    if (!(_e.x1 > 640 && _e.x2 > 1200)) _ok = false;
    if (!(combat_analyse_ecran_acteur("joueur") > 0.6)) _ok = false;
    if (!(combat_analyse_ecran_acteur("ennemi") < 0.4)) _ok = false;
    if (!(combat_analyse_zone_x("joueur") < 0.4 && combat_analyse_zone_x("ennemi") > 0.6)) _ok = false;
    if (!(combat_analyse_zone_cam_x("joueur") < combat_analyse_zone_x("joueur"))) _ok = false;
    if (!(combat_analyse_zone_cam_x("ennemi") > combat_analyse_zone_x("ennemi"))) _ok = false;
    if (!(combat_analyse_zoom_zone() < combat_analyse_zoom())) _ok = false;
    if (combat_analyse_hover_seuil() < 2) _ok = false;
    if (combat_analyse_montre_capacites("joueur")) _ok = false;
    if (!combat_analyse_montre_capacites("ennemi")) _ok = false;
    if (combat_analyse_tours_texte(2) != "2 tours restants") _ok = false;
    if (combat_analyse_tours_texte(-1) != "sans limite de tours") _ok = false;
    if (combat_analyse_tours_texte(1) != "1 tour restant") _ok = false;
    return _ok;
}
