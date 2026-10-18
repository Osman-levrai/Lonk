// ================================================
// scr_progression — niveau, nature, PT, PE, évolution
// voir docs/19-progression.md
// ================================================

function progression_stats_ids() {
    return ["hp", "attaque", "defense", "attaque_spe", "defense_spe", "vitesse"];
}

function progression_niveau_min() { return max(1, floor(regle_get("progression.niveau_min", 1))); }
function progression_niveau_max() { return max(progression_niveau_min(), floor(regle_get("progression.niveau_max", 100))); }
function progression_niveau_defaut() {
    return clamp(floor(regle_get("progression.niveau_defaut", 1)), progression_niveau_min(), progression_niveau_max());
}
function progression_pt_max() { return max(0, floor(regle_get("progression.pt_max", 15))); }
function progression_pe_max() { return max(0, floor(regle_get("progression.pe_max", 15))); }

function progression_lire_nombre(_v, _def) {
    if (is_real(_v)) return _v;
    if (is_string(_v) && _v != "") return real(_v);
    return _def;
}

function progression_stat_libelle(_stat) {
    if (_stat == "hp") return "PV";
    if (_stat == "attaque") return "ATQ";
    if (_stat == "defense") return "DEF";
    if (_stat == "attaque_spe") return "ASP";
    if (_stat == "defense_spe") return "DSP";
    if (_stat == "vitesse") return "VIT";
    return string(_stat);
}

/// @description « ATQ +   VIT − », ou "" pour la nature neutre.
function progression_nature_tendance(_id) {
    var _n = progression_nature_trouver(_id);
    var _plus = string(_n[$ "plus"] ?? "");
    var _moins = string(_n[$ "moins"] ?? "");
    if (_plus == "" && _moins == "") return "";
    return progression_stat_libelle(_plus) + " +    " + progression_stat_libelle(_moins) + " −";
}

function progression_jauge_copier(_src, _max) {
    var _out = {};
    var _ids = progression_stats_ids();
    var _plafond = max(0, floor(_max));
    for (var i = 0; i < array_length(_ids); i++) {
        var _k = _ids[i];
        var _v = 0;
        if (is_struct(_src) && variable_struct_exists(_src, _k)) _v = floor(progression_lire_nombre(_src[$ _k], 0));
        _out[$ _k] = clamp(_v, 0, _plafond);
    }
    return _out;
}

function progression_jauge_tirer(_max) {
    var _out = {};
    var _ids = progression_stats_ids();
    var _plafond = max(0, floor(_max));
    for (var i = 0; i < array_length(_ids); i++) {
        var _v = 0;
        if (_plafond > 0) _v = irandom(_plafond);
        _out[$ _ids[i]] = _v;
    }
    return _out;
}

/// @description Une génération : niveau 1, nature et PT tirés, PE à 0. Les bases restent celles de l'espèce.
function progression_generer(_courbe) {
    var _arr = progression_natures();
    var _nat = "neutre";
    var _nn = array_length(_arr);
    if (_nn > 0) {
        var _pick = _arr[irandom(_nn - 1)];
        if (is_struct(_pick)) _nat = string(_pick[$ "id"] ?? "neutre");
    }
    var _c = string(_courbe);
    if (_c == "") _c = "moyenne";
    return {
        niveau: progression_niveau_defaut(),
        xp: 0,
        nature: string(progression_nature_trouver(_nat)[$ "id"] ?? "neutre"),
        pt: progression_jauge_tirer(progression_pt_max()),
        pe: progression_jauge_copier(undefined, progression_pe_max()),
        courbe_xp: _c
    };
}

function progression_normaliser(_gen, _courbe) {
    var _niveau = progression_niveau_min();
    var _xp = 0;
    var _nature = "neutre";
    var _c = string(_courbe);
    if (is_struct(_gen)) {
        if (variable_struct_exists(_gen, "niveau")) _niveau = floor(progression_lire_nombre(_gen.niveau, _niveau));
        if (variable_struct_exists(_gen, "xp")) _xp = floor(progression_lire_nombre(_gen.xp, 0));
        if (variable_struct_exists(_gen, "nature")) _nature = string(_gen.nature);
        if (variable_struct_exists(_gen, "courbe_xp") && string(_gen.courbe_xp) != "") _c = string(_gen.courbe_xp);
    }
    if (_c == "") _c = "moyenne";
    return {
        niveau: clamp(_niveau, progression_niveau_min(), progression_niveau_max()),
        xp: max(0, _xp),
        nature: string(progression_nature_trouver(_nature)[$ "id"] ?? "neutre"),
        pt: progression_jauge_copier(is_struct(_gen) ? _gen[$ "pt"] : undefined, progression_pt_max()),
        pe: progression_jauge_copier(is_struct(_gen) ? _gen[$ "pe"] : undefined, progression_pe_max()),
        courbe_xp: _c
    };
}

/// @description Consomme la génération posée par l'aventure pour cet id, sinon undefined (on en tire une neuve).
///              progression_file est une file d'individus : deux fois la même espèce gardent chacune leur tirage.
function progression_generation_prendre(_id) {
    var _sid = string(_id);
    if (variable_global_exists("progression_file") && is_array(global.progression_file)) {
        for (var _fi = 0; _fi < array_length(global.progression_file); _fi++) {
            var _it = global.progression_file[_fi];
            if (!is_struct(_it) || string(_it[$ "espece"] ?? "") != _sid) continue;
            array_delete(global.progression_file, _fi, 1);
            var _fg = _it[$ "gen"];
            if (!is_struct(_fg)) return undefined;
            _fg.prog_uid = string(_it[$ "uid"] ?? "");
            return _fg;
        }
    }
    if (variable_global_exists("progression_joueurs") && is_struct(global.progression_joueurs) && variable_struct_exists(global.progression_joueurs, _sid)) {
        var _g = global.progression_joueurs[$ _sid];
        struct_remove(global.progression_joueurs, _sid);
        return _g;
    }
    if (variable_global_exists("progression_sauvage") && is_struct(global.progression_sauvage)
    && variable_global_exists("progression_sauvage_id") && string(global.progression_sauvage_id) == _sid) {
        var _s = global.progression_sauvage;
        global.progression_sauvage = undefined;
        global.progression_sauvage_id = "";
        return _s;
    }
    return undefined;
}

function progression_files_vider() {
    global.progression_joueurs = undefined;
    global.progression_file = undefined;
    global.progression_sauvage = undefined;
    global.progression_sauvage_id = "";
    global.progression_reserve = undefined;
}

function progression_exporter(_inst) {
    if (!instance_exists(_inst)) return undefined;
    return {
        niveau: variable_instance_exists(_inst, "niveau") ? _inst.niveau : progression_niveau_min(),
        xp: variable_instance_exists(_inst, "xp") ? _inst.xp : 0,
        nature: variable_instance_exists(_inst, "nature_id") ? string(_inst.nature_id) : "neutre",
        pt: progression_jauge_copier(variable_instance_exists(_inst, "pt") ? _inst.pt : undefined, progression_pt_max()),
        pe: progression_jauge_copier(variable_instance_exists(_inst, "pe") ? _inst.pe : undefined, progression_pe_max()),
        courbe_xp: variable_instance_exists(_inst, "courbe_xp") ? string(_inst.courbe_xp) : "moyenne"
    };
}

function progression_natures() {
    var _arr = regle_get("progression.natures", undefined);
    if (is_array(_arr) && array_length(_arr) > 0) return _arr;
    return [
        { id: "neutre", nom: { fr: "Neutre", eng: "Neutral", jap: "まじめ" }, plus: "", moins: "" },
        { id: "fonceuse", nom: { fr: "Fonceuse", eng: "Bold", jap: "ゆうかん" }, plus: "attaque", moins: "vitesse" },
        { id: "calme", nom: { fr: "Calme", eng: "Calm", jap: "おだやか" }, plus: "defense", moins: "attaque" },
        { id: "vive", nom: { fr: "Vive", eng: "Quick", jap: "ようき" }, plus: "vitesse", moins: "defense" },
        { id: "specialiste", nom: { fr: "Spécialiste", eng: "Modest", jap: "ひかえめ" }, plus: "attaque_spe", moins: "attaque" },
        { id: "gardienne", nom: { fr: "Gardienne", eng: "Careful", jap: "しんちょう" }, plus: "defense_spe", moins: "attaque_spe" }
    ];
}

function progression_nature_trouver(_id) {
    var _arr = progression_natures();
    var _cle = string(_id);
    for (var i = 0; i < array_length(_arr); i++) {
        var _n = _arr[i];
        if (is_struct(_n) && string(_n[$ "id"] ?? "") == _cle) return _n;
    }
    return { id: "neutre", nom: { fr: "Neutre", eng: "Neutral", jap: "まじめ" }, plus: "", moins: "" };
}

function progression_nature_nom(_id) {
    var _n = progression_nature_trouver(_id);
    var _nom = _n[$ "nom"];
    if (is_struct(_nom)) {
        var _t = _nom[$ global.langue];
        if (is_string(_t) && _t != "") return _t;
        if (is_string(_nom[$ "fr"])) return _nom.fr;
    }
    return string(_n[$ "id"] ?? "neutre");
}

function progression_nature_mult(_nature_id, _stat) {
    if (_stat == "hp") return 1;
    var _n = progression_nature_trouver(_nature_id);
    if (string(_n[$ "plus"] ?? "") == _stat) return regle_get("progression.nature_bonus", 1.1);
    if (string(_n[$ "moins"] ?? "") == _stat) return regle_get("progression.nature_malus", 0.9);
    return 1;
}

/// @description Formule façon génération 3, avec PT et PE plafonnés (défaut 15).
function prog_stat(_base, _niveau, _pt, _pe, _nature, _est_pv) {
    var _niv = clamp(floor(_niveau), progression_niveau_min(), progression_niveau_max());
    var _ptv = clamp(floor(_pt), 0, progression_pt_max());
    var _pev = clamp(floor(_pe), 0, progression_pe_max());
    var _inner = (2 * _base + _ptv + floor(_pev / 4)) * _niv / 100;
    if (_est_pv) return floor(_inner) + _niv + 10;
    var _nat = _nature;
    if (!is_real(_nat) || _nat <= 0) _nat = 1;
    return floor((floor(_inner) + 5) * _nat);
}

function progression_courbe_id(_nom) {
    var _c = string(_nom);
    if (_c == "rapide" || _c == "moyenne_rapide" || _c == "moyenne_lente" || _c == "lente" || _c == "erratique" || _c == "fluctuante") return _c;
    if (_c == "moyenne" || _c == "") return "moyenne_rapide";
    return "moyenne_rapide";
}

function progression_courbe_nom(_nom) {
    var _id = progression_courbe_id(_nom);
    if (_id == "rapide") return "Rapide";
    if (_id == "moyenne_lente") return "Moyenne lente";
    if (_id == "lente") return "Lente";
    if (_id == "erratique") return "Erratique";
    if (_id == "fluctuante") return "Fluctuante";
    return "Moyenne rapide";
}

function progression_courbe_coeff(_nom) {
    if (is_real(_nom)) return _nom;
    var _id = progression_courbe_id(_nom);
    if (_id == "rapide") return 0.8;
    if (_id == "lente") return 1.25;
    if (_id == "moyenne_lente") return 1.2;
    return 1;
}

function progression_xp_erratique(_n) {
    var _n3 = _n * _n * _n;
    if (_n < 50) return floor(_n3 * (100 - _n) / 50);
    if (_n < 68) return floor(_n3 * (150 - _n) / 100);
    if (_n < 98) return floor(_n3 * floor((1911 - 10 * _n) / 3) / 500);
    return floor(_n3 * (160 - _n) / 100);
}

function progression_xp_fluctuante(_n) {
    var _n3 = _n * _n * _n;
    if (_n < 15) return floor(_n3 * (floor((_n + 1) / 3) + 24) / 50);
    if (_n < 36) return floor(_n3 * (_n + 14) / 50);
    return floor(_n3 * (floor(_n / 2) + 32) / 50);
}

/// @description XP totale pour atteindre le niveau n. _courbe : id, ou un coeff réel (n³).
function progression_xp_total(_niveau, _courbe) {
    var _n = floor(_niveau);
    if (_n <= 1) return 0;
    if (is_real(_courbe)) return max(0, floor(_courbe * _n * _n * _n));
    var _id = progression_courbe_id(_courbe);
    var _n3 = _n * _n * _n;
    if (_id == "rapide") return floor((4 * _n3) / 5);
    if (_id == "lente") return floor((5 * _n3) / 4);
    if (_id == "moyenne_lente") return max(0, floor((6 * _n3) / 5 - 15 * _n * _n + 100 * _n - 140));
    if (_id == "erratique") return progression_xp_erratique(_n);
    if (_id == "fluctuante") return progression_xp_fluctuante(_n);
    return _n3;
}

function progression_xp_cout(_niveau, _coeff) {
    var _n = max(1, floor(_niveau));
    var _c = progression_xp_total(_n + 1, _coeff) - progression_xp_total(_n, _coeff);
    if (_c < 1) return 1;
    return _c;
}

function progression_appliquer_xp(_niveau, _xp, _gain, _coeff, _max) {
    var _niv = clamp(floor(_niveau), progression_niveau_min(), _max);
    var _cur = max(0, floor(_xp)) + max(0, floor(_gain));
    var _avant = _niv;
    while (_niv < _max) {
        var _cout = progression_xp_cout(_niv, _coeff);
        if (_cur < _cout) break;
        _cur -= _cout;
        _niv += 1;
    }
    if (_niv >= _max) _cur = 0;
    return { niveau: _niv, xp: _cur, avant: _avant };
}

function progression_doit_evoluer(_avant, _apres, _seuil) {
    return _seuil > 0 && _avant < _seuil && _apres >= _seuil;
}

function progression_data_espece(_inst) {
    if (!instance_exists(_inst) || !variable_instance_exists(_inst, "data_id")) return undefined;
    if (!variable_struct_exists(global.data_creatures, _inst.data_id)) return undefined;
    return global.data_creatures[$ _inst.data_id];
}

function progression_evolution_de(_data) {
    if (!is_struct(_data)) return undefined;
    var _e = _data[$ "evolution"];
    if (!is_struct(_e)) return undefined;
    if (string(_e[$ "methode"] ?? "") != "niveau") return undefined;
    var _vers = string(_e[$ "vers"] ?? "");
    var _niv = floor(progression_lire_nombre(_e[$ "niveau"], 0));
    if (_vers == "" || _niv <= 0) return undefined;
    if (!variable_struct_exists(global.data_creatures, _vers)) return undefined;
    return { vers: _vers, niveau: _niv };
}

function progression_evolution_texte(_data) {
    var _e = progression_evolution_de(_data);
    if (_e == undefined) return "N'évolue pas";
    var _nom = _e.vers;
    var _c = global.data_creatures[$ _e.vers];
    if (is_struct(_c) && is_struct(_c[$ "nom"])) {
        var _t = _c.nom[$ global.langue];
        if (is_string(_t) && _t != "") _nom = _t;
    }
    return "Niveau " + string(_e.niveau) + " → " + _nom;
}

/// @description Stats finales. Sans _gen : niveau 1, PT 0, PE 0, nature neutre (les bases communes).
function progression_fiche_calcul(_data, _id, _gen = undefined) {
    var _courbe = "moyenne";
    if (is_struct(_data) && variable_struct_exists(_data, "courbe_xp")) _courbe = string(_data.courbe_xp);
    var _g = is_struct(_gen)
        ? progression_normaliser(_gen, _courbe)
        : {
            niveau: progression_niveau_min(),
            xp: 0,
            nature: "neutre",
            pt: progression_jauge_copier(undefined, progression_pt_max()),
            pe: progression_jauge_copier(undefined, progression_pe_max()),
            courbe_xp: _courbe
        };
    var _base = is_struct(_data) ? _data[$ "stats"] : undefined;
    var _ids = progression_stats_ids();
    var _out = {
        niveau: _g.niveau,
        xp: _g.xp,
        nature: _g.nature,
        pt: _g.pt,
        pe: _g.pe,
        courbe_xp: _g.courbe_xp,
        stats: {}
    };
    for (var i = 0; i < array_length(_ids); i++) {
        var _k = _ids[i];
        var _b = 1;
        if (is_struct(_base) && variable_struct_exists(_base, _k)) _b = progression_lire_nombre(_base[$ _k], 1);
        _out.stats[$ _k] = prog_stat(_b, _g.niveau, _g.pt[$ _k] ?? 0, _g.pe[$ _k] ?? 0, progression_nature_mult(_g.nature, _k), _k == "hp");
    }
    return _out;
}

function progression_init_creature(_inst, _data) {
    if (!instance_exists(_inst) || _inst.object_index != obj_creature) return;
    if (variable_instance_exists(_inst, "prog_fige") && _inst.prog_fige) return;
    progression_poser_individu(_inst, _data, _inst.data_id);
    progression_ecrire_stats(_inst, -1);
    progression_coups_equiper(_inst);
    progression_apprendre_jusqua(_inst, _inst.niveau, false);
    _inst.evo_t = -1;
    if (!variable_instance_exists(_inst, "prog_origine") || string(_inst.prog_origine) == "") {
        _inst.prog_origine = string(_inst.data_id);
    }
}

function progression_poser_individu(_inst, _data, _id) {
    var _courbe = "moyenne";
    if (is_struct(_data) && variable_struct_exists(_data, "courbe_xp")) _courbe = string(_data.courbe_xp);
    var _recu = progression_generation_prendre(_id);
    var _uid = "";
    if (is_struct(_recu) && variable_struct_exists(_recu, "prog_uid")) _uid = string(_recu.prog_uid);
    var _gen = is_struct(_recu) ? progression_normaliser(_recu, _courbe) : progression_generer(_courbe);
    _inst.prog_uid = _uid;
    _inst.coups_appris = progression_coups_copier(is_struct(_recu) ? _recu[$ "coups"] : []);
    _inst.niveau = _gen.niveau;
    _inst.xp = _gen.xp;
    _inst.nature_id = _gen.nature;
    _inst.pt = _gen.pt;
    _inst.pe = _gen.pe;
    _inst.courbe_xp = _gen.courbe_xp;
    var _ids = progression_stats_ids();
    _inst.stats_base = {};
    var _base = is_struct(_data) ? _data[$ "stats"] : undefined;
    for (var i = 0; i < array_length(_ids); i++) {
        var _k = _ids[i];
        var _b = 1;
        if (is_struct(_base) && variable_struct_exists(_base, _k)) _b = progression_lire_nombre(_base[$ _k], 1);
        _inst.stats_base[$ _k] = _b;
    }
}

function progression_ecrire_stats(_inst, _ratio) {
    if (!variable_instance_exists(_inst, "stats_base")) return;
    var _ids = progression_stats_ids();
    var _pv = 1;
    for (var i = 0; i < array_length(_ids); i++) {
        var _k = _ids[i];
        var _v = prog_stat(
            _inst.stats_base[$ _k] ?? 1,
            _inst.niveau,
            _inst.pt[$ _k] ?? 0,
            _inst.pe[$ _k] ?? 0,
            progression_nature_mult(_inst.nature_id, _k),
            _k == "hp"
        );
        if (_k == "hp") _pv = max(1, _v);
        else variable_instance_set(_inst, _k, _v);
    }
    _inst.hp_max = _pv;
    if (_ratio < 0) _inst.hp = _pv;
    else _inst.hp = clamp(floor(_pv * _ratio), 1, _pv);
}

function progression_recalculer(_inst, _ratio) {
    progression_ecrire_stats(_inst, _ratio);
}

function progression_xp_base(_data) {
    var _def = max(0, floor(regle_get("progression.xp_base_defaut", 64)));
    if (is_struct(_data) && variable_struct_exists(_data, "xp_base")) return max(0, floor(progression_lire_nombre(_data.xp_base, _def)));
    return _def;
}

/// @description (b × L × t) / 7, puis l'écart de niveau. t vaut 1,5 si la cible a un dresseur.
function progression_xp_montant(_base, _niveau_cible, _niveau_vainqueur, _bonus_dresseur) {
    var _b = max(0, floor(_base));
    var _L = max(1, floor(_niveau_cible));
    var _Lp = max(1, floor(_niveau_vainqueur));
    var _t = _bonus_dresseur ? regle_get("progression.xp_gain.bonus_dresseur", 1.5) : 1;
    var _div = max(1, regle_get("progression.xp_gain.diviseur", 7));
    var _brut = (_b * _L * _t) / _div;
    var _a = 1;
    if (regle_get("progression.xp_gain.ecart", true)) {
        var _den = _L + _Lp + 10;
        if (_den < 1) _den = 1;
        _a = power((2 * _L + 10) / _den, 2.5);
    }
    return max(0, floor(_brut * _a));
}

/// @description Montant pour un seul vainqueur. Le gain réel est la moyenne de terrain.
function progression_xp_combat(_mort, _niveau_vainqueur) {
    if (!instance_exists(_mort)) return 0;
    var _b = progression_xp_base_mort(_mort);
    var _L = variable_instance_exists(_mort, "niveau") ? _mort.niveau : 1;
    var _bonus = progression_a_un_dresseur(_mort);
    return progression_xp_montant(_b, _L, _niveau_vainqueur, _bonus);
}

function progression_xp_base_mort(_mort) {
    if (!instance_exists(_mort)) return progression_xp_base(undefined);
    if (_mort.object_index == obj_creature) return progression_xp_base(progression_data_espece(_mort));
    var _data = undefined;
    if (variable_instance_exists(_mort, "data_id") && variable_struct_exists(global.data_dresseurs, _mort.data_id)) {
        _data = global.data_dresseurs[$ _mort.data_id];
    }
    return progression_xp_base(_data);
}

function progression_a_un_dresseur(_acteur) {
    if (!instance_exists(_acteur)) return false;
    if (_acteur.object_index == obj_dresseur) return true;
    return progression_dresseur_de(_acteur) != noone;
}

function progression_camp_de(_acteur) {
    if (!instance_exists(_acteur) || !instance_exists(obj_combat)) return "";
    if (combat_acteur_est_camp_joueur(_acteur)) return "joueur";
    return "ennemi";
}

/// @description Entités vivantes sur le terrain de ce camp : créatures en jeu et dresseur.
function progression_entites_terrain(_camp) {
    var _out = [];
    if (!instance_exists(obj_combat) || string(_camp) == "") return _out;
    var _tous = get_tous_acteurs();
    for (var i = 0; i < array_length(_tous); i++) {
        if (string(_tous[i].equipe) != string(_camp)) continue;
        var _a = _tous[i].acteur;
        if (!instance_exists(_a) || !combat_acteur_est_vivant(_a)) continue;
        array_push(_out, _a);
    }
    return _out;
}

/// @description Chaque entité du terrain calcule (b × L × t) / 7 × écart avec son niveau. Le dresseur reçoit la moyenne.
function progression_xp_moyenne(_mort, _camp, _secours) {
    if (!instance_exists(_mort)) return 0;
    var _ent = progression_entites_terrain(_camp);
    var _n = array_length(_ent);
    if (_n < 1 && instance_exists(_secours)) {
        array_push(_ent, _secours);
        _n = 1;
    }
    if (_n < 1) return 0;
    var _b = progression_xp_base_mort(_mort);
    var _L = variable_instance_exists(_mort, "niveau") ? _mort.niveau : 1;
    var _bonus = progression_a_un_dresseur(_mort);
    var _sum = 0;
    for (var i = 0; i < _n; i++) {
        var _lp = variable_instance_exists(_ent[i], "niveau") ? _ent[i].niveau : 1;
        _sum += progression_xp_montant(_b, _L, _lp, _bonus);
    }
    return max(0, floor(_sum / _n));
}

function progression_barre_xp(_acteur) {
    if (!instance_exists(_acteur)) return undefined;
    var _src = _acteur;
    var _d = progression_dresseur_de(_acteur);
    var _est_dresseur = false;
    if (_d != noone) {
        _src = _d;
        _est_dresseur = true;
    }
    if (!variable_instance_exists(_src, "niveau")) return undefined;
    if (_src.niveau >= progression_niveau_max()) return { xp: 0, cout: 0, plein: true, dresseur: _est_dresseur };
    var _courbe = variable_instance_exists(_src, "courbe_xp") ? _src.courbe_xp : progression_courbe_id("");
    var _xp = variable_instance_exists(_src, "xp") ? _src.xp : 0;
    return { xp: _xp, cout: progression_xp_cout(_src.niveau, _courbe), plein: false, dresseur: _est_dresseur };
}

function progression_dresseur_de(_acteur) {
    if (!instance_exists(_acteur) || !instance_exists(obj_combat)) return noone;
    if (combat_acteur_est_camp_joueur(_acteur)) {
        var _j = obj_combat.dresseur_joueur;
        if (instance_exists(_j) && _j.object_index == obj_dresseur) return _j;
        return noone;
    }
    var _e = obj_combat.dresseur_ennemie;
    if (instance_exists(_e) && _e.object_index == obj_dresseur) return _e;
    return noone;
}

function progression_preparer_dresseur(_inst, _camp) {
    if (!instance_exists(_inst) || _inst.object_index != obj_dresseur) return;
    var _data = undefined;
    if (variable_instance_exists(_inst, "data_id") && variable_struct_exists(global.data_dresseurs, _inst.data_id)) {
        _data = global.data_dresseurs[$ _inst.data_id];
    }
    var _niv = progression_niveau_defaut();
    var _xp = 0;
    var _courbe = "moyenne_rapide";
    if (is_struct(_data)) {
        if (variable_struct_exists(_data, "niveau")) _niv = floor(progression_lire_nombre(_data.niveau, _niv));
        if (variable_struct_exists(_data, "xp")) _xp = floor(progression_lire_nombre(_data.xp, 0));
        if (variable_struct_exists(_data, "courbe_xp")) _courbe = string(_data.courbe_xp);
    }
    if (_camp == "joueur" && variable_global_exists("progression_reserve") && is_struct(global.progression_reserve)) {
        _niv = floor(progression_lire_nombre(global.progression_reserve[$ "niveau"], _niv));
        _xp = floor(progression_lire_nombre(global.progression_reserve[$ "xp"], _xp));
    }
    _inst.niveau = clamp(_niv, progression_niveau_min(), progression_niveau_max());
    _inst.xp = max(0, _xp);
    _inst.courbe_xp = progression_courbe_id(_courbe);
    var _reste = progression_appliquer_xp(_inst.niveau, _inst.xp, 0, _inst.courbe_xp, progression_niveau_max());
    _inst.niveau = _reste.niveau;
    _inst.xp = _reste.xp;
}

/// @description Toutes les créatures du dresseur prennent son niveau. Leurs PT et PE restent les leurs.
function progression_arrimer(_dresseur, _creatures, _camp) {
    progression_preparer_dresseur(_dresseur, _camp);
    if (!instance_exists(_dresseur) || _dresseur.object_index != obj_dresseur || !is_array(_creatures)) return;
    for (var i = 0; i < array_length(_creatures); i++) {
        var _c = _creatures[i];
        if (!instance_exists(_c) || _c.object_index != obj_creature) continue;
        if (variable_instance_exists(_c, "evo_t") && _c.evo_t >= 0) continue;
        var _ratio = 1;
        if (variable_instance_exists(_c, "hp_max") && _c.hp_max > 0 && variable_instance_exists(_c, "hp")) _ratio = _c.hp / _c.hp_max;
        _c.niveau = _dresseur.niveau;
        progression_recalculer(_c, _ratio);
        progression_apprendre_jusqua(_c, _c.niveau, false);
    }
}

function progression_gain_ko(_tueur, _mort) {
    if (!instance_exists(_tueur)) return;
    if (_tueur.object_index != obj_creature && _tueur.object_index != obj_dresseur) return;
    if (!instance_exists(_mort)) return;
    if (_mort.object_index != obj_creature && _mort.object_index != obj_dresseur) return;
    if (_tueur == _mort) return;
    if (variable_instance_exists(_mort, "xp_versee") && _mort.xp_versee) return;
    if (variable_instance_exists(_tueur, "evo_t") && _tueur.evo_t >= 0) return;
    var _maitre = progression_dresseur_de(_tueur);
    var _reserve = (_maitre != noone) ? _maitre : _tueur;
    if (!variable_instance_exists(_reserve, "niveau")) return;
    _mort.xp_versee = true;
    var _courbe = variable_instance_exists(_reserve, "courbe_xp") ? _reserve.courbe_xp : progression_courbe_id("");
    var _avant = _reserve.niveau;
    var _gain = progression_xp_moyenne(_mort, progression_camp_de(_tueur), _tueur);
    var _r = progression_appliquer_xp(_reserve.niveau, variable_instance_exists(_reserve, "xp") ? _reserve.xp : 0, _gain, _courbe, progression_niveau_max());
    _reserve.niveau = _r.niveau;
    _reserve.xp = _r.xp;
    var _qui = variable_instance_exists(_reserve, "data_id") ? string(_reserve.data_id) : "?";
    combat_debug_log("[XP] " + string(_gain) + " → " + _qui + " Nv." + string(_r.niveau), COMBAT_DBG_CAT_ACTION);
    var _annonce = (_maitre != noone) ? _maitre : _tueur;
    if (_maitre != noone) {
        var _liste = [];
        if (instance_exists(obj_combat)) {
            if (_maitre == obj_combat.dresseur_joueur && obj_combat.equipe_joueur != noone) _liste = obj_combat.equipe_joueur.creatures;
            else if (_maitre == obj_combat.dresseur_ennemie && obj_combat.equipe_ennemi != noone) _liste = obj_combat.equipe_ennemi.creatures;
        }
        for (var i = 0; i < array_length(_liste); i++) {
            var _c = _liste[i];
            if (!instance_exists(_c) || _c.object_index != obj_creature) continue;
            if (variable_instance_exists(_c, "evo_t") && _c.evo_t >= 0) continue;
            var _hp_avant = _c.hp;
            var _ratio = (_c.hp_max > 0) ? _c.hp / _c.hp_max : 1;
            var _avant_c = variable_instance_exists(_c, "niveau") ? _c.niveau : _avant;
            _c.niveau = _r.niveau;
            if (_r.niveau != _avant_c) {
                progression_recalculer(_c, _ratio);
                if (_hp_avant <= 0) _c.hp = 0;
            }
            progression_apprendre_franchir(_c, _avant_c, _r.niveau);
            var _evo = progression_evolution_de(progression_data_espece(_c));
            if (_evo != undefined && progression_doit_evoluer(_avant_c, _r.niveau, _evo.niveau)) progression_evo_lancer(_c, _evo.vers);
        }
        if (_r.niveau != _avant) combat_statut_popup(_annonce, "Niveau " + string(_r.niveau));
        else if (_gain > 0) combat_statut_popup(_annonce, "+" + string(_gain) + " XP");
        return;
    }
    if (_tueur.object_index == obj_creature) {
        if (_r.niveau != _avant) {
            var _ratio_s = (_tueur.hp_max > 0) ? _tueur.hp / _tueur.hp_max : 1;
            progression_recalculer(_tueur, _ratio_s);
            progression_apprendre_franchir(_tueur, _avant, _tueur.niveau);
            combat_statut_popup(_tueur, "Niveau " + string(_r.niveau));
        } else if (_gain > 0) combat_statut_popup(_tueur, "+" + string(_gain) + " XP");
        var _evo_s = progression_evolution_de(progression_data_espece(_tueur));
        if (_evo_s != undefined && progression_doit_evoluer(_avant, _tueur.niveau, _evo_s.niveau)) progression_evo_lancer(_tueur, _evo_s.vers);
    } else if (_r.niveau != _avant) combat_statut_popup(_tueur, "Niveau " + string(_r.niveau));
    else if (_gain > 0) combat_statut_popup(_tueur, "+" + string(_gain) + " XP");
}

function progression_coups_copier(_src) {
    var _out = [];
    if (!is_array(_src)) return _out;
    for (var i = 0; i < array_length(_src); i++) {
        var _id = string(_src[i]);
        if (_id == "") continue;
        var _deja = false;
        for (var j = 0; j < array_length(_out); j++) {
            if (_out[j] == _id) _deja = true;
        }
        if (!_deja) array_push(_out, _id);
    }
    return _out;
}

function progression_apprentissages(_data) {
    if (!is_struct(_data) || !variable_struct_exists(_data, "apprentissage")) return [];
    var _a = _data[$ "apprentissage"];
    if (!is_array(_a)) return [];
    return _a;
}

function progression_nom_coup(_id) {
    var _sid = string(_id);
    if (!variable_struct_exists(global.data_moves, _sid)) return _sid;
    var _d = global.data_moves[$ _sid];
    if (!is_struct(_d) || !variable_struct_exists(_d, "nom")) return _sid;
    if (is_struct(_d.nom)) {
        var _l = variable_global_exists("langue") ? global.langue : "fr";
        var _t = _d.nom[$ _l];
        if (is_string(_t) && _t != "") return _t;
        if (is_string(_d.nom[$ "fr"]) && _d.nom.fr != "") return _d.nom.fr;
    } else if (is_string(_d.nom) && _d.nom != "") return _d.nom;
    return _sid;
}

function progression_a_le_coup(_inst, _move_id) {
    if (!instance_exists(_inst) || !variable_instance_exists(_inst, "move_pool_act") || !is_array(_inst.move_pool_act)) return false;
    var _sid = string(_move_id);
    for (var i = 0; i < array_length(_inst.move_pool_act); i++) {
        var _m = _inst.move_pool_act[i];
        if (instance_exists(_m) && variable_instance_exists(_m, "move_id") && string(_m.move_id) == _sid) return true;
    }
    return false;
}

/// @description Ajoute un coup au sac et à la liste apprise. Annonce seulement si on le demande.
function progression_ajouter_coup(_inst, _move_id, _annoncer) {
    if (!instance_exists(_inst) || _inst.object_index != obj_creature) return false;
    var _sid = string(_move_id);
    if (_sid == "" || !variable_struct_exists(global.data_moves, _sid)) return false;
    if (!variable_instance_exists(_inst, "coups_appris") || !is_array(_inst.coups_appris)) _inst.coups_appris = [];
    var _deja_liste = false;
    for (var i = 0; i < array_length(_inst.coups_appris); i++) {
        if (string(_inst.coups_appris[i]) == _sid) _deja_liste = true;
    }
    if (!_deja_liste) array_push(_inst.coups_appris, _sid);
    if (progression_a_le_coup(_inst, _sid)) return false;
    var _m = move_create(_sid, "Instances");
    if (_m == noone) return false;
    if (!variable_instance_exists(_inst, "move_pool_act") || !is_array(_inst.move_pool_act)) _inst.move_pool_act = [];
    array_push(_inst.move_pool_act, _m);
    if (_annoncer) combat_statut_popup(_inst, progression_nom_coup(_sid));
    return true;
}

function progression_coups_equiper(_inst) {
    if (!instance_exists(_inst)) return;
    var _liste = progression_coups_copier(variable_instance_exists(_inst, "coups_appris") ? _inst.coups_appris : []);
    for (var i = 0; i < array_length(_liste); i++) progression_ajouter_coup(_inst, _liste[i], false);
}

/// @description Coups de l'espèce dont le niveau est déjà atteint. Sans annonce au départ du combat.
function progression_apprendre_jusqua(_inst, _niveau, _annoncer) {
    if (!instance_exists(_inst) || _inst.object_index != obj_creature) return;
    var _list = progression_apprentissages(progression_data_espece(_inst));
    var _niv = floor(_niveau);
    for (var i = 0; i < array_length(_list); i++) {
        var _e = _list[i];
        if (!is_struct(_e)) continue;
        if (string(_e[$ "methode"] ?? "niveau") != "niveau") continue;
        var _n = floor(progression_lire_nombre(_e[$ "niveau"], 0));
        if (_n <= 0 || _n > _niv) continue;
        progression_ajouter_coup(_inst, string(_e[$ "move"] ?? ""), _annoncer);
    }
}

/// @description Coups dont le seuil est franchi par ce gain de niveau.
function progression_apprendre_franchir(_inst, _avant, _apres) {
    if (!instance_exists(_inst) || _inst.object_index != obj_creature) return;
    if (_apres <= _avant) return;
    var _list = progression_apprentissages(progression_data_espece(_inst));
    for (var i = 0; i < array_length(_list); i++) {
        var _e = _list[i];
        if (!is_struct(_e)) continue;
        if (string(_e[$ "methode"] ?? "niveau") != "niveau") continue;
        var _n = floor(progression_lire_nombre(_e[$ "niveau"], 0));
        if (_n <= 0) continue;
        if (_avant < _n && _apres >= _n) progression_ajouter_coup(_inst, string(_e[$ "move"] ?? ""), true);
    }
}

/// @description Applique les coups que l'espèce apprend avec cet objet. Pas d'inventaire : l'appel arrive quand l'objet est utilisé.
function progression_apprendre_objet(_inst, _objet) {
    if (!instance_exists(_inst) || _inst.object_index != obj_creature) return false;
    var _oid = string(_objet);
    if (_oid == "") return false;
    var _list = progression_apprentissages(progression_data_espece(_inst));
    var _ok = false;
    for (var i = 0; i < array_length(_list); i++) {
        var _e = _list[i];
        if (!is_struct(_e)) continue;
        if (string(_e[$ "methode"] ?? "") != "objet") continue;
        if (string(_e[$ "objet"] ?? "") != _oid) continue;
        if (progression_ajouter_coup(_inst, string(_e[$ "move"] ?? ""), true)) _ok = true;
    }
    return _ok;
}

function progression_evo_lancer(_inst, _vers) {
    if (!instance_exists(_inst) || string(_vers) == "" || string(_vers) == string(_inst.data_id)) return;
    if (!variable_struct_exists(global.data_creatures, _vers)) return;
    _inst.evo_vers = _vers;
    _inst.evo_t = 0;
    _inst.evo_tmax = 48;
    _inst.evo_milieu = 24;
    _inst.evo_applique = false;
    combat_statut_popup(_inst, "Évolution !");
    combat_debug_log("[EVO] " + string(_inst.data_id) + " → " + string(_vers), COMBAT_DBG_CAT_ACTION);
}

function progression_detruire_sac(_inst) {
    if (variable_instance_exists(_inst, "move_pool_act") && is_array(_inst.move_pool_act)) {
        for (var i = 0; i < array_length(_inst.move_pool_act); i++) {
            if (instance_exists(_inst.move_pool_act[i])) instance_destroy(_inst.move_pool_act[i]);
        }
    }
    _inst.move_pool_act = [];
    if (variable_instance_exists(_inst, "talent") && instance_exists(_inst.talent)) instance_destroy(_inst.talent);
    _inst.talent = noone;
}

function progression_changer_espece(_inst, _id) {
    if (!instance_exists(_inst) || !variable_struct_exists(global.data_creatures, _id)) return;
    var _niv = _inst.niveau;
    var _xp = _inst.xp;
    var _nat = _inst.nature_id;
    var _pt = _inst.pt;
    var _pe = _inst.pe;
    var _courbe = _inst.courbe_xp;
    var _uid = variable_instance_exists(_inst, "prog_uid") ? string(_inst.prog_uid) : "";
    var _coups = progression_coups_copier(variable_instance_exists(_inst, "coups_appris") ? _inst.coups_appris : []);
    var _ratio = (_inst.hp_max > 0) ? _inst.hp / _inst.hp_max : 1;
    var _x = _inst.x;
    var _y = _inst.y;
    var _depth = _inst.depth;
    var _case = variable_instance_exists(_inst, "case_") ? _inst.case_ : undefined;
    var _sts = variable_instance_exists(_inst, "combat_statuts") ? _inst.combat_statuts : [];
    var _boosts = ["boost_attaque", "boost_defense", "boost_attaque_spe", "boost_defense_spe", "boost_vitesse"];
    var _bval = [];
    for (var b = 0; b < array_length(_boosts); b++) {
        array_push(_bval, variable_instance_exists(_inst, _boosts[b]) ? variable_instance_get(_inst, _boosts[b]) : undefined);
    }
    progression_detruire_sac(_inst);
    _inst.prog_fige = true;
    __data_appliquer_acteur(_inst, global.data_creatures[$ _id], _id, "Instances");
    _inst.prog_fige = false;
    _inst.niveau = _niv;
    _inst.xp = _xp;
    _inst.nature_id = _nat;
    _inst.pt = _pt;
    _inst.pe = _pe;
    _inst.courbe_xp = _courbe;
    _inst.prog_uid = _uid;
    _inst.coups_appris = _coups;
    var _base = global.data_creatures[$ _id][$ "stats"];
    var _ids = progression_stats_ids();
    _inst.stats_base = {};
    for (var i = 0; i < array_length(_ids); i++) {
        var _k = _ids[i];
        var _bv = 1;
        if (is_struct(_base) && variable_struct_exists(_base, _k)) _bv = progression_lire_nombre(_base[$ _k], 1);
        _inst.stats_base[$ _k] = _bv;
    }
    _inst.x = _x;
    _inst.y = _y;
    _inst.depth = _depth;
    if (_case != undefined) _inst.case_ = _case;
    _inst.combat_statuts = _sts;
    for (var r = 0; r < array_length(_boosts); r++) {
        if (_bval[r] != undefined) variable_instance_set(_inst, _boosts[r], _bval[r]);
    }
    progression_ecrire_stats(_inst, _ratio);
    progression_coups_equiper(_inst);
    progression_apprendre_jusqua(_inst, _inst.niveau, false);
}

function progression_evo_step() {
    with (obj_creature) {
        if (!variable_instance_exists(id, "evo_t") || evo_t < 0) continue;
        evo_t += 1;
        if (!evo_applique && evo_t >= evo_milieu) {
            evo_applique = true;
            progression_changer_espece(id, evo_vers);
        }
        if (evo_t >= evo_tmax) evo_t = -1;
    }
}

function progression_evo_actif(_acteur) {
    return instance_exists(_acteur) && variable_instance_exists(_acteur, "evo_t") && _acteur.evo_t >= 0;
}

function progression_evo_echelle(_acteur) {
    if (!progression_evo_actif(_acteur)) return 1;
    var _u = _acteur.evo_t / max(1, _acteur.evo_tmax);
    return 1 + sin(_u * pi) * 0.35;
}

/// @description Flash blanc générique, posé sur le sprite déjà dessiné.
function progression_evo_dessiner(_acteur, _x, _y) {
    if (!progression_evo_actif(_acteur)) return;
    var _u = _acteur.evo_t / max(1, _acteur.evo_tmax);
    var _a = sin(_u * pi);
    draw_set_alpha(_a * 0.55);
    draw_set_color(c_white);
    draw_circle(_x, _y - 8, 18 + _u * 70, false);
    draw_set_alpha(_a);
    draw_set_color(make_color_rgb(255, 236, 180));
    draw_circle(_x, _y - 8, 8 + _u * 36, true);
    draw_set_alpha(1);
    draw_set_color(c_white);
}

function progression_run_self_tests() {
    var _fail = 0;
    if (prog_stat(50, 50, 0, 0, 1, false) != 55) _fail += 1;
    if (prog_stat(50, 50, 0, 0, 1, true) != 110) _fail += 1;
    if (prog_stat(50, 100, 15, 15, 1.1, false) != 135) _fail += 1;
    if (prog_stat(50, 0, 99, -4, 1, false) != prog_stat(50, progression_niveau_min(), progression_pt_max(), 0, 1, false)) _fail += 1;
    if (progression_xp_cout(1, 1) != 8) _fail += 1;
    if (progression_xp_cout(50, 1) != 7651) _fail += 1;
    if (progression_xp_total(100, "rapide") != 800000) _fail += 1;
    if (progression_xp_total(100, "moyenne_rapide") != 1000000) _fail += 1;
    if (progression_xp_total(100, "moyenne_lente") != 1059860) _fail += 1;
    if (progression_xp_total(100, "lente") != 1250000) _fail += 1;
    if (progression_xp_total(100, "erratique") != 600000) _fail += 1;
    if (progression_xp_total(100, "fluctuante") != 1640000) _fail += 1;
    if (progression_xp_montant(64, 5, 5, false) != 45) _fail += 1;
    var _up = progression_appliquer_xp(1, 0, 8, 1, 100);
    if (_up.niveau != 2 || _up.xp != 0) _fail += 1;
    if (!progression_doit_evoluer(15, 16, 16)) _fail += 1;
    if (progression_doit_evoluer(16, 17, 16)) _fail += 1;
    if (progression_doit_evoluer(10, 12, 16)) _fail += 1;
    if (prog_stat(50, 1, 0, 0, 1, false) != 6) _fail += 1;
    if (prog_stat(100, 1, 0, 0, 1, true) != 13) _fail += 1;
    var _gen = progression_generer("moyenne");
    if (_gen.niveau != progression_niveau_defaut() || _gen.xp != 0) _fail += 1;
    if (_gen.pt.attaque < 0 || _gen.pt.attaque > progression_pt_max()) _fail += 1;
    var _pe_ids = progression_stats_ids();
    for (var _pi = 0; _pi < array_length(_pe_ids); _pi++) {
        if (_gen.pe[$ _pe_ids[_pi]] != 0) _fail += 1;
    }
    if (_fail == 0) show_debug_message("[progression] All self-tests passed.");
    else show_debug_message("[progression] " + string(_fail) + " test(s) failed.");
    return _fail;
}
