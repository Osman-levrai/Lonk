// ============================================================
// scr_aventure — Test aventure (vue de haut, Pokédex, équipe, caméra)
// voir docs/18-aventure.md
// carte.room : room GameMaker éditée à la main. Le sol est celui de la room.
// Bouton Résumé de la fiche Équipe : page plein écran (resume_plein_ecran_dessiner).
// Boîte des pieds : 28×18 (AVENTURE_BOX_HW 14, AVENTURE_BOX_H 18).
// Une tuile dont le nom ou la propriété Tiled « volant » est posée suit un vent irrégulier.
// Seul le personnage joué la plie. La valeur de la propriété est le poids.
// La profondeur est le pixel visible le plus bas, personnage compris. Le masque ne sert qu'à bloquer.
// Une animation Tiled (frames) est jouée sur la tuile.
// Herbe sauvage : voir docs/18-aventure.md. L'animation de la tuile posée est l'idle.
// pousser et agite sont des ids de tuile. creature / creatures relient l'espèce.
// agite boucle seulement sur le calque herbu, et seulement si une créature y habite.
// Un corps dans la touffe : l'herbe se dessine devant lui, pour que l'animation reste visible.
// La vue de marche est plus petite que la room, pour suivre le joueur sans sortir des tuiles.
// Un .tsx cité avec un tiret est aussi lu si le fichier porte un souligné, et l'inverse.
// Depuis l'IDE, les .tsx viennent de map/futaie arterielle/. L'exécutable n'embarque pas ce dossier :
// il ouvre datafiles/maps/*.tsx par leur nom (tilesets_inclus.json) et datafiles/rooms/<room>/<room>.yy.
// Coût : silhouette teintée une fois par case, tuile hors vue muette, profondeur figée, murs en grille de 64 px.
// Les chiffres des tests sont les mêmes que tools/test_menu_combat.py.
// ============================================================

#macro AVENTURE_BOX_HW 14
#macro AVENTURE_BOX_H 18
#macro AVENTURE_VITESSE 2.75
#macro AVENTURE_VUE_W 1366
#macro AVENTURE_VUE_H 768
#macro AVENTURE_CAM_AHEAD 56
#macro AVENTURE_HERO_SCALE 1
#macro AVENTURE_SUITE_ECART 56
#macro AVENTURE_SUITE_MARGE 12
#macro AVENTURE_SUITE_PAS 16
#macro AVENTURE_SUITE_VIT 4.5
#macro AVENTURE_MISE_VIT 4

/// @description Taille de l'écran, pas de la vue. QHD, 1080p ou autre : on prend ce que GameMaker voit.
function jeu_rendu_ecran() {
    var _dw = display_get_width();
    var _dh = display_get_height();
    if (_dw < 1) _dw = AVENTURE_VUE_W;
    if (_dh < 1) _dh = AVENTURE_VUE_H;
    return { w: _dw, h: _dh };
}

/// @description La vue et le HUD restent 1366×768. GameMaker agrandit cette image à la fenêtre.
function jeu_rendu_surface() {
    if (display_get_gui_width() != AVENTURE_VUE_W || display_get_gui_height() != AVENTURE_VUE_H) {
        display_set_gui_size(AVENTURE_VUE_W, AVENTURE_VUE_H);
    }
    if (surface_exists(application_surface)) {
        if (surface_get_width(application_surface) != AVENTURE_VUE_W || surface_get_height(application_surface) != AVENTURE_VUE_H) {
            surface_resize(application_surface, AVENTURE_VUE_W, AVENTURE_VUE_H);
        }
    }
}

/// @description Fenêtre sans bord, de la taille de l'écran. L'image 1366×768 est agrandie pour la remplir.
function jeu_rendu_verrouiller() {
    var _e = jeu_rendu_ecran();
    var _plein = window_get_fullscreen();
    if (_plein) window_set_fullscreen(false);
    var _cadre = variable_global_exists("jeu_rendu_cadre") && global.jeu_rendu_cadre;
    if (_plein || !_cadre || window_get_width() != _e.w || window_get_height() != _e.h) {
        global.jeu_rendu_cadre = true;
        window_enable_borderless_fullscreen(false);
        window_set_showborder(false);
        window_set_rectangle(0, 0, _e.w, _e.h);
    }
    jeu_rendu_surface();
}

function aventure_chemin() {
    return working_directory + "aventure_saves.json";
}

function aventure_data() {
    data_init();
    if (variable_global_exists("data_aventure") && is_struct(global.data_aventure)) return global.data_aventure;
    return {};
}

function aventure_texte(_v, _def) {
    if (is_string(_v) && _v != "") return _v;
    if (!is_struct(_v)) return _def;
    var _l = variable_global_exists("langue") ? global.langue : "fr";
    if (variable_struct_exists(_v, _l) && string(_v[$ _l]) != "") return string(_v[$ _l]);
    if (variable_struct_exists(_v, "fr") && string(_v[$ "fr"]) != "") return string(_v[$ "fr"]);
    return _def;
}

function aventure_nom(_id) {
    data_init();
    var _sid = string(_id);
    if (!is_struct(global.data_creatures) || !variable_struct_exists(global.data_creatures, _sid)) return _sid;
    var _d = global.data_creatures[$ _sid];
    if (!variable_struct_exists(_d, "nom")) return _sid;
    return aventure_texte(_d.nom, _sid);
}

function aventure_registre_ids() {
    var _d = aventure_data();
    var _out = [];
    if (variable_struct_exists(_d, "registre") && is_array(_d.registre)) {
        for (var i = 0; i < array_length(_d.registre); i++) {
            var _id = string(_d.registre[i]);
            if (_id == "") continue;
            if (!variable_struct_exists(global.data_creatures, _id)) continue;
            var _deja = false;
            for (var j = 0; j < array_length(_out); j++) {
                if (_out[j] == _id) _deja = true;
            }
            if (!_deja) array_push(_out, _id);
        }
    }
    if (array_length(_out) == 0 && variable_struct_exists(global.data_creatures, "zouglou")) {
        array_push(_out, "zouglou");
    }
    return _out;
}

function aventure_charger_saves() {
    if (variable_global_exists("aventure_saves_ok") && global.aventure_saves_ok && is_struct(global.aventure_saves)) {
        return;
    }
    global.aventure_saves = { slots: [0, 0] };
    var _path = aventure_chemin();
    if (file_exists(_path)) {
        var _b = buffer_load(_path);
        if (_b != -1) {
            var _s = buffer_read(_b, buffer_text);
            buffer_delete(_b);
            var _j = undefined;
            try {
                _j = json_parse(_s);
            } catch (_e) {
                show_debug_message("[AVENTURE] sauvegarde illisible");
                _j = undefined;
            }
            if (is_struct(_j) && variable_struct_exists(_j, "slots") && is_array(_j.slots)) {
                global.aventure_saves = _j;
                for (var i = 0; i < array_length(_j.slots); i++) {
                    var _s = _j.slots[i];
                    if (is_struct(_s) && variable_struct_exists(_s, "rencontres")) {
                        _s.rencontres = aventure_rencontres_sans_herbe(_s.rencontres);
                    }
                }
            }
        }
    }
    if (!is_array(global.aventure_saves.slots)) global.aventure_saves.slots = [0, 0];
    while (array_length(global.aventure_saves.slots) < 2) array_push(global.aventure_saves.slots, 0);
    global.aventure_saves_ok = true;
}

function aventure_ecrire_saves() {
    if (!variable_global_exists("aventure_saves") || !is_struct(global.aventure_saves)) return;
    var _gardes = [];
    var _slots = variable_struct_exists(global.aventure_saves, "slots") ? global.aventure_saves.slots : undefined;
    if (is_array(_slots)) {
        for (var i = 0; i < array_length(_slots); i++) {
            var _s = _slots[i];
            if (is_struct(_s) && variable_struct_exists(_s, "rencontres") && is_array(_s.rencontres)) {
                array_push(_gardes, _s.rencontres);
                _s.rencontres = aventure_rencontres_sans_herbe(_s.rencontres);
            } else array_push(_gardes, undefined);
        }
    }
    var _json = json_stringify(global.aventure_saves);
    if (is_array(_slots)) {
        for (var j = 0; j < array_length(_slots); j++) {
            if (_gardes[j] == undefined) continue;
            if (is_struct(_slots[j])) _slots[j].rencontres = _gardes[j];
        }
    }
    var _b = buffer_create(1, buffer_grow, 1);
    buffer_write(_b, buffer_text, _json);
    buffer_save(_b, aventure_chemin());
    buffer_delete(_b);
}

function aventure_slot_neuf() {
    data_init();
    var _ids = aventure_registre_ids();
    var _copie = [];
    var _max = aventure_equipe_max();
    for (var i = 0; i < array_length(_ids); i++) array_push(_copie, _ids[i]);
    var _d = aventure_data();
    var _x = 180;
    var _y = 560;
    if (variable_struct_exists(_d, "joueur") && is_struct(_d.joueur)) {
        if (variable_struct_exists(_d.joueur, "x")) _x = _d.joueur.x;
        if (variable_struct_exists(_d.joueur, "y")) _y = _d.joueur.y;
    }
    var _slot = {
        x: _x,
        y: _y,
        dir_x: 0,
        dir_y: 1,
        registre: _copie,
        pokedex: _copie,
        pris: _copie,
        equipe: [],
        boite: [],
        hp: {},
        individus: {},
        ind_seq: 1,
        rencontres: [],
        savoir: {},
        dresseur: aventure_dresseur_defaut(),
        niveau: 1,
        xp: 0
    };
    for (var _k = 0; _k < array_length(_ids); _k++) {
        var _uid0 = aventure_individu_creer(_slot, _ids[_k], undefined);
        if (_uid0 == "") continue;
        if (array_length(_slot.equipe) < _max) array_push(_slot.equipe, _uid0);
        else array_push(_slot.boite, _uid0);
        _slot.hp[$ _uid0] = aventure_hp(_slot, _uid0).max;
    }
    return _slot;
}

function aventure_slot_plein(_s) {
    return is_struct(_s);
}

function aventure_effacer_slot(_i) {
    aventure_charger_saves();
    if (_i < 0 || _i >= array_length(global.aventure_saves.slots)) return;
    global.aventure_saves.slots[_i] = 0;
    aventure_ecrire_saves();
}

function aventure_slot_texte(_i) {
    aventure_charger_saves();
    var _s = global.aventure_saves.slots[_i];
    if (!is_struct(_s)) return "Emplacement " + string(_i + 1) + "  —  vide";
    aventure_slot_assurer(_s);
    var _noms = "";
    var _reg = (variable_struct_exists(_s, "equipe") && is_array(_s.equipe)) ? _s.equipe : [];
    var _lim = min(3, array_length(_reg));
    for (var i = 0; i < _lim; i++) {
        if (_noms != "") _noms += ", ";
        _noms += aventure_nom_de(_s, _reg[i]);
    }
    if (array_length(_reg) > 3) _noms += "…";
    if (_noms == "") _noms = "registre vide";
    return "Emplacement " + string(_i + 1) + "  —  " + _noms;
}

function aventure_restaurer_equipe() {
    if (!variable_global_exists("aventure_ow_backup") || !is_array(global.aventure_ow_backup)) return;
    global.ow_equipe = global.aventure_ow_backup;
    global.aventure_ow_backup = undefined;
}

function aventure_hub_reprise() {
    aventure_restaurer_equipe();
    if (variable_global_exists("aventure_rencontre_id")) global.aventure_rencontre_id = "";
    global.aventure_capture_id = "";
}

function aventure_lancer_slot(_i) {
    aventure_charger_saves();
    if (!is_struct(global.aventure_saves.slots[_i])) {
        global.aventure_saves.slots[_i] = aventure_slot_neuf();
        aventure_ecrire_saves();
    }
    global.aventure_slot = _i;
    global.game_paused = false;
    global.combat_libre_active = false;
    var _rm = aventure_room_cible();
    if (room_exists(_rm)) room_goto(_rm);
}

function aventure_hub_step(_menu) {
    aventure_charger_saves();
    if (!variable_instance_exists(_menu, "av_focus")) _menu.av_focus = 0;
    var _n = 2;
    var _gw = debug_menu_gw();
    var _px1 = _gw * 0.28;
    var _py1 = 100;
    var _px2 = _gw * 0.72;
    var _py2 = debug_menu_content_bottom();
    var _scroll = 0;
    var _clk = debug_menu_list_mouse(_n, _scroll, _px1, _py1 + 28, _px2, _py2 - 80, 52);
    if (_clk >= 0) _menu.av_focus = _clk;
    _menu.av_focus = debug_menu_list_suivre(_menu.av_focus, _n, _scroll, _px1, _py1 + 28, _px2, _py2 - 80, 52);
    var _nav = debug_menu_list_step(_menu.av_focus, _n, _scroll, 2);
    _menu.av_focus = _nav.focus;
    if (_nav.back) {
        _menu.screen = "hub";
        return;
    }
    var _L = debug_menu_nav_button_layout();
    var _back = debug_menu_button_hit(_L.prev.x1, _L.prev.y1, _L.prev.x2, _L.prev.y2, true);
    var _go = debug_menu_button_hit(_L.next.x1, _L.next.y1, _L.next.x2, _L.next.y2, true);
    var _cx = (_L.prev.x2 + _L.next.x1) * 0.5;
    var _del = debug_menu_button_hit(_cx - 100, _L.prev.y1, _cx + 100, _L.prev.y2, true);
    if (_back) {
        _menu.screen = "hub";
        return;
    }
    if (_del || keyboard_check_pressed(vk_delete) || keyboard_check_pressed(vk_backspace)) {
        if (aventure_slot_plein(global.aventure_saves.slots[_menu.av_focus])) {
            aventure_effacer_slot(_menu.av_focus);
            data_toast("Emplacement " + string(_menu.av_focus + 1) + " effacé");
        }
        return;
    }
    var _confirm = _nav.confirm || InputPressed(INPUT_VERB.ACTION) || InputPressed(INPUT_VERB.SELECT);
    if (_confirm || _clk >= 0 || _go) aventure_lancer_slot(_menu.av_focus);
}

function aventure_hub_draw(_menu) {
    if (!variable_instance_exists(_menu, "av_focus")) _menu.av_focus = 0;
    aventure_charger_saves();
    debug_menu_draw_backdrop();
    debug_menu_draw_header("Test aventure", "Registre : aventure.json · deux emplacements, effaçables");
    var _gw = debug_menu_gw();
    var _px1 = _gw * 0.28;
    var _py1 = 100;
    var _px2 = _gw * 0.72;
    var _py2 = debug_menu_content_bottom();
    debug_menu_panel(_px1, _py1, _px2, _py2, "Deux sauvegardes");
    var _labels = [aventure_slot_texte(0), aventure_slot_texte(1)];
    debug_menu_draw_list(_labels, _menu.av_focus, 0, _px1, _py1 + 28, _px2, _py2 - 80, 52);
    draw_set_font(fnt_base);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(DBG_MENU_COL_MUT);
    draw_text(_px1 + 16, _py2 - 72, "Supprimer repart du registre : 6 en équipe, le reste dans la boîte.");
    debug_menu_draw_footer("↑↓ emplacement · Entrée jouer · Suppr effacer · Échap retour");
    debug_menu_draw_nav_bar();
    var _L = debug_menu_nav_button_layout();
    debug_menu_draw_button(_L.prev.x1, _L.prev.y1, _L.prev.x2, _L.prev.y2, "Retour", false, true);
    debug_menu_draw_button(_L.next.x1, _L.next.y1, _L.next.x2, _L.next.y2, "Jouer", true, true);
    var _cx = (_L.prev.x2 + _L.next.x1) * 0.5;
    var _plein = aventure_slot_plein(global.aventure_saves.slots[_menu.av_focus]);
    debug_menu_draw_button(_cx - 100, _L.prev.y1, _cx + 100, _L.prev.y2, "Supprimer", false, _plein);
    data_toast_draw();
}

// --- Collisions (boîte des pieds, axes séparés, pas de 1 px) ---

function aventure_boite(_x, _y) {
    return { l: _x - AVENTURE_BOX_HW, t: _y - AVENTURE_BOX_H, r: _x + AVENTURE_BOX_HW, b: _y };
}

function aventure_chevauche(_a, _b) {
    return _a.l < _b.r && _a.r > _b.l && _a.t < _b.b && _a.b > _b.t;
}

function aventure_murs_indexer(_murs) {
    var _cell = 64;
    var _cols = {};
    if (!is_array(_murs)) _murs = [];
    var _n = array_length(_murs);
    for (var i = 0; i < _n; i++) {
        var _b = _murs[i];
        if (!is_struct(_b)) continue;
        var _x0 = floor(_b.l / _cell);
        var _x1 = floor((_b.r - 0.001) / _cell);
        var _y0 = floor(_b.t / _cell);
        var _y1 = floor((_b.b - 0.001) / _cell);
        if (_x1 < _x0) _x1 = _x0;
        if (_y1 < _y0) _y1 = _y0;
        for (var gx = _x0; gx <= _x1; gx++) {
            for (var gy = _y0; gy <= _y1; gy++) {
                var _k = string(gx) + ":" + string(gy);
                if (!variable_struct_exists(_cols, _k)) _cols[$ _k] = [];
                array_push(_cols[$ _k], _b);
            }
        }
    }
    return { cell: _cell, cols: _cols };
}

function aventure_murs_touche(_boite, _idx) {
    if (!is_struct(_idx) || !variable_struct_exists(_idx, "cols")) return false;
    var _cell = _idx.cell;
    var _x0 = floor(_boite.l / _cell);
    var _x1 = floor((_boite.r - 0.001) / _cell);
    var _y0 = floor(_boite.t / _cell);
    var _y1 = floor((_boite.b - 0.001) / _cell);
    if (_x1 < _x0) _x1 = _x0;
    if (_y1 < _y0) _y1 = _y0;
    for (var gx = _x0; gx <= _x1; gx++) {
        for (var gy = _y0; gy <= _y1; gy++) {
            var _k = string(gx) + ":" + string(gy);
            if (!variable_struct_exists(_idx.cols, _k)) continue;
            var _liste = _idx.cols[$ _k];
            for (var i = 0; i < array_length(_liste); i++) {
                if (aventure_chevauche(_boite, _liste[i])) return true;
            }
        }
    }
    return false;
}

function aventure_qui_bloque(_boite, _murs, _acteurs) {
    var _i;
    var _idx = (variable_global_exists("aventure_col_idx") && is_struct(global.aventure_col_idx)) ? global.aventure_col_idx : undefined;
    if (is_struct(_idx)) {
        if (aventure_murs_touche(_boite, _idx)) return "mur";
    }
    if (is_array(_murs)) {
        for (_i = 0; _i < array_length(_murs); _i++) {
            if (aventure_chevauche(_boite, _murs[_i])) return "mur";
        }
    }
    if (is_array(_acteurs)) {
        for (_i = 0; _i < array_length(_acteurs); _i++) {
            if (aventure_chevauche(_boite, _acteurs[_i])) return string(_acteurs[_i].id);
        }
    }
    return "";
}

function aventure_axe(_x, _y, _delta, _axe, _murs, _acteurs) {
    var _pos = (_axe == "x") ? _x : _y;
    var _qui = "";
    if (_delta == 0) return { pos: _pos, qui: "" };
    var _sign = (_delta > 0) ? 1 : -1;
    var _rest = abs(_delta);
    var _cx = _x;
    var _cy = _y;
    while (_rest > 0.0001) {
        var _step = min(1, _rest);
        var _nx = _cx;
        var _ny = _cy;
        if (_axe == "x") _nx += _sign * _step;
        else _ny += _sign * _step;
        var _q = aventure_qui_bloque(aventure_boite(_nx, _ny), _murs, _acteurs);
        if (_q != "") {
            _qui = _q;
            break;
        }
        _cx = _nx;
        _cy = _ny;
        _rest -= _step;
    }
    return { pos: (_axe == "x") ? _cx : _cy, qui: _qui };
}

function aventure_avancer(_x, _y, _dx, _dy, _murs, _acteurs) {
    if (!is_array(_acteurs)) _acteurs = [];
    var _ax = aventure_axe(_x, _y, _dx, "x", _murs, _acteurs);
    var _ay = aventure_axe(_ax.pos, _y, _dy, "y", _murs, _acteurs);
    var _qui = (_ax.qui != "") ? _ax.qui : _ay.qui;
    return { x: _ax.pos, y: _ay.pos, qui: _qui };
}

function aventure_pres(_a, _b) {
    return abs(_a - _b) < 0.001;
}

function aventure_assert(_ok, _n, _cond, _msg) {
    if (_cond) return _ok + 1;
    show_debug_message("[AVENTURE] collision " + string(_n) + " : " + _msg);
    return _ok;
}

function aventure_collision_tests() {
    var _ok = 0;
    var _n = 0;
    var _vide = [];
    var _p;

    _n++;
    _p = aventure_avancer(100, 100, 10, 0, _vide, _vide);
    _ok = aventure_assert(_ok, _n, aventure_pres(_p.x, 110) && aventure_pres(_p.y, 100), "déplacement libre");

    var _mur_d = [{ l: 120, t: 0, r: 160, b: 200 }];
    _n++;
    _p = aventure_avancer(100, 100, 30, 0, _mur_d, _vide);
    _ok = aventure_assert(_ok, _n, aventure_pres(_p.x, 106) && aventure_pres(_p.y, 100), "contact à droite");

    _n++;
    _p = aventure_avancer(106, 100, 5, 0, _mur_d, _vide);
    _ok = aventure_assert(_ok, _n, aventure_pres(_p.x, 106), "déjà au contact");

    var _mur_g = [{ l: 80, t: 0, r: 140, b: 200 }];
    _n++;
    _p = aventure_avancer(160, 100, -40, 0, _mur_g, _vide);
    _ok = aventure_assert(_ok, _n, aventure_pres(_p.x, 154), "contact à gauche");

    var _sol = [{ l: 0, t: 150, r: 400, b: 180 }];
    _n++;
    _p = aventure_avancer(100, 120, 0, 40, _sol, _vide);
    _ok = aventure_assert(_ok, _n, aventure_pres(_p.y, 150), "contact en bas");

    var _droite = [{ l: 120, t: 0, r: 200, b: 400 }];
    _n++;
    _p = aventure_avancer(100, 100, 30, 20, _droite, _vide);
    _ok = aventure_assert(_ok, _n, aventure_pres(_p.x, 106) && aventure_pres(_p.y, 120), "glisse le long du mur");

    var _coin = [{ l: 120, t: 120, r: 200, b: 200 }];
    _n++;
    _p = aventure_avancer(100, 100, 30, 30, _coin, _vide);
    _ok = aventure_assert(_ok, _n, aventure_pres(_p.x, 130) && aventure_pres(_p.y, 120), "coin, axe X puis Y");

    var _mince = [{ l: 100, t: 0, r: 104, b: 400 }];
    _n++;
    _p = aventure_avancer(80, 100, 50, 0, _mince, _vide);
    _ok = aventure_assert(_ok, _n, aventure_pres(_p.x, 86), "pas de traversée");

    _n++;
    _p = aventure_avancer(50, 80, 0, 0, _vide, _vide);
    _ok = aventure_assert(_ok, _n, aventure_pres(_p.x, 50) && aventure_pres(_p.y, 80), "delta nul");

    _n++;
    _p = aventure_avancer(86, 100, -10, 0, _mince, _vide);
    _ok = aventure_assert(_ok, _n, aventure_pres(_p.x, 76), "repart du mur");

    var _gap = [{ l: 0, t: 0, r: 400, b: 70 }, { l: 0, t: 130, r: 400, b: 200 }];
    _n++;
    _p = aventure_avancer(100, 100, 15, 0, _gap, _vide);
    _ok = aventure_assert(_ok, _n, aventure_pres(_p.x, 115) && aventure_pres(_p.y, 100), "couloir");

    _n++;
    _p = aventure_avancer(100, 100, 30.5, 0, _mur_d, _vide);
    _ok = aventure_assert(_ok, _n, aventure_pres(_p.x, 106), "pas fractionnaire");

    var _act = [aventure_boite(150, 100)];
    _act[0].id = "enc_1";
    _n++;
    _p = aventure_avancer(100, 100, 80, 0, _vide, _act);
    _ok = aventure_assert(_ok, _n, aventure_pres(_p.x, 122) && _p.qui == "enc_1", "contact créature");

    var _dedans = [{ l: 100, t: 0, r: 140, b: 200 }];
    _n++;
    _p = aventure_avancer(110, 100, 50, 0, _dedans, _vide);
    _ok = aventure_assert(_ok, _n, aventure_pres(_p.x, 110), "déjà dedans, pas de téléport");

    return { ok: _ok, total: _n };
}

function aventure_libre(_x, _y, _murs, _acteurs) {
    return aventure_qui_bloque(aventure_boite(_x, _y), _murs, _acteurs) == "";
}

function aventure_chercher_libre(_x, _y, _murs, _acteurs) {
    if (aventure_libre(_x, _y, _murs, _acteurs)) return { x: _x, y: _y };
    var _ox = [0, 1, 0, -1, 1, 1, -1, -1];
    var _oy = [-1, 0, 1, 0, -1, 1, 1, -1];
    for (var _k = 1; _k <= 6; _k++) {
        for (var _d = 0; _d < 8; _d++) {
            var _sx = _x + _ox[_d] * 32 * _k;
            var _sy = _y + _oy[_d] * 32 * _k;
            if (aventure_libre(_sx, _sy, _murs, _acteurs)) return { x: _sx, y: _sy };
        }
    }
    return undefined;
}

function aventure_devant(_x, _y, _dx, _dy, _dist) {
    var _len = point_distance(0, 0, _dx, _dy);
    if (_len < 0.01) {
        _dx = 0;
        _dy = 1;
        _len = 1;
    }
    return { x: _x + _dx / _len * _dist, y: _y + _dy / _len * _dist };
}

function aventure_normaliser(_ix, _iy, _vitesse) {
    var _len = point_distance(0, 0, _ix, _iy);
    if (_len <= 0) return { x: 0, y: 0 };
    return { x: _ix / _len * _vitesse, y: _iy / _len * _vitesse };
}

function aventure_murs_depuis_data() {
    var _d = aventure_data();
    var _out = [];
    if (!variable_struct_exists(_d, "carte") || !is_struct(_d.carte)) return _out;
    if (!variable_struct_exists(_d.carte, "murs") || !is_array(_d.carte.murs)) return _out;
    var _ms = _d.carte.murs;
    for (var i = 0; i < array_length(_ms); i++) {
        var _m = _ms[i];
        if (!is_struct(_m)) continue;
        var _x = variable_struct_exists(_m, "x") ? _m.x : 0;
        var _y = variable_struct_exists(_m, "y") ? _m.y : 0;
        var _w = variable_struct_exists(_m, "w") ? _m.w : 0;
        var _h = variable_struct_exists(_m, "h") ? _m.h : 0;
        array_push(_out, { l: _x, t: _y, r: _x + _w, b: _y + _h });
    }
    return _out;
}

/// @description Room nommée par aventure.json → carte.room, sinon rm_aventure.
function aventure_room_cible() {
    data_init();
    var _nom = "";
    if (variable_global_exists("data_aventure") && is_struct(global.data_aventure)
    && variable_struct_exists(global.data_aventure, "carte") && is_struct(global.data_aventure.carte)
    && variable_struct_exists(global.data_aventure.carte, "room")) {
        _nom = string(global.data_aventure.carte.room);
    }
    if (_nom != "") {
        var _id = asset_get_index(_nom);
        if (_id != -1 && room_exists(_id)) return _id;
    }
    return rm_aventure;
}

/// @description Vrai quand carte.room est rempli : la room de l'éditeur est le terrain.
function aventure_room_mode() {
    data_init();
    if (!variable_global_exists("data_aventure") || !is_struct(global.data_aventure)) return false;
    if (!variable_struct_exists(global.data_aventure, "carte") || !is_struct(global.data_aventure.carte)) return false;
    if (!variable_struct_exists(global.data_aventure.carte, "room")) return false;
    return string(global.data_aventure.carte.room) != "";
}

/// @description Calque Instances, créé s'il manque. Le combat le cherche par ce nom.
function aventure_couche() {
    if (!layer_exists("Instances")) layer_create(0, "Instances");
    return "Instances";
}

function aventure_boite_inst(_inst) {
    if (!instance_exists(_inst)) return { l: 0, t: 0, r: 0, b: 0 };
    if (sprite_exists(_inst.sprite_index)) {
        return {
            l: _inst.bbox_left,
            t: _inst.bbox_top,
            r: _inst.bbox_right + 1,
            b: _inst.bbox_bottom + 1
        };
    }
    var _w = 32 * abs(_inst.image_xscale);
    var _h = 32 * abs(_inst.image_yscale);
    if (_w < 1) _w = 32;
    if (_h < 1) _h = 32;
    return { l: _inst.x, t: _inst.y, r: _inst.x + _w, b: _inst.y + _h };
}

function aventure_boite_element(_el) {
    var _spr = layer_sprite_get_sprite(_el);
    var _x = layer_sprite_get_x(_el);
    var _y = layer_sprite_get_y(_el);
    var _sx = abs(layer_sprite_get_xscale(_el));
    var _sy = abs(layer_sprite_get_yscale(_el));
    if (_sx == 0) _sx = 1;
    if (_sy == 0) _sy = 1;
    var _w = 32 * _sx;
    var _h = 32 * _sy;
    var _ox = 0;
    var _oy = 0;
    if (sprite_exists(_spr)) {
        _w = sprite_get_width(_spr) * _sx;
        _h = sprite_get_height(_spr) * _sy;
        _ox = sprite_get_xoffset(_spr) * _sx;
        _oy = sprite_get_yoffset(_spr) * _sy;
    }
    return { l: _x - _ox, t: _y - _oy, r: _x - _ox + _w, b: _y - _oy + _h };
}

function aventure_murs_tilemap(_tm, _murs) {
    var _tw = tilemap_get_tile_width(_tm);
    var _th = tilemap_get_tile_height(_tm);
    if (_tw < 1) _tw = 32;
    if (_th < 1) _th = 32;
    var _mw = tilemap_get_width(_tm);
    var _mh = tilemap_get_height(_tm);
    if (_mw < 1 || _mh < 1 || _mw * _mh > 100000) return;
    var _ox = tilemap_get_x(_tm);
    var _oy = tilemap_get_y(_tm);
    for (var _ty = 0; _ty < _mh; _ty++) {
        for (var _tx = 0; _tx < _mw; _tx++) {
            if (tile_get_empty(tilemap_get(_tm, _tx, _ty))) continue;
            var _l = _ox + _tx * _tw;
            var _t = _oy + _ty * _th;
            array_push(_murs, { l: _l, t: _t, r: _l + _tw, b: _t + _th });
        }
    }
}

/// @description Masque du sprite, limité au cadre de cette tuile, puis posé dans la room.
function aventure_tuile_collision(_spr, _u, _v, _sw, _sh, _x, _y, _dw, _dh) {
    var _u1 = _u + _sw;
    var _v1 = _v + _sh;
    var _bl = _u;
    var _bt = _v;
    var _br = _u1;
    var _bb = _v1;
    if (sprite_exists(_spr)) {
        _bl = sprite_get_bbox_left(_spr);
        _bt = sprite_get_bbox_top(_spr);
        _br = sprite_get_bbox_right(_spr) + 1;
        _bb = sprite_get_bbox_bottom(_spr) + 1;
    }
    var _l = max(_bl, _u);
    var _t = max(_bt, _v);
    var _r = min(_br, _u1);
    var _b = min(_bb, _v1);
    if (_r <= _l || _b <= _t) {
        _l = _u;
        _t = _v;
        _r = _u1;
        _b = _v1;
    }
    var _sx = (_sw > 0) ? _dw / _sw : 1;
    var _sy = (_sh > 0) ? _dh / _sh : 1;
    return {
        l: _x + (_l - _u) * _sx,
        t: _y + (_t - _v) * _sy,
        r: _x + (_r - _u) * _sx,
        b: _y + (_b - _v) * _sy
    };
}

function aventure_chemin_ajouter(_segs, _path) {
    var _cur = "";
    var _n = string_length(_path);
    for (var i = 1; i <= _n; i++) {
        var _c = string_char_at(_path, i);
        if (_c == "/" || _c == "\\") {
            aventure_chemin_pousser(_segs, _cur);
            _cur = "";
        } else _cur += _c;
    }
    aventure_chemin_pousser(_segs, _cur);
}

function aventure_chemin_pousser(_segs, _cur) {
    if (_cur == "" || _cur == ".") return;
    if (_cur == "..") {
        if (array_length(_segs) > 0) array_delete(_segs, array_length(_segs) - 1, 1);
        return;
    }
    array_push(_segs, _cur);
}

function aventure_chemin_resoudre(_base_fichier, _rel) {
    var _segs = [];
    aventure_chemin_ajouter(_segs, filename_dir(_base_fichier));
    aventure_chemin_ajouter(_segs, _rel);
    if (array_length(_segs) == 0) return "";
    var _out = _segs[0];
    var _i0 = 1;
    if (string_length(_out) == 2 && string_char_at(_out, 2) == ":") _out += "/";
    for (var i = _i0; i < array_length(_segs); i++) {
        if (string_char_at(_out, string_length(_out)) != "/") _out += "/";
        _out += _segs[i];
    }
    return _out;
}

function aventure_tsx_points(_pts) {
    var _minx = 1000000;
    var _miny = 1000000;
    var _maxx = -1000000;
    var _maxy = -1000000;
    var _n = 0;
    var _cur = "";
    var _xn = "";
    var _len = string_length(_pts);
    for (var i = 1; i <= _len + 1; i++) {
        var _c = (i <= _len) ? string_char_at(_pts, i) : " ";
        if (_c == ",") {
            _xn = _cur;
            _cur = "";
        } else if (_c == " " || _c == "\n" || _c == "\r" || _c == "\t") {
            if (_xn != "" && _cur != "") {
                var _px = real(_xn);
                var _py = real(_cur);
                if (_px < _minx) _minx = _px;
                if (_py < _miny) _miny = _py;
                if (_px > _maxx) _maxx = _px;
                if (_py > _maxy) _maxy = _py;
                _n += 1;
            }
            _xn = "";
            _cur = "";
        } else _cur += _c;
    }
    if (_n == 0) return undefined;
    return { l: _minx, t: _miny, r: _maxx, b: _maxy };
}

function aventure_tsx_objet_boite(_ob) {
    var _x = tiled_attr_reel(_ob.tag, "x", 0);
    var _y = tiled_attr_reel(_ob.tag, "y", 0);
    var _poly = tiled_balise(_ob.inner, "polygon", 1);
    if (!is_struct(_poly)) _poly = tiled_balise(_ob.inner, "polyline", 1);
    if (is_struct(_poly)) {
        var _bb = aventure_tsx_points(tiled_attr(_poly.tag, "points"));
        if (!is_struct(_bb)) return undefined;
        return { l: _x + _bb.l, t: _y + _bb.t, r: _x + _bb.r, b: _y + _bb.b };
    }
    var _w = tiled_attr_reel(_ob.tag, "width", 0);
    var _h = tiled_attr_reel(_ob.tag, "height", 0);
    if (_w <= 0 || _h <= 0) return undefined;
    return { l: _x, t: _y, r: _x + _w, b: _y + _h };
}

function aventure_tsx_lire(_chemin) {
    var _xml = tiled_lire_texte(_chemin);
    if (_xml == "") return undefined;
    var _racine = tiled_balise(_xml, "tileset", 1);
    if (!is_struct(_racine)) return undefined;
    var _tw = tiled_attr_reel(_racine.tag, "tilewidth", 0);
    var _th = tiled_attr_reel(_racine.tag, "tileheight", 0);
    if (_tw < 1 || _th < 1) return undefined;
    var _cols = tiled_attr_reel(_racine.tag, "columns", 0);
    var _sprite = "";
    var _coupe = string_pos("<tile ", _xml);
    var _tete = (_coupe > 0) ? string_copy(_xml, 1, _coupe - 1) : _xml;
    var _pp = 1;
    while (true) {
        var _prop = tiled_balise(_tete, "property", _pp);
        if (!is_struct(_prop)) break;
        _pp = _prop.suite;
        if (tiled_attr(_prop.tag, "name") == "sprite") _sprite = tiled_attr(_prop.tag, "value");
    }
    var _tuiles = {};
    var _volants = {};
    var _poids = {};
    var _anims = {};
    var _herbes = {};
    var _a = false;
    var _pos = 1;
    while (true) {
        var _tile = tiled_balise(_xml, "tile", _pos);
        if (!is_struct(_tile)) break;
        _pos = _tile.suite;
        var _id = tiled_attr(_tile.tag, "id");
        if (_id == "") continue;
        var _liste = [];
        var _op = 1;
        while (true) {
            var _ob = tiled_balise(_tile.inner, "object", _op);
            if (!is_struct(_ob)) break;
            _op = _ob.suite;
            var _box = aventure_tsx_objet_boite(_ob);
            if (is_struct(_box)) array_push(_liste, _box);
        }
        if (array_length(_liste) > 0) _a = true;
        _tuiles[$ _id] = _liste;
        var _classe = tiled_attr(_tile.tag, "type");
        if (_classe == "") _classe = tiled_attr(_tile.tag, "class");
        if (aventure_nom_volant(_classe)) _volants[$ _id] = true;
        var _props = {};
        var _bloc = tiled_balise(_tile.inner, "properties", 1);
        if (is_struct(_bloc)) {
            var _pp2 = 1;
            while (true) {
                var _pr = tiled_balise(_bloc.inner, "property", _pp2);
                if (!is_struct(_pr)) break;
                _pp2 = _pr.suite;
                var _pn = tiled_nom_bas(tiled_attr(_pr.tag, "name"));
                if (_pn == "") continue;
                _props[$ _pn] = tiled_attr(_pr.tag, "value");
                if (_pn != "volant" && _pn != "poids") continue;
                _volants[$ _id] = true;
                _poids[$ _id] = tiled_attr_reel(_pr.tag, "value", 1);
            }
        }
        var _hnote = aventure_herbe_lire_props(_props);
        if (is_struct(_hnote)) _herbes[$ _id] = _hnote;
        else if (aventure_nom_herbe(_classe)) _herbes[$ _id] = aventure_herbe_vide();
        var _anim_tag = tiled_balise(_tile.inner, "animation", 1);
        if (is_struct(_anim_tag)) {
            var _frames = [];
            var _fp = 1;
            while (true) {
                var _fr = tiled_balise(_anim_tag.inner, "frame", _fp);
                if (!is_struct(_fr)) break;
                _fp = _fr.suite;
                var _ms = tiled_attr_reel(_fr.tag, "duration", 100);
                if (_ms < 1) _ms = 1;
                array_push(_frames, { id: tiled_attr_reel(_fr.tag, "tileid", 0), ms: _ms });
            }
            if (array_length(_frames) > 1) _anims[$ _id] = _frames;
        }
    }
    return {
        tw: _tw,
        th: _th,
        colonnes: _cols,
        sprite: _sprite,
        nom: tiled_attr(_racine.tag, "name"),
        collision: _a,
        tuiles: _tuiles,
        volants: _volants,
        poids: _poids,
        anims: _anims,
        herbes: _herbes,
        chemin: _chemin
    };
}

/// @description Le .tsx cité par la carte, le dossier map/ du projet, ou la copie incluse.
function aventure_tsx_chemin(_chemin) {
    if (_chemin == "") return "";
    var _norm = string_replace_all(_chemin, "\\", "/");
    var _nom = filename_name(_norm);
    var _alt = _nom;
    if (string_pos("-", _nom) > 0) _alt = string_replace_all(_nom, "-", "_");
    else if (string_pos("_", _nom) > 0) _alt = string_replace_all(_nom, "_", "-");
    var _carte = aventure_tsx_carte(_nom);
    if (_carte == "" && _alt != _nom) _carte = aventure_tsx_carte(_alt);
    if (_carte != "") return _carte;
    if (file_exists(_chemin)) return _chemin;
    if (file_exists(_norm)) return _norm;
    if (_nom == "") return "";
    if (_alt != _nom) {
        var _essai = tiled_dossier(_norm) + _alt;
        if (file_exists(_essai)) return _essai;
    }
    var _inclus = aventure_tsx_inclus(_nom);
    if (_inclus != "") return _inclus;
    if (_alt != _nom) return aventure_tsx_inclus(_alt);
    return "";
}

/// @description .tsx du dossier map/ du projet. Vide dans un exécutable : ce dossier n'est pas embarqué.
function aventure_tsx_carte(_nom) {
    if (_nom == "") return "";
    var _root = tiled_projet_dir();
    if (_root == "") return "";
    var _d = _root + "map/futaie arterielle/";
    if (file_exists(_d + _nom)) return _d + _nom;
    return "";
}

/// @description Copie incluse dans le jeu (datafiles/maps), pour l'exécutable.
function aventure_tsx_inclus(_nom) {
    if (_nom == "") return "";
    var _rel = "maps/" + _nom;
    var _src = data_source_dir();
    if (_src != "" && file_exists(_src + _rel)) return _src + _rel;
    if (file_exists(_rel)) return _rel;
    if (file_exists(working_directory + _rel)) return working_directory + _rel;
    return "";
}

/// @description Noms des .tsx à ouvrir un par un. file_find ne voit pas les fichiers inclus d'un exécutable.
function aventure_tsx_noms() {
    var _manifest = data_load_json("data/tilesets_inclus.json");
    if (is_array(_manifest) && array_length(_manifest) > 0) {
        var _lus = [];
        for (var i = 0; i < array_length(_manifest); i++) {
            var _n = filename_name(string(_manifest[i]));
            if (_n != "") array_push(_lus, _n);
        }
        if (array_length(_lus) > 0) return _lus;
    }
    return [
        "herbes_zone_a.tsx",
        "colision-ground.tsx",
        "tm_futaie arterielle.tsx",
        "tm_non_colision_ground.tsx",
        "tm_racine_sol.tsx",
        "tm_trees_zone_a.tsx",
        "arbre.tsx",
        "futaie.tsx",
        "racine.tsx"
    ];
}

function aventure_tsx_cle_nom(_nom) {
    var _n = tiled_nom_bas(filename_name(string(_nom)));
    var _p = string_last_pos(".", _n);
    if (_p > 1) _n = string_copy(_n, 1, _p - 1);
    return string_replace_all(string_replace_all(_n, "-", ""), "_", "");
}

function aventure_tsx_connu(_liste, _nom) {
    var _cle = aventure_tsx_cle_nom(_nom);
    if (_cle == "") return false;
    for (var i = 0; i < array_length(_liste); i++) {
        var _set = _liste[i];
        if (!is_struct(_set)) continue;
        if (aventure_tsx_cle_nom(_set.nom) == _cle) return true;
        if (variable_struct_exists(_set, "chemin") && aventure_tsx_cle_nom(_set.chemin) == _cle) return true;
    }
    return false;
}

/// @description Ajoute les .tsx du dossier map/ puis chaque copie incluse, par son nom.
function aventure_tsx_completer_inclus(_liste, _vu) {
    var _root = tiled_projet_dir();
    if (_root != "") aventure_tsx_dossier(_liste, _vu, _root + "map/futaie arterielle/");
    var _noms = aventure_tsx_noms();
    for (var n = 0; n < array_length(_noms); n++) {
        if (aventure_tsx_connu(_liste, _noms[n])) continue;
        var _chemin = aventure_tsx_inclus(_noms[n]);
        if (_chemin == "" && _root != "") {
            var _direct = _root + "map/futaie arterielle/" + _noms[n];
            if (file_exists(_direct)) _chemin = _direct;
        }
        if (_chemin != "") aventure_tsx_pousser(_liste, _vu, _chemin);
    }
    var _dossiers = [];
    var _src = data_source_dir();
    if (_src != "") array_push(_dossiers, _src + "maps/");
    array_push(_dossiers, "maps/");
    for (var d = 0; d < array_length(_dossiers); d++) {
        var _dos = _dossiers[d];
        var _f = file_find_first(_dos + "*.tsx", 0);
        while (_f != "") {
            if (!aventure_tsx_connu(_liste, _f)) aventure_tsx_pousser(_liste, _vu, _dos + _f);
            _f = file_find_next();
        }
        file_find_close();
    }
}

function aventure_tsx_pousser(_liste, _vu, _chemin) {
    _chemin = aventure_tsx_chemin(_chemin);
    if (_chemin == "") return;
    var _cle = string_lower(string_replace_all(_chemin, "\\", "/"));
    if (variable_struct_exists(_vu, _cle)) return;
    _vu[$ _cle] = true;
    var _set = aventure_tsx_lire(_chemin);
    if (is_struct(_set)) array_push(_liste, _set);
}

function aventure_tsx_dossier(_liste, _vu, _dossier) {
    if (_dossier == "") return;
    var _d = string_replace_all(_dossier, "\\", "/");
    if (string_char_at(_d, string_length(_d)) != "/") _d += "/";
    var _f = file_find_first(_d + "*.tsx", 0);
    while (_f != "") {
        aventure_tsx_pousser(_liste, _vu, _d + _f);
        _f = file_find_next();
    }
    file_find_close();
}

function aventure_json_objet_boite(_ob) {
    if (!is_struct(_ob)) return undefined;
    var _x = variable_struct_exists(_ob, "x") ? _ob.x : 0;
    var _y = variable_struct_exists(_ob, "y") ? _ob.y : 0;
    var _pts = undefined;
    if (variable_struct_exists(_ob, "polygon") && is_array(_ob.polygon)) _pts = _ob.polygon;
    else if (variable_struct_exists(_ob, "polyline") && is_array(_ob.polyline)) _pts = _ob.polyline;
    if (is_array(_pts) && array_length(_pts) > 0) {
        var _minx = 1000000;
        var _miny = 1000000;
        var _maxx = -1000000;
        var _maxy = -1000000;
        for (var i = 0; i < array_length(_pts); i++) {
            var _p = _pts[i];
            if (!is_struct(_p)) continue;
            var _px = variable_struct_exists(_p, "x") ? _p.x : 0;
            var _py = variable_struct_exists(_p, "y") ? _p.y : 0;
            if (_px < _minx) _minx = _px;
            if (_py < _miny) _miny = _py;
            if (_px > _maxx) _maxx = _px;
            if (_py > _maxy) _maxy = _py;
        }
        if (_maxx < _minx) return undefined;
        return { l: _x + _minx, t: _y + _miny, r: _x + _maxx, b: _y + _maxy };
    }
    var _w = variable_struct_exists(_ob, "width") ? _ob.width : 0;
    var _h = variable_struct_exists(_ob, "height") ? _ob.height : 0;
    if (_w <= 0 || _h <= 0) return undefined;
    return { l: _x, t: _y, r: _x + _w, b: _y + _h };
}

function aventure_json_tileset(_t) {
    if (!is_struct(_t) || !variable_struct_exists(_t, "tilewidth") || !variable_struct_exists(_t, "tileheight")) return undefined;
    var _tw = _t.tilewidth;
    var _th = _t.tileheight;
    if (_tw < 1 || _th < 1) return undefined;
    var _sprite = "";
    if (variable_struct_exists(_t, "properties") && is_array(_t.properties)) {
        for (var p = 0; p < array_length(_t.properties); p++) {
            var _pr = _t.properties[p];
            if (is_struct(_pr) && variable_struct_exists(_pr, "name") && string(_pr.name) == "sprite" && variable_struct_exists(_pr, "value")) _sprite = string(_pr.value);
        }
    }
    var _tuiles = {};
    var _volants = {};
    var _poids = {};
    var _anims = {};
    var _herbes = {};
    var _a = false;
    if (variable_struct_exists(_t, "tiles") && is_array(_t.tiles)) {
        for (var i = 0; i < array_length(_t.tiles); i++) {
            var _tile = _t.tiles[i];
            if (!is_struct(_tile) || !variable_struct_exists(_tile, "id")) continue;
            var _liste = [];
            if (variable_struct_exists(_tile, "objectgroup") && is_struct(_tile.objectgroup) && variable_struct_exists(_tile.objectgroup, "objects") && is_array(_tile.objectgroup.objects)) {
                var _objs = _tile.objectgroup.objects;
                for (var o = 0; o < array_length(_objs); o++) {
                    var _box = aventure_json_objet_boite(_objs[o]);
                    if (is_struct(_box)) array_push(_liste, _box);
                }
            }
            if (array_length(_liste) > 0) _a = true;
            var _cle = string(_tile.id);
            _tuiles[$ _cle] = _liste;
            var _classe = "";
            if (variable_struct_exists(_tile, "type")) _classe = string(_tile.type);
            if (_classe == "" && variable_struct_exists(_tile, "class")) _classe = string(_tile.class);
            if (aventure_nom_volant(_classe)) _volants[$ _cle] = true;
            var _props = {};
            if (variable_struct_exists(_tile, "properties") && is_array(_tile.properties)) {
                for (var _q = 0; _q < array_length(_tile.properties); _q++) {
                    var _qp = _tile.properties[_q];
                    if (!is_struct(_qp) || !variable_struct_exists(_qp, "name")) continue;
                    var _qn = tiled_nom_bas(string(_qp.name));
                    if (_qn == "") continue;
                    _props[$ _qn] = variable_struct_exists(_qp, "value") ? string(_qp.value) : "";
                    if (_qn != "volant" && _qn != "poids") continue;
                    _volants[$ _cle] = true;
                    _poids[$ _cle] = variable_struct_exists(_qp, "value") ? real(_qp.value) : 1;
                }
            }
            var _hnote = aventure_herbe_lire_props(_props);
            if (is_struct(_hnote)) _herbes[$ _cle] = _hnote;
            else if (aventure_nom_herbe(_classe)) _herbes[$ _cle] = aventure_herbe_vide();
            if (variable_struct_exists(_tile, "animation") && is_array(_tile.animation) && array_length(_tile.animation) > 1) {
                var _frames = [];
                for (var _f = 0; _f < array_length(_tile.animation); _f++) {
                    var _fr = _tile.animation[_f];
                    if (!is_struct(_fr)) continue;
                    var _ms = variable_struct_exists(_fr, "duration") ? _fr.duration : 100;
                    if (_ms < 1) _ms = 1;
                    var _fid = 0;
                    if (variable_struct_exists(_fr, "tileid")) _fid = _fr.tileid;
                    array_push(_frames, { id: _fid, ms: _ms });
                }
                if (array_length(_frames) > 1) _anims[$ _cle] = _frames;
            }
        }
    }
    return {
        tw: _tw,
        th: _th,
        colonnes: variable_struct_exists(_t, "columns") ? _t.columns : 0,
        sprite: _sprite,
        nom: variable_struct_exists(_t, "name") ? string(_t.name) : "",
        collision: _a,
        tuiles: _tuiles,
        volants: _volants,
        poids: _poids,
        anims: _anims,
        herbes: _herbes,
        chemin: ""
    };
}

function aventure_json_carte_ajouter(_liste, _vu, _chemin) {
    if (_chemin == "" || !file_exists(_chemin)) return;
    var _txt = tiled_lire_texte(_chemin);
    if (_txt == "") return;
    var _root = undefined;
    try {
        _root = json_parse(_txt);
    } catch (_e) {
        return;
    }
    if (!is_struct(_root) || !variable_struct_exists(_root, "tilesets") || !is_array(_root.tilesets)) return;
    var _sets = _root.tilesets;
    for (var i = 0; i < array_length(_sets); i++) {
        var _t = _sets[i];
        if (!is_struct(_t)) continue;
        if (variable_struct_exists(_t, "source") && string(_t.source) != "") {
            var _c = aventure_chemin_resoudre(_chemin, string(_t.source));
            aventure_tsx_pousser(_liste, _vu, _c);
            if (_c != "") aventure_tsx_dossier(_liste, _vu, tiled_dossier(_c));
        } else {
            var _set = aventure_json_tileset(_t);
            if (is_struct(_set)) array_push(_liste, _set);
        }
    }
}

function aventure_tsx_liste() {
    if (variable_global_exists("aventure_tsx_cache") && is_array(global.aventure_tsx_cache)) return global.aventure_tsx_cache;
    var _liste = [];
    var _vu = {};
    var _tmx = "";
    data_init();
    if (variable_global_exists("data_aventure") && is_struct(global.data_aventure)
    && variable_struct_exists(global.data_aventure, "carte") && is_struct(global.data_aventure.carte)
    && variable_struct_exists(global.data_aventure.carte, "tmx")) {
        var _rel = string(global.data_aventure.carte.tmx);
        if (_rel != "") _tmx = tiled_chemin_data(_rel);
    }
    if (_tmx == "") _tmx = tiled_chemin_data("maps/test.tmx");
    if (_tmx != "") {
        var _xml = tiled_lire_texte(_tmx);
        var _pos = 1;
        while (true) {
            var _ts = tiled_balise(_xml, "tileset", _pos);
            if (!is_struct(_ts)) break;
            _pos = _ts.suite;
            var _src = tiled_attr(_ts.tag, "source");
            if (_src == "") continue;
            var _chemin = aventure_chemin_resoudre(_tmx, _src);
            aventure_tsx_pousser(_liste, _vu, _chemin);
            if (_chemin != "") aventure_tsx_dossier(_liste, _vu, tiled_dossier(_chemin));
        }
        aventure_tsx_dossier(_liste, _vu, tiled_dossier(_tmx));
    }
    var _room_nom = room_get_name(room);
    aventure_json_carte_ajouter(_liste, _vu, tiled_chemin_data("rooms/" + _room_nom + "/" + _room_nom + ".tmj"));
    aventure_json_carte_ajouter(_liste, _vu, tiled_chemin_data("rooms/" + _room_nom + "/" + _room_nom + ".json"));
    aventure_tsx_completer_inclus(_liste, _vu);
    var _avec = 0;
    for (var _k = 0; _k < array_length(_liste); _k++) {
        if (_liste[_k].collision) _avec += 1;
    }
    var _nh = 0;
    for (var _h = 0; _h < array_length(_liste); _h++) {
        if (!variable_struct_exists(_liste[_h], "herbes") || !is_struct(_liste[_h].herbes)) continue;
        var _noms = variable_struct_get_names(_liste[_h].herbes);
        _nh += array_length(_noms);
        if (array_length(_noms) > 0) {
            show_debug_message("[AVENTURE] Herbe « " + _liste[_h].nom + " » : " + string(array_length(_noms)) + " tuiles");
        }
    }
    show_debug_message("[AVENTURE] Tilesets avec masque Tiled : " + string(_avec) + " / " + string(array_length(_liste)) + ", herbes " + string(_nh));
    global.aventure_tsx_cache = _liste;
    return _liste;
}

/// @description Formes du tileset Tiled pour cette tuile. undefined : aucun tileset n'a de masque.
function aventure_masques_pour(_spr_nom, _u, _v, _sw, _sh) {
    var _sets = aventure_tsx_liste();
    var _best = undefined;
    var _score = -1;
    for (var i = 0; i < array_length(_sets); i++) {
        var _set = _sets[i];
        if (!_set.collision) continue;
        if (abs(_sw - _set.tw) > 1.5 || abs(_sh - _set.th) > 1.5) continue;
        var _s = 1;
        if (_set.sprite != "" && _set.sprite == _spr_nom) _s = 3;
        else if (_set.nom != "" && _set.nom == _spr_nom) _s = 2;
        var _mieux_m = _s > _score;
        if (!_mieux_m && _s == _score && is_struct(_best) && aventure_tsx_externe(_set) && !aventure_tsx_externe(_best)) _mieux_m = true;
        if (_mieux_m) {
            _score = _s;
            _best = _set;
        }
    }
    if (!is_struct(_best)) return undefined;
    var _cols = _best.colonnes;
    if (_cols < 1) _cols = 1;
    var _id = floor(_v / _best.th + 0.001) * _cols + floor(_u / _best.tw + 0.001);
    var _cle = string(_id);
    if (!variable_struct_exists(_best.tuiles, _cle)) return undefined;
    return _best.tuiles[$ _cle];
}

function aventure_nom_volant(_nom) {
    return string_pos("volant", tiled_nom_bas(_nom)) > 0;
}

function aventure_tileset_pour(_spr_nom, _sw, _sh) {
    if (_sw < 1 || _sh < 1) return undefined;
    var _sets = aventure_tsx_liste();
    var _best = undefined;
    var _score = -1;
    for (var i = 0; i < array_length(_sets); i++) {
        var _set = _sets[i];
        if (abs(_sw - _set.tw) > 1.5 || abs(_sh - _set.th) > 1.5) continue;
        var _s = 1;
        var _na = string_replace_all(string_replace_all(tiled_nom_bas(_spr_nom), "-", ""), "_", "");
        var _ns = string_replace_all(string_replace_all(tiled_nom_bas(_set.sprite), "-", ""), "_", "");
        var _nn = string_replace_all(string_replace_all(tiled_nom_bas(_set.nom), "-", ""), "_", "");
        if (_set.sprite != "" && (_set.sprite == _spr_nom || (_na != "" && _ns == _na))) _s = 3;
        else if (_set.nom != "" && (_set.nom == _spr_nom || (_na != "" && _nn == _na))) _s = 2;
        var _mieux = _s > _score;
        if (!_mieux && _s == _score && is_struct(_best) && aventure_tsx_externe(_set) && !aventure_tsx_externe(_best)) _mieux = true;
        if (_mieux) {
            _score = _s;
            _best = _set;
        }
    }
    return _best;
}

/// @description Vrai si le tileset vient du dossier de la carte, pas de la copie incluse.
function aventure_tsx_externe(_set) {
    if (!is_struct(_set) || !variable_struct_exists(_set, "chemin")) return false;
    var _c = string_lower(string_replace_all(string(_set.chemin), "\\", "/"));
    if (_c == "") return false;
    if (string_pos("/datafiles/", _c) > 0) return false;
    if (string_pos("maps/", _c) == 1) return false;
    return true;
}

function aventure_nom_herbe(_nom) {
    var _n = tiled_nom_bas(_nom);
    return _n == "herbu" || _n == "herbe" || string_pos("herbu_", _n) == 1 || string_pos("herbe_", _n) == 1;
}

function aventure_herbe_vide() {
    return { creature: "", creatures: "", chance: 0.2, pousser: -1, agite: -1 };
}

function aventure_reel(_s, _def) {
    var _t = tiled_trim(string(_s));
    if (_t == "") return _def;
    var _c = string_char_at(_t, 1);
    if (_c != "-" && _c != "." && (_c < "0" || _c > "9")) return _def;
    return real(_t);
}

/// @description Propriétés Tiled d'une herbe. undefined si la tuile n'en est pas une.
function aventure_herbe_lire_props(_props) {
    if (!is_struct(_props)) return undefined;
    var _a = variable_struct_exists(_props, "creature") || variable_struct_exists(_props, "creatures")
        || variable_struct_exists(_props, "pousser") || variable_struct_exists(_props, "agite")
        || variable_struct_exists(_props, "rencontre") || variable_struct_exists(_props, "chance")
        || variable_struct_exists(_props, "herbe") || variable_struct_exists(_props, "herbu");
    if (!_a) return undefined;
    var _h = aventure_herbe_vide();
    if (variable_struct_exists(_props, "creature")) _h.creature = tiled_trim(string(_props.creature));
    if (variable_struct_exists(_props, "creatures")) _h.creatures = string(_props.creatures);
    if (variable_struct_exists(_props, "chance")) _h.chance = clamp(aventure_reel(_props.chance, 0.2), 0, 1);
    if (variable_struct_exists(_props, "pousser")) _h.pousser = floor(aventure_reel(_props.pousser, -1));
    if (variable_struct_exists(_props, "agite")) _h.agite = floor(aventure_reel(_props.agite, -1));
    else if (variable_struct_exists(_props, "rencontre")) {
        var _rn = tiled_trim(string(_props.rencontre));
        if (aventure_reel(_rn, -999) != -999) _h.agite = floor(aventure_reel(_rn, -1));
        else if (_h.creature == "") _h.creature = _rn;
    }
    return _h;
}

function aventure_herbe_pousser_id(_out, _id, _p) {
    if (_id == "" || _p <= 0) return;
    array_push(_out, { id: _id, p: _p });
}

function aventure_herbe_token(_out, _morceau) {
    var _s = tiled_trim(_morceau);
    if (_s == "") return;
    var _id = _s;
    var _p = 1;
    var _dp = string_pos(":", _s);
    if (_dp > 1) {
        _id = tiled_trim(string_copy(_s, 1, _dp - 1));
        _p = aventure_reel(string_copy(_s, _dp + 1, string_length(_s) - _dp), 1);
    }
    aventure_herbe_pousser_id(_out, _id, _p);
}

/// @description Liste pondérée. « zouglou » ou « zouglou:2, basilic:1 ».
function aventure_herbe_liste(_creature, _creatures) {
    var _out = [];
    var _un = tiled_trim(string(_creature));
    if (_un != "") aventure_herbe_pousser_id(_out, _un, 1);
    var _liste = string(_creatures);
    var _morceau = "";
    var _n = string_length(_liste);
    for (var i = 1; i <= _n + 1; i++) {
        var _c = (i <= _n) ? string_char_at(_liste, i) : ",";
        if (_c == "," || _c == ";") {
            aventure_herbe_token(_out, _morceau);
            _morceau = "";
        } else _morceau += _c;
    }
    return _out;
}

function aventure_herbe_tirer(_liste) {
    if (!is_array(_liste)) return "";
    data_init();
    var _ok = [];
    var _sum = 0;
    for (var i = 0; i < array_length(_liste); i++) {
        var _e = _liste[i];
        if (!is_struct(_e)) continue;
        var _id = string(_e.id);
        if (!variable_struct_exists(global.data_creatures, _id)) continue;
        var _p = _e.p;
        if (_p <= 0) continue;
        array_push(_ok, { id: _id, p: _p });
        _sum += _p;
    }
    if (_sum <= 0) return "";
    var _r = random(_sum);
    for (var k = 0; k < array_length(_ok); k++) {
        _r -= _ok[k].p;
        if (_r < 0) return _ok[k].id;
    }
    return _ok[array_length(_ok) - 1].id;
}

function aventure_herbe_tests() {
    var _ok = 0;
    var _total = 3;
    var _a = aventure_herbe_liste("zouglou", "");
    if (array_length(_a) == 1 && _a[0].id == "zouglou" && _a[0].p == 1) _ok++;
    var _b = aventure_herbe_liste("", "zouglou:2, basilic:1");
    if (array_length(_b) == 2 && _b[0].p == 2 && _b[1].id == "basilic" && _b[1].p == 1) _ok++;
    var _c = aventure_herbe_liste("", " , ; ");
    if (array_length(_c) == 0) _ok++;
    return { ok: _ok, total: _total };
}

/// @description Images d'une tuile du tileset. Sans animation : une image, 280 ms.
function aventure_frames_uv(_set, _id_num) {
    var _vide = { frames: [], total: 0 };
    if (!is_struct(_set) || _id_num < 0) return _vide;
    var _cols = _set.colonnes;
    if (_cols < 1) _cols = 1;
    var _cle = string(floor(_id_num));
    var _src = undefined;
    if (variable_struct_exists(_set, "anims") && is_struct(_set.anims) && variable_struct_exists(_set.anims, _cle)) {
        _src = _set.anims[$ _cle];
    }
    var _frames = [];
    var _total = 0;
    if (is_array(_src)) {
        for (var k = 0; k < array_length(_src); k++) {
            var _fr = _src[k];
            var _ms = _fr.ms;
            if (_ms < 1) _ms = 1;
            array_push(_frames, {
                u: (_fr.id mod _cols) * _set.tw,
                v: (_fr.id div _cols) * _set.th,
                ms: _ms
            });
            _total += _ms;
        }
    }
    if (array_length(_frames) == 0) {
        array_push(_frames, {
            u: (floor(_id_num) mod _cols) * _set.tw,
            v: (floor(_id_num) div _cols) * _set.th,
            ms: 280
        });
        _total = 280;
    }
    return { frames: _frames, total: _total };
}

/// @description Poids « volant », herbe et images de l'animation Tiled pour ce morceau.
function aventure_tuile_jeu(_spr_nom, _u, _v, _sw, _sh) {
    var _out = {
        volant: false, poids: undefined, frames: undefined, total: 0,
        herbe: false, chance: 0.2, bestiaire: [], colonnes: 1,
        pousser: [], pousser_total: 0, agite: [], agite_total: 0
    };
    var _set = aventure_tileset_pour(_spr_nom, _sw, _sh);
    if (!is_struct(_set)) return _out;
    var _cols = _set.colonnes;
    if (_cols < 1) _cols = 1;
    _out.colonnes = _cols;
    var _id = string(floor(_v / _set.th + 0.001) * _cols + floor(_u / _set.tw + 0.001));
    if (aventure_nom_volant(_set.nom) || aventure_nom_volant(_set.sprite)) _out.volant = true;
    if (variable_struct_exists(_set, "volants") && is_struct(_set.volants) && variable_struct_exists(_set.volants, _id)) _out.volant = true;
    if (variable_struct_exists(_set, "poids") && is_struct(_set.poids) && variable_struct_exists(_set.poids, _id)) {
        _out.volant = true;
        _out.poids = _set.poids[$ _id];
    }
    if (variable_struct_exists(_set, "anims") && is_struct(_set.anims) && variable_struct_exists(_set.anims, _id)) {
        var _src = _set.anims[$ _id];
        var _frames = [];
        var _total = 0;
        if (is_array(_src)) {
            for (var k = 0; k < array_length(_src); k++) {
                var _fr = _src[k];
                var _ms = _fr.ms;
                if (_ms < 1) _ms = 1;
                array_push(_frames, {
                    u: (_fr.id mod _cols) * _set.tw,
                    v: (_fr.id div _cols) * _set.th,
                    ms: _ms
                });
                _total += _ms;
            }
        }
        if (array_length(_frames) > 1) {
            _out.frames = _frames;
            _out.total = _total;
        }
    }
    if (variable_struct_exists(_set, "herbes") && is_struct(_set.herbes) && variable_struct_exists(_set.herbes, _id)) {
        var _h = _set.herbes[$ _id];
        _out.herbe = true;
        _out.chance = _h.chance;
        _out.bestiaire = aventure_herbe_liste(_h.creature, _h.creatures);
        if (_h.pousser >= 0) {
            var _po = aventure_frames_uv(_set, _h.pousser);
            _out.pousser = _po.frames;
            _out.pousser_total = _po.total;
        }
        if (_h.agite >= 0) {
            var _ag = aventure_frames_uv(_set, _h.agite);
            _out.agite = _ag.frames;
            _out.agite_total = _ag.total;
        }
    }
    return _out;
}

/// @description Vrai si le nom, le calque, le sprite, la classe ou la propriété Tiled « volant » est posé.
function aventure_tuile_est_volant(_spr_nom, _u, _v, _sw, _sh, _place, _calque) {
    if (aventure_nom_volant(_place) || aventure_nom_volant(_calque) || aventure_nom_volant(_spr_nom)) return true;
    return aventure_tuile_jeu(_spr_nom, _u, _v, _sw, _sh).volant;
}

function aventure_tuile_a_anim(_spr_nom, _u, _v, _sw, _sh) {
    return is_array(aventure_tuile_jeu(_spr_nom, _u, _v, _sw, _sh).frames);
}

function aventure_tuile_poser(_mode, _spr, _u, _v, _sw, _sh, _x, _y, _dw, _dh, _blend, _set, _data, _place = "", _calque = "") {
    var _nom = sprite_exists(_spr) ? sprite_get_name(_spr) : "";
    var _jeu = aventure_tuile_jeu(_nom, _u, _v, _sw, _sh);
    var _volant = aventure_nom_volant(_place) || aventure_nom_volant(_calque) || aventure_nom_volant(_nom) || _jeu.volant;
    // agite et le combat ne viennent que du calque herbu, et seulement s'il y a une créature.
    var _herbe = aventure_nom_herbe(_place) || aventure_nom_herbe(_calque);
    if (!_herbe) _jeu.bestiaire = [];
    var _masques = aventure_masques_pour(_nom, _u, _v, _sw, _sh);
    var _cols = [];
    var _recul = _y;
    var _pied = _y + _dh;
    var _a_point = false;
    var _sx = (_sw > 0) ? _dw / _sw : 1;
    var _sy = (_sh > 0) ? _dh / _sh : 1;
    if (is_array(_masques)) {
        for (var _m = 0; _m < array_length(_masques); _m++) {
            var _forme = _masques[_m];
            var _box = {
                l: _x + _forme.l * _sx,
                t: _y + _forme.t * _sy,
                r: _x + _forme.r * _sx,
                b: _y + _forme.b * _sy
            };
            array_push(_cols, _box);
            if (!_a_point || _box.t < _recul) _recul = _box.t;
            if (!_a_point || _box.b > _pied) _pied = _box.b;
            _a_point = true;
        }
    } else {
        var _col = aventure_tuile_collision(_spr, _u, _v, _sw, _sh, _x, _y, _dw, _dh);
        array_push(_cols, _col);
        _recul = _col.t;
        _pied = _col.b;
        _a_point = true;
    }
    if (!_a_point) {
        _recul = _y;
        _pied = _y + _dh;
    }
    // Le step remplace cette profondeur par le bas des pixels visibles.
    var _tri = (_volant || _herbe) ? _pied : _recul;
    var _i = instance_create_depth(_x, _y, -_tri, obj_av_tuile);
    _i.tuile_mode = _mode;
    _i.tuile_spr = _spr;
    _i.tuile_u = _u;
    _i.tuile_v = _v;
    _i.tuile_sw = _sw;
    _i.tuile_sh = _sh;
    _i.tuile_dw = _dw;
    _i.tuile_dh = _dh;
    _i.tuile_blend = _blend;
    _i.tuile_set = _set;
    _i.tuile_data = _data;
    _i.tuile_volant = _volant;
    _i.tuile_angle = 0;
    _i.tuile_poids = (is_real(_jeu.poids) && _jeu.poids > 0) ? _jeu.poids : 1;
    _i.tuile_frames = is_array(_jeu.frames) ? _jeu.frames : [];
    _i.tuile_frames_total = _jeu.total;
    _i.tuile_herbe = _herbe;
    _i.tuile_idle = _i.tuile_frames;
    _i.tuile_idle_total = _i.tuile_frames_total;
    _i.tuile_pousser = is_array(_jeu.pousser) ? _jeu.pousser : [];
    _i.tuile_pousser_total = _jeu.pousser_total;
    _i.tuile_agite = is_array(_jeu.agite) ? _jeu.agite : [];
    _i.tuile_agite_total = _jeu.agite_total;
    _i.tuile_chance = _jeu.chance;
    _i.tuile_colonnes = _jeu.colonnes;
    _i.tuile_bestiaire = is_array(_jeu.bestiaire) ? _jeu.bestiaire : [];
    _i.tuile_anim = "idle";
    _i.tuile_anim_boucle = true;
    _i.tuile_anim_debut = current_time;
    _i.tuile_anim_temps = 0;
    _i.tuile_anim_decal = _herbe ? irandom(4000) : 0;
    _i.tuile_issue = "";
    _i.tuile_uv_ok = false;
    _i.tuile_fige = false;
    global.aventure_four_fini = false;
    if (_herbe && array_length(_i.tuile_bestiaire) > 0) aventure_herbe_idle(_i);
    _i.angle_physique = 0;
    _i.angle_velocite = 0;
    _i.wave_offset = random(360);
    _i.joueur_est_dessus = false;
    if ((_volant || _herbe || array_length(_i.tuile_frames) > 0) && !tiled_est_collision(_calque)) _cols = [];
    _i.cols = _cols;
    if (array_length(_cols) > 0) {
        _i.col_l = _cols[0].l;
        _i.col_t = _cols[0].t;
        _i.col_r = _cols[0].r;
        _i.col_b = _cols[0].b;
    }
    with (_i) aventure_tuile_profondeur();
    if (_volant || _herbe || array_length(_i.tuile_frames) > 0) aventure_sprite_jumeau_retirer(_spr, _x, _y);
    return _i;
}

function aventure_json_souple(_txt) {
    var _out = "";
    var _i = 1;
    var _n = string_length(_txt);
    var _str = false;
    var _esc = false;
    while (_i <= _n) {
        var _c = string_char_at(_txt, _i);
        if (_str) {
            _out += _c;
            if (_esc) _esc = false;
            else if (_c == "\\") _esc = true;
            else if (_c == "\"") _str = false;
        } else if (_c == "\"") {
            _str = true;
            _out += _c;
        } else if (_c == ",") {
            var _j = _i + 1;
            var _nxt = "";
            while (_j <= _n) {
                var _d = string_char_at(_txt, _j);
                if (_d != " " && _d != "\n" && _d != "\r" && _d != "\t") {
                    _nxt = _d;
                    break;
                }
                _j += 1;
            }
            if (_nxt != "}" && _nxt != "]") _out += _c;
        } else _out += _c;
        _i += 1;
    }
    return _out;
}

function aventure_room_lire() {
    var _nom = room_get_name(room);
    var _rel = "rooms/" + _nom + "/" + _nom + ".yy";
    var _chemin = tiled_chemin_data(_rel);
    if (_chemin == "") return undefined;
    var _txt = aventure_json_souple(tiled_lire_texte(_chemin));
    if (_txt == "") return undefined;
    var _root = undefined;
    try {
        _root = json_parse(_txt);
    } catch (_e) {
        _root = undefined;
    }
    if (!is_struct(_root)) return undefined;
    return _root;
}

function aventure_tuiles_assets(_lay) {
    var _n = 0;
    if (!is_struct(_lay)) return 0;
    var _nom = variable_struct_exists(_lay, "name") ? string(_lay.name) : "";
    var _calque_col = tiled_est_collision(_nom);
    if (variable_struct_exists(_lay, "assets") && is_array(_lay.assets)) {
        var _as = _lay.assets;
        for (var i = 0; i < array_length(_as); i++) {
            var _a = _as[i];
            if (!is_struct(_a) || !variable_struct_exists(_a, "spriteId")) continue;
            var _sid = _a.spriteId;
            var _sn = "";
            if (is_struct(_sid) && variable_struct_exists(_sid, "name")) _sn = string(_sid.name);
            var _place = variable_struct_exists(_a, "name") ? string(_a.name) : "";
            var _spr = asset_get_index(_sn);
            if (!sprite_exists(_spr)) continue;
            var _u0 = variable_struct_exists(_a, "u0") ? _a.u0 : 0;
            var _v0 = variable_struct_exists(_a, "v0") ? _a.v0 : 0;
            var _u1 = variable_struct_exists(_a, "u1") ? _a.u1 : sprite_get_width(_spr);
            var _v1 = variable_struct_exists(_a, "v1") ? _a.v1 : sprite_get_height(_spr);
            var _sw = _u1 - _u0;
            var _sh = _v1 - _v0;
            if (_sw < 1 || _sh < 1) continue;
            if (!_calque_col && !aventure_nom_herbe(_nom) && !aventure_tuile_est_volant(_sn, _u0, _v0, _sw, _sh, _place, _nom) && !aventure_tuile_a_anim(_sn, _u0, _v0, _sw, _sh)) continue;
            var _w = variable_struct_exists(_a, "w") ? _a.w : _sw;
            var _h = variable_struct_exists(_a, "h") ? _a.h : _sh;
            var _x = variable_struct_exists(_a, "x") ? _a.x : 0;
            var _y = variable_struct_exists(_a, "y") ? _a.y : 0;
            var _blend = c_white;
            if (variable_struct_exists(_a, "colour")) _blend = _a.colour;
            aventure_tuile_poser("part", _spr, _u0, _v0, _sw, _sh, _x, _y, _w, _h, _blend, -1, 0, _place, _nom);
            _n += 1;
        }
    }
    if (variable_struct_exists(_lay, "layers") && is_array(_lay.layers)) {
        for (var k = 0; k < array_length(_lay.layers); k++) _n += aventure_tuiles_assets(_lay.layers[k]);
    }
    return _n;
}

function aventure_tuiles_tilemap(_lid) {
    var _tm = layer_tilemap_get_id(_lid);
    if (_tm == -1) return 0;
    var _ts = tilemap_get_tileset(_tm);
    var _tw = tilemap_get_tile_width(_tm);
    var _th = tilemap_get_tile_height(_tm);
    if (_tw < 1) _tw = 32;
    if (_th < 1) _th = 32;
    var _mw = tilemap_get_width(_tm);
    var _mh = tilemap_get_height(_tm);
    if (_mw < 1 || _mh < 1 || _mw * _mh > 100000) return 0;
    var _ox = tilemap_get_x(_tm);
    var _oy = tilemap_get_y(_tm);
    var _n = 0;
    for (var _ty = 0; _ty < _mh; _ty++) {
        for (var _tx = 0; _tx < _mw; _tx++) {
            var _cell = tilemap_get(_tm, _tx, _ty);
            if (tile_get_empty(_cell)) continue;
            var _x = _ox + _tx * _tw;
            var _y = _oy + _ty * _th;
            var _idx = tile_get_index(_cell) - 1;
            if (_idx < 0) _idx = 0;
            aventure_tuile_poser("tile", -1, _idx * _tw, 0, _tw, _th, _x, _y, _tw, _th, c_white, _ts, _cell, "", layer_get_name(_lid));
            _n += 1;
        }
    }
    if (_n > 0) layer_set_visible(_lid, false);
    return _n;
}

function aventure_tuiles_depuis_calque() {
    var _n = 0;
    var _layers = layer_get_all();
    for (var i = 0; i < array_length(_layers); i++) {
        var _lid = _layers[i];
        if (!tiled_est_collision(layer_get_name(_lid))) continue;
        _n += aventure_tuiles_tilemap(_lid);
        var _els = layer_get_all_elements(_lid);
        for (var e = 0; e < array_length(_els); e++) {
            if (layer_get_element_type(_els[e]) != layerelementtype_sprite) continue;
            var _el = _els[e];
            var _spr = layer_sprite_get_sprite(_el);
            if (!sprite_exists(_spr)) continue;
            var _x = layer_sprite_get_x(_el);
            var _y = layer_sprite_get_y(_el);
            var _sx = abs(layer_sprite_get_xscale(_el));
            var _sy = abs(layer_sprite_get_yscale(_el));
            if (_sx == 0) _sx = 1;
            if (_sy == 0) _sy = 1;
            var _sw = sprite_get_width(_spr);
            var _sh = sprite_get_height(_spr);
            aventure_tuile_poser("part", _spr, 0, 0, _sw, _sh, _x, _y, _sw * _sx, _sh * _sy, layer_sprite_get_blend(_el), -1, 0);
            _n += 1;
        }
    }
    return _n;
}

function aventure_sprite_jumeau_retirer(_spr, _x, _y) {
    if (!sprite_exists(_spr)) return;
    var _layers = layer_get_all();
    for (var i = 0; i < array_length(_layers); i++) {
        var _els = layer_get_all_elements(_layers[i]);
        for (var e = array_length(_els) - 1; e >= 0; e--) {
            if (layer_get_element_type(_els[e]) != layerelementtype_sprite) continue;
            if (layer_sprite_get_sprite(_els[e]) != _spr) continue;
            if (abs(layer_sprite_get_x(_els[e]) - _x) > 2) continue;
            if (abs(layer_sprite_get_y(_els[e]) - _y) > 2) continue;
            layer_sprite_destroy(_els[e]);
        }
    }
}

function aventure_calques_sprites_retirer() {
    var _layers = layer_get_all();
    for (var i = 0; i < array_length(_layers); i++) {
        var _lid = _layers[i];
        var _ln = layer_get_name(_lid);
        if (!tiled_est_collision(_ln) && !aventure_nom_volant(_ln) && !aventure_nom_herbe(_ln)) continue;
        layer_set_visible(_lid, false);
        var _els = layer_get_all_elements(_lid);
        for (var e = array_length(_els) - 1; e >= 0; e--) {
            if (layer_get_element_type(_els[e]) == layerelementtype_sprite) layer_sprite_destroy(_els[e]);
        }
    }
}

/// @description Une instance par tuile du calque solide : son masque, sa profondeur.
function aventure_tuiles_poser() {
    if (instance_number(obj_av_tuile) > 0) return;
    global.aventure_tsx_cache = undefined;
    var _n = 0;
    var _root = aventure_room_lire();
    var _yy_ok = is_struct(_root) && variable_struct_exists(_root, "layers") && is_array(_root.layers);
    if (_yy_ok) {
        for (var i = 0; i < array_length(_root.layers); i++) _n += aventure_tuiles_assets(_root.layers[i]);
    } else show_debug_message("[AVENTURE] rooms/" + room_get_name(room) + "/" + room_get_name(room) + ".yy introuvable : les tuiles restent celles de la room.");
    var _layers = layer_get_all();
    for (var j = 0; j < array_length(_layers); j++) {
        var _lnom = layer_get_name(_layers[j]);
        if (!tiled_est_collision(_lnom) && !aventure_nom_volant(_lnom) && !aventure_nom_herbe(_lnom)) continue;
        _n += aventure_tuiles_tilemap(_layers[j]);
    }
    if (_n == 0) aventure_tuiles_depuis_calque();
    if (_yy_ok) aventure_calques_sprites_retirer();
}

/// @description Murs de la room : obj_colision, et chaque tuile solide avec son masque.
function aventure_murs_depuis_room() {
    aventure_tuiles_poser();
    var _murs = [];
    var _vu = {};
    with (obj_av_tuile) {
        if (is_array(cols)) {
            for (var _c = 0; _c < array_length(cols); _c++) {
                var _b = cols[_c];
                if (is_struct(_b) && _b.r > _b.l && _b.b > _b.t) array_push(_murs, _b);
            }
        }
    }
    with (obj_colision) {
        _vu[$ string(id)] = true;
        array_push(_murs, aventure_boite_inst(id));
    }
    with (all) {
        var _prend = layer != -1;
        if (object_index == obj_aventure || object_index == obj_av_corps || object_index == obj_av_mur || object_index == obj_av_spawn || object_index == obj_av_tuile) _prend = false;
        if (_prend && !tiled_est_collision(layer_get_name(layer))) _prend = false;
        if (_prend) {
            var _k = string(id);
            if (!variable_struct_exists(_vu, _k)) {
                _vu[$ _k] = true;
                array_push(_murs, aventure_boite_inst(id));
            }
        }
    }
    return _murs;
}

/// @description Pieds : dernier obj_av_spawn, sinon dernière instance d'un calque player / spawn.
function aventure_spawn_room() {
    var _x = 0;
    var _y = 0;
    var _ok = false;
    var _n = instance_number(obj_av_spawn);
    if (_n > 0) {
        var _i = instance_find(obj_av_spawn, _n - 1);
        _x = _i.x;
        _y = _i.y;
        _ok = true;
    }
    if (!_ok) {
        var _best = noone;
        with (all) {
            var _prend = layer != -1;
            if (object_index == obj_aventure || object_index == obj_av_corps || object_index == obj_av_mur) _prend = false;
            if (_prend && tiled_est_joueur(layer_get_name(layer))) _best = id;
        }
        if (_best != noone) {
            _x = _best.x;
            _y = _best.y;
            _ok = true;
        }
    }
    return { ok: _ok, x: _x, y: _y };
}

function aventure_point_calque(_test) {
    var _best = noone;
    with (all) {
        var _prend = layer != -1;
        if (object_index == obj_aventure || object_index == obj_av_corps || object_index == obj_av_mur || object_index == obj_av_spawn) _prend = false;
        if (_prend && _test(layer_get_name(layer))) _best = id;
    }
    if (_best == noone) return { ok: false, x: 0, y: 0 };
    return { ok: true, x: _best.x, y: _best.y };
}

/// @description Après la création des instances : taille, murs, spawn, guide.
function aventure_room_lier() {
    if (!variable_instance_exists(id, "room_mode") || !room_mode) return;
    if (!variable_instance_exists(id, "slot") || !is_struct(slot)) return;
    carte_w = max(room_width, 1);
    carte_h = max(room_height, 1);
    murs = aventure_murs_depuis_room();
    murs_idx = aventure_murs_indexer(murs);
    var _sp = aventure_spawn_room();
    var _px = slot.x;
    var _py = slot.y;
    if (_sp.ok) {
        var _cle = "room:" + room_get_name(room);
        var _connu = variable_struct_exists(slot, "carte_tmx") ? string(slot.carte_tmx) : "";
        var _sx = variable_struct_exists(slot, "spawn_x") ? slot.spawn_x : undefined;
        var _sy = variable_struct_exists(slot, "spawn_y") ? slot.spawn_y : undefined;
        if (_connu != _cle || _sx != _sp.x || _sy != _sp.y) {
            _px = _sp.x;
            _py = _sp.y;
            slot.spawn_x = _sp.x;
            slot.spawn_y = _sp.y;
            slot.carte_tmx = _cle;
        }
    } else if (_px < 0 || _py < 0 || _px > room_width || _py > room_height) {
        _px = room_width * 0.5;
        _py = room_height * 0.5;
    }
    var _spot = aventure_chercher_libre(_px, _py, murs, []);
    if (!is_struct(_spot)) _spot = { x: _px, y: _py };
    slot.x = _spot.x;
    slot.y = _spot.y;
    if (variable_instance_exists(id, "joueur") && instance_exists(joueur)) {
        joueur.av_x = _spot.x;
        joueur.av_y = _spot.y;
        aventure_sync_corps(joueur);
    }
    var _pn = aventure_point_calque(tiled_est_pnj);
    if (_pn.ok) {
        with (obj_av_corps) {
            if (variable_instance_exists(id, "av_kind") && av_kind == "pnj") {
                av_x = _pn.x;
                av_y = _pn.y;
                aventure_sync_corps(id);
            }
        }
    }
    with (obj_av_spawn) visible = false;
}


function aventure_courbe_espece(_sid) {
    var _c = "moyenne_rapide";
    if (variable_struct_exists(global.data_creatures, string(_sid))) {
        var _d = global.data_creatures[$ string(_sid)];
        if (is_struct(_d) && variable_struct_exists(_d, "courbe_xp")) _c = string(_d.courbe_xp);
    }
    return progression_courbe_id(_c);
}

function aventure_uid_neuf(_slot) {
    if (!variable_struct_exists(_slot, "ind_seq")) _slot.ind_seq = 1;
    var _n = max(1, floor(progression_lire_nombre(_slot.ind_seq, 1)));
    _slot.ind_seq = _n + 1;
    return "idn" + string(_n);
}

function aventure_individu(_slot, _uid) {
    if (!is_struct(_slot) || !variable_struct_exists(_slot, "individus") || !is_struct(_slot.individus)) return undefined;
    var _u = _slot.individus[$ string(_uid)];
    if (!is_struct(_u)) return undefined;
    return _u;
}

/// @description Espèce d'un individu, ou l'id lui-même s'il désigne encore une espèce.
function aventure_espece_de(_slot, _cle) {
    var _s = string(_cle);
    var _ind = aventure_individu(_slot, _s);
    if (is_struct(_ind) && variable_struct_exists(_ind, "espece")) return string(_ind.espece);
    if (variable_struct_exists(global.data_creatures, _s)) return _s;
    return "";
}

function aventure_nom_de(_slot, _cle) {
    var _esp = aventure_espece_de(_slot, _cle);
    if (_esp == "") return string(_cle);
    return aventure_nom(_esp);
}

/// @description Crée un individu. Nature, PT et PE viennent du tirage, ou de _gen s'il est fourni.
function aventure_individu_creer(_slot, _espece, _gen) {
    var _sid = string(_espece);
    if (!is_struct(_slot) || _sid == "" || !variable_struct_exists(global.data_creatures, _sid)) return "";
    if (!variable_struct_exists(_slot, "individus") || !is_struct(_slot.individus)) _slot.individus = {};
    var _courbe = aventure_courbe_espece(_sid);
    var _g = is_struct(_gen) ? progression_normaliser(_gen, _courbe) : progression_generer(_courbe);
    var _uid = aventure_uid_neuf(_slot);
    _slot.individus[$ _uid] = {
        espece: _sid,
        nature: _g.nature,
        pt: _g.pt,
        pe: progression_jauge_copier(undefined, progression_pe_max()),
        pe_base: true,
        coups: progression_coups_copier(is_struct(_gen) ? _gen[$ "coups"] : [])
    };
    return _uid;
}

/// @description Les PE partent de 0. Une sauvegarde déjà tirée est remise à zéro une fois.
function aventure_pe_base_assurer(_slot) {
    if (!is_struct(_slot) || !variable_struct_exists(_slot, "individus") || !is_struct(_slot.individus)) return;
    var _cles = variable_struct_get_names(_slot.individus);
    for (var i = 0; i < array_length(_cles); i++) {
        var _ind = _slot.individus[$ _cles[i]];
        if (!is_struct(_ind)) continue;
        if (variable_struct_exists(_ind, "pe_base")) continue;
        _ind.pe = progression_jauge_copier(undefined, progression_pe_max());
        _ind.pe_base = true;
    }
    if (!variable_struct_exists(_slot, "rencontres") || !is_array(_slot.rencontres)) return;
    for (var r = 0; r < array_length(_slot.rencontres); r++) {
        var _enc = _slot.rencontres[r];
        if (!is_struct(_enc) || !is_struct(_enc[$ "generation"])) continue;
        if (variable_struct_exists(_enc.generation, "pe_base")) continue;
        _enc.generation.pe = progression_jauge_copier(undefined, progression_pe_max());
        _enc.generation.pe_base = true;
    }
}

/// @description Niveau du dresseur, nature et jauges de cet individu.
function aventure_gen_individu(_slot, _uid) {
    var _esp = aventure_espece_de(_slot, _uid);
    var _courbe = aventure_courbe_espece(_esp);
    var _niv = progression_niveau_min();
    if (is_struct(_slot) && variable_struct_exists(_slot, "niveau")) {
        _niv = clamp(floor(progression_lire_nombre(_slot.niveau, _niv)), progression_niveau_min(), progression_niveau_max());
    }
    var _ind = aventure_individu(_slot, _uid);
    var _nature = "neutre";
    var _pt = undefined;
    var _pe = undefined;
    var _coups = [];
    if (is_struct(_ind)) {
        _nature = string(_ind[$ "nature"] ?? "neutre");
        _pt = _ind[$ "pt"];
        _pe = _ind[$ "pe"];
        _coups = progression_coups_copier(_ind[$ "coups"]);
    }
    return {
        niveau: _niv,
        xp: 0,
        nature: _nature,
        pt: progression_jauge_copier(_pt, progression_pt_max()),
        pe: progression_jauge_copier(_pe, progression_pe_max()),
        courbe_xp: _courbe,
        coups: _coups
    };
}

/// @description Fiche d'espèce : niveau du dresseur si elle est capturée, sans nature, PT ni PE.
function aventure_gen_espece(_slot, _sid, _possede) {
    var _niv = progression_niveau_min();
    if (_possede && is_struct(_slot) && variable_struct_exists(_slot, "niveau")) {
        _niv = clamp(floor(progression_lire_nombre(_slot.niveau, _niv)), progression_niveau_min(), progression_niveau_max());
    }
    return {
        niveau: _niv,
        xp: 0,
        nature: "neutre",
        pt: progression_jauge_copier(undefined, progression_pt_max()),
        pe: progression_jauge_copier(undefined, progression_pe_max()),
        courbe_xp: aventure_courbe_espece(_sid)
    };
}

function aventure_generation(_slot, _id) {
    if (!is_struct(_slot) || !variable_struct_exists(_slot, "generations") || !is_struct(_slot.generations)) return undefined;
    var _g = _slot.generations[$ string(_id)];
    if (!is_struct(_g)) return undefined;
    return _g;
}

function aventure_poser_generation(_slot, _id, _gen) {
    var _sid = string(_id);
    if (!is_struct(_slot) || _sid == "" || !variable_struct_exists(global.data_creatures, _sid)) return undefined;
    if (!variable_struct_exists(_slot, "generations") || !is_struct(_slot.generations)) _slot.generations = {};
    if (!variable_struct_exists(_slot, "hp") || !is_struct(_slot.hp)) _slot.hp = {};
    var _c = global.data_creatures[$ _sid];
    var _courbe = "moyenne";
    if (is_struct(_c) && variable_struct_exists(_c, "courbe_xp")) _courbe = string(_c.courbe_xp);
    var _avant = undefined;
    if (variable_struct_exists(_slot.hp, _sid)) _avant = _slot.hp[$ _sid];
    var _g = is_struct(_gen) ? progression_normaliser(_gen, _courbe) : progression_generer(_courbe);
    _slot.generations[$ _sid] = _g;
    var _calc = progression_fiche_calcul(_c, _sid, _g);
    var _max = max(1, _calc.stats.hp);
    if (is_real(_avant)) _slot.hp[$ _sid] = clamp(floor(_avant), 0, _max);
    else _slot.hp[$ _sid] = _max;
    return _g;
}

function aventure_generations_assurer(_slot) {
    if (!is_struct(_slot)) return;
    if (!variable_struct_exists(_slot, "generations") || !is_struct(_slot.generations)) _slot.generations = {};
    var _noms = ["equipe", "boite"];
    for (var n = 0; n < 2; n++) {
        var _arr = _slot[$ _noms[n]];
        if (!is_array(_arr)) continue;
        for (var i = 0; i < array_length(_arr); i++) {
            var _sid = string(_arr[i]);
            if (aventure_generation(_slot, _sid) != undefined) continue;
            aventure_poser_generation(_slot, _sid, undefined);
        }
    }
}

function aventure_hp(_slot, _id) {
    var _uid = string(_id);
    var _esp = aventure_espece_de(_slot, _uid);
    var _max = 1;
    if (_esp != "" && variable_struct_exists(global.data_creatures, _esp)) {
        var _gen = aventure_gen_individu(_slot, _uid);
        var _calc = progression_fiche_calcul(global.data_creatures[$ _esp], _esp, _gen);
        _max = max(1, _calc.stats.hp);
    }
    var _hp = _max;
    if (is_struct(_slot) && variable_struct_exists(_slot, "hp") && is_struct(_slot.hp) && variable_struct_exists(_slot.hp, _uid)) {
        _hp = floor(progression_lire_nombre(_slot.hp[$ _uid], _max));
    }
    if (_hp > _max) _hp = _max;
    if (_hp < 0) _hp = 0;
    return { hp: _hp, max: _max };
}

/// @description Une liste d'espèces (ancienne sauvegarde) ou d'individus devient une liste d'uids, sans fusionner les doublons.
function aventure_migrer_liste(_slot, _arr) {
    var _out = [];
    if (!is_array(_arr)) return _out;
    data_init();
    if (!variable_struct_exists(_slot, "hp") || !is_struct(_slot.hp)) _slot.hp = {};
    for (var i = 0; i < array_length(_arr); i++) {
        var _s = string(_arr[i]);
        if (_s == "") continue;
        if (aventure_individu(_slot, _s) != undefined) {
            if (aventure_espece_de(_slot, _s) != "") array_push(_out, _s);
            continue;
        }
        if (!variable_struct_exists(global.data_creatures, _s)) continue;
        var _uid = aventure_individu_creer(_slot, _s, aventure_generation(_slot, _s));
        if (_uid == "") continue;
        if (variable_struct_exists(_slot.hp, _s) && !variable_struct_exists(_slot.hp, _uid)) {
            _slot.hp[$ _uid] = _slot.hp[$ _s];
        }
        array_push(_out, _uid);
    }
    return _out;
}

function aventure_retirer_index(_arr, _idx) {
    var _out = [];
    if (!is_array(_arr)) return _out;
    for (var i = 0; i < array_length(_arr); i++) {
        if (i != _idx) array_push(_out, _arr[i]);
    }
    return _out;
}

function aventure_equipe_max() {
    return max(1, floor(regle_get("equipe.max", 6)));
}

function aventure_contient(_arr, _id) {
    if (!is_array(_arr)) return false;
    var _s = string(_id);
    for (var i = 0; i < array_length(_arr); i++) {
        if (string(_arr[i]) == _s) return true;
    }
    return false;
}

function aventure_ids_propres(_arr) {
    var _out = [];
    if (!is_array(_arr)) return _out;
    data_init();
    for (var i = 0; i < array_length(_arr); i++) {
        var _id = string(_arr[i]);
        if (_id == "" || !variable_struct_exists(global.data_creatures, _id)) continue;
        if (aventure_contient(_out, _id)) continue;
        array_push(_out, _id);
    }
    return _out;
}

function aventure_retirer_id(_arr, _id) {
    var _out = [];
    var _s = string(_id);
    if (!is_array(_arr)) return _out;
    for (var i = 0; i < array_length(_arr); i++) {
        if (string(_arr[i]) != _s) array_push(_out, string(_arr[i]));
    }
    return _out;
}

function aventure_savoir_slot() {
    if (!variable_global_exists("aventure_slot")) return undefined;
    if (!variable_global_exists("aventure_saves") || !is_struct(global.aventure_saves)) return undefined;
    if (!variable_struct_exists(global.aventure_saves, "slots") || !is_array(global.aventure_saves.slots)) return undefined;
    var _i = global.aventure_slot;
    if (!is_real(_i) || _i < 0 || _i >= array_length(global.aventure_saves.slots)) return undefined;
    var _s = global.aventure_saves.slots[_i];
    if (!is_struct(_s)) return undefined;
    return _s;
}

/// @description Ce coup ou cette stat est déjà dans la sauvegarde de l'emplacement.
function aventure_savoir_connu(_id, _champ, _val) {
    var _slot = aventure_savoir_slot();
    if (!is_struct(_slot)) return false;
    aventure_slot_assurer(_slot);
    var _sid = string(_id);
    if (!variable_struct_exists(_slot.savoir, _sid) || !is_struct(_slot.savoir[$ _sid])) return false;
    var _e = _slot.savoir[$ _sid];
    if (!variable_struct_exists(_e, _champ) || !is_array(_e[$ _champ])) return false;
    var _s = string(_val);
    var _arr = _e[$ _champ];
    for (var i = 0; i < array_length(_arr); i++) {
        if (string(_arr[i]) == _s) return true;
    }
    return false;
}

function aventure_dresseur_defaut() {
    data_init();
    var _d = aventure_data();
    if (variable_struct_exists(_d, "dresseur") && variable_struct_exists(global.data_dresseurs, string(_d.dresseur))) {
        return string(_d.dresseur);
    }
    if (variable_struct_exists(global.data_dresseurs, "dresseur_test")) return "dresseur_test";
    if (is_struct(global.data_dresseurs)) {
        var _k = variable_struct_get_names(global.data_dresseurs);
        if (array_length(_k) > 0) return string(_k[0]);
    }
    return "dresseur_test";
}

function aventure_dresseur_nom(_id) {
    data_init();
    var _sid = string(_id);
    if (!is_struct(global.data_dresseurs) || !variable_struct_exists(global.data_dresseurs, _sid)) return _sid;
    var _d = global.data_dresseurs[$ _sid];
    if (!variable_struct_exists(_d, "nom")) return _sid;
    return aventure_texte(_d.nom, _sid);
}

function aventure_dresseur_ids() {
    data_init();
    var _ids = [];
    if (is_struct(global.data_dresseurs)) _ids = variable_struct_get_names(global.data_dresseurs);
    for (var i = 1; i < array_length(_ids); i++) {
        var _k = _ids[i];
        var _j = i - 1;
        while (_j >= 0 && string_lower(aventure_dresseur_nom(_ids[_j])) > string_lower(aventure_dresseur_nom(_k))) {
            _ids[_j + 1] = _ids[_j];
            _j--;
        }
        _ids[_j + 1] = _k;
    }
    return _ids;
}

function aventure_dresseur_id(_slot) {
    if (!is_struct(_slot)) return aventure_dresseur_defaut();
    aventure_slot_assurer(_slot);
    return string(_slot.dresseur);
}

function aventure_niveau(_slot) {
    if (!is_struct(_slot) || !variable_struct_exists(_slot, "niveau")) return progression_niveau_defaut();
    return clamp(floor(progression_lire_nombre(_slot.niveau, progression_niveau_defaut())), progression_niveau_min(), progression_niveau_max());
}

function aventure_xp(_slot) {
    if (!is_struct(_slot) || !variable_struct_exists(_slot, "xp")) return 0;
    return max(0, floor(progression_lire_nombre(_slot.xp, 0)));
}

function aventure_courbe(_slot) {
    var _id = aventure_dresseur_id(_slot);
    if (variable_struct_exists(global.data_dresseurs, _id)) {
        var _d = global.data_dresseurs[$ _id];
        if (is_struct(_d) && variable_struct_exists(_d, "courbe_xp")) return progression_courbe_id(_d.courbe_xp);
    }
    return progression_courbe_id("");
}

/// @description Génération de l'individu, avec le niveau et l'XP du dresseur si la créature est à lui.
function aventure_generation_vue(_slot, _id) {
    var _sid = string(_id);
    var _gen = aventure_generation(_slot, _sid);
    var _courbe = "moyenne_rapide";
    if (variable_struct_exists(global.data_creatures, _sid)) {
        var _c = global.data_creatures[$ _sid];
        if (is_struct(_c) && variable_struct_exists(_c, "courbe_xp")) _courbe = string(_c.courbe_xp);
    }
    var _g = is_struct(_gen) ? progression_normaliser(_gen, _courbe) : {
        niveau: progression_niveau_min(),
        xp: 0,
        nature: "neutre",
        pt: progression_jauge_copier(undefined, progression_pt_max()),
        pe: progression_jauge_copier(undefined, progression_pe_max()),
        courbe_xp: progression_courbe_id(_courbe)
    };
    var _a_lui = is_struct(_slot) && (aventure_contient(_slot[$ "equipe"], _sid) || aventure_contient(_slot[$ "boite"], _sid));
    if (_a_lui) {
        _g.niveau = aventure_niveau(_slot);
        _g.xp = aventure_xp(_slot);
    }
    return _g;
}

function aventure_slot_assurer(_slot) {
    if (!is_struct(_slot)) return;
    if (!variable_struct_exists(_slot, "savoir") || !is_struct(_slot.savoir)) _slot.savoir = {};
    if (!variable_struct_exists(_slot, "dresseur") || !variable_struct_exists(global.data_dresseurs, string(_slot.dresseur))) {
        _slot.dresseur = aventure_dresseur_defaut();
    }
    if (!variable_struct_exists(_slot, "hp") || !is_struct(_slot.hp)) _slot.hp = {};
    if (!variable_struct_exists(_slot, "individus") || !is_struct(_slot.individus)) _slot.individus = {};
    if (!variable_struct_exists(_slot, "ind_seq")) _slot.ind_seq = 1;
    else _slot.ind_seq = max(1, floor(progression_lire_nombre(_slot.ind_seq, 1)));
    if (!variable_struct_exists(_slot, "rencontres") || !is_array(_slot.rencontres)) _slot.rencontres = [];
    if (!variable_struct_exists(_slot, "niveau")) _slot.niveau = progression_niveau_defaut();
    else _slot.niveau = clamp(floor(progression_lire_nombre(_slot.niveau, progression_niveau_defaut())), progression_niveau_min(), progression_niveau_max());
    if (!variable_struct_exists(_slot, "xp")) _slot.xp = 0;
    else _slot.xp = max(0, floor(progression_lire_nombre(_slot.xp, 0)));
    var _a_equipe = variable_struct_exists(_slot, "equipe") && is_array(_slot.equipe);
    var _max = aventure_equipe_max();
    if (!_a_equipe) {
        var _legacy = [];
        if (variable_struct_exists(_slot, "registre")) _legacy = aventure_ids_propres(_slot.registre);
        if (array_length(_legacy) == 0 && variable_struct_exists(_slot, "pokedex")) {
            _legacy = aventure_ids_propres(_slot.pokedex);
        }
        var _mig = aventure_migrer_liste(_slot, _legacy);
        var _eq = [];
        var _box = [];
        for (var i = 0; i < array_length(_mig); i++) {
            if (array_length(_eq) < _max) array_push(_eq, _mig[i]);
            else array_push(_box, _mig[i]);
        }
        _slot.equipe = _eq;
        _slot.boite = _box;
        _slot.pokedex = _legacy;
        _slot.pris = _legacy;
        aventure_pe_base_assurer(_slot);
        return;
    }
    var _eq2 = aventure_migrer_liste(_slot, _slot.equipe);
    var _trop = [];
    while (array_length(_eq2) > _max) {
        var _dernier = array_length(_eq2) - 1;
        array_push(_trop, _eq2[_dernier]);
        array_delete(_eq2, _dernier, 1);
    }
    var _box2 = [];
    for (var t = array_length(_trop) - 1; t >= 0; t--) array_push(_box2, _trop[t]);
    var _src_box = variable_struct_exists(_slot, "boite") ? aventure_migrer_liste(_slot, _slot.boite) : [];
    for (var b = 0; b < array_length(_src_box); b++) {
        if (!aventure_contient(_eq2, _src_box[b]) && !aventure_contient(_box2, _src_box[b])) array_push(_box2, _src_box[b]);
    }
    _slot.equipe = _eq2;
    _slot.boite = _box2;
    var _dex = [];
    if (variable_struct_exists(_slot, "pokedex")) _dex = aventure_ids_propres(_slot.pokedex);
    if (array_length(_dex) == 0) {
        var _listes = [_eq2, _box2];
        for (var _li = 0; _li < 2; _li++) {
            var _liste = _listes[_li];
            for (var e = 0; e < array_length(_liste); e++) {
                var _esp = aventure_espece_de(_slot, _liste[e]);
                if (_esp != "" && !aventure_contient(_dex, _esp)) array_push(_dex, _esp);
            }
        }
    }
    _slot.pokedex = _dex;
    if (!variable_struct_exists(_slot, "pris") || !is_array(_slot.pris)) {
        _slot.pris = [];
        for (var p = 0; p < array_length(_dex); p++) array_push(_slot.pris, _dex[p]);
    } else {
        _slot.pris = aventure_ids_propres(_slot.pris);
    }
    aventure_pe_base_assurer(_slot);
}

function aventure_ajouter_vu(_slot, _id) {
    var _sid = string(_id);
    if (_sid == "" || !variable_struct_exists(global.data_creatures, _sid)) return;
    aventure_slot_assurer(_slot);
    if (!aventure_contient(_slot.pokedex, _sid)) array_push(_slot.pokedex, _sid);
}

function aventure_ajouter_pris(_slot, _id, _gen = undefined, _hp = undefined) {
    var _sid = string(_id);
    if (_sid == "" || !variable_struct_exists(global.data_creatures, _sid)) return "";
    aventure_ajouter_vu(_slot, _sid);
    if (!aventure_contient(_slot.pris, _sid)) array_push(_slot.pris, _sid);
    var _uid = aventure_individu_creer(_slot, _sid, _gen);
    if (_uid == "") return "";
    if (is_real(_hp)) {
        var _max = aventure_hp(_slot, _uid).max;
        _slot.hp[$ _uid] = clamp(floor(_hp), 0, _max);
    } else {
        _slot.hp[$ _uid] = aventure_hp(_slot, _uid).max;
    }
    if (array_length(_slot.equipe) < aventure_equipe_max()) {
        array_push(_slot.equipe, _uid);
        return "equipe";
    }
    array_push(_slot.boite, _uid);
    return "boite";
}

function aventure_deplacer(_slot, _depuis, _idx) {
    aventure_slot_assurer(_slot);
    var _src = (_depuis == "boite") ? _slot.boite : _slot.equipe;
    if (_idx < 0 || _idx >= array_length(_src)) return;
    var _id = string(_src[_idx]);
    if (_depuis == "equipe") {
        _slot.equipe = aventure_retirer_index(_slot.equipe, _idx);
        array_push(_slot.boite, _id);
    } else {
        if (array_length(_slot.equipe) >= aventure_equipe_max()) {
            data_toast("L'équipe est pleine (" + string(aventure_equipe_max()) + ")");
            return;
        }
        _slot.boite = aventure_retirer_index(_slot.boite, _idx);
        array_push(_slot.equipe, _id);
    }
    aventure_ecrire_saves();
}

function aventure_catalog() {
    data_init();
    var _ids = [];
    if (is_struct(global.data_creatures)) _ids = variable_struct_get_names(global.data_creatures);
    for (var i = 1; i < array_length(_ids); i++) {
        var _k = _ids[i];
        var _j = i - 1;
        while (_j >= 0 && string_lower(aventure_nom(_ids[_j])) > string_lower(aventure_nom(_k))) {
            _ids[_j + 1] = _ids[_j];
            _j--;
        }
        _ids[_j + 1] = _k;
    }
    return _ids;
}

function aventure_sync_corps(_inst) {
    if (!instance_exists(_inst)) return;
    var _spr = _inst.sprite_index;
    if (!sprite_exists(_spr)) {
        _inst.x = _inst.av_x;
        _inst.y = _inst.av_y;
        _inst.depth = -_inst.av_y;
        return;
    }
    var _sc = abs(_inst.image_yscale);
    if (_sc == 0) _sc = 1;
    var _h = sprite_get_height(_spr);
    var _yo = sprite_get_yoffset(_spr);
    var _w = sprite_get_width(_spr);
    var _xo = sprite_get_xoffset(_spr);
    _inst.x = _inst.av_x + (_xo - _w * 0.5) * _sc;
    _inst.y = _inst.av_y - (_h - _yo) * _sc;
    _inst.depth = -aventure_corps_bas(_inst);
}

function aventure_animer_corps(_inst, _mode, _dx, _dy) {
    if (!instance_exists(_inst)) return;
    _inst.av_mode = _mode;
    _inst.av_dx = _dx;
    _inst.av_dy = _dy;
    if (_inst.av_creature == "") {
        aventure_sync_corps(_inst);
        return;
    }
    var _prev = _inst.sprite_index;
    creature_ow_appliquer(_inst, _inst.av_creature, _dx, _dy, _mode);
    if (_inst.sprite_index != _prev) _inst.image_index = 0;
    _inst.image_speed = aventure_vitesse_sprite(_inst.sprite_index);
    aventure_sync_corps(_inst);
}

function aventure_spawn_corps(_x, _y, _kind, _creature, _id, _label) {
    var _i = instance_create_layer(_x, _y, aventure_couche(), obj_av_corps);
    _i.av_x = _x;
    _i.av_y = _y;
    _i.av_kind = _kind;
    _i.av_creature = _creature;
    _i.av_id = _id;
    _i.av_label = _label;
    _i.av_mode = "idle";
    _i.av_dx = 0;
    _i.av_dy = 1;
    if (_creature != "") creature_ow_appliquer(_i, _creature, 0, 1, "idle");
    aventure_sync_corps(_i);
    return _i;
}

function aventure_spawn_mur(_m) {
    var _i = instance_create_layer(0, 0, aventure_couche(), obj_av_mur);
    _i.av_l = _m.l;
    _i.av_t = _m.t;
    _i.av_r = _m.r;
    _i.av_b = _m.b;
    _i.depth = -_m.b;
    return _i;
}

function aventure_boites_obstacles(_sauf) {
    var _a = [];
    with (obj_av_corps) {
        if (id == _sauf || !variable_instance_exists(id, "av_x")) continue;
        if (variable_instance_exists(id, "av_kind") && av_kind == "equipe") continue;
        var _b = aventure_boite(av_x, av_y);
        _b.id = variable_instance_exists(id, "av_id") ? av_id : "";
        array_push(_a, _b);
    }
    return _a;
}

function aventure_corps_par_id(_id) {
    var _found = noone;
    with (obj_av_corps) {
        if (variable_instance_exists(id, "av_id") && string(av_id) == string(_id)) _found = id;
    }
    return _found;
}

function aventure_dialogue_actif() {
    return instance_exists(obj_dialogue_manager) && obj_dialogue_manager.active;
}

function aventure_remplacer_id(_slot, _de, _vers) {
    var _listes = ["equipe", "boite", "pokedex", "pris"];
    for (var L = 0; L < array_length(_listes); L++) {
        var _nom = _listes[L];
        if (!variable_struct_exists(_slot, _nom) || !is_array(_slot[$ _nom])) continue;
        var _arr = _slot[$ _nom];
        var _neuf = [];
        var _vu = false;
        var _retire = false;
        for (var i = 0; i < array_length(_arr); i++) {
            var _id = string(_arr[i]);
            if (_id == _de) _retire = true;
            else {
                array_push(_neuf, _arr[i]);
                if (_id == _vers) _vu = true;
            }
        }
        if (_retire && !_vu) array_push(_neuf, _vers);
        _slot[$ _nom] = _neuf;
    }
    if (is_struct(_slot.hp) && variable_struct_exists(_slot.hp, _de)) {
        _slot.hp[$ _vers] = _slot.hp[$ _de];
        struct_remove(_slot.hp, _de);
    }
    if (variable_struct_exists(_slot, "generations") && is_struct(_slot.generations) && variable_struct_exists(_slot.generations, _de)) {
        _slot.generations[$ _vers] = _slot.generations[$ _de];
        struct_remove(_slot.generations, _de);
    }
}

function aventure_reporter_evolutions(_slot) {
    if (!is_struct(_slot) || !instance_exists(obj_combat)) return;
    var _eq = obj_combat.equipe_joueur;
    if (_eq == noone || !variable_instance_exists(_eq, "creatures")) return;
    if (!variable_struct_exists(_slot, "individus") || !is_struct(_slot.individus)) _slot.individus = {};
    if (!is_struct(_slot.hp)) _slot.hp = {};
    for (var i = 0; i < array_length(_eq.creatures); i++) {
        var _c = _eq.creatures[i];
        if (!instance_exists(_c) || _c.object_index != obj_creature) continue;
        if (variable_instance_exists(_c, "evo_t") && _c.evo_t >= 0 && !_c.evo_applique && variable_instance_exists(_c, "evo_vers")) {
            progression_changer_espece(_c, _c.evo_vers);
            _c.evo_t = -1;
        }
        var _uid = variable_instance_exists(_c, "prog_uid") ? string(_c.prog_uid) : "";
        var _ind = aventure_individu(_slot, _uid);
        if (!is_struct(_ind)) continue;
        var _vers = string(_c.data_id);
        if (_vers != "" && string(_ind.espece) != _vers && variable_struct_exists(global.data_creatures, _vers)) {
            _ind.espece = _vers;
            aventure_ajouter_vu(_slot, _vers);
            if (!aventure_contient(_slot.pris, _vers)) array_push(_slot.pris, _vers);
        }
        var _exp = progression_exporter(_c);
        if (is_struct(_exp)) {
            _ind.nature = string(_exp.nature);
            _ind.pt = _exp.pt;
            _ind.pe = _exp.pe;
            _ind.pe_base = true;
        }
        if (variable_instance_exists(_c, "coups_appris")) _ind.coups = progression_coups_copier(_c.coups_appris);
        _slot.hp[$ _uid] = _c.hp;
    }
    if (instance_exists(obj_combat)) {
        var _dr = obj_combat.dresseur_joueur;
        if (instance_exists(_dr) && _dr.object_index == obj_dresseur) {
            _slot.niveau = _dr.niveau;
            _slot.xp = _dr.xp;
        }
    }
}

function aventure_appliquer_resultat(_ctrl) {
    if (instance_exists(_ctrl) && variable_instance_exists(_ctrl, "slot")) aventure_reporter_evolutions(_ctrl.slot);
    if (!variable_global_exists("aventure_rencontre_id")) return;
    var _id = string(global.aventure_rencontre_id);
    if (_id == "") return;
    var _res = variable_global_exists("combat_dernier_resultat") ? string(global.combat_dernier_resultat) : "";
    if (_res == "capture") {
        var _cid = (variable_global_exists("aventure_capture_id")) ? string(global.aventure_capture_id) : "";
        if (_cid == "") {
            for (var k = 0; k < array_length(_ctrl.slot.rencontres); k++) {
                if (string(_ctrl.slot.rencontres[k].id) == _id) _cid = string(_ctrl.slot.rencontres[k].creature);
            }
        }
        var _gen = (variable_global_exists("aventure_capture_gen") && is_struct(global.aventure_capture_gen)) ? global.aventure_capture_gen : undefined;
        var _pv = (variable_global_exists("aventure_capture_hp") && is_real(global.aventure_capture_hp)) ? global.aventure_capture_hp : undefined;
        if (_gen == undefined) {
            for (var g = 0; g < array_length(_ctrl.slot.rencontres); g++) {
                if (string(_ctrl.slot.rencontres[g].id) == _id && is_struct(_ctrl.slot.rencontres[g][$ "generation"])) {
                    _gen = _ctrl.slot.rencontres[g].generation;
                }
            }
        }
        var _ou = aventure_ajouter_pris(_ctrl.slot, _cid, _gen, _pv);
        if (_ou == "equipe") data_toast(aventure_nom(_cid) + " rejoint l'équipe");
        else if (_ou == "boite") data_toast(aventure_nom(_cid) + " rejoint la boîte");
    }
    var _herbe = false;
    if (variable_instance_exists(_ctrl, "slot") && is_array(_ctrl.slot.rencontres)) {
        for (var h = 0; h < array_length(_ctrl.slot.rencontres); h++) {
            var _he = _ctrl.slot.rencontres[h];
            if (is_struct(_he) && string(_he.id) == _id && variable_struct_exists(_he, "herbe") && _he.herbe) _herbe = true;
        }
    }
    if (_res == "victoire" || _res == "capture" || _herbe) {
        var _garde = [];
        var _src = _ctrl.slot.rencontres;
        for (var i = 0; i < array_length(_src); i++) {
            if (string(_src[i].id) != _id) array_push(_garde, _src[i]);
        }
        _ctrl.slot.rencontres = _garde;
        aventure_ecrire_saves();
    }
    global.aventure_rencontre_id = "";
    global.aventure_capture_id = "";
    global.aventure_capture_gen = undefined;
    global.aventure_capture_hp = undefined;
}

function aventure_sync_hero(_inst) {
    if (!instance_exists(_inst)) return;
    var _spr = _inst.sprite_index;
    if (!sprite_exists(_spr)) {
        _inst.x = _inst.av_x;
        _inst.y = _inst.av_y;
        _inst.depth = -_inst.av_y;
        return;
    }
    var _sc = abs(_inst.image_yscale);
    if (_sc == 0) _sc = 1;
    var _xs = _inst.image_xscale;
    if (_xs == 0) _xs = _sc;
    var _yo = sprite_get_yoffset(_spr);
    var _xo = sprite_get_xoffset(_spr);
    var _bb = sprite_get_bbox_bottom(_spr);
    var _mid = (sprite_get_bbox_left(_spr) + sprite_get_bbox_right(_spr)) * 0.5;
    _inst.y = _inst.av_y - (_bb - _yo) * _sc;
    _inst.x = _inst.av_x - (_mid - _xo) * _xs;
    _inst.depth = -aventure_corps_bas(_inst);
}

function aventure_hero_animer(_inst, _mode, _dx, _dy) {
    if (!instance_exists(_inst)) return;
    var _ax = abs(_dx);
    var _ay = abs(_dy);
    var _cote = _ax > _ay * 0.55;
    var _hautbas = _ay > _ax * 0.55;
    var _marche = (_mode == "run");
    var _spr = spr_brys_iddle;
    var _flip = false;
    if (_cote && _hautbas) {
        if (_dy < 0) _spr = (_dx < 0) ? (_marche ? spr_brys_run_left_up : spr_brys_iddle_left_up) : (_marche ? spr_brys_run_right_up : spr_brys_iddle_right_up);
        else _spr = (_dx < 0) ? (_marche ? spr_brys_run_left_down : spr_brys_left_down) : (_marche ? spr_brys_run_right_down : spr_brys_right_down);
    } else if (_cote) {
        _spr = _marche ? spr_brys_run_left : spr_brys_iddle_left;
        _flip = (_dx > 0);
    } else if (_dy < 0) {
        _spr = _marche ? spr_brys_run_up : spr_brys_iddle_up;
    } else if (_marche) {
        _spr = spr_brys_rund_down;
    }
    var _prev = _inst.sprite_index;
    if (sprite_exists(_spr)) _inst.sprite_index = _spr;
    if (_inst.sprite_index != _prev) _inst.image_index = 0;
    var _sc = AVENTURE_HERO_SCALE;
    _inst.image_xscale = _flip ? -_sc : _sc;
    _inst.image_yscale = _sc;
    _inst.image_speed = aventure_vitesse_sprite(_inst.sprite_index);
    aventure_sync_hero(_inst);
}

/// @description 15 images/s. image_speed 1 est la vitesse du Play : on s'en sert comme base.
function aventure_vitesse_sprite(_spr) {
    if (!sprite_exists(_spr)) return 1;
    if (sprite_get_speed_type(_spr) != spritespeed_framespersecond) return 1;
    var _spd = sprite_get_speed(_spr);
    if (_spd <= 0) return 1;
    return 15 / _spd;
}

function aventure_camera_borner(_x, _y, _vw, _vh, _mw, _mh) {
    var _cx = _x;
    var _cy = _y;
    if (_mw <= _vw) _cx = _mw * 0.5;
    else _cx = clamp(_x, _vw * 0.5, _mw - _vw * 0.5);
    if (_mh <= _vh) _cy = _mh * 0.5;
    else _cy = clamp(_y, _vh * 0.5, _mh - _vh * 0.5);
    return { x: _cx, y: _cy };
}

function aventure_camera_cible(_ctrl, _snap) {
    if (!instance_exists(_ctrl)) return;
    var _cadre = (variable_instance_exists(_ctrl, "mise") && _ctrl.mise)
        || (variable_instance_exists(_ctrl, "en_combat") && _ctrl.en_combat);
    var _marche = aventure_vue_suivi(_ctrl.carte_w, _ctrl.carte_h);
    _ctrl.vue_marche_w = _marche.w;
    _ctrl.vue_marche_h = _marche.h;
    if (_cadre && variable_instance_exists(_ctrl, "grille") && is_struct(_ctrl.grille)) {
        aventure_cadre_mesurer(_ctrl);
        // Le zoom de combat regarde la room. S'il dépasserait la carte, on le ramène sur les tuiles.
        if (instance_exists(obj_turnBasedController)) {
            var _bornes = aventure_cam_gui_bornes(aventure_cadre_coin(_ctrl), obj_turnBasedController.cam_zoom);
            obj_turnBasedController.cam_x = clamp(obj_turnBasedController.cam_x, _bornes.minx, _bornes.maxx);
            obj_turnBasedController.cam_y = clamp(obj_turnBasedController.cam_y, _bornes.miny, _bornes.maxy);
        }
        var _vue = aventure_vue_dans_room(combat_cam_vue_monde(aventure_cadre_coin(_ctrl)));
        _ctrl.vue_live_w = _vue.w;
        _ctrl.vue_live_h = _vue.h;
        var _tcx = _vue.x + _vue.w * 0.5;
        var _tcy = _vue.y + _vue.h * 0.5;
        var _tb = instance_exists(obj_turnBasedController);
        if (_tb || _snap || !variable_instance_exists(_ctrl, "cam_pret") || !_ctrl.cam_pret) {
            _ctrl.cam_x = _tcx;
            _ctrl.cam_y = _tcy;
            _ctrl.cam_pret = true;
        } else {
            var _dt2 = delta_time / 1000000;
            if (_dt2 < 0) _dt2 = 0;
            if (_dt2 > 0.05) _dt2 = 0.05;
            var _t2 = 1 - exp(-12 * _dt2);
            _ctrl.cam_x = lerp(_ctrl.cam_x, _tcx, _t2);
            _ctrl.cam_y = lerp(_ctrl.cam_y, _tcy, _t2);
        }
        return;
    }
    if (!instance_exists(_ctrl.joueur)) return;
    var _lx = _ctrl.dir_x;
    var _ly = _ctrl.dir_y;
    var _len = point_distance(0, 0, _lx, _ly);
    if (_len < 0.01) {
        _lx = 0;
        _ly = 1;
        _len = 1;
    }
    if (!variable_instance_exists(_ctrl, "cam_lx")) {
        _ctrl.cam_lx = _lx / _len;
        _ctrl.cam_ly = _ly / _len;
    }
    var _tour = _snap ? 1 : 0.22;
    _ctrl.cam_lx = lerp(_ctrl.cam_lx, _lx / _len, _tour);
    _ctrl.cam_ly = lerp(_ctrl.cam_ly, _ly / _len, _tour);
    var _tx = _ctrl.joueur.av_x + _ctrl.cam_lx * 20;
    var _ty = _ctrl.joueur.av_y + _ctrl.cam_ly * 20;
    var _b = aventure_camera_borner(_tx, _ty, _ctrl.vue_marche_w, _ctrl.vue_marche_h, _ctrl.carte_w, _ctrl.carte_h);
    if (_snap || !variable_instance_exists(_ctrl, "cam_pret") || !_ctrl.cam_pret) {
        _ctrl.cam_x = _b.x;
        _ctrl.cam_y = _b.y;
        _ctrl.cam_pret = true;
    } else {
        var _dt = delta_time / 1000000;
        if (_dt < 0) _dt = 0;
        if (_dt > 0.05) _dt = 0.05;
        var _t = 1 - exp(-18 * _dt);
        _ctrl.cam_x = lerp(_ctrl.cam_x, _b.x, _t);
        _ctrl.cam_y = lerp(_ctrl.cam_y, _b.y, _t);
    }
}

/// @description Branche la vue 0 sur notre caméra et pose le coin.
/// La taille de marche n'est posée qu'une fois : la rappeler à chaque image fige le défilement.
/// En mise en place, la vue cadre le milieu du groupe. En combat, combat_cam_vue_monde la zoome.
function aventure_camera_poser(_ctrl) {
    jeu_rendu_verrouiller();
    if (!instance_exists(_ctrl) || !variable_instance_exists(_ctrl, "cam_x")) return;
    view_enabled = true;
    view_visible[0] = true;
    var _vw = (variable_instance_exists(_ctrl, "vue_marche_w") && _ctrl.vue_marche_w > 0) ? _ctrl.vue_marche_w : AVENTURE_VUE_W;
    var _vh = (variable_instance_exists(_ctrl, "vue_marche_h") && _ctrl.vue_marche_h > 0) ? _ctrl.vue_marche_h : AVENTURE_VUE_H;
    var _cadre = (variable_instance_exists(_ctrl, "mise") && _ctrl.mise)
        || (variable_instance_exists(_ctrl, "en_combat") && _ctrl.en_combat);
    if (_cadre && variable_instance_exists(_ctrl, "vue_live_w") && _ctrl.vue_live_w > 0) {
        _vw = _ctrl.vue_live_w;
        _vh = _ctrl.vue_live_h;
    } else if (_cadre && variable_instance_exists(_ctrl, "vue_w") && _ctrl.vue_w > 0) {
        _vw = _ctrl.vue_w;
        _vh = _ctrl.vue_h;
    }
    var _cam = -1;
    if (variable_instance_exists(_ctrl, "cam_id")) _cam = _ctrl.cam_id;
    if (_cam == -1) {
        _cam = camera_create_view(0, 0, AVENTURE_VUE_W, AVENTURE_VUE_H);
        _ctrl.cam_id = _cam;
        _ctrl.cam_vw = AVENTURE_VUE_W;
        _ctrl.cam_vh = AVENTURE_VUE_H;
        view_wview[0] = AVENTURE_VUE_W;
        view_hview[0] = AVENTURE_VUE_H;
    }
    view_xport[0] = 0;
    view_yport[0] = 0;
    view_wport[0] = AVENTURE_VUE_W;
    view_hport[0] = AVENTURE_VUE_H;
    view_camera[0] = _cam;
    view_set_camera(0, _cam);
    if (!variable_instance_exists(_ctrl, "cam_vw") || abs(_ctrl.cam_vw - _vw) > 0.5 || abs(_ctrl.cam_vh - _vh) > 0.5) {
        camera_set_view_size(_cam, _vw, _vh);
        view_wview[0] = _vw;
        view_hview[0] = _vh;
        _ctrl.cam_vw = _vw;
        _ctrl.cam_vh = _vh;
    }
    var _left = round(_ctrl.cam_x - _vw * 0.5);
    var _top = round(_ctrl.cam_y - _vh * 0.5);
    camera_set_view_pos(_cam, _left, _top);
    view_xview[0] = _left;
    view_yview[0] = _top;
}

function aventure_camera_step(_ctrl, _snap) {
    aventure_camera_cible(_ctrl, _snap);
    aventure_camera_poser(_ctrl);
}

function aventure_camera_init(_ctrl) {
    jeu_rendu_verrouiller();
    if (!variable_instance_exists(_ctrl, "room_mode") || !_ctrl.room_mode) {
        room_width = _ctrl.carte_w;
        room_height = _ctrl.carte_h;
    }
    _ctrl.cam_id = -1;
    view_enabled = true;
    view_visible[0] = true;
    aventure_camera_cible(_ctrl, true);
}

function aventure_colonne_lignes(_ids, _scroll, _x1, _y0, _x2, _vis, _row) {
    var _out = [];
    var _n = array_length(_ids);
    var _s = _scroll;
    if (_s < 0) _s = 0;
    var _maxs = max(0, _n - _vis);
    if (_s > _maxs) _s = _maxs;
    var _y = _y0;
    for (var i = 0; i < _vis; i++) {
        var _idx = _s + i;
        if (_idx >= _n) break;
        array_push(_out, {
            idx: _idx,
            id: string(_ids[_idx]),
            x1: _x1,
            y1: _y,
            x2: _x2,
            y2: _y + _row - 4
        });
        _y += _row;
    }
    return _out;
}

function aventure_equipe_geom() {
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _x1 = 36;
    var _x2 = _gw - 340;
    if (_x2 < _x1 + 720) _x2 = min(_gw - 12, _x1 + 980);
    var _y1 = 48;
    var _y2 = _gh - 24;
    var _list = 220;
    var _eq_x1 = _x1 + 14;
    var _eq_x2 = _eq_x1 + _list;
    var _box_x1 = _eq_x2 + 12;
    var _box_x2 = _box_x1 + _list;
    var _fx1 = _box_x2 + 16;
    var _fx2 = _x2 - 14;
    if (_fx2 - _fx1 < 300) {
        _list = 168;
        _eq_x2 = _eq_x1 + _list;
        _box_x1 = _eq_x2 + 8;
        _box_x2 = _box_x1 + _list;
        _fx1 = _box_x2 + 12;
        _fx2 = _x2 - 12;
    }
    var _fy1 = _y1 + 44;
    var _fy2 = _y2 - 28;
    return {
        x1: _x1, y1: _y1, x2: _x2, y2: _y2, row: 34, vis: 10, y0: _y1 + 44,
        eq: { x1: _eq_x1, x2: _eq_x2 },
        box: { x1: _box_x1, x2: _box_x2 },
        fiche: { x1: _fx1, y1: _fy1, x2: _fx2, y2: _fy2 },
        resume: { x1: _fx1 + 14, y1: _fy2 - 88, x2: min(_fx1 + 220, _fx2 - 14), y2: _fy2 - 52 },
        deplacer: { x1: _fx1 + 14, y1: _fy2 - 42, x2: min(_fx1 + 220, _fx2 - 14), y2: _fy2 - 10 }
    };
}

function aventure_registre_geom() {
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _x1 = 48;
    var _x2 = _gw - 360;
    var _y1 = 64;
    var _y2 = _gh - 36;
    return {
        x1: _x1, y1: _y1, x2: _x2, y2: _y2, row: 32, vis: 10, y0: _y1 + 52,
        liste: { x1: _x1 + 16, x2: _x1 + 280 },
        detail: { x1: _x1 + 300, x2: _x2 - 16 }
    };
}

function aventure_fiche_stat(_possede, _sid, _stat, _val) {
    if (_possede || aventure_savoir_connu(_sid, "stats", _stat)) return string(_val);
    return "??";
}

function aventure_fiche_lignes(_id) {
    var _out = [];
    var _sid = string(_id);
    if (!variable_struct_exists(global.data_creatures, _sid)) return _out;
    var _c = global.data_creatures[$ _sid];
    var _slot = aventure_savoir_slot();
    var _possede = false;
    if (is_struct(_slot)) {
        aventure_slot_assurer(_slot);
        _possede = aventure_contient(_slot.pris, _sid);
    }
    var _types = data_creature_types_label(_c);
    if (_types != "") array_push(_out, _types);
    var _gen = aventure_gen_espece(_slot, _sid, _possede);
    var _calc = progression_fiche_calcul(_c, _sid, _gen);
    array_push(_out, "Courbe  " + progression_courbe_nom(variable_struct_exists(_c, "courbe_xp") ? _c.courbe_xp : ""));
    if (_possede) array_push(_out, "Bases au Nv." + string(_calc.niveau) + " du dresseur");
    array_push(_out, progression_evolution_texte(_c));
    if (variable_struct_exists(_c, "stats") && is_struct(_c.stats)) {
        var _st = _calc.stats;
        array_push(_out, "PV " + aventure_fiche_stat(_possede, _sid, "hp", _st.hp)
            + "   ATQ " + aventure_fiche_stat(_possede, _sid, "attaque", _st.attaque)
            + "   DEF " + aventure_fiche_stat(_possede, _sid, "defense", _st.defense));
        array_push(_out, "ASP " + aventure_fiche_stat(_possede, _sid, "attaque_spe", _st.attaque_spe)
            + "   DSP " + aventure_fiche_stat(_possede, _sid, "defense_spe", _st.defense_spe)
            + "   VIT " + aventure_fiche_stat(_possede, _sid, "vitesse", _st.vitesse));
    }
    var _tid = variable_struct_exists(_c, "talent") ? string(_c.talent) : "";
    if (_tid != "" && _tid != "none" && variable_struct_exists(global.data_talents, _tid)) {
        var _tal = global.data_talents[$ _tid];
        var _tn = (is_struct(_tal) && variable_struct_exists(_tal, "nom")) ? aventure_texte(_tal.nom, _tid) : _tid;
        array_push(_out, "Talent  " + _tn);
    }
    if (variable_struct_exists(_c, "moves") && is_array(_c.moves)) {
        var _mv = "";
        for (var i = 0; i < array_length(_c.moves); i++) {
            var _mid = string(_c.moves[i]);
            if (_mid == "" || !variable_struct_exists(global.data_moves, _mid)) continue;
            var _mn = "??";
            if (_possede || aventure_savoir_connu(_sid, "moves", _mid)) {
                var _md = global.data_moves[$ _mid];
                _mn = (is_struct(_md) && variable_struct_exists(_md, "nom")) ? aventure_texte(_md.nom, _mid) : _mid;
            }
            if (_mv != "") _mv += ", ";
            _mv += _mn;
        }
        if (_mv != "") array_push(_out, "Coups  " + _mv);
    }
    if (variable_struct_exists(_c, "taux_capture")) {
        array_push(_out, "Capture  " + string(round(_c.taux_capture * 100)) + " %");
    }
    return _out;
}

function aventure_menu_ouvrir_dresseur(_ctrl) {
    _ctrl.dr_ids = aventure_dresseur_ids();
    _ctrl.dr_i = 0;
    _ctrl.dr_scroll = 0;
    var _cur = aventure_dresseur_id(_ctrl.slot);
    for (var i = 0; i < array_length(_ctrl.dr_ids); i++) {
        if (string(_ctrl.dr_ids[i]) == _cur) _ctrl.dr_i = i;
    }
}

function aventure_resume_coup(_id) {
    var _sid = string(_id);
    if (_sid == "" || !variable_struct_exists(global.data_moves, _sid)) return undefined;
    var _md = global.data_moves[$ _sid];
    var _nom = (variable_struct_exists(_md, "nom")) ? aventure_texte(_md.nom, _sid) : _sid;
    var _meta = string(_md[$ "type"] ?? "");
    var _cat = string(_md[$ "categorie"] ?? "");
    if (_cat != "") _meta += "    " + _cat;
    _meta += "    " + string(_md[$ "attaque"] ?? 0);
    var _desc = (variable_struct_exists(_md, "description")) ? aventure_texte(_md.description, "") : "";
    return { nom: _nom, meta: _meta, desc: _desc };
}

function aventure_resume_pack(_slot, _uid) {
    var _pack = {
        nom: "Résumé",
        sous: "",
        desc: "",
        evo: "",
        stats: [],
        talent_nom: "Aucun",
        talent_desc: "",
        coups: []
    };
    var _esp = aventure_espece_de(_slot, _uid);
    if (_esp == "" || !variable_struct_exists(global.data_creatures, _esp)) return _pack;
    var _c = global.data_creatures[$ _esp];
    var _gen = aventure_gen_individu(_slot, _uid);
    var _calc = progression_fiche_calcul(_c, _esp, _gen);
    var _hp = aventure_hp(_slot, _uid);
    _pack.nom = aventure_nom(_esp);
    var _sous = "Nv." + string(_calc.niveau) + "    " + progression_nature_nom(_calc.nature);
    var _types = data_creature_types_label(_c);
    if (_types != "") _sous += "    " + _types;
    _pack.sous = _sous;
    if (variable_struct_exists(_c, "description")) _pack.desc = aventure_texte(_c.description, "");
    _pack.evo = progression_evolution_texte(_c);
    var _ids = progression_stats_ids();
    var _labs = ["PV", "ATQ", "DEF", "ASP", "DSP", "VIT"];
    for (var i = 0; i < array_length(_ids); i++) {
        var _k = _ids[i];
        var _val = _calc.stats[$ _k] ?? 0;
        if (_k == "hp") _val = string(_hp.hp) + " / " + string(_hp.max);
        array_push(_pack.stats, resume_stat_ligne(_labs[i], _val, _calc.pt[$ _k] ?? 0, _calc.pe[$ _k] ?? 0));
    }
    var _tid = variable_struct_exists(_c, "talent") ? string(_c.talent) : "";
    if (_tid != "" && _tid != "none" && variable_struct_exists(global.data_talents, _tid)) {
        var _tal = global.data_talents[$ _tid];
        _pack.talent_nom = (variable_struct_exists(_tal, "nom")) ? aventure_texte(_tal.nom, _tid) : _tid;
        if (variable_struct_exists(_tal, "description")) _pack.talent_desc = aventure_texte(_tal.description, "");
    }
    var _vus = [];
    if (variable_struct_exists(_c, "moves") && is_array(_c.moves)) {
        for (var m = 0; m < array_length(_c.moves); m++) {
            var _carte = aventure_resume_coup(_c.moves[m]);
            if (_carte == undefined) continue;
            array_push(_pack.coups, _carte);
            array_push(_vus, string(_c.moves[m]));
        }
    }
    var _ind = aventure_individu(_slot, _uid);
    if (is_struct(_ind)) {
        var _appris = progression_coups_copier(_ind[$ "coups"]);
        for (var a = 0; a < array_length(_appris); a++) {
            var _deja = false;
            for (var v = 0; v < array_length(_vus); v++) {
                if (_vus[v] == _appris[a]) _deja = true;
            }
            if (_deja) continue;
            var _extra = aventure_resume_coup(_appris[a]);
            if (_extra != undefined) array_push(_pack.coups, _extra);
        }
    }
    return _pack;
}

function aventure_resume_step(_ctrl) {
    if (!variable_instance_exists(_ctrl, "resume_scroll")) _ctrl.resume_scroll = 0;
    var _uid = variable_instance_exists(_ctrl, "resume_uid") ? string(_ctrl.resume_uid) : "";
    var _m = resume_plein_ecran_mesurer(aventure_resume_pack(_ctrl.slot, _uid));
    _ctrl.resume_scroll = resume_plein_ecran_regler(_ctrl.resume_scroll, _m.max);
    if (aventure_clic(_m.retour.x1, _m.retour.y1, _m.retour.x2, _m.retour.y2)) _ctrl.menu = "equipe";
    if (InputPressed(INPUT_VERB.ACCEPT) || InputPressed(INPUT_VERB.PAUSE) || InputPressed(INPUT_VERB.CANCEL)) {
        _ctrl.menu = "equipe";
    }
}

function aventure_menu_step(_ctrl) {
    if (_ctrl.menu == "") return;
    if (_ctrl.menu == "resume") {
        aventure_resume_step(_ctrl);
        aventure_hero_animer(_ctrl.joueur, "idle", _ctrl.dir_x, _ctrl.dir_y);
        return;
    }
    if (!variable_instance_exists(_ctrl, "menu_i")) _ctrl.menu_i = 0;
    if (_ctrl.menu == "racine") {
        var _pages = ["equipe", "registre", "dresseur"];
        var _n = array_length(_pages);
        if (InputPressed(INPUT_VERB.UP)) _ctrl.menu_i = (_ctrl.menu_i - 1 + _n) mod _n;
        if (InputPressed(INPUT_VERB.DOWN)) _ctrl.menu_i = (_ctrl.menu_i + 1) mod _n;
        var _g = aventure_equipe_geom();
        var _y = _g.y1 + 64;
        for (var i = 0; i < _n; i++) {
            if (aventure_clic(_g.x1 + 24, _y, _g.x1 + 360, _y + 40)) _ctrl.menu_i = i;
            _y += 48;
        }
        if (InputPressed(INPUT_VERB.ACCEPT) || InputPressed(INPUT_VERB.ACTION) || aventure_clic(_g.x1 + 24, _g.y1 + 64 + _ctrl.menu_i * 48, _g.x1 + 360, _g.y1 + 104 + _ctrl.menu_i * 48)) {
            _ctrl.menu = _pages[_ctrl.menu_i];
            if (_ctrl.menu == "dresseur") aventure_menu_ouvrir_dresseur(_ctrl);
        }
        aventure_hero_animer(_ctrl.joueur, "idle", _ctrl.dir_x, _ctrl.dir_y);
        return;
    }
    if (_ctrl.menu == "dresseur") {
        if (!variable_instance_exists(_ctrl, "dr_ids") || !is_array(_ctrl.dr_ids)) aventure_menu_ouvrir_dresseur(_ctrl);
        var _ids = _ctrl.dr_ids;
        var _nd = array_length(_ids);
        if (InputPressed(INPUT_VERB.UP) && _ctrl.dr_i > 0) _ctrl.dr_i--;
        if (InputPressed(INPUT_VERB.DOWN) && _ctrl.dr_i < _nd - 1) _ctrl.dr_i++;
        if (_ctrl.dr_i >= _nd) _ctrl.dr_i = max(0, _nd - 1);
        var _rg = aventure_registre_geom();
        if (_ctrl.dr_i < _ctrl.dr_scroll) _ctrl.dr_scroll = _ctrl.dr_i;
        if (_ctrl.dr_i >= _ctrl.dr_scroll + _rg.vis) _ctrl.dr_scroll = _ctrl.dr_i - _rg.vis + 1;
        if (_ctrl.dr_scroll < 0) _ctrl.dr_scroll = 0;
        var _dl = aventure_colonne_lignes(_ids, _ctrl.dr_scroll, _rg.liste.x1, _rg.y0, _rg.liste.x2, _rg.vis, _rg.row);
        for (var d = 0; d < array_length(_dl); d++) {
            if (aventure_clic(_dl[d].x1, _dl[d].y1, _dl[d].x2, _dl[d].y2)) {
                _ctrl.dr_i = _dl[d].idx;
                _ctrl.slot.dresseur = string(_dl[d].id);
                aventure_ecrire_saves();
            }
        }
        if ((InputPressed(INPUT_VERB.ACCEPT) || InputPressed(INPUT_VERB.ACTION)) && _nd > 0) {
            _ctrl.slot.dresseur = string(_ids[_ctrl.dr_i]);
            aventure_ecrire_saves();
        }
        aventure_hero_animer(_ctrl.joueur, "idle", _ctrl.dir_x, _ctrl.dir_y);
        return;
    }
    if (_ctrl.menu == "equipe") {
        var _ids = (_ctrl.eq_col == 1) ? _ctrl.slot.boite : _ctrl.slot.equipe;
        var _n = array_length(_ids);
        if (InputPressed(INPUT_VERB.UP) && _ctrl.eq_i > 0) _ctrl.eq_i--;
        if (InputPressed(INPUT_VERB.DOWN) && _ctrl.eq_i < _n - 1) _ctrl.eq_i++;
        if (InputPressed(INPUT_VERB.LEFT)) {
            _ctrl.eq_col = 0;
            _ctrl.eq_i = 0;
        }
        if (InputPressed(INPUT_VERB.RIGHT)) {
            _ctrl.eq_col = 1;
            _ctrl.eq_i = 0;
        }
        _ids = (_ctrl.eq_col == 1) ? _ctrl.slot.boite : _ctrl.slot.equipe;
        _n = array_length(_ids);
        if (_ctrl.eq_i >= _n) _ctrl.eq_i = max(0, _n - 1);
        if (_ctrl.eq_i < 0) _ctrl.eq_i = 0;
        var _g = aventure_equipe_geom();
        var _scroll = (_ctrl.eq_col == 1) ? _ctrl.box_scroll : _ctrl.eq_scroll;
        if (_ctrl.eq_i < _scroll) _scroll = _ctrl.eq_i;
        if (_ctrl.eq_i >= _scroll + _g.vis) _scroll = _ctrl.eq_i - _g.vis + 1;
        if (_scroll < 0) _scroll = 0;
        if (_ctrl.eq_col == 1) _ctrl.box_scroll = _scroll;
        else _ctrl.eq_scroll = _scroll;
        var _zone = (_ctrl.eq_col == 1) ? _g.box : _g.eq;
        var _autre = (_ctrl.eq_col == 1) ? _g.eq : _g.box;
        var _autre_nom = (_ctrl.eq_col == 1) ? "equipe" : "boite";
        var _autre_ids = (_ctrl.eq_col == 1) ? _ctrl.slot.equipe : _ctrl.slot.boite;
        var _autre_scroll = (_ctrl.eq_col == 1) ? _ctrl.eq_scroll : _ctrl.box_scroll;
        var _lignes = aventure_colonne_lignes(_ids, _scroll, _zone.x1, _g.y0, _zone.x2, _g.vis, _g.row);
        for (var i = 0; i < array_length(_lignes); i++) {
            if (aventure_clic(_lignes[i].x1, _lignes[i].y1, _lignes[i].x2, _lignes[i].y2)) {
                _ctrl.eq_i = _lignes[i].idx;
            }
        }
        var _lignes_b = aventure_colonne_lignes(_autre_ids, _autre_scroll, _autre.x1, _g.y0, _autre.x2, _g.vis, _g.row);
        for (var j = 0; j < array_length(_lignes_b); j++) {
            if (aventure_clic(_lignes_b[j].x1, _lignes_b[j].y1, _lignes_b[j].x2, _lignes_b[j].y2)) {
                _ctrl.eq_col = (_autre_nom == "boite") ? 1 : 0;
                _ctrl.eq_i = _lignes_b[j].idx;
            }
        }
        if (_n > 0 && aventure_clic(_g.resume.x1, _g.resume.y1, _g.resume.x2, _g.resume.y2)) {
            _ctrl.resume_uid = string(_ids[_ctrl.eq_i]);
            _ctrl.resume_scroll = 0;
            _ctrl.menu = "resume";
            aventure_hero_animer(_ctrl.joueur, "idle", _ctrl.dir_x, _ctrl.dir_y);
            return;
        }
        var _bouge = (InputPressed(INPUT_VERB.ACCEPT) || InputPressed(INPUT_VERB.ACTION));
        if (_n > 0 && aventure_clic(_g.deplacer.x1, _g.deplacer.y1, _g.deplacer.x2, _g.deplacer.y2)) _bouge = true;
        if (_bouge && _n > 0) {
            aventure_deplacer(_ctrl.slot, (_ctrl.eq_col == 1) ? "boite" : "equipe", _ctrl.eq_i);
        }
    } else {
        var _dex = _ctrl.slot.pokedex;
        var _nd = array_length(_dex);
        if (InputPressed(INPUT_VERB.UP) && _ctrl.dex_i > 0) _ctrl.dex_i--;
        if (InputPressed(INPUT_VERB.DOWN) && _ctrl.dex_i < _nd - 1) _ctrl.dex_i++;
        if (_ctrl.dex_i >= _nd) _ctrl.dex_i = max(0, _nd - 1);
        var _rg = aventure_registre_geom();
        if (_ctrl.dex_i < _ctrl.dex_scroll) _ctrl.dex_scroll = _ctrl.dex_i;
        if (_ctrl.dex_i >= _ctrl.dex_scroll + _rg.vis) _ctrl.dex_scroll = _ctrl.dex_i - _rg.vis + 1;
        if (_ctrl.dex_scroll < 0) _ctrl.dex_scroll = 0;
        var _dl = aventure_colonne_lignes(_dex, _ctrl.dex_scroll, _rg.liste.x1, _rg.y0, _rg.liste.x2, _rg.vis, _rg.row);
        for (var d = 0; d < array_length(_dl); d++) {
            if (aventure_clic(_dl[d].x1, _dl[d].y1, _dl[d].x2, _dl[d].y2)) _ctrl.dex_i = _dl[d].idx;
        }
    }
    aventure_hero_animer(_ctrl.joueur, "idle", _ctrl.dir_x, _ctrl.dir_y);
}

function aventure_fiche_menu(_slot, _sid, _g, _depuis) {
    var _f = _g.fiche;
    draw_set_color(make_color_rgb(18, 26, 38));
    draw_rectangle(_f.x1, _f.y1, _f.x2, _f.y2, false);
    draw_set_color(make_color_rgb(212, 168, 72));
    draw_rectangle(_f.x1, _f.y1, _f.x2, _f.y2, true);
    var _esp = aventure_espece_de(_slot, _sid);
    if (_esp == "" || !variable_struct_exists(global.data_creatures, _esp)) {
        draw_set_color(make_color_rgb(160, 170, 188));
        draw_text(_f.x1 + 16, _f.y1 + 16, "Choisis une créature.");
        return;
    }
    var _c = global.data_creatures[$ _esp];
    var _gen = aventure_gen_individu(_slot, _sid);
    var _calc = progression_fiche_calcul(_c, _esp, _gen);
    var _px = _f.x1 + 14;
    var _py = _f.y1 + 14;
    draw_set_color(make_color_rgb(28, 36, 52));
    draw_rectangle(_px, _py, _px + 84, _py + 84, false);
    var _spr = creature_ow_sprite_mode(_esp, 0, 1, "idle");
    if (sprite_exists(_spr)) {
        var _sw = max(1, sprite_get_width(_spr));
        var _sh = max(1, sprite_get_height(_spr));
        var _sc = min(72 / _sw, 72 / _sh);
        var _left = _px + (84 - _sw * _sc) * 0.5;
        var _top = _py + (84 - _sh * _sc) * 0.5;
        draw_sprite_ext(_spr, 0, _left + sprite_get_xoffset(_spr) * _sc, _top + sprite_get_yoffset(_spr) * _sc, _sc, _sc, 0, c_white, 1);
    }
    var _tx = _px + 96;
    draw_set_color(c_white);
    draw_text(_tx, _py, aventure_nom(_esp));
    draw_set_color(make_color_rgb(236, 208, 120));
    draw_text(_tx, _py + 22, "Nv." + string(_calc.niveau) + "    " + progression_nature_nom(_calc.nature));
    var _tend = progression_nature_tendance(_calc.nature);
    draw_set_color(make_color_rgb(160, 176, 198));
    if (_tend != "") draw_text(_tx, _py + 42, _tend);
    var _types = data_creature_types_label(_c);
    var _meta = "Courbe  " + progression_courbe_nom(variable_struct_exists(_c, "courbe_xp") ? _c.courbe_xp : "");
    if (_types != "") _meta = _types + "    " + _meta;
    draw_set_color(make_color_rgb(160, 176, 198));
    draw_text(_tx, _py + 62, _meta);
    var _hp = aventure_hp(_slot, _sid);
    var _hy = _py + 96;
    draw_set_color(c_white);
    draw_text(_px, _hy, "PV  " + string(_hp.hp) + " / " + string(_hp.max));
    var _bar_x = _px + 130;
    var _bar_w = max(40, _f.x2 - 16 - _bar_x);
    draw_set_color(make_color_rgb(40, 48, 60));
    draw_rectangle(_bar_x, _hy + 2, _bar_x + _bar_w, _hy + 14, false);
    draw_set_color(make_color_rgb(86, 168, 96));
    draw_rectangle(_bar_x, _hy + 2, _bar_x + _bar_w * clamp(_hp.hp / max(1, _hp.max), 0, 1), _hy + 14, false);

    var _y = _hy + 28;
    draw_set_color(make_color_rgb(160, 176, 198));
    draw_text(_px, _y, "Évolution");
    draw_set_color(c_white);
    draw_text(_px, _y + 18, progression_evolution_texte(_c));
    _y += 44;
    draw_set_color(make_color_rgb(160, 176, 198));
    draw_text(_px, _y, "Talent");
    var _talent = "Aucun";
    var _tid = variable_struct_exists(_c, "talent") ? string(_c.talent) : "";
    if (_tid != "" && _tid != "none" && variable_struct_exists(global.data_talents, _tid)) {
        var _tal = global.data_talents[$ _tid];
        _talent = (is_struct(_tal) && variable_struct_exists(_tal, "nom")) ? aventure_texte(_tal.nom, _tid) : _tid;
    }
    draw_set_color(c_white);
    draw_text(_px, _y + 18, _talent);
    _y += 44;

    var _stop = _g.resume.y1 - 8;
    if (_y < _stop - 20) {
        draw_set_color(make_color_rgb(160, 176, 198));
        draw_text(_px, _y, "Stat");
        draw_text(_px + 64, _y, "Valeur");
        draw_text(_px + 140, _y, "PT");
        draw_text(_px + 188, _y, "PE");
        _y += 20;
        var _ids = progression_stats_ids();
        var _labs = ["PV", "ATQ", "DEF", "ASP", "DSP", "VIT"];
        for (var i = 0; i < array_length(_ids); i++) {
            if (_y > _stop - 18) break;
            var _k = _ids[i];
            if (i mod 2 == 0) {
                draw_set_color(make_color_rgb(24, 32, 46));
                draw_rectangle(_px - 4, _y - 2, _f.x2 - 12, _y + 16, false);
            }
            draw_set_color(make_color_rgb(210, 216, 230));
            draw_text(_px, _y, _labs[i]);
            draw_set_color(c_white);
            draw_text(_px + 64, _y, string(_calc.stats[$ _k] ?? 0));
            draw_set_color(make_color_rgb(236, 208, 120));
            draw_text(_px + 140, _y, string(_calc.pt[$ _k] ?? 0));
            draw_set_color(make_color_rgb(140, 196, 176));
            draw_text(_px + 188, _y, string(_calc.pe[$ _k] ?? 0));
            _y += 20;
        }
    }
    _y += 6;
    if (_y < _stop - 36 && variable_struct_exists(_c, "moves") && is_array(_c.moves)) {
        var _mv = "";
        for (var m = 0; m < array_length(_c.moves); m++) {
            var _mid = string(_c.moves[m]);
            if (_mid == "" || !variable_struct_exists(global.data_moves, _mid)) continue;
            var _md = global.data_moves[$ _mid];
            var _mn = (is_struct(_md) && variable_struct_exists(_md, "nom")) ? aventure_texte(_md.nom, _mid) : _mid;
            if (_mv != "") _mv += ", ";
            _mv += _mn;
        }
        var _ind_mv = aventure_individu(_slot, _sid);
        if (is_struct(_ind_mv)) {
            var _appris = progression_coups_copier(_ind_mv[$ "coups"]);
            for (var _ai = 0; _ai < array_length(_appris); _ai++) {
                var _aid = _appris[_ai];
                if (!variable_struct_exists(global.data_moves, _aid)) continue;
                var _deja_mv = false;
                if (variable_struct_exists(_c, "moves") && is_array(_c.moves)) {
                    for (var _bi = 0; _bi < array_length(_c.moves); _bi++) {
                        if (string(_c.moves[_bi]) == _aid) _deja_mv = true;
                    }
                }
                if (_deja_mv) continue;
                var _ad = global.data_moves[$ _aid];
                var _an = (is_struct(_ad) && variable_struct_exists(_ad, "nom")) ? aventure_texte(_ad.nom, _aid) : _aid;
                if (_mv != "") _mv += ", ";
                _mv += _an;
            }
        }
        if (_mv != "") {
            draw_set_color(make_color_rgb(160, 176, 198));
            draw_text(_px, _y, "Coups");
            draw_set_color(c_white);
            draw_text(_px, _y + 18, debug_menu_clip_text(_mv, _f.x2 - _px - 20));
            _y += 40;
        }
    }
    var _rb = _g.resume;
    draw_set_color(make_color_rgb(72, 58, 28));
    draw_rectangle(_rb.x1, _rb.y1, _rb.x2, _rb.y2, false);
    draw_set_color(make_color_rgb(212, 168, 72));
    draw_rectangle(_rb.x1, _rb.y1, _rb.x2, _rb.y2, true);
    draw_set_color(c_white);
    draw_text(_rb.x1 + 12, _rb.y1 + 8, "Résumé");
    var _b = _g.deplacer;
    draw_set_color(make_color_rgb(55, 85, 140));
    draw_rectangle(_b.x1, _b.y1, _b.x2, _b.y2, false);
    draw_set_color(make_color_rgb(180, 200, 230));
    draw_rectangle(_b.x1, _b.y1, _b.x2, _b.y2, true);
    draw_set_color(c_white);
    var _lib = (_depuis == "boite") ? "Vers l'équipe" : "Vers la boîte";
    draw_text(_b.x1 + 12, _b.y1 + 8, _lib);
}

function aventure_dresseur_panneau(_slot, _rg) {
    var _x = _rg.detail.x1;
    var _y = _rg.y0;
    var _id = aventure_dresseur_id(_slot);
    var _niv = aventure_niveau(_slot);
    var _xp = aventure_xp(_slot);
    var _courbe = aventure_courbe(_slot);
    draw_set_color(make_color_rgb(18, 26, 38));
    draw_rectangle(_x, _y, _rg.detail.x2, _y + 168, false);
    draw_set_color(make_color_rgb(212, 168, 72));
    draw_rectangle(_x, _y, _rg.detail.x2, _y + 168, true);
    draw_set_color(c_white);
    draw_text(_x + 14, _y + 12, aventure_dresseur_nom(_id));
    draw_set_color(make_color_rgb(236, 208, 120));
    draw_text(_x + 14, _y + 36, "Nv." + string(_niv));
    draw_set_color(make_color_rgb(160, 176, 198));
    draw_text(_x + 14, _y + 58, "Courbe  " + progression_courbe_nom(_courbe));
    var _bar_x = _x + 14;
    var _bar_w = max(40, _rg.detail.x2 - _bar_x - 16);
    var _by = _y + 92;
    if (_niv >= progression_niveau_max()) {
        draw_set_color(c_white);
        draw_text(_bar_x, _by, "XP  niveau maximum");
        return;
    }
    var _cout = max(1, progression_xp_cout(_niv, _courbe));
    var _ratio = clamp(_xp / _cout, 0, 1);
    draw_set_color(make_color_rgb(160, 176, 198));
    draw_text(_bar_x, _by, "XP  " + string(_xp) + " / " + string(_cout));
    draw_set_color(make_color_rgb(40, 48, 60));
    draw_rectangle(_bar_x, _by + 24, _bar_x + _bar_w, _by + 38, false);
    draw_set_color(make_color_rgb(90, 140, 210));
    draw_rectangle(_bar_x, _by + 24, _bar_x + _bar_w * _ratio, _by + 38, false);
}

function aventure_menu_draw(_ctrl) {
    if (_ctrl.menu == "") return;
    if (_ctrl.menu == "resume") {
        var _uid = variable_instance_exists(_ctrl, "resume_uid") ? string(_ctrl.resume_uid) : "";
        var _scroll = variable_instance_exists(_ctrl, "resume_scroll") ? _ctrl.resume_scroll : 0;
        draw_set_font(fnt_base);
        draw_set_halign(fa_left);
        draw_set_valign(fa_top);
        resume_plein_ecran_dessiner(aventure_resume_pack(_ctrl.slot, _uid), _scroll);
        return;
    }
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    draw_set_alpha(0.45);
    draw_set_color(c_black);
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1);
    draw_set_font(fnt_base);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    if (_ctrl.menu == "racine") {
        var _gr = aventure_equipe_geom();
        draw_set_color(make_color_rgb(14, 20, 28));
        draw_rectangle(_gr.x1, _gr.y1, _gr.x1 + 400, _gr.y1 + 280, false);
        draw_set_color(make_color_rgb(212, 168, 72));
        draw_rectangle(_gr.x1, _gr.y1, _gr.x1 + 400, _gr.y1 + 280, true);
        draw_set_color(c_white);
        draw_text(_gr.x1 + 16, _gr.y1 + 12, "Menu");
        draw_set_color(make_color_rgb(160, 170, 188));
        draw_text(_gr.x1 + 16, _gr.y1 + 248, "↑↓ · Entrée · Échap ferme");
        var _labs = ["Équipe", "Registre", "Dresseur"];
        var _yy = _gr.y1 + 64;
        if (!variable_instance_exists(_ctrl, "menu_i")) _ctrl.menu_i = 0;
        for (var r = 0; r < 3; r++) {
            draw_set_color((_ctrl.menu_i == r) ? make_color_rgb(55, 85, 140) : make_color_rgb(28, 36, 52));
            draw_rectangle(_gr.x1 + 24, _yy, _gr.x1 + 360, _yy + 40, false);
            draw_set_color(c_white);
            draw_text(_gr.x1 + 36, _yy + 10, _labs[r]);
            _yy += 48;
        }
        return;
    }
    if (_ctrl.menu == "dresseur") {
        var _rd = aventure_registre_geom();
        draw_set_color(make_color_rgb(14, 20, 28));
        draw_rectangle(_rd.x1, _rd.y1, _rd.x2, _rd.y2, false);
        draw_set_color(make_color_rgb(212, 168, 72));
        draw_rectangle(_rd.x1, _rd.y1, _rd.x2, _rd.y2, true);
        draw_set_color(c_white);
        draw_text(_rd.x1 + 16, _rd.y1 + 12, "Dresseur  ·  " + aventure_dresseur_nom(aventure_dresseur_id(_ctrl.slot)));
        draw_set_color(make_color_rgb(160, 170, 188));
        draw_text(_rd.x1 + 16, _rd.y2 - 26, "Les deux premiers de l'équipe combattent avec lui. Échap menu");
        var _dids = variable_instance_exists(_ctrl, "dr_ids") ? _ctrl.dr_ids : [];
        var _ddl = aventure_colonne_lignes(_dids, _ctrl.dr_scroll, _rd.liste.x1, _rd.y0, _rd.liste.x2, _rd.vis, _rd.row);
        for (var di = 0; di < array_length(_ddl); di++) {
            var _seldr = (_ddl[di].idx == _ctrl.dr_i);
            var _choisi = (string(_ddl[di].id) == aventure_dresseur_id(_ctrl.slot));
            draw_set_color(_seldr ? make_color_rgb(55, 85, 140) : make_color_rgb(28, 36, 52));
            draw_rectangle(_ddl[di].x1, _ddl[di].y1, _ddl[di].x2, _ddl[di].y2, false);
            draw_set_color(_choisi ? make_color_rgb(236, 208, 120) : c_white);
            var _marque_d = _choisi ? "  · en jeu" : "";
            draw_text(_ddl[di].x1 + 8, _ddl[di].y1 + 6, aventure_dresseur_nom(_ddl[di].id) + _marque_d);
        }
        aventure_dresseur_panneau(_ctrl.slot, _rd);
        return;
    }
    if (_ctrl.menu == "equipe") {
        var _g = aventure_equipe_geom();
        draw_set_color(make_color_rgb(14, 20, 28));
        draw_rectangle(_g.x1, _g.y1, _g.x2, _g.y2, false);
        draw_set_color(make_color_rgb(212, 168, 72));
        draw_rectangle(_g.x1, _g.y1, _g.x2, _g.y2, true);
        draw_set_color(c_white);
        draw_text(_g.eq.x1, _g.y1 + 12, "Équipe  " + string(array_length(_ctrl.slot.equipe)) + "/" + string(aventure_equipe_max()));
        draw_text(_g.box.x1, _g.y1 + 12, "Boîte  " + string(array_length(_ctrl.slot.boite)));
        draw_set_color(make_color_rgb(160, 170, 188));
        draw_text(_g.x1 + 16, _g.y2 - 22, "↑↓ choisir · Résumé ouvre la page · Entrée déplace · Échap menu");
        var _cols = [
            { ids: _ctrl.slot.equipe, scroll: _ctrl.eq_scroll, zone: _g.eq, on: _ctrl.eq_col == 0 },
            { ids: _ctrl.slot.boite, scroll: _ctrl.box_scroll, zone: _g.box, on: _ctrl.eq_col == 1 }
        ];
        for (var c = 0; c < 2; c++) {
            var _col = _cols[c];
            var _lignes = aventure_colonne_lignes(_col.ids, _col.scroll, _col.zone.x1, _g.y0, _col.zone.x2, _g.vis, _g.row);
            if (array_length(_col.ids) == 0) {
                draw_set_color(make_color_rgb(160, 170, 188));
                draw_text(_col.zone.x1, _g.y0, "Vide");
            }
            for (var i = 0; i < array_length(_lignes); i++) {
                var _sel = _col.on && (_lignes[i].idx == _ctrl.eq_i);
                draw_set_color(_sel ? make_color_rgb(55, 85, 140) : make_color_rgb(28, 36, 52));
                draw_rectangle(_lignes[i].x1, _lignes[i].y1, _lignes[i].x2, _lignes[i].y2, false);
                if (_sel) {
                    draw_set_color(make_color_rgb(212, 168, 72));
                    draw_rectangle(_lignes[i].x1, _lignes[i].y1, _lignes[i].x1 + 4, _lignes[i].y2, false);
                }
                draw_set_color(c_white);
                var _gid = string(_lignes[i].id);
                var _etiquette = aventure_nom_de(_ctrl.slot, _gid);
                var _ind_l = aventure_individu(_ctrl.slot, _gid);
                if (is_struct(_ind_l)) _etiquette += "  " + progression_nature_nom(string(_ind_l[$ "nature"] ?? ""));
                _etiquette += "  Nv." + string(aventure_niveau(_ctrl.slot));
                if (c == 0 && _lignes[i].idx < 2) _etiquette += "  · terrain";
                else if (c == 0) _etiquette += "  · banc";
                draw_text(_lignes[i].x1 + 10, _lignes[i].y1 + 6, debug_menu_clip_text(_etiquette, _lignes[i].x2 - _lignes[i].x1 - 16));
            }
        }
        var _fid = "";
        var _liste_sel = (_ctrl.eq_col == 1) ? _ctrl.slot.boite : _ctrl.slot.equipe;
        if (_ctrl.eq_i >= 0 && _ctrl.eq_i < array_length(_liste_sel)) _fid = string(_liste_sel[_ctrl.eq_i]);
        aventure_fiche_menu(_ctrl.slot, _fid, _g, (_ctrl.eq_col == 1) ? "boite" : "equipe");
        return;
    }
    var _rg = aventure_registre_geom();
    draw_set_color(make_color_rgb(14, 20, 28));
    draw_rectangle(_rg.x1, _rg.y1, _rg.x2, _rg.y2, false);
    draw_set_color(make_color_rgb(212, 168, 72));
    draw_rectangle(_rg.x1, _rg.y1, _rg.x2, _rg.y2, true);
    draw_set_color(c_white);
    draw_text(_rg.x1 + 16, _rg.y1 + 12, "Registre  " + string(array_length(_ctrl.slot.pokedex)));
    draw_set_color(make_color_rgb(160, 170, 188));
    draw_text(_rg.x1 + 16, _rg.y2 - 26, "↑↓ choisir · Échap menu");
    var _dex = _ctrl.slot.pokedex;
    var _dl = aventure_colonne_lignes(_dex, _ctrl.dex_scroll, _rg.liste.x1, _rg.y0, _rg.liste.x2, _rg.vis, _rg.row);
    if (array_length(_dex) == 0) {
        draw_text(_rg.liste.x1, _rg.y0, "Aucune créature connue.");
        return;
    }
    for (var i = 0; i < array_length(_dl); i++) {
        var _seld = (_dl[i].idx == _ctrl.dex_i);
        draw_set_color(_seld ? make_color_rgb(55, 85, 140) : make_color_rgb(28, 36, 52));
        draw_rectangle(_dl[i].x1, _dl[i].y1, _dl[i].x2, _dl[i].y2, false);
        draw_set_color(c_white);
        var _marque = aventure_contient(_ctrl.slot.pris, _dl[i].id) ? "capturée" : "vue";
        draw_text(_dl[i].x1 + 8, _dl[i].y1 + 6, aventure_nom(_dl[i].id) + "  · " + _marque);
    }
    var _fid = string(_dex[_ctrl.dex_i]);
    draw_set_color(make_color_rgb(236, 208, 120));
    draw_text(_rg.detail.x1, _rg.y0, aventure_nom(_fid));
    var _infos = aventure_fiche_lignes(_fid);
    draw_set_color(make_color_rgb(210, 216, 230));
    var _ty = _rg.y0 + 28;
    for (var t = 0; t < array_length(_infos); t++) {
        draw_text(_rg.detail.x1, _ty, _infos[t]);
        _ty += 22;
    }
    var _etat = aventure_contient(_ctrl.slot.pris, _fid) ? "Dans ta collection." : "Vue, pas encore capturée.";
    draw_set_color(make_color_rgb(160, 190, 170));
    draw_text(_rg.detail.x1, _ty + 8, _etat);
}

function aventure_creer() {
    data_init();
    aventure_charger_saves();
    if (!variable_global_exists("aventure_slot")) global.aventure_slot = 0;
    var _i = global.aventure_slot;
    if (_i < 0 || _i >= array_length(global.aventure_saves.slots)) _i = 0;
    global.aventure_slot = _i;
    if (!is_struct(global.aventure_saves.slots[_i])) {
        global.aventure_saves.slots[_i] = aventure_slot_neuf();
        aventure_ecrire_saves();
    }
    var _slot = global.aventure_saves.slots[_i];
    if (!variable_struct_exists(_slot, "dir_x")) _slot.dir_x = 0;
    if (!variable_struct_exists(_slot, "dir_y")) _slot.dir_y = 1;
    aventure_slot_assurer(_slot);

    slot = _slot;
    aventure_restaurer_equipe();
    aventure_appliquer_resultat(id);

    var _d = aventure_data();
    room_mode = aventure_room_mode();
    carte_w = 1366;
    carte_h = 768;
    if (room_mode) {
        carte_w = max(room_width, 1);
        carte_h = max(room_height, 1);
        tiled_map = undefined;
        murs = [];
        murs_idx = aventure_murs_indexer(murs);
        tiled_suivi = "";
        tiled_sig = "";
        tiled_horloge = 0;
        tiled_spawn_x = 0;
        tiled_spawn_y = 0;
        tiled_spawn_pose = false;
    } else if (variable_struct_exists(_d, "carte") && is_struct(_d.carte)) {
        if (variable_struct_exists(_d.carte, "largeur")) carte_w = _d.carte.largeur;
        if (variable_struct_exists(_d.carte, "hauteur")) carte_h = _d.carte.hauteur;
    }
    if (!room_mode) tiled_map = tiled_carte_aventure();
    if (!room_mode && is_struct(tiled_map) && tiled_map.ok) {
        carte_w = tiled_map.largeur;
        carte_h = tiled_map.hauteur;
        if (tiled_map.collision) murs = tiled_map.murs;
        else murs = aventure_murs_depuis_data();
        murs_idx = aventure_murs_indexer(murs);
        if (is_struct(tiled_map.joueur)) {
            var _connu = variable_struct_exists(slot, "carte_tmx") ? string(slot.carte_tmx) : "";
            if (_connu != tiled_map.fichier) {
                slot.x = tiled_map.joueur.x;
                slot.y = tiled_map.joueur.y;
                slot.carte_tmx = tiled_map.fichier;
            }
        }
    } else if (!room_mode) {
        if (is_struct(tiled_map)) tiled_liberer(tiled_map);
        tiled_map = undefined;
        murs = aventure_murs_depuis_data();
        murs_idx = aventure_murs_indexer(murs);
    }
    if (!room_mode) tiled_suivi = (is_struct(tiled_map) && tiled_map.ok) ? tiled_map.fichier : tiled_chemin_aventure();
    tiled_sig = tiled_fichier_signature(tiled_suivi);
    tiled_horloge = 0;
    tiled_spawn_x = 0;
    tiled_spawn_y = 0;
    tiled_spawn_pose = false;
    if (is_struct(tiled_map) && tiled_map.ok && is_struct(tiled_map.joueur)) {
        tiled_spawn_x = tiled_map.joueur.x;
        tiled_spawn_y = tiled_map.joueur.y;
        tiled_spawn_pose = true;
    }
    for (var _mi = 0; _mi < array_length(murs); _mi++) aventure_spawn_mur(murs[_mi]);

    var _spot = aventure_chercher_libre(slot.x, slot.y, murs, []);
    if (_spot == undefined) _spot = aventure_chercher_libre(180, 560, murs, []);
    if (_spot == undefined) _spot = { x: slot.x, y: slot.y };
    slot.x = _spot.x;
    slot.y = _spot.y;

    var _lead = (array_length(slot.equipe) > 0) ? aventure_espece_de(slot, slot.equipe[0]) : "";
    joueur = aventure_spawn_corps(slot.x, slot.y, "joueur", "", "joueur", "");
    dir_x = slot.dir_x;
    dir_y = slot.dir_y;
    if (point_distance(0, 0, dir_x, dir_y) < 0.01) {
        dir_x = 0;
        dir_y = 1;
    }
    aventure_hero_animer(joueur, "idle", dir_x, dir_y);

    var _pc = "caron";
    var _px = 480;
    var _py = 320;
    var _pnom = "Guide";
    if (variable_struct_exists(_d, "pnj") && is_struct(_d.pnj)) {
        if (variable_struct_exists(_d.pnj, "creature")) _pc = string(_d.pnj.creature);
        if (variable_struct_exists(_d.pnj, "x")) _px = _d.pnj.x;
        if (variable_struct_exists(_d.pnj, "y")) _py = _d.pnj.y;
        if (variable_struct_exists(_d.pnj, "nom")) _pnom = aventure_texte(_d.pnj.nom, "Guide");
    }
    if (is_struct(tiled_map) && is_struct(tiled_map.pnj)) {
        _px = tiled_map.pnj.x;
        _py = tiled_map.pnj.y;
        if (tiled_map.pnj.creature != "") _pc = tiled_map.pnj.creature;
    }
    if (!variable_struct_exists(global.data_creatures, _pc)) _pc = _lead;
    var _ps = aventure_chercher_libre(_px, _py, murs, aventure_boites_obstacles(noone));
    if (_ps == undefined) _ps = { x: _px, y: _py };
    pnj = aventure_spawn_corps(_ps.x, _ps.y, "pnj", _pc, "pnj", _pnom);
    aventure_animer_corps(pnj, "idle", 0, 1);

    for (var _ri = 0; _ri < array_length(slot.rencontres); _ri++) {
        var _enc = slot.rencontres[_ri];
        if (!is_struct(_enc)) continue;
        var _cid = variable_struct_exists(_enc, "creature") ? string(_enc.creature) : "";
        if (_cid == "" || !variable_struct_exists(global.data_creatures, _cid)) continue;
        var _ex = variable_struct_exists(_enc, "x") ? _enc.x : 400;
        var _ey = variable_struct_exists(_enc, "y") ? _enc.y : 400;
        var _es = aventure_chercher_libre(_ex, _ey, murs, aventure_boites_obstacles(noone));
        if (_es == undefined) continue;
        _enc.x = _es.x;
        _enc.y = _es.y;
        var _eid = variable_struct_exists(_enc, "id") ? string(_enc.id) : ("enc_" + string(_ri));
        _enc.id = _eid;
        aventure_spawn_corps(_es.x, _es.y, "rencontre", _cid, _eid, aventure_nom(_cid));
    }

    admin = false;
    soleil = false;
    global.aventure_soleil = 40;
    global.aventure_soleil_cycle = false;
    menu = "";
    menu_i = 0;
    dr_i = 0;
    dr_scroll = 0;
    dr_ids = [];
    eq_col = 0;
    eq_i = 0;
    eq_scroll = 0;
    box_scroll = 0;
    dex_i = 0;
    dex_scroll = 0;
    admin_ids = aventure_catalog();
    admin_focus = 0;
    admin_scroll = 0;
    admin_niveau = aventure_niveau(slot);
    hud_scroll = 0;
    intro = 0;
    intro_id = "";
    contact_id = "";
    herbe_gel = false;
    herbe_inst = noone;
    mise = false;
    mise_temps = 0;
    mise_cibles = [];
    en_combat = false;
    grille = undefined;
    global.aventure_sur_place = false;
    pnj_surprise = 0;
    save_timer = 90;
    global.aventure_debug_col = false;
    fond_spr = aventure_fond_sprite();
    suite_px = -100000;
    suite_py = -100000;
    suite_pret = false;
    aventure_suite_sync(id);
    var _suite_tests = aventure_suite_tests();
    if (_suite_tests.ok != _suite_tests.total) {
        show_debug_message("[AVENTURE] suite " + string(_suite_tests.ok) + "/" + string(_suite_tests.total));
    }
    var _mise_tests = aventure_mise_tests();
    if (_mise_tests.ok != _mise_tests.total) {
        show_debug_message("[AVENTURE] mise " + string(_mise_tests.ok) + "/" + string(_mise_tests.total));
    }
    var _tests = aventure_collision_tests();
    col_ok = _tests.ok;
    col_total = _tests.total;
    if (col_ok != col_total) show_debug_message("[AVENTURE] tests " + string(col_ok) + "/" + string(col_total));
    var _herbe_tests = aventure_herbe_tests();
    if (_herbe_tests.ok != _herbe_tests.total) {
        show_debug_message("[AVENTURE] herbe " + string(_herbe_tests.ok) + "/" + string(_herbe_tests.total));
    }
    depth = 10000;
    pret = true;
    global.game_paused = false;
    global.jeu_souris_reste = 0;
    if (room_mode) aventure_room_lier();
    aventure_camera_init(id);
}

function aventure_poser(_ctrl, _creature_id, _niveau = undefined) {
    var _cid = string(_creature_id);
    if (_cid == "" || !variable_struct_exists(global.data_creatures, _cid)) return;
    var _face = aventure_devant(_ctrl.joueur.av_x, _ctrl.joueur.av_y, _ctrl.dir_x, _ctrl.dir_y, 64);
    var _obs = aventure_boites_obstacles(noone);
    var _spot = aventure_chercher_libre(_face.x, _face.y, _ctrl.murs, _obs);
    if (_spot == undefined) {
        data_toast("Pas de place libre devant toi");
        return;
    }
    var _courbe = aventure_courbe_espece(_cid);
    var _gen = progression_generer(_courbe);
    var _niv = progression_niveau_defaut();
    if (is_real(_niveau)) _niv = _niveau;
    else if (variable_instance_exists(_ctrl, "admin_niveau")) _niv = _ctrl.admin_niveau;
    _gen.niveau = clamp(floor(_niv), progression_niveau_min(), progression_niveau_max());
    var _enc = {
        id: "enc_" + string(current_time) + "_" + string(irandom(9999)),
        creature: _cid,
        x: _spot.x,
        y: _spot.y,
        niveau: _gen.niveau,
        generation: _gen
    };
    array_push(_ctrl.slot.rencontres, _enc);
    aventure_spawn_corps(_spot.x, _spot.y, "rencontre", _cid, _enc.id, aventure_nom(_cid));
    aventure_ecrire_saves();
    data_toast(aventure_nom(_cid) + "  Nv." + string(_gen.niveau) + " est en face");
}

function aventure_parler(_ctrl) {
    var _id = "aventure_guide";
    var _d = aventure_data();
    if (variable_struct_exists(_d, "dialogue") && string(_d.dialogue) != "") _id = string(_d.dialogue);
    _ctrl.pnj_surprise = 50;
    aventure_animer_corps(_ctrl.pnj, "surprise", 0, 1);
    dialogue_lancer(_id, _ctrl.pnj);
}

function aventure_debut_combat(_ctrl, _enc_id) {
    _ctrl.intro_id = _enc_id;
    var _c = aventure_corps_par_id(_enc_id);
    if (_c != noone) {
        _ctrl.dir_x = _c.av_x - _ctrl.joueur.av_x;
        _ctrl.dir_y = _c.av_y - _ctrl.joueur.av_y;
    }
    if (!aventure_mise_preparer(_ctrl)) {
        _ctrl.mise = false;
        return;
    }
    _ctrl.mise = true;
    _ctrl.mise_temps = 0;
}

function aventure_lancer_rencontre(_ctrl) {
    var _enc = undefined;
    for (var i = 0; i < array_length(_ctrl.slot.rencontres); i++) {
        if (string(_ctrl.slot.rencontres[i].id) == string(_ctrl.intro_id)) _enc = _ctrl.slot.rencontres[i];
    }
    if (!is_struct(_enc)) {
        _ctrl.intro = 0;
        _ctrl.mise = false;
        return;
    }
    var _eq = [];
    var _file = [];
    aventure_slot_assurer(_ctrl.slot);
    for (var j = 0; j < array_length(_ctrl.slot.equipe); j++) {
        var _rid = string(_ctrl.slot.equipe[j]);
        var _esp = aventure_espece_de(_ctrl.slot, _rid);
        var _hp = aventure_hp(_ctrl.slot, _rid);
        if (_hp.hp <= 0 || _esp == "" || !variable_struct_exists(global.data_creatures, _esp)) continue;
        array_push(_eq, _esp);
        var _gcombat = aventure_gen_individu(_ctrl.slot, _rid);
        _gcombat.prog_uid = _rid;
        array_push(_file, { espece: _esp, uid: _rid, gen: _gcombat });
    }
    if (array_length(_eq) == 0) {
        data_toast("Aucune créature de l'équipe ne peut combattre");
        _ctrl.intro = 0;
        _ctrl.mise = false;
        aventure_hero_animer(_ctrl.joueur, "idle", _ctrl.dir_x, _ctrl.dir_y);
        return;
    }
    aventure_ajouter_vu(_ctrl.slot, _enc.creature);
    if (!variable_struct_exists(_enc, "generation") || !is_struct(_enc.generation)) {
        var _courbe_s = aventure_courbe_espece(string(_enc.creature));
        _enc.generation = progression_generer(_courbe_s);
    }
    if (variable_struct_exists(_enc, "niveau")) {
        _enc.generation.niveau = clamp(floor(progression_lire_nombre(_enc.niveau, 1)), progression_niveau_min(), progression_niveau_max());
    }
    _ctrl.slot.x = _ctrl.joueur.av_x;
    _ctrl.slot.y = _ctrl.joueur.av_y;
    _ctrl.slot.dir_x = _ctrl.dir_x;
    _ctrl.slot.dir_y = _ctrl.dir_y;
    aventure_ecrire_saves();

    if (!variable_global_exists("ow_equipe") || !is_array(global.ow_equipe)) global.ow_equipe = [];
    if (!variable_global_exists("aventure_ow_backup") || !is_array(global.aventure_ow_backup)) {
        var _bak = [];
        for (var k = 0; k < array_length(global.ow_equipe); k++) array_push(_bak, global.ow_equipe[k]);
        global.aventure_ow_backup = _bak;
    }
    global.ow_equipe = _eq;
    var _dr_id = aventure_dresseur_id(_ctrl.slot);
    global.ow_dresseur = _dr_id;
    global.aventure_rencontre_id = string(_enc.id);
    global.combat_source_dresseur = "";
    global.combat_libre_active = false;
    global.combat_pvp = false;
    global.combat_id = "aventure_rencontre";
    global.combat_retour_room = aventure_room_cible();
    global.game_paused = false;
    global.data_combats[$ "aventure_rencontre"] = {
        type: "sauvage",
        nom: { fr: "Rencontre", eng: "Encounter", jap: "" },
        joueur: { dresseur: _dr_id, equipe: _eq },
        ennemi: { creature: string(_enc.creature) }
    };
    global.aventure_grille = _ctrl.grille;
    global.aventure_cases_joueur = _ctrl.grille.joueur;
    global.aventure_cases_ennemi = _ctrl.grille.ennemi;
    global.progression_joueurs = {};
    global.progression_file = _file;
    global.progression_sauvage = _enc.generation;
    global.progression_sauvage_id = string(_enc.creature);
    global.progression_reserve = { niveau: aventure_niveau(_ctrl.slot), xp: aventure_xp(_ctrl.slot) };
    global.aventure_sur_place = true;
    _ctrl.en_combat = true;
    _ctrl.mise = false;
    for (var _h = 0; _h < array_length(_ctrl.mise_cibles); _h++) {
        var _cache = _ctrl.mise_cibles[_h].inst;
        if (instance_exists(_cache)) _cache.visible = false;
    }
    with (obj_av_corps) {
        if (variable_instance_exists(id, "av_kind") && av_kind == "equipe") visible = false;
    }
    instance_create_layer(0, 0, aventure_couche(), obj_turnBasedController);
}

function aventure_aller_hub() {
    aventure_combat_effacer_scene();
    if (instance_exists(obj_aventure)) aventure_herbe_purger(obj_aventure);
    if (instance_exists(obj_aventure) && variable_instance_exists(obj_aventure, "slot")) {
        obj_aventure.slot.x = obj_aventure.joueur.av_x;
        obj_aventure.slot.y = obj_aventure.joueur.av_y;
        obj_aventure.slot.dir_x = obj_aventure.dir_x;
        obj_aventure.slot.dir_y = obj_aventure.dir_y;
    }
    aventure_ecrire_saves();
    global.game_paused = false;
    jeu_souris_relacher();
    room_goto(Home);
}

function aventure_hud_zones() {
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _x2 = _gw - 16;
    var _x1 = _x2 - 320;
    return {
        gw: _gw,
        gh: _gh,
        panel: { x1: _x1, y1: 16, x2: _x2, y2: _gh - 16 },
        eq_btn: { x1: _x1 + 12, y1: 52, x2: _x1 + 156, y2: 84 },
        dex_btn: { x1: _x1 + 164, y1: 52, x2: _x2 - 12, y2: 84 },
        admin_btn: { x1: _x1 + 12, y1: 92, x2: _x1 + 156, y2: 124 },
        col_btn: { x1: _x1 + 164, y1: 92, x2: _x2 - 12, y2: 124 },
        soleil_btn: { x1: 16, y1: 40, x2: 148, y2: 72 },
        soleil_pan: { x1: 16, y1: 80, x2: 248, y2: 392 },
        catalog: { x1: 16, y1: _gh - 292, x2: _x1 - 12, y2: _gh - 16 }
    };
}

function aventure_admin_chrome() {
    var _z = aventure_hud_zones();
    var _c = _z.catalog;
    var _y = _c.y1 + 36;
    return {
        moins: { x1: _c.x1 + 12, y1: _y, x2: _c.x1 + 44, y2: _y + 28 },
        plus: { x1: _c.x1 + 132, y1: _y, x2: _c.x1 + 164, y2: _y + 28 },
        equipe: { x1: _c.x1 + 180, y1: _y, x2: min(_c.x2 - 12, _c.x1 + 340), y2: _y + 28 },
        rows_y: _y + 36
    };
}

function aventure_admin_lignes(_ctrl) {
    var _z = aventure_hud_zones();
    var _ch = aventure_admin_chrome();
    var _ids = _ctrl.admin_ids;
    var _n = array_length(_ids);
    var _vis = 5;
    var _row = 36;
    var _x1 = _z.catalog.x1 + 12;
    var _x2 = _z.catalog.x2 - 12;
    var _y = _ch.rows_y;
    var _scroll = _ctrl.admin_scroll;
    if (_scroll < 0) _scroll = 0;
    var _maxs = max(0, _n - _vis);
    if (_scroll > _maxs) _scroll = _maxs;
    var _out = [];
    for (var i = 0; i < _vis; i++) {
        var _idx = _scroll + i;
        if (_idx >= _n) break;
        array_push(_out, {
            idx: _idx,
            id: _ids[_idx],
            x1: _x1,
            y1: _y,
            x2: _x2,
            y2: _y + _row - 4
        });
        _y += _row;
    }
    return _out;
}

function aventure_image() {
    if (!variable_global_exists("aventure_image_n")) global.aventure_image_n = 0;
    if (!variable_global_exists("aventure_image_ms")) global.aventure_image_ms = -1;
    if (global.aventure_image_ms != current_time) {
        global.aventure_image_ms = current_time;
        global.aventure_image_n += 1;
    }
    return global.aventure_image_n;
}

/// @description Soleil sur 360°. 90° est le midi (en haut), 270° la nuit (en bas). L'ombre part à l'opposé.
function aventure_soleil_etat() {
    var _img = aventure_image();
    if (variable_global_exists("aventure_soleil_img") && global.aventure_soleil_img == _img && is_struct(global.aventure_soleil_cache)) {
        return global.aventure_soleil_cache;
    }
    var _ang = 40;
    if (variable_global_exists("aventure_soleil")) _ang = global.aventure_soleil;
    _ang = _ang mod 360;
    if (_ang < 0) _ang += 360;
    var _elev = dsin(_ang);
    global.aventure_soleil_img = _img;
    global.aventure_soleil_cache = {
        ang: _ang,
        elev: _elev,
        jour: clamp((_elev + 0.08) / 1.08, 0, 1),
        sx: lengthdir_x(1, _ang),
        sy: lengthdir_y(1, _ang)
    };
    return global.aventure_soleil_cache;
}

function aventure_soleil_poser(_ang) {
    _ang = _ang mod 360;
    if (_ang < 0) _ang += 360;
    global.aventure_soleil = _ang;
    global.aventure_soleil_img = -1;
}

function aventure_soleil_nom(_elev) {
    if (_elev > 0.75) return "Midi";
    if (_elev > 0.28) return "Jour";
    if (_elev > 0.04) return "Horizon";
    if (_elev > -0.2) return "Crépuscule";
    return "Nuit";
}

/// @description Bas monde du rectangle visible, après l'inclinaison autour du bas au centre.
function aventure_bas_monde(_left, _top, _w, _h, _sw, _sh, _x, _y, _dw, _dh, _angle) {
    if (_sw < 1) _sw = 1;
    if (_sh < 1) _sh = 1;
    if (_w < 1) _w = _sw;
    if (_h < 1) _h = _sh;
    var _sx = _dw / _sw;
    var _sy = _dh / _sh;
    var _pivx = _x + _dw * 0.5;
    var _pivy = _y + _dh;
    var _xs = [_left * _sx, (_left + _w) * _sx];
    var _ys = [_top * _sy, (_top + _h) * _sy];
    var _bas = _y;
    var _cs = dcos(_angle);
    var _sn = dsin(_angle);
    for (var _i = 0; _i < 2; _i++) {
        for (var _j = 0; _j < 2; _j++) {
            var _lx = _xs[_i] - _dw * 0.5;
            var _ly = _ys[_j] - _dh;
            var _py = _pivy + _ly * _cs - _lx * _sn;
            if (_py > _bas) _bas = _py;
        }
    }
    return _bas;
}

/// @description Pixel visible le plus bas du corps, dans la room.
function aventure_corps_bas(_inst) {
    if (!instance_exists(_inst)) return 0;
    if (!sprite_exists(_inst.sprite_index)) return _inst.av_y;
    var _spr = _inst.sprite_index;
    var _yo = sprite_get_yoffset(_spr);
    var _bot = sprite_get_bbox_bottom(_spr);
    var _sy = _inst.image_yscale;
    if (_sy == 0) _sy = 1;
    return _inst.y + (_bot + 1 - _yo) * _sy;
}

function aventure_tuile_forme(_set, _data, _sw, _sh) {
    if (_set == -1 || _sw < 1 || _sh < 1) return undefined;
    if (!variable_global_exists("aventure_ombre_formes")) global.aventure_ombre_formes = {};
    var _cle = "tile|" + string(_set) + "|" + string(_data) + "|" + string(_sw) + "|" + string(_sh);
    if (variable_struct_exists(global.aventure_ombre_formes, _cle)) return global.aventure_ombre_formes[$ _cle];
    var _surf = surface_create(_sw, _sh);
    if (!surface_exists(_surf)) return undefined;
    surface_set_target(_surf);
    draw_clear_alpha(c_black, 0);
    draw_set_color(c_white);
    draw_set_alpha(1);
    gpu_set_blendenable(false);
    draw_tile(_set, _data, 0, 0, 0);
    gpu_set_blendenable(true);
    surface_reset_target();
    var _src = aventure_ombre_rogner(_surf, _sw, _sh);
    if (!is_struct(_src)) return undefined;
    global.aventure_ombre_formes[$ _cle] = _src;
    return _src;
}

/// @description Profondeur = bas des pixels dessinés, pas le cadre vide ni le masque.
function aventure_tuile_profondeur() {
    var _uv = aventure_tuile_uv();
    var _forme = undefined;
    var _sw = tuile_sw;
    var _sh = tuile_sh;
    if (tuile_mode == "tile") {
        _sw = max(1, floor(tuile_dw));
        _sh = max(1, floor(tuile_dh));
        var _data = tuile_data;
        if (is_array(tuile_frames) && array_length(tuile_frames) > 0 && tuile_sw > 0 && tuile_sh > 0) {
            var _cols = tuile_colonnes;
            if (_cols < 1) _cols = 1;
            var _fid = floor(_uv.v / tuile_sh + 0.001) * _cols + floor(_uv.u / tuile_sw + 0.001);
            _data = tile_set_index(tuile_data, _fid + 1);
        }
        _forme = aventure_tuile_forme(tuile_set, _data, _sw, _sh);
    } else if (sprite_exists(tuile_spr)) {
        if (variable_instance_exists(id, "tuile_forme") && is_struct(tuile_forme)) _forme = tuile_forme;
        else {
            _forme = aventure_ombre_source(tuile_spr, 0, _uv.u, _uv.v, tuile_sw, tuile_sh);
            if (is_struct(_forme)) tuile_forme = _forme;
        }
    }
    var _left = 0;
    var _top = 0;
    var _w = _sw;
    var _h = _sh;
    if (is_struct(_forme)) {
        _left = _forme.left;
        _top = _forme.top;
        _w = _forme.w;
        _h = _forme.h;
    }
    var _ang = (variable_instance_exists(id, "tuile_volant") && tuile_volant) ? tuile_angle : 0;
    var _bas = aventure_bas_monde(_left, _top, _w, _h, _sw, _sh, x, y, tuile_dw, tuile_dh, _ang);
    var _devant = (variable_instance_exists(id, "tuile_herbe") && tuile_herbe)
        || (variable_instance_exists(id, "tuile_anim") && (tuile_anim == "agite" || tuile_anim == "pousser"));
    if (_devant) _bas = aventure_herbe_devant(_bas);
    else joueur_est_dessus = false;
    tuile_tri = _bas;
    depth = -_bas;
    if (!tuile_volant) tuile_fige = true;
}

/// @description Le joueur dans la touffe : l'herbe passe devant, sinon son animation disparaît sous lui.
function aventure_herbe_pieds() {
    var _j = aventure_volant_joueur();
    if (_j == noone) return false;
    var _pieds = aventure_boite(_j.av_x, _j.av_y);
    return !(_pieds.r <= x || _pieds.l >= x + tuile_dw || _pieds.b <= y || _pieds.t >= y + tuile_dh);
}

function aventure_herbe_devant(_bas) {
    var _dedans = aventure_herbe_pieds();
    joueur_est_dessus = _dedans;
    if (!_dedans) return _bas;
    var _j = aventure_volant_joueur();
    if (_j == noone) return _bas;
    return max(_bas, _j.av_y + 1);
}

/// @description Silhouette du sprite, ancrée sur le bas des pixels visibles.
function aventure_ombre_source(_spr, _img, _u, _v, _sw, _sh) {
    if (!sprite_exists(_spr) || _sw < 1 || _sh < 1) return undefined;
    var _frame = floor(_img);
    var _nb = sprite_get_number(_spr);
    if (_nb < 1) _nb = 1;
    _frame = ((_frame mod _nb) + _nb) mod _nb;
    if (!variable_global_exists("aventure_ombre_formes")) global.aventure_ombre_formes = {};
    var _cle = sprite_get_name(_spr) + "|" + string(_frame) + "|" + string(_u) + "|" + string(_v) + "|" + string(_sw) + "|" + string(_sh);
    if (variable_struct_exists(global.aventure_ombre_formes, _cle)) return global.aventure_ombre_formes[$ _cle];
    var _surf = surface_create(_sw, _sh);
    if (!surface_exists(_surf)) return undefined;
    surface_set_target(_surf);
    draw_clear_alpha(c_black, 0);
    draw_set_color(c_white);
    draw_set_alpha(1);
    gpu_set_blendenable(false);
    draw_sprite_part(_spr, _frame, _u, _v, _sw, _sh, 0, 0);
    gpu_set_blendenable(true);
    surface_reset_target();
    var _forme = aventure_ombre_rogner(_surf, _sw, _sh);
    if (!is_struct(_forme)) return undefined;
    global.aventure_ombre_formes[$ _cle] = _forme;
    return _forme;
}

function aventure_ombre_rogner(_surf, _sw, _sh) {
    var _buf = buffer_create(_sw * _sh * 4, buffer_fixed, 1);
    buffer_get_surface(_buf, _surf, 0);
    var _top = _sh;
    var _bot = -1;
    var _left = _sw;
    var _right = -1;
    buffer_seek(_buf, buffer_seek_start, 0);
    for (var _py = 0; _py < _sh; _py++) {
        var _rl = _sw;
        var _rr = -1;
        var _any = false;
        for (var _px = 0; _px < _sw; _px++) {
            buffer_read(_buf, buffer_u8);
            buffer_read(_buf, buffer_u8);
            buffer_read(_buf, buffer_u8);
            if (buffer_read(_buf, buffer_u8) <= 20) continue;
            _any = true;
            if (_px < _rl) _rl = _px;
            if (_px > _rr) _rr = _px;
        }
        if (!_any) continue;
        if (_py < _top) _top = _py;
        _bot = _py;
        if (_rl < _left) _left = _rl;
        if (_rr > _right) _right = _rr;
    }
    buffer_delete(_buf);
    if (_bot < _top || _right < _left) {
        _top = 0;
        _bot = _sh - 1;
        _left = 0;
        _right = _sw - 1;
    }
    var _cw = _right - _left + 1;
    var _ch = _bot - _top + 1;
    var _dessin = sprite_create_from_surface(_surf, _left, _top, _cw, _ch, false, false, 0, 0);
    surface_free(_surf);
    if (!sprite_exists(_dessin)) return undefined;
    var _teinte = false;
    var _ts = surface_create(_cw, _ch);
    if (surface_exists(_ts)) {
        surface_set_target(_ts);
        draw_clear_alpha(c_black, 0);
        gpu_set_fog(true, make_color_rgb(8, 12, 22), 0, 0);
        draw_sprite(_dessin, 0, 0, 0);
        gpu_set_fog(false, c_white, 0, 0);
        surface_reset_target();
        var _plat = sprite_create_from_surface(_ts, 0, 0, _cw, _ch, false, false, 0, 0);
        surface_free(_ts);
        if (sprite_exists(_plat)) {
            sprite_delete(_dessin);
            _dessin = _plat;
            _teinte = true;
        }
    }
    return { spr: _dessin, img: 0, left: _left, top: _top, w: _cw, h: _ch, teinte: _teinte };
}

/// @description Ombre = la forme dessinée, partie du bas visible, penchée à l'opposé du soleil.
function aventure_ombre_sprite(_spr, _img, _u, _v, _sw, _sh, _x, _y, _dw, _dh, _miroir, _angle = 0) {
    if (_sw < 1 || _sh < 1 || _dw < 1 || _dh < 1) return;
    var _sol = aventure_soleil_etat();
    if (_sol.elev <= 0.03) return;
    var _src = aventure_ombre_source(_spr, _img, _u, _v, _sw, _sh);
    aventure_ombre_poser(_src, _sw, _sh, _x, _y, _dw, _dh, _miroir, _angle);
}

/// @description Même silhouette pour une case de tilemap (calque solide_tm_…).
function aventure_ombre_tuile(_set, _data, _x, _y, _dw, _dh, _angle = 0) {
    if (_set == -1 || _dw < 1 || _dh < 1) return;
    var _sw = max(1, floor(_dw));
    var _sh = max(1, floor(_dh));
    var _src = aventure_tuile_forme(_set, _data, _sw, _sh);
    aventure_ombre_poser(_src, _sw, _sh, _x, _y, _dw, _dh, false, _angle);
}

function aventure_ombre_poser(_src, _sw, _sh, _x, _y, _dw, _dh, _miroir, _angle = 0) {
    if (!is_struct(_src) || !sprite_exists(_src.spr)) return;
    var _sol = aventure_soleil_etat();
    if (_sol.elev <= 0.03) return;
    var _sy = _dh / _sh;
    var _sx = _dw / _sw;
    var _qw = _src.w * _sx;
    var _qh = _src.h * _sy;
    if (_qw < 1 || _qh < 1) return;
    var _qx = _x + _src.left * _sx;
    if (_miroir) _qx = _x + (_sw - _src.left - _src.w) * _sx;
    var _qy = _y + _src.top * _sy;
    var _portee = _qh * lerp(1.2, 0.05, _sol.elev);
    var _ox = -_sol.sx * _portee;
    var _oy = -_sol.sy * _portee;
    if (!variable_global_exists("aventure_ombre_px")) {
        global.aventure_ombre_px = array_create(4);
        global.aventure_ombre_py = array_create(4);
    }
    var _px = global.aventure_ombre_px;
    var _py = global.aventure_ombre_py;
    _px[0] = _qx + _ox;
    _py[0] = _qy + _oy;
    _px[1] = _qx + _qw + _ox;
    _py[1] = _qy + _oy;
    _px[2] = _qx + _qw;
    _py[2] = _qy + _qh;
    _px[3] = _qx;
    _py[3] = _qy + _qh;
    var _a = 0;
    var _b = 1;
    var _c = 2;
    var _d = 3;
    if (_miroir) {
        _a = 1;
        _b = 0;
        _c = 3;
        _d = 2;
    }
    if (abs(_angle) > 0.05) {
        var _pivx = _x + _dw * 0.5;
        var _pivy = _y + _dh;
        var _cs = dcos(_angle);
        var _sn = dsin(_angle);
        for (var _k = 0; _k < 4; _k++) {
            var _lx = _px[_k] - _pivx;
            var _ly = _py[_k] - _pivy;
            _px[_k] = _pivx + _lx * _cs + _ly * _sn;
            _py[_k] = _pivy + _ly * _cs - _lx * _sn;
        }
    }
    var _teinte = variable_struct_exists(_src, "teinte") && _src.teinte;
    if (!_teinte) gpu_set_fog(true, make_color_rgb(8, 12, 22), 0, 0);
    draw_sprite_pos(_src.spr, _src.img, _px[_a], _py[_a], _px[_b], _py[_b], _px[_c], _py[_c], _px[_d], _py[_d], 0.32 + 0.2 * (1 - _sol.elev));
    if (!_teinte) gpu_set_fog(false, c_white, 0, 0);
}

/// @description Sprite du morceau, origine en bas au centre, comme les feuilles du premier prototype.
function aventure_volant_sprite(_spr, _u, _v, _sw, _sh) {
    if (!sprite_exists(_spr) || _sw < 1 || _sh < 1) return -1;
    if (!variable_global_exists("aventure_volant_sprites")) global.aventure_volant_sprites = {};
    var _cle = sprite_get_name(_spr) + "|" + string(_u) + "|" + string(_v) + "|" + string(_sw) + "|" + string(_sh);
    if (variable_struct_exists(global.aventure_volant_sprites, _cle)) return global.aventure_volant_sprites[$ _cle];
    var _surf = surface_create(_sw, _sh);
    if (!surface_exists(_surf)) return -1;
    surface_set_target(_surf);
    draw_clear_alpha(c_black, 0);
    draw_set_alpha(1);
    gpu_set_blendenable(false);
    draw_sprite_part(_spr, 0, _u, _v, _sw, _sh, 0, 0);
    gpu_set_blendenable(true);
    surface_reset_target();
    var _dessin = sprite_create_from_surface(_surf, 0, 0, _sw, _sh, false, false, _sw * 0.5, _sh);
    surface_free(_surf);
    if (!sprite_exists(_dessin)) return -1;
    global.aventure_volant_sprites[$ _cle] = _dessin;
    return _dessin;
}

function aventure_volant_tuile_sprite(_set, _data, _dw, _dh) {
    if (_set == -1 || _dw < 1 || _dh < 1) return -1;
    var _sw = max(1, floor(_dw));
    var _sh = max(1, floor(_dh));
    if (!variable_global_exists("aventure_volant_sprites")) global.aventure_volant_sprites = {};
    var _cle = "tile|" + string(_set) + "|" + string(_data);
    if (variable_struct_exists(global.aventure_volant_sprites, _cle)) return global.aventure_volant_sprites[$ _cle];
    var _surf = surface_create(_sw, _sh);
    if (!surface_exists(_surf)) return -1;
    surface_set_target(_surf);
    draw_clear_alpha(c_black, 0);
    draw_set_alpha(1);
    gpu_set_blendenable(false);
    draw_tile(_set, _data, 0, 0, 0);
    gpu_set_blendenable(true);
    surface_reset_target();
    var _dessin = sprite_create_from_surface(_surf, 0, 0, _sw, _sh, false, false, _sw * 0.5, _sh);
    surface_free(_surf);
    if (!sprite_exists(_dessin)) return -1;
    global.aventure_volant_sprites[$ _cle] = _dessin;
    return _dessin;
}

function aventure_volant_joueur() {
    var _img = aventure_image();
    if (variable_global_exists("aventure_joueur_img") && global.aventure_joueur_img == _img) return global.aventure_joueur_id;
    var _j = noone;
    if (instance_exists(obj_aventure)) {
        with (obj_aventure) {
            if (variable_instance_exists(id, "joueur") && instance_exists(joueur)) _j = joueur;
        }
    }
    global.aventure_joueur_img = _img;
    global.aventure_joueur_id = _j;
    return _j;
}

/// @description Rectangle monde élargi de l'ombre. Une tuile en dehors ne se dessine pas.
function aventure_vue_monde() {
    var _img = aventure_image();
    if (variable_global_exists("aventure_vue_img") && global.aventure_vue_img == _img && is_struct(global.aventure_vue_rect)) {
        return global.aventure_vue_rect;
    }
    var _l = 0;
    var _t = 0;
    var _r = room_width;
    var _b = room_height;
    if (view_enabled && view_camera[0] != -1) {
        var _cam = view_camera[0];
        _l = camera_get_view_x(_cam);
        _t = camera_get_view_y(_cam);
        _r = _l + camera_get_view_width(_cam);
        _b = _t + camera_get_view_height(_cam);
    }
    global.aventure_vue_img = _img;
    global.aventure_vue_rect = { l: _l - 140, t: _t - 140, r: _r + 140, b: _b + 200 };
    return global.aventure_vue_rect;
}

function aventure_tuile_voir() {
    if (!view_enabled || view_camera[0] == -1) {
        visible = true;
        return true;
    }
    var _v = aventure_vue_monde();
    visible = !(x + tuile_dw < _v.l || x > _v.r || y + tuile_dh < _v.t || y > _v.b);
    return visible;
}

function aventure_tuile_four(_inst) {
    if (variable_instance_exists(_inst, "tuile_four") && is_array(_inst.tuile_four)) return _inst.tuile_four;
    var _out = [];
    var _vu = {};
    var _listes = [_inst.tuile_frames, _inst.tuile_idle, _inst.tuile_agite, _inst.tuile_pousser];
    for (var L = 0; L < array_length(_listes); L++) {
        var _frs = _listes[L];
        if (!is_array(_frs)) continue;
        for (var i = 0; i < array_length(_frs); i++) {
            var _fr = _frs[i];
            if (!is_struct(_fr)) continue;
            var _k = string(_fr.u) + ":" + string(_fr.v);
            if (variable_struct_exists(_vu, _k)) continue;
            _vu[$ _k] = true;
            array_push(_out, _fr);
        }
    }
    if (array_length(_out) == 0) array_push(_out, { u: _inst.tuile_u, v: _inst.tuile_v });
    _inst.tuile_four = _out;
    if (!variable_instance_exists(_inst, "tuile_four_i")) _inst.tuile_four_i = 0;
    return _out;
}

/// @description Prépare quelques cases d'animation par image, pour ne pas figer le jeu à la première boucle.
function aventure_tuiles_rechauffer() {
    if (variable_global_exists("aventure_four_fini") && global.aventure_four_fini) return;
    var _reste = 4;
    var _froid = false;
    with (obj_av_tuile) {
        var _four = aventure_tuile_four(id);
        if (tuile_four_i >= array_length(_four)) continue;
        _froid = true;
        if (_reste <= 0) continue;
        var _fr = _four[tuile_four_i];
        if (tuile_mode == "tile") {
            var _sw = max(1, floor(tuile_dw));
            var _sh = max(1, floor(tuile_dh));
            aventure_tuile_forme(tuile_set, tuile_data, _sw, _sh);
            if (tuile_volant) aventure_volant_tuile_sprite(tuile_set, tuile_data, tuile_dw, tuile_dh);
        } else if (sprite_exists(tuile_spr)) {
            aventure_ombre_source(tuile_spr, 0, _fr.u, _fr.v, tuile_sw, tuile_sh);
            if (tuile_volant) aventure_volant_sprite(tuile_spr, _fr.u, _fr.v, tuile_sw, tuile_sh);
        }
        tuile_four_i += 1;
        _reste -= 1;
    }
    if (!_froid) global.aventure_four_fini = true;
}

/// @description Vitesse du personnage joué, lue une fois par image.
function aventure_volant_vitesse(_j) {
    if (_j == noone || !variable_instance_exists(_j, "av_x")) return { vx: 0, vy: 0 };
    if (!variable_global_exists("aventure_volant_stamp") || global.aventure_volant_stamp != current_time) {
        global.aventure_volant_stamp = current_time;
        if (!variable_global_exists("aventure_volant_px")) {
            global.aventure_volant_px = _j.av_x;
            global.aventure_volant_py = _j.av_y;
            global.aventure_volant_vx = 0;
            global.aventure_volant_vy = 0;
        } else {
            global.aventure_volant_vx = _j.av_x - global.aventure_volant_px;
            global.aventure_volant_vy = _j.av_y - global.aventure_volant_py;
            global.aventure_volant_px = _j.av_x;
            global.aventure_volant_py = _j.av_y;
        }
    }
    return { vx: global.aventure_volant_vx, vy: global.aventure_volant_vy };
}

/// @description 0 loin du pied du personnage, 1 au cœur de la touffe.
function aventure_volant_contact(_j) {
    if (_j == noone || !variable_instance_exists(_j, "av_x")) return 0;
    var _dx = _j.av_x - (x + tuile_dw * 0.5);
    var _dy = _j.av_y - (y + tuile_dh);
    var _rx = tuile_dw * 0.46 + 8;
    var _ry = max(16, tuile_dh * 0.28);
    var _nx = abs(_dx) / _rx;
    var _ny = abs(_dy) / _ry;
    if (_nx >= 1 || _ny >= 1) return 0;
    return clamp(1 - max(_nx, _ny), 0, 1);
}

/// @description Vent irrégulier, et flexion seulement sous le pas du personnage joué.
function aventure_volant_pas() {
    var _p = 1;
    if (variable_instance_exists(id, "tuile_poids")) _p = tuile_poids;
    _p = clamp(_p, 0.05, 3);
    var _souple = sqrt(1 / _p);
    var _t = current_time;
    var _o = wave_offset;
    var _amp = min(11, 2.6 * _souple);
    var _vent = sin(_t * 0.00042 + _o) * _amp;
    _vent += sin(_t * 0.00105 + _o * 1.7) * _amp * 0.42;
    _vent += sin(_t * 0.0034 + _o * 0.53) * _amp * 0.16;
    var _j = aventure_volant_joueur();
    var _vit = aventure_volant_vitesse(_j);
    var _contact = aventure_volant_contact(_j);
    var _pas = point_distance(0, 0, _vit.vx, _vit.vy);
    var _poussee = 0;
    if (_contact > 0 && _pas > 0.15) {
        var _suit = clamp(-_vit.vx * 2.4 * _souple, -14, 14) * _contact;
        var _froisse = sin(_t * 0.018 + _o) * _amp * 0.55 * _contact * min(1, _pas / 2.2);
        _poussee = _suit + _froisse;
    }
    var _cible = _vent + _poussee;
    var _tension = lerp(0.035, 0.14, clamp(_p, 0.05, 1.4));
    var _amorti = lerp(0.955, 0.84, clamp(_p, 0.05, 1.4));
    angle_velocite += (_cible - angle_physique) * _tension;
    angle_velocite *= _amorti;
    angle_physique += angle_velocite;
    if (abs(angle_velocite) < 0.02 && abs(angle_physique - _cible) < 0.08) {
        angle_velocite = 0;
        angle_physique = _cible;
    }
    tuile_angle = angle_physique;
}

function aventure_uv_sortie(_u, _v) {
    if (!variable_global_exists("aventure_uv_boite") || !is_struct(global.aventure_uv_boite)) global.aventure_uv_boite = { u: 0, v: 0 };
    global.aventure_uv_boite.u = _u;
    global.aventure_uv_boite.v = _v;
    return global.aventure_uv_boite;
}

function aventure_tuile_uv() {
    var _u = tuile_u;
    var _v = tuile_v;
    if (!is_array(tuile_frames) || array_length(tuile_frames) < 1 || tuile_frames_total <= 0) return aventure_uv_sortie(_u, _v);
    if (array_length(tuile_frames) < 2 && tuile_anim_boucle) return aventure_uv_sortie(_u, _v);
    var _t = current_time;
    if (!tuile_anim_boucle) {
        _t = tuile_anim_temps;
        if (_t < 0) _t = 0;
        if (_t >= tuile_frames_total) _t = tuile_frames_total - 1;
    } else _t = (current_time + tuile_anim_decal) mod tuile_frames_total;
    if (tuile_uv_ok && _t >= tuile_uv_deb && _t < tuile_uv_fin) return aventure_uv_sortie(tuile_uv_u, tuile_uv_v);
    var _acc = 0;
    for (var i = 0; i < array_length(tuile_frames); i++) {
        var _ms = tuile_frames[i].ms;
        if (_ms < 1) _ms = 1;
        _u = tuile_frames[i].u;
        _v = tuile_frames[i].v;
        if (_t < _acc + _ms) {
            tuile_uv_deb = _acc;
            tuile_uv_fin = _acc + _ms;
            tuile_uv_u = _u;
            tuile_uv_v = _v;
            tuile_uv_ok = true;
            return aventure_uv_sortie(_u, _v);
        }
        _acc += _ms;
    }
    tuile_uv_deb = 0;
    tuile_uv_fin = max(1, tuile_frames_total);
    tuile_uv_u = _u;
    tuile_uv_v = _v;
    tuile_uv_ok = true;
    return aventure_uv_sortie(_u, _v);
}

function aventure_herbe_jouer(_tuile, _nom) {
    if (!instance_exists(_tuile)) return false;
    var _fr = _tuile.tuile_idle;
    var _tot = _tuile.tuile_idle_total;
    if (_nom == "pousser") {
        _fr = _tuile.tuile_pousser;
        _tot = _tuile.tuile_pousser_total;
    } else if (_nom == "agite") {
        _fr = _tuile.tuile_agite;
        _tot = _tuile.tuile_agite_total;
    }
    if (!is_array(_fr) || array_length(_fr) < 1 || _tot < 1) return false;
    _tuile.tuile_frames = _fr;
    _tuile.tuile_frames_total = _tot;
    _tuile.tuile_anim = _nom;
    _tuile.tuile_anim_boucle = (_nom != "pousser");
    _tuile.tuile_anim_debut = current_time;
    _tuile.tuile_anim_temps = 0;
    _tuile.tuile_uv_ok = false;
    return true;
}

function aventure_herbe_idle(_tuile) {
    if (!instance_exists(_tuile)) return;
    _tuile.tuile_issue = "";
    var _abrite = variable_instance_exists(_tuile, "tuile_herbe") && _tuile.tuile_herbe
        && aventure_herbe_a_creature(_tuile.tuile_bestiaire);
    if (_abrite && aventure_herbe_jouer(_tuile, "agite")) return;
    if (!aventure_herbe_jouer(_tuile, "idle")) {
        _tuile.tuile_frames = [];
        _tuile.tuile_frames_total = 0;
        _tuile.tuile_anim = "idle";
        _tuile.tuile_anim_boucle = true;
    }
}

function aventure_herbe_sous(_x, _y) {
    var _pieds = aventure_boite(_x, _y);
    var _best = noone;
    var _best_d = 1000000;
    with (obj_av_tuile) {
        if (!variable_instance_exists(id, "tuile_herbe") || !tuile_herbe) continue;
        var _r = x + tuile_dw;
        var _b = y + tuile_dh;
        if (_pieds.r <= x || _pieds.l >= _r || _pieds.b <= y || _pieds.t >= _b) continue;
        var _cx = x + tuile_dw * 0.5;
        var _cy = y + tuile_dh * 0.5;
        var _d = point_distance(_x, _y, _cx, _cy);
        var _bonus = (is_array(tuile_bestiaire) && array_length(tuile_bestiaire) > 0) ? 0 : 10000;
        if (_d + _bonus < _best_d) {
            _best_d = _d + _bonus;
            _best = id;
        }
    }
    return _best;
}

function aventure_herbe_retirer(_ctrl, _id) {
    if (!instance_exists(_ctrl) || !variable_instance_exists(_ctrl, "slot") || !is_array(_ctrl.slot.rencontres)) return;
    var _garde = [];
    var _src = _ctrl.slot.rencontres;
    for (var i = 0; i < array_length(_src); i++) {
        var _e = _src[i];
        if (!is_struct(_e)) continue;
        if (string(_e.id) == string(_id)) {
            var _c = aventure_corps_par_id(_id);
            if (_c != noone) instance_destroy(_c);
        } else array_push(_garde, _e);
    }
    _ctrl.slot.rencontres = _garde;
}

function aventure_herbe_purger(_ctrl) {
    if (!instance_exists(_ctrl) || !variable_instance_exists(_ctrl, "slot") || !is_array(_ctrl.slot.rencontres)) return;
    var _garde = [];
    var _src = _ctrl.slot.rencontres;
    for (var i = 0; i < array_length(_src); i++) {
        var _e = _src[i];
        if (is_struct(_e) && variable_struct_exists(_e, "herbe") && _e.herbe) {
            var _c = aventure_corps_par_id(_e.id);
            if (_c != noone) instance_destroy(_c);
        } else array_push(_garde, _e);
    }
    _ctrl.slot.rencontres = _garde;
    _ctrl.herbe_gel = false;
}

function aventure_rencontres_sans_herbe(_src) {
    var _g = [];
    if (!is_array(_src)) return _g;
    for (var i = 0; i < array_length(_src); i++) {
        var _e = _src[i];
        if (is_struct(_e) && variable_struct_exists(_e, "herbe") && _e.herbe) continue;
        array_push(_g, _e);
    }
    return _g;
}

function aventure_herbe_lancer(_ctrl, _tuile) {
    _ctrl.herbe_gel = false;
    if (!instance_exists(_tuile) || !instance_exists(_ctrl.joueur)) return;
    var _cid = aventure_herbe_tirer(_tuile.tuile_bestiaire);
    if (_cid == "") {
        aventure_herbe_idle(_tuile);
        return;
    }
    var _face = aventure_devant(_ctrl.joueur.av_x, _ctrl.joueur.av_y, _ctrl.dir_x, _ctrl.dir_y, 36);
    var _enc = {
        id: "enc_herbe_" + string(current_time) + "_" + string(irandom(999)),
        creature: _cid,
        x: _face.x,
        y: _face.y,
        herbe: true
    };
    array_push(_ctrl.slot.rencontres, _enc);
    aventure_spawn_corps(_face.x, _face.y, "rencontre", _cid, _enc.id, aventure_nom(_cid));
    aventure_debut_combat(_ctrl, _enc.id);
    if (!_ctrl.mise) aventure_herbe_retirer(_ctrl, _enc.id);
}

function aventure_herbe_a_creature(_liste) {
    if (!is_array(_liste)) return false;
    data_init();
    for (var i = 0; i < array_length(_liste); i++) {
        var _e = _liste[i];
        if (is_struct(_e) && variable_struct_exists(global.data_creatures, string(_e.id))) return true;
    }
    return false;
}

function aventure_herbe_signaler(_tuile) {
    if (!instance_exists(_tuile)) return;
    if (variable_instance_exists(_tuile, "tuile_signal") && _tuile.tuile_signal) return;
    _tuile.tuile_signal = true;
    var _liste = _tuile.tuile_bestiaire;
    if (!is_array(_liste) || array_length(_liste) == 0) {
        show_debug_message("[AVENTURE] Herbe sans creature : la tuile n'a pas de propriete creature, ou le tileset n'a pas ete lu");
        return;
    }
    if (aventure_herbe_a_creature(_liste)) return;
    var _ids = "";
    for (var i = 0; i < array_length(_liste); i++) {
        if (!is_struct(_liste[i])) continue;
        if (_ids != "") _ids += ", ";
        _ids += string(_liste[i].id);
    }
    show_debug_message("[AVENTURE] Herbe : creature inconnue « " + _ids + " » (absente de creatures.json)");
}

function aventure_herbe_entrer(_ctrl, _tuile) {
    var _rencontre = variable_instance_exists(_tuile, "tuile_herbe") && _tuile.tuile_herbe;
    if (_rencontre) aventure_herbe_signaler(_tuile);
    var _liste = _tuile.tuile_bestiaire;
    var _combat = _rencontre && aventure_herbe_a_creature(_liste) && random(1) < _tuile.tuile_chance;
    if (!_combat) {
        if (aventure_herbe_jouer(_tuile, "pousser")) _tuile.tuile_issue = "rien";
        return;
    }
    _tuile.tuile_issue = "combat";
    _ctrl.herbe_gel = true;
    if (aventure_herbe_jouer(_tuile, "pousser")) return;
    _ctrl.herbe_gel = false;
    aventure_herbe_lancer(_ctrl, _tuile);
}

/// @description Pieds dans une touffe du calque herbu. agite tourne déjà si une créature y habite.
function aventure_herbe_pas(_ctrl) {
    if (!instance_exists(_ctrl) || !instance_exists(_ctrl.joueur)) return;
    if (!variable_instance_exists(_ctrl, "herbe_gel")) _ctrl.herbe_gel = false;
    if (!variable_instance_exists(_ctrl, "herbe_inst")) _ctrl.herbe_inst = noone;
    if ((variable_instance_exists(_ctrl, "en_combat") && _ctrl.en_combat) || (variable_instance_exists(_ctrl, "mise") && _ctrl.mise)) return;
    var _sous = aventure_herbe_sous(_ctrl.joueur.av_x, _ctrl.joueur.av_y);
    var _cur = (instance_exists(_ctrl.herbe_inst)) ? _ctrl.herbe_inst : noone;
    if (_sous != _cur) {
        if (_cur != noone && instance_exists(_cur) && _cur.tuile_anim == "pousser") aventure_herbe_idle(_cur);
        _ctrl.herbe_inst = _sous;
        _ctrl.herbe_gel = false;
        if (_sous != noone) aventure_herbe_entrer(_ctrl, _sous);
        return;
    }
    if (_cur == noone || !instance_exists(_cur)) return;
    if (_cur.tuile_anim_boucle) return;
    var _temps = variable_instance_exists(_cur, "tuile_anim_temps") ? _cur.tuile_anim_temps : 0;
    if (_temps < _cur.tuile_frames_total) return;
    if (_cur.tuile_anim == "pousser") {
        _ctrl.herbe_gel = false;
        if (_cur.tuile_issue == "combat") aventure_herbe_lancer(_ctrl, _cur);
        else aventure_herbe_idle(_cur);
    }
}

function aventure_draw_ciel() {
    if (!variable_instance_exists(id, "pret") || !pret) return;
    if (variable_instance_exists(id, "en_combat") && en_combat) return;
    var _sol = aventure_soleil_etat();
    var _nuit = 1 - _sol.jour;
    var _x1 = -32;
    var _y1 = -32;
    var _x2 = room_width + 32;
    var _y2 = room_height + 32;
    if (view_enabled && view_camera[0] != -1) {
        var _cam = view_camera[0];
        _x1 = camera_get_view_x(_cam) - 48;
        _y1 = camera_get_view_y(_cam) - 48;
        _x2 = _x1 + camera_get_view_width(_cam) + 96;
        _y2 = _y1 + camera_get_view_height(_cam) + 96;
    }
    if (_sol.elev > 0 && _sol.elev < 0.42) {
        draw_set_alpha((0.42 - _sol.elev) * 0.5);
        draw_set_color(make_color_rgb(186, 92, 40));
        draw_rectangle(_x1, _y1, _x2, _y2, false);
    }
    if (_nuit > 0.02) {
        draw_set_alpha(_nuit * 0.7);
        draw_set_color(make_color_rgb(6, 10, 28));
        draw_rectangle(_x1, _y1, _x2, _y2, false);
    }
    draw_set_alpha(1);
    draw_set_color(c_white);
}

function aventure_clic(_x1, _y1, _x2, _y2) {
    if (!mouse_check_button_pressed(mb_left)) return false;
    return point_in_rectangle(device_mouse_x_to_gui(0), device_mouse_y_to_gui(0), _x1, _y1, _x2, _y2);
}

/// @description Recharge le TMX dès qu'il est enregistré : sol, solide et spawn.
function aventure_tiled_suivre() {
    if (variable_instance_exists(id, "room_mode") && room_mode) return;
    if (!variable_instance_exists(id, "tiled_horloge")) tiled_horloge = 0;
    tiled_horloge += 1;
    if (tiled_horloge < 20) return;
    tiled_horloge = 0;
    var _chemin = variable_instance_exists(id, "tiled_suivi") ? string(tiled_suivi) : "";
    if (_chemin == "") _chemin = tiled_chemin_aventure();
    if (_chemin == "") return;
    var _sig = tiled_fichier_signature(_chemin);
    if (_sig == "") return;
    var _ancien = variable_instance_exists(id, "tiled_sig") ? string(tiled_sig) : "";
    if (_sig == _ancien) return;
    var _carte = tiled_charger(_chemin);
    if (!is_struct(_carte) || !_carte.ok) return;
    if (variable_instance_exists(id, "tiled_map") && is_struct(tiled_map)) tiled_liberer(tiled_map);
    tiled_map = _carte;
    tiled_sig = _sig;
    tiled_suivi = _chemin;
    carte_w = _carte.largeur;
    carte_h = _carte.hauteur;
    room_width = carte_w;
    room_height = carte_h;
    with (obj_av_mur) instance_destroy();
    murs = _carte.collision ? _carte.murs : aventure_murs_depuis_data();
    murs_idx = aventure_murs_indexer(murs);
    for (var _mi = 0; _mi < array_length(murs); _mi++) aventure_spawn_mur(murs[_mi]);
    if (is_struct(_carte.joueur)) {
        var _nx = _carte.joueur.x;
        var _ny = _carte.joueur.y;
        var _deja = variable_instance_exists(id, "tiled_spawn_pose") && tiled_spawn_pose;
        if (!_deja || tiled_spawn_x != _nx || tiled_spawn_y != _ny) {
            tiled_spawn_x = _nx;
            tiled_spawn_y = _ny;
            tiled_spawn_pose = true;
            var _spot = aventure_chercher_libre(_nx, _ny, murs, []);
            if (!is_struct(_spot)) _spot = { x: _nx, y: _ny };
            if (variable_instance_exists(id, "joueur") && instance_exists(joueur)) {
                joueur.av_x = _spot.x;
                joueur.av_y = _spot.y;
                joueur.x = _spot.x;
                joueur.y = _spot.y;
            }
            if (variable_instance_exists(id, "slot") && is_struct(slot)) {
                slot.x = _spot.x;
                slot.y = _spot.y;
                slot.carte_tmx = _chemin;
            }
        }
    }
    if (variable_instance_exists(id, "joueur") && instance_exists(joueur)) {
        var _libre = aventure_chercher_libre(joueur.av_x, joueur.av_y, murs, []);
        if (is_struct(_libre)) {
            joueur.av_x = _libre.x;
            joueur.av_y = _libre.y;
            joueur.x = _libre.x;
            joueur.y = _libre.y;
            if (variable_instance_exists(id, "slot") && is_struct(slot)) {
                slot.x = _libre.x;
                slot.y = _libre.y;
            }
        }
    }
    show_debug_message("[TILED] Carte rechargée.");
}

function aventure_step() {
    if (!variable_instance_exists(id, "pret") || !pret) return;
    aventure_tiled_suivre();

    if (keyboard_check_pressed(vk_f9)) {
        aventure_aller_hub();
        return;
    }
    if (variable_instance_exists(id, "en_combat") && en_combat) return;
    data_reload_handle_input();
    global.jeu_souris_reste = 0;
    jeu_souris_tick();
    if (keyboard_check_pressed(vk_f3)) global.aventure_debug_col = !global.aventure_debug_col;
    if (!aventure_dialogue_actif()) global.game_paused = false;

    slot.x = joueur.av_x;
    slot.y = joueur.av_y;
    slot.dir_x = dir_x;
    slot.dir_y = dir_y;
    save_timer--;
    if (save_timer <= 0) {
        aventure_ecrire_saves();
        save_timer = 90;
    }

    if (aventure_dialogue_actif() || (variable_global_exists("game_paused") && global.game_paused && intro <= 0)) {
        if (pnj_surprise > 0) {
            pnj_surprise--;
            if (pnj_surprise <= 0) aventure_animer_corps(pnj, "idle", 0, 1);
        }
        aventure_hero_animer(joueur, "idle", dir_x, dir_y);
        return;
    }
    if (pnj_surprise > 0) {
        pnj_surprise--;
        if (pnj_surprise <= 0) aventure_animer_corps(pnj, "idle", 0, 1);
    }
    if (variable_instance_exists(id, "mise") && mise) return;

    if (keyboard_check_pressed(vk_escape)) {
        if (menu == "resume") menu = "equipe";
        else if (menu == "equipe" || menu == "registre" || menu == "dresseur") menu = "racine";
        else if (menu == "racine") menu = "";
        else if (soleil) soleil = false;
        else if (admin) admin = false;
        else {
            menu = "racine";
            menu_i = 0;
            admin = false;
            soleil = false;
        }
    }
    var _z = aventure_hud_zones();
    if (menu != "resume") {
        if (keyboard_check_pressed(ord("C"))) {
            menu = (menu == "equipe") ? "" : "equipe";
            admin = false;
            soleil = false;
        }
        if (keyboard_check_pressed(ord("R"))) {
            menu = (menu == "registre") ? "" : "registre";
            admin = false;
            soleil = false;
        }
        if (aventure_clic(_z.eq_btn.x1, _z.eq_btn.y1, _z.eq_btn.x2, _z.eq_btn.y2)) {
            menu = (menu == "equipe") ? "" : "equipe";
            admin = false;
            soleil = false;
        }
        if (aventure_clic(_z.dex_btn.x1, _z.dex_btn.y1, _z.dex_btn.x2, _z.dex_btn.y2)) {
            menu = (menu == "registre") ? "" : "registre";
            admin = false;
            soleil = false;
        }
    }
    if (menu != "") {
        aventure_menu_step(id);
        return;
    }

    if (keyboard_check_pressed(vk_tab)) {
        admin = !admin;
        if (admin) soleil = false;
    }

    if (aventure_clic(_z.admin_btn.x1, _z.admin_btn.y1, _z.admin_btn.x2, _z.admin_btn.y2)) {
        admin = !admin;
        if (admin) soleil = false;
    }
    if (aventure_clic(_z.col_btn.x1, _z.col_btn.y1, _z.col_btn.x2, _z.col_btn.y2)) {
        global.aventure_debug_col = !global.aventure_debug_col;
    }
    if (keyboard_check_pressed(vk_f2) || aventure_clic(_z.soleil_btn.x1, _z.soleil_btn.y1, _z.soleil_btn.x2, _z.soleil_btn.y2)) {
        soleil = !soleil;
        if (soleil) admin = false;
    }

    if (variable_global_exists("aventure_soleil_cycle") && global.aventure_soleil_cycle) {
        aventure_soleil_poser(global.aventure_soleil + 0.2);
    }

    admin_ids = aventure_catalog();
    if (admin_focus >= array_length(admin_ids)) admin_focus = max(0, array_length(admin_ids) - 1);

    var _mx = device_mouse_x_to_gui(0);
    var _my = device_mouse_y_to_gui(0);
    var _row_h = 76;
    var _top = _z.panel.y1 + 176;
    var _vis = max(1, floor((_z.panel.y2 - 28 - _top) / _row_h));
    var _reg_n = array_length(slot.equipe);
    var _max_hud = max(0, _reg_n - _vis);
    if (point_in_rectangle(_mx, _my, _z.panel.x1, _z.panel.y1, _z.panel.x2, _z.panel.y2)) {
        var _wh = mouse_wheel_down() - mouse_wheel_up();
        if (_wh != 0) hud_scroll = clamp(hud_scroll + _wh, 0, _max_hud);
    }
    if (hud_scroll > _max_hud) hud_scroll = _max_hud;
    if (hud_scroll < 0) hud_scroll = 0;

    if (soleil) {
        var _pan = _z.soleil_pan;
        var _cx = (_pan.x1 + _pan.x2) * 0.5;
        var _cy = _pan.y1 + 148;
        var _ray = 78;
        if (mouse_check_button(mb_left) && point_distance(_mx, _my, _cx, _cy) <= _ray + 14) {
            aventure_soleil_poser(point_direction(_cx, _cy, _mx, _my));
        }
        if (InputCheck(INPUT_VERB.LEFT)) aventure_soleil_poser(global.aventure_soleil - 1.6);
        if (InputCheck(INPUT_VERB.RIGHT)) aventure_soleil_poser(global.aventure_soleil + 1.6);
        if (aventure_clic(_pan.x1 + 16, _pan.y2 - 52, _pan.x2 - 16, _pan.y2 - 16)) {
            global.aventure_soleil_cycle = !global.aventure_soleil_cycle;
        }
        aventure_hero_animer(joueur, "idle", dir_x, dir_y);
        return;
    }

    if (admin) {
        if (!variable_instance_exists(id, "admin_niveau")) admin_niveau = aventure_niveau(slot);
        admin_niveau = clamp(floor(admin_niveau), progression_niveau_min(), progression_niveau_max());
        if (InputPressed(INPUT_VERB.LEFT)) admin_niveau = max(progression_niveau_min(), admin_niveau - 1);
        if (InputPressed(INPUT_VERB.RIGHT)) admin_niveau = min(progression_niveau_max(), admin_niveau + 1);
        var _ch = aventure_admin_chrome();
        if (aventure_clic(_ch.moins.x1, _ch.moins.y1, _ch.moins.x2, _ch.moins.y2)) {
            admin_niveau = max(progression_niveau_min(), admin_niveau - 1);
        }
        if (aventure_clic(_ch.plus.x1, _ch.plus.y1, _ch.plus.x2, _ch.plus.y2)) {
            admin_niveau = min(progression_niveau_max(), admin_niveau + 1);
        }
        var _na = array_length(admin_ids);
        if (InputPressed(INPUT_VERB.UP) && admin_focus > 0) admin_focus--;
        if (InputPressed(INPUT_VERB.DOWN) && admin_focus < _na - 1) admin_focus++;
        var _vis_a = 5;
        if (admin_focus < admin_scroll) admin_scroll = admin_focus;
        if (admin_focus >= admin_scroll + _vis_a) admin_scroll = admin_focus - _vis_a + 1;
        if (point_in_rectangle(_mx, _my, _z.catalog.x1, _z.catalog.y1, _z.catalog.x2, _z.catalog.y2)) {
            var _wa = mouse_wheel_down() - mouse_wheel_up();
            if (_wa != 0) admin_scroll = clamp(admin_scroll + _wa, 0, max(0, _na - _vis_a));
        }
        var _lignes = aventure_admin_lignes(id);
        for (var _li = 0; _li < array_length(_lignes); _li++) {
            var _ligne = _lignes[_li];
            if (aventure_clic(_ligne.x1, _ligne.y1, _ligne.x2, _ligne.y2)) {
                admin_focus = _ligne.idx;
                aventure_poser(id, _ligne.id);
            }
        }
        if (_na > 0 && aventure_clic(_ch.equipe.x1, _ch.equipe.y1, _ch.equipe.x2, _ch.equipe.y2)) {
            var _ajout = string(admin_ids[admin_focus]);
            var _ou_ad = aventure_ajouter_pris(slot, _ajout);
            if (_ou_ad == "equipe") data_toast(aventure_nom(_ajout) + " rejoint l'équipe");
            else if (_ou_ad == "boite") data_toast(aventure_nom(_ajout) + " rejoint la boîte");
            aventure_ecrire_saves();
        }
        if ((InputPressed(INPUT_VERB.ACCEPT) || InputPressed(INPUT_VERB.ACTION)) && _na > 0) {
            aventure_poser(id, admin_ids[admin_focus], admin_niveau);
        }
        aventure_hero_animer(joueur, "idle", dir_x, dir_y);
        return;
    }

    if (variable_instance_exists(id, "herbe_gel") && herbe_gel) {
        aventure_hero_animer(joueur, "idle", dir_x, dir_y);
        aventure_herbe_pas(id);
        return;
    }

    var _ix = InputCheck(INPUT_VERB.RIGHT) - InputCheck(INPUT_VERB.LEFT);
    var _iy = InputCheck(INPUT_VERB.DOWN) - InputCheck(INPUT_VERB.UP);
    var _v = aventure_normaliser(_ix, _iy, AVENTURE_VITESSE);
    if (point_distance(0, 0, _v.x, _v.y) > 0) {
        dir_x = _v.x;
        dir_y = _v.y;
    }
    var _obs = aventure_boites_obstacles(joueur);
    var _sols = murs;
    if (variable_instance_exists(id, "murs_idx") && is_struct(murs_idx)) {
        global.aventure_col_idx = murs_idx;
        _sols = [];
    }
    var _dep = aventure_avancer(joueur.av_x, joueur.av_y, _v.x, _v.y, _sols, _obs);
    global.aventure_col_idx = undefined;
    joueur.av_x = _dep.x;
    joueur.av_y = _dep.y;
    var _mode = (point_distance(0, 0, _v.x, _v.y) > 0) ? "run" : "idle";
    aventure_hero_animer(joueur, _mode, dir_x, dir_y);

    var _proche = point_distance(joueur.av_x, joueur.av_y, pnj.av_x, pnj.av_y) < 72;
    var _parle = InputPressed(INPUT_VERB.ACCEPT) || InputPressed(INPUT_VERB.ACTION) || keyboard_check_pressed(ord("E"));
    if (_proche && _parle) {
        aventure_parler(id);
        return;
    }

    if (string_pos("enc_", _dep.qui) == 1) {
        if (contact_id != _dep.qui) {
            contact_id = _dep.qui;
            aventure_debut_combat(id, _dep.qui);
        }
    } else {
        contact_id = "";
    }
    if (!mise) aventure_herbe_pas(id);
}

function aventure_fond_sprite() {
    var _nom = "spr_proto_room_floor";
    var _d = aventure_data();
    if (variable_struct_exists(_d, "carte") && is_struct(_d.carte) && variable_struct_exists(_d.carte, "fond")) {
        if (string(_d.carte.fond) != "") _nom = string(_d.carte.fond);
    }
    var _spr = asset_get_index(_nom);
    if (_spr == -1 || !sprite_exists(_spr)) _spr = asset_get_index("spr_proto_room_floor");
    return _spr;
}

/// @description Le sol défile avec la caméra. Le combat de test garde son fond fixe.
function aventure_draw_murs(_ctrl) {
    if (!variable_instance_exists(_ctrl, "murs") || !is_array(_ctrl.murs)) return;
    draw_set_alpha(0.35);
    draw_set_color(c_red);
    var _n = array_length(_ctrl.murs);
    for (var i = 0; i < _n; i++) {
        var _m = _ctrl.murs[i];
        if (!is_struct(_m)) continue;
        draw_rectangle(_m.l, _m.t, _m.r, _m.b, true);
    }
    draw_set_alpha(1);
    draw_set_color(c_white);
}

function aventure_draw_fond(_ctrl) {
    if (variable_instance_exists(_ctrl, "room_mode") && _ctrl.room_mode) {
        if (variable_global_exists("aventure_debug_col") && global.aventure_debug_col) aventure_draw_murs(_ctrl);
        return;
    }
    var _spr = _ctrl.fond_spr;
    var _vx = 0;
    var _vy = 0;
    var _vw = _ctrl.carte_w;
    var _vh = _ctrl.carte_h;
    if (view_enabled) {
        var _cam = view_camera[0];
        if (_cam != -1) {
            _vx = camera_get_view_x(_cam);
            _vy = camera_get_view_y(_cam);
            _vw = camera_get_view_width(_cam);
            _vh = camera_get_view_height(_cam);
        }
    }
    var _tiled = (variable_instance_exists(_ctrl, "tiled_map") && is_struct(_ctrl.tiled_map) && _ctrl.tiled_map.ok);
    if (_tiled) {
        draw_set_alpha(1);
        draw_set_color(make_color_rgb(28, 18, 16));
        draw_rectangle(0, 0, _ctrl.carte_w, _ctrl.carte_h, false);
        tiled_dessiner(_ctrl.tiled_map, _vx, _vy, _vw, _vh);
    } else if (!sprite_exists(_spr)) {
        draw_set_alpha(1);
        draw_set_color(make_color_rgb(46, 92, 58));
        draw_rectangle(0, 0, _ctrl.carte_w, _ctrl.carte_h, false);
        draw_set_color(c_white);
        return;
    } else {
        var _tw = sprite_get_width(_spr);
        var _th = sprite_get_height(_spr);
        if (_tw < 1) _tw = 768;
        if (_th < 1) _th = 768;
        var _x0 = floor((_vx - 8) / _tw) * _tw;
        var _y0 = floor((_vy - 8) / _th) * _th;
        var _x1 = _vx + _vw + _tw;
        var _y1 = _vy + _vh + _th;
        draw_set_alpha(1);
        for (var _x = _x0; _x < _x1; _x += _tw) {
            for (var _y = _y0; _y < _y1; _y += _th) {
                draw_sprite(_spr, 0, _x, _y);
            }
        }
    }
    if (instance_exists(_ctrl.joueur)) {
        var _lx = _ctrl.joueur.av_x;
        var _ly = _ctrl.joueur.av_y - 10;
        draw_set_alpha(0.10);
        draw_set_color(c_white);
        draw_circle(_lx, _ly, 150, false);
        draw_set_alpha(0.05);
        draw_circle(_lx, _ly, 260, false);
    }
    draw_set_alpha(1);
    draw_set_color(c_white);
}

function aventure_suite_libre(_x, _y, _murs, _pris) {
    var _b = aventure_boite(_x, _y);
    _b.l -= AVENTURE_SUITE_MARGE;
    _b.t -= AVENTURE_SUITE_MARGE;
    _b.r += AVENTURE_SUITE_MARGE;
    if (aventure_qui_bloque(_b, _murs, []) != "") return false;
    for (var i = 0; i < array_length(_pris); i++) {
        if (point_distance(_x, _y, _pris[i].x, _pris[i].y) < AVENTURE_SUITE_ECART) return false;
    }
    return true;
}

function aventure_suite_aise(_x, _y, _murs) {
    var _ok = 0;
    if (aventure_qui_bloque(aventure_boite(_x + 48, _y), _murs, []) == "") _ok++;
    if (aventure_qui_bloque(aventure_boite(_x - 48, _y), _murs, []) == "") _ok++;
    if (aventure_qui_bloque(aventure_boite(_x, _y + 48), _murs, []) == "") _ok++;
    if (aventure_qui_bloque(aventure_boite(_x, _y - 48), _murs, []) == "") _ok++;
    return _ok >= 2;
}

function aventure_suite_chercher(_ix, _iy, _murs, _pris) {
    if (aventure_suite_libre(_ix, _iy, _murs, _pris) && aventure_suite_aise(_ix, _iy, _murs)) {
        return { x: _ix, y: _iy };
    }
    var _fallback = undefined;
    var _fall_d = 1000000;
    var _r = 0;
    while (_r <= 240) {
        var _n = (_r == 0) ? 1 : 8;
        var _best = undefined;
        var _best_d = 1000000;
        for (var _k = 0; _k < _n; _k++) {
            var _ang = _k * 45;
            var _x = _ix + lengthdir_x(_r, _ang);
            var _y = _iy + lengthdir_y(_r, _ang);
            if (!aventure_suite_libre(_x, _y, _murs, _pris)) continue;
            var _d = point_distance(_x, _y, _ix, _iy);
            if (aventure_suite_aise(_x, _y, _murs)) {
                if (_d < _best_d) {
                    _best_d = _d;
                    _best = { x: _x, y: _y };
                }
            } else if (_d < _fall_d) {
                _fall_d = _d;
                _fallback = { x: _x, y: _y };
            }
        }
        if (_best != undefined) return _best;
        _r += AVENTURE_SUITE_PAS;
    }
    if (_fallback != undefined) return _fallback;
    return { x: _ix, y: _iy };
}

function aventure_suite_ideaux(_px, _py, _dx, _dy, _n) {
    var _len = point_distance(0, 0, _dx, _dy);
    if (_len < 0.01) {
        _dx = 0;
        _dy = 1;
        _len = 1;
    }
    var _bx = -_dx / _len;
    var _by = -_dy / _len;
    var _sx = -_by;
    var _sy = _bx;
    var _out = [];
    for (var i = 0; i < _n; i++) {
        var _col = 0;
        var _mod = i % 3;
        if (_mod == 1) _col = -1;
        else if (_mod == 2) _col = 1;
        var _row = floor(i / 3);
        var _back = 72 + _row * 64;
        var _lat = _col * 64;
        array_push(_out, {
            x: _px + _bx * _back + _sx * _lat,
            y: _py + _by * _back + _sy * _lat
        });
    }
    return _out;
}

function aventure_suite_placer(_px, _py, _dx, _dy, _n, _murs) {
    var _pris = [{ x: _px, y: _py }];
    var _ideaux = aventure_suite_ideaux(_px, _py, _dx, _dy, _n);
    var _out = [];
    for (var i = 0; i < _n; i++) {
        var _p = aventure_suite_chercher(_ideaux[i].x, _ideaux[i].y, _murs, _pris);
        array_push(_out, _p);
        array_push(_pris, _p);
    }
    return _out;
}

function aventure_suite_ids(_ctrl) {
    var _out = [];
    if (!variable_instance_exists(_ctrl, "slot")) return _out;
    aventure_slot_assurer(_ctrl.slot);
    var _eq = _ctrl.slot.equipe;
    for (var i = 0; i < array_length(_eq); i++) {
        var _id = string(_eq[i]);
        var _esp = aventure_espece_de(_ctrl.slot, _id);
        if (_esp == "" || !variable_struct_exists(global.data_creatures, _esp)) continue;
        if (aventure_hp(_ctrl.slot, _id).hp <= 0) continue;
        array_push(_out, _id);
    }
    return _out;
}

/// @description Les deux créatures du terrain. Le banc ne marche pas et ne se place pas.
function aventure_suite_terrain(_ctrl) {
    var _tous = aventure_suite_ids(_ctrl);
    var _out = [];
    var _n = min(2, array_length(_tous));
    for (var i = 0; i < _n; i++) array_push(_out, _tous[i]);
    return _out;
}

function aventure_suite_bloques(_ctrl) {
    var _a = [];
    var _m = _ctrl.murs;
    for (var i = 0; i < array_length(_m); i++) array_push(_a, _m[i]);
    with (obj_av_corps) {
        if (!variable_instance_exists(id, "av_kind")) continue;
        if (av_kind == "equipe" || av_kind == "joueur") continue;
        array_push(_a, aventure_boite(av_x, av_y));
    }
    return _a;
}

function aventure_suite_sync(_ctrl) {
    if (!instance_exists(_ctrl.joueur)) return [];
    var _ids = aventure_suite_terrain(_ctrl);
    with (obj_av_corps) {
        if (!variable_instance_exists(id, "av_kind") || av_kind != "equipe") continue;
        var _garde = false;
        for (var _k = 0; _k < array_length(_ids); _k++) {
            if (string(av_id) == "suite_" + string(_ids[_k])) _garde = true;
        }
        if (!_garde) instance_destroy();
    }
    for (var i = 0; i < array_length(_ids); i++) {
        var _sid = "suite_" + _ids[i];
        if (aventure_corps_par_id(_sid) != noone) continue;
        var _esp = aventure_espece_de(_ctrl.slot, _ids[i]);
        var _inst = aventure_spawn_corps(_ctrl.joueur.av_x, _ctrl.joueur.av_y, "equipe", _esp, _sid, "");
        _inst.suite_tx = _ctrl.joueur.av_x;
        _inst.suite_ty = _ctrl.joueur.av_y;
    }
    return _ids;
}

function aventure_suite_step(_ctrl) {
    if (!instance_exists(_ctrl) || !instance_exists(_ctrl.joueur)) return;
    if (variable_instance_exists(_ctrl, "mise") && _ctrl.mise) return;
    if (variable_instance_exists(_ctrl, "en_combat") && _ctrl.en_combat) return;
    var _ids = aventure_suite_sync(_ctrl);
    var _n = array_length(_ids);
    var _px = _ctrl.joueur.av_x;
    var _py = _ctrl.joueur.av_y;
    var _bouge = point_distance(_px, _py, _ctrl.suite_px, _ctrl.suite_py) > 0.5;
    var _idx = (variable_instance_exists(_ctrl, "murs_idx") && is_struct(_ctrl.murs_idx)) ? _ctrl.murs_idx : undefined;
    var _bloques = is_struct(_idx) ? aventure_suite_extras(_ctrl) : aventure_suite_bloques(_ctrl);
    if (is_struct(_idx)) global.aventure_col_idx = _idx;
    var _pts = aventure_suite_placer(_px, _py, _ctrl.dir_x, _ctrl.dir_y, _n, _bloques);
    var _mode = _bouge ? "run" : "idle";
    for (var j = 0; j < _n; j++) {
        var _c = aventure_corps_par_id("suite_" + _ids[j]);
        if (_c == noone) continue;
        var _dxs = _pts[j].x - _c.av_x;
        var _dys = _pts[j].y - _c.av_y;
        var _dists = point_distance(0, 0, _dxs, _dys);
        if (_dists > AVENTURE_SUITE_VIT) {
            _dxs = _dxs / _dists * AVENTURE_SUITE_VIT;
            _dys = _dys / _dists * AVENTURE_SUITE_VIT;
        }
        var _dep = aventure_avancer(_c.av_x, _c.av_y, _dxs, _dys, _bloques, []);
        _c.av_x = _dep.x;
        _c.av_y = _dep.y;
        aventure_animer_corps(_c, _mode, _ctrl.dir_x, _ctrl.dir_y);
    }
    global.aventure_col_idx = undefined;
    _ctrl.suite_px = _px;
    _ctrl.suite_py = _py;
}

function aventure_suite_extras(_ctrl) {
    var _a = [];
    with (obj_av_corps) {
        if (!variable_instance_exists(id, "av_kind")) continue;
        if (av_kind == "equipe" || av_kind == "joueur") continue;
        array_push(_a, aventure_boite(av_x, av_y));
    }
    return _a;
}

function aventure_suite_tests() {
    var _ok = 0;
    var _total = 4;
    var _vide = [];
    var _pts = aventure_suite_placer(400, 500, 0, 1, 3, _vide);
    var _espaces = array_length(_pts) == 3;
    var _pris = [{ x: 400, y: 500 }];
    for (var i = 0; i < array_length(_pts); i++) {
        if (point_distance(_pts[i].x, _pts[i].y, 400, 500) < AVENTURE_SUITE_ECART) _espaces = false;
        if (!aventure_suite_aise(_pts[i].x, _pts[i].y, _vide)) _espaces = false;
        for (var j = 0; j < array_length(_pris); j++) {
            if (i == 0 && j == 0) continue;
            if (j > 0 && point_distance(_pts[i].x, _pts[i].y, _pris[j].x, _pris[j].y) < AVENTURE_SUITE_ECART) _espaces = false;
        }
        array_push(_pris, _pts[i]);
    }
    if (abs(_pts[0].x - 400) > 0.01 || abs(_pts[0].y - 428) > 0.01) _espaces = false;
    if (abs(_pts[1].x - 336) > 0.01 || abs(_pts[2].x - 464) > 0.01) _espaces = false;
    if (_espaces) _ok++;

    var _six = aventure_suite_placer(400, 500, 0, 1, 6, _vide);
    var _six_ok = array_length(_six) == 6;
    for (var a = 0; a < array_length(_six); a++) {
        if (point_distance(_six[a].x, _six[a].y, 400, 500) < AVENTURE_SUITE_ECART) _six_ok = false;
        for (var b = 0; b < a; b++) {
            if (point_distance(_six[a].x, _six[a].y, _six[b].x, _six[b].y) < AVENTURE_SUITE_ECART) _six_ok = false;
        }
    }
    if (_six_ok) _ok++;

    var _mur = [{ l: 0, t: 390, r: 800, b: 450 }];
    var _coin = aventure_suite_placer(400, 500, 0, 1, 1, _mur);
    var _degage = array_length(_coin) == 1 && aventure_suite_libre(_coin[0].x, _coin[0].y, _mur, [{ x: 400, y: 500 }]);
    if (point_distance(_coin[0].x, _coin[0].y, 400, 500) < AVENTURE_SUITE_ECART) _degage = false;
    if (_degage) _ok++;

    var _dos = aventure_suite_ideaux(400, 500, 0, -1, 1);
    if (array_length(_dos) == 1 && _dos[0].y > 500) _ok++;
    return { ok: _ok, total: _total };
}

/// @description Le tour par tour de l'aventure se dessine sur la carte, pas dans la room noire.
function aventure_combat_sur_place() {
    if (room != aventure_room_cible()) return false;
    if (!variable_global_exists("aventure_sur_place") || !global.aventure_sur_place) return false;
    return variable_global_exists("aventure_grille") && is_struct(global.aventure_grille);
}

function aventure_combat_effacer_scene() {
    global.aventure_sur_place = false;
    if (variable_global_exists("combat_retour_room")) global.combat_retour_room = -1;
}

function aventure_grille_gui(_col, _slot, _gw, _gh) {
    return { x: combat_colonne_x(_col, _gw), y: combat_ligne_y(_slot, _gh) };
}

/// @description Vue de marche. Assez large pour voir la room, assez petite pour suivre le joueur.
function aventure_vue_suivi(_mw, _mh) {
    var _aspect = AVENTURE_VUE_W / AVENTURE_VUE_H;
    var _w = AVENTURE_VUE_W;
    var _h = AVENTURE_VUE_H;
    if (_mw < 1) _mw = _w;
    if (_mh < 1) _mh = _h;
    var _course = 200;
    var _maxw = _mw - _course;
    var _maxh = _mh - _course;
    if (_maxw < 64) _maxw = _mw * 0.7;
    if (_maxh < 64) _maxh = _mh * 0.7;
    if (_w > _maxw) {
        _w = _maxw;
        _h = _w / _aspect;
    }
    if (_h > _maxh) {
        _h = _maxh;
        _w = _h * _aspect;
    }
    if (_w > _mw) {
        _w = _mw * 0.7;
        _h = _w / _aspect;
    }
    if (_h > _mh) {
        _h = _mh * 0.7;
        _w = _h * _aspect;
    }
    return { w: max(32, floor(_w)), h: max(32, floor(_h)) };
}

/// @description Plus grand cadre 1366:768 qui tient dans la carte. Au-delà, la vue reste 1366×768.
function aventure_cadre_taille_pour(_mw, _mh) {
    var _aspect = AVENTURE_VUE_W / AVENTURE_VUE_H;
    var _w = AVENTURE_VUE_W;
    var _h = AVENTURE_VUE_H;
    if (_mw >= 1 && _w > _mw) {
        _w = _mw;
        _h = _w / _aspect;
    }
    if (_mh >= 1 && _h > _mh) {
        _h = _mh;
        _w = _h * _aspect;
    }
    return { w: _w, h: _h };
}

/// @description Ramène un rectangle de vue dans la room. La taille reste le zoom demandé.
function aventure_vue_dans_room(_vue) {
    var _w = _vue.w;
    var _h = _vue.h;
    var _mw = room_width;
    var _mh = room_height;
    if (_mw < 1) _mw = _w;
    if (_mh < 1) _mh = _h;
    if (_w > _mw) _w = _mw;
    if (_h > _mh) _h = _mh;
    var _x = _vue.x;
    var _y = _vue.y;
    if (_mw > _w) _x = clamp(_x, 0, _mw - _w);
    else _x = (_mw - _w) * 0.5;
    if (_mh > _h) _y = clamp(_y, 0, _mh - _h);
    else _y = (_mh - _h) * 0.5;
    return { x: _x, y: _y, w: _w, h: _h };
}

/// @description cam_x / cam_y du HUD qui gardent la vue zoomée sur les tuiles de la room.
function aventure_cam_gui_bornes(_base, _zoom) {
    var _z = _zoom;
    if (_z < 0.05) _z = 0.05;
    var _gw = max(1, display_get_gui_width());
    var _gh = max(1, display_get_gui_height());
    var _vw = _base.w / _z;
    var _vh = _base.h / _z;
    var _mw = room_width;
    var _mh = room_height;
    if (_mw < 1) _mw = _base.w;
    if (_mh < 1) _mh = _base.h;
    var _min_left = 0;
    var _max_left = _mw - _vw;
    var _min_top = 0;
    var _max_top = _mh - _vh;
    if (_max_left < _min_left) {
        _min_left = (_mw - _vw) * 0.5;
        _max_left = _min_left;
    }
    if (_max_top < _min_top) {
        _min_top = (_mh - _vh) * 0.5;
        _max_top = _min_top;
    }
    var _sx = _gw / max(_base.w, 1);
    var _sy = _gh / max(_base.h, 1);
    var _ax = _gw / (2 * _z);
    var _ay = _gh / (2 * _z);
    var _minx = (_min_left - _base.x) * _sx + _ax;
    var _maxx = (_max_left - _base.x) * _sx + _ax;
    var _miny = (_min_top - _base.y) * _sy + _ay;
    var _maxy = (_max_top - _base.y) * _sy + _ay;
    return {
        minx: min(_minx, _maxx),
        maxx: max(_minx, _maxx),
        miny: min(_miny, _maxy),
        maxy: max(_miny, _maxy)
    };
}

/// @description Coin du plan large (zoom 1). La vue zoomée ne remplace pas ce cadre.
function aventure_cadre_coin(_ctrl) {
    if (!instance_exists(_ctrl) || !variable_instance_exists(_ctrl, "vue_w") || _ctrl.vue_w < 1) {
        return { x: 0, y: 0, w: AVENTURE_VUE_W, h: AVENTURE_VUE_H };
    }
    return {
        x: _ctrl.vue_cx - _ctrl.vue_w * 0.5,
        y: _ctrl.vue_cy - _ctrl.vue_h * 0.5,
        w: _ctrl.vue_w,
        h: _ctrl.vue_h
    };
}

/// @description Colonnes [haut, bas, dresseur]. Tout le camp partage la colonne du milieu.
function aventure_cases_camp(_haut, _bas, _dresseur, _cote) {
    if (_cote == "joueur") return [1, 1, 1];
    return [4, 4, 4];
}

/// @description Plan large identique au 1vs1, centré sur le terrain. _w/_h par défaut : 1366×768.
function aventure_cadre_1v1(_cx, _cy, _w = AVENTURE_VUE_W, _h = AVENTURE_VUE_H) {
    return {
        x: _cx - _w * 0.5,
        y: _cy - _h * 0.5,
        w: _w,
        h: _h,
        cx: _cx,
        cy: _cy
    };
}

/// @description Le zoom 1 montre le terrain comme un combat de test, pas un cadrage serré du groupe.
function aventure_cadre_mesurer(_ctrl) {
    var _cx = 0;
    var _cy = 0;
    var _w = AVENTURE_VUE_W;
    var _h = AVENTURE_VUE_H;
    if (is_struct(_ctrl.grille)) {
        _cx = _ctrl.grille.cx;
        _cy = _ctrl.grille.cy;
        if (variable_struct_exists(_ctrl.grille, "vue_w") && _ctrl.grille.vue_w > 0) {
            _w = _ctrl.grille.vue_w;
            _h = _ctrl.grille.vue_h;
        }
    }
    var _v = aventure_cadre_1v1(_cx, _cy, _w, _h);
    _ctrl.vue_w = _v.w;
    _ctrl.vue_h = _v.h;
    _ctrl.vue_cx = _v.cx;
    _ctrl.vue_cy = _v.cy;
}

/// @description Case du 1vs1, en pixels de la room. Joueur à gauche, ennemi à droite, quelle que soit l'approche.
function aventure_grille_cellule(_cx, _cy, _dx, _dy, _col, _slot, _w = AVENTURE_VUE_W, _h = AVENTURE_VUE_H) {
    var _along = combat_colonne_x(_col, _w) - _w * 0.5;
    var _lat = combat_ligne_y(_slot, _h) - _h * 0.5;
    return { x: _cx + _along, y: _cy + _lat };
}

function aventure_grille_cellules(_cx, _cy, _dx, _dy, _w = AVENTURE_VUE_W, _h = AVENTURE_VUE_H) {
    var _cell = [];
    for (var _col = 0; _col < 6; _col++) {
        for (var _slot = 0; _slot < 3; _slot++) {
            array_push(_cell, aventure_grille_cellule(_cx, _cy, _dx, _dy, _col, _slot, _w, _h));
        }
    }
    return _cell;
}

/// @description Le terrain de combat tient dans la room. Les cases gardent les mêmes fractions d'écran.
function aventure_grille_tenir_room(_g) {
    if (!is_struct(_g)) return _g;
    var _t = aventure_cadre_taille_pour(room_width, room_height);
    var _cx = _g.cx;
    var _cy = _g.cy;
    if (room_width > _t.w) _cx = clamp(_cx, _t.w * 0.5, room_width - _t.w * 0.5);
    else _cx = room_width * 0.5;
    if (room_height > _t.h) _cy = clamp(_cy, _t.h * 0.5, room_height - _t.h * 0.5);
    else _cy = room_height * 0.5;
    _g.cx = _cx;
    _g.cy = _cy;
    _g.vue_w = _t.w;
    _g.vue_h = _t.h;
    _g.cell = aventure_grille_cellules(_cx, _cy, _g.dx, _g.dy, _t.w, _t.h);
    return _g;
}

function aventure_grille_score(_cell, _occ, _murs) {
    var _pris = [];
    var _s = 0;
    for (var i = 0; i < array_length(_occ); i++) {
        var _o = _occ[i];
        var _p = _cell[_o.col * 3 + _o.slot];
        var _libre = aventure_suite_libre(_p.x, _p.y, _murs, _pris) && aventure_suite_aise(_p.x, _p.y, _murs);
        var _vers = (_o.col <= 2) ? _o.col + 1 : _o.col - 1;
        var _avant = true;
        if (_vers >= 0 && _vers <= 5) {
            var _np = _cell[_vers * 3 + _o.slot];
            if (aventure_qui_bloque(aventure_boite(_np.x, _np.y), _murs, []) != "") _avant = false;
        }
        if (_libre && _avant) _s++;
        array_push(_pris, _p);
    }
    return _s;
}

function aventure_grille_chercher(_px, _py, _ex, _ey, _occ, _murs) {
    var _dx = _ex - _px;
    var _dy = _ey - _py;
    var _cx0 = (_px + _ex) * 0.5;
    var _cy0 = (_py + _ey) * 0.5;
    var _besoin = array_length(_occ);
    var _best = undefined;
    var _best_s = -1;
    var _r = 0;
    while (_r <= 240) {
        var _n = (_r == 0) ? 1 : 8;
        for (var _k = 0; _k < _n; _k++) {
            var _ang = _k * 45;
            var _cx = _cx0 + lengthdir_x(_r, _ang);
            var _cy = _cy0 + lengthdir_y(_r, _ang);
            var _cell = aventure_grille_cellules(_cx, _cy, _dx, _dy);
            var _s = aventure_grille_score(_cell, _occ, _murs);
            if (_s > _best_s) {
                _best_s = _s;
                _best = { cell: _cell, cx: _cx, cy: _cy, dx: _dx, dy: _dy, score: _s };
            }
            if (_s >= _besoin) return _best;
        }
        _r += AVENTURE_SUITE_PAS;
    }
    return _best;
}

function aventure_mise_preparer(_ctrl) {
    var _enc = aventure_corps_par_id(_ctrl.intro_id);
    if (_enc == noone || !instance_exists(_ctrl.joueur)) return false;
    var _ids = aventure_suite_terrain(_ctrl);
    if (array_length(_ids) == 0) {
        data_toast("Aucune créature de l'équipe ne peut combattre");
        return false;
    }
    var _haut = array_length(_ids) >= 1;
    var _bas = array_length(_ids) >= 2;
    var _cj = aventure_cases_camp(_haut, _bas, true, "joueur");
    var _ce = aventure_cases_camp(true, false, false, "ennemi");
    var _occ = [];
    if (_haut) array_push(_occ, { col: _cj[0], slot: 0 });
    if (_bas) array_push(_occ, { col: _cj[1], slot: 2 });
    array_push(_occ, { col: _cj[2], slot: 1 });
    array_push(_occ, { col: _ce[0], slot: 0 });
    var _g = aventure_grille_chercher(_ctrl.joueur.av_x, _ctrl.joueur.av_y, _enc.av_x, _enc.av_y, _occ, _ctrl.murs);
    if (!is_struct(_g)) return false;
    if (variable_instance_exists(_ctrl, "room_mode") && _ctrl.room_mode) _g = aventure_grille_tenir_room(_g);
    _g.joueur = _cj;
    _g.ennemi = _ce;
    _ctrl.grille = _g;
    var _cibles = [];
    if (_haut) {
        var _s0 = aventure_corps_par_id("suite_" + _ids[0]);
        if (_s0 != noone) array_push(_cibles, { inst: _s0, x: _g.cell[_cj[0] * 3 + 0].x, y: _g.cell[_cj[0] * 3 + 0].y, col: _cj[0], slot: 0, sauvage: false });
    }
    if (_bas) {
        var _s1 = aventure_corps_par_id("suite_" + _ids[1]);
        if (_s1 != noone) array_push(_cibles, { inst: _s1, x: _g.cell[_cj[1] * 3 + 2].x, y: _g.cell[_cj[1] * 3 + 2].y, col: _cj[1], slot: 2, sauvage: false });
    }
    array_push(_cibles, {
        inst: _ctrl.joueur,
        x: _g.cell[_cj[2] * 3 + 1].x,
        y: _g.cell[_cj[2] * 3 + 1].y,
        col: _cj[2],
        slot: 1,
        sauvage: false
    });
    array_push(_cibles, {
        inst: _enc,
        x: _g.cell[_ce[0] * 3 + 0].x,
        y: _g.cell[_ce[0] * 3 + 0].y,
        col: _ce[0],
        slot: 0,
        sauvage: true
    });
    _ctrl.mise_cibles = _cibles;
    return true;
}

function aventure_mise_step(_ctrl) {
    if (!instance_exists(_ctrl) || _ctrl.en_combat) return;
    if (!variable_instance_exists(_ctrl, "mise_cibles")) return;
    var _tous = true;
    var _fx = 1;
    var _fy = 0;
    if (is_struct(_ctrl.grille)) {
        _fx = _ctrl.grille.dx;
        _fy = _ctrl.grille.dy;
    }
    for (var i = 0; i < array_length(_ctrl.mise_cibles); i++) {
        var _c = _ctrl.mise_cibles[i];
        if (!instance_exists(_c.inst)) continue;
        var _dx = _c.x - _c.inst.av_x;
        var _dy = _c.y - _c.inst.av_y;
        var _d = point_distance(0, 0, _dx, _dy);
        var _mode = "idle";
        var _ax = _fx;
        var _ay = _fy;
        if (_c.sauvage) {
            _ax = -_fx;
            _ay = -_fy;
        }
        if (_d > 2) {
            var _pas = min(_d, AVENTURE_MISE_VIT);
            var _dep = aventure_avancer(_c.inst.av_x, _c.inst.av_y, _dx / _d * _pas, _dy / _d * _pas, _ctrl.murs, []);
            _c.inst.av_x = _dep.x;
            _c.inst.av_y = _dep.y;
            _mode = "run";
            _ax = _c.x - _c.inst.av_x;
            _ay = _c.y - _c.inst.av_y;
        }
        if (_c.inst == _ctrl.joueur) aventure_hero_animer(_c.inst, _mode, _ax, _ay);
        else aventure_animer_corps(_c.inst, _mode, _ax, _ay);
        if (point_distance(_c.inst.av_x, _c.inst.av_y, _c.x, _c.y) > 2) _tous = false;
    }
    _ctrl.mise_temps++;
    // Le terrain a la largeur d'un 1vs1 : laisser le temps de marcher jusqu'à la case.
    if (!_tous && _ctrl.mise_temps < 360) return;
    aventure_lancer_rencontre(_ctrl);
}

function aventure_ecran_hud(_gx, _gy, _cx, _cy, _zoom, _gw, _gh) {
    if (_zoom <= 1.01) return { x: _gx, y: _gy };
    return {
        x: (_gx - _cx) * _zoom + _gw * 0.5,
        y: (_gy - _cy) * _zoom + _gh * 0.5
    };
}

function aventure_ecran_monde(_wx, _wy, _base, _cx, _cy, _zoom, _gw, _gh) {
    var _vx = _base.x;
    var _vy = _base.y;
    var _vw = _base.w;
    var _vh = _base.h;
    if (_zoom > 1.01) {
        var _z = _zoom;
        if (_z < 0.05) _z = 0.05;
        _vw = _base.w / _z;
        _vh = _base.h / _z;
        _vx = _base.x + (_cx - _gw / (2 * _z)) * _base.w / _gw;
        _vy = _base.y + (_cy - _gh / (2 * _z)) * _base.h / _gh;
    }
    return { x: (_wx - _vx) / _vw * _gw, y: (_wy - _vy) / _vh * _gh };
}

/// @description Chaque case et chaque zoom tombent sur le même point d'écran qu'en 1vs1.
function aventure_placements_comme_1v1() {
    var _cx = 1000;
    var _cy = 2000;
    var _dirs = [[120, 0], [0, 140], [-40, 90]];
    var _tailles = [[1366, 768], [1920, 1080], [1280, 720]];
    var _zooms = [1, 1.12, 1.16, 1.32, 1.38, 1.55, 1.88, 2.15];
    for (var _d = 0; _d < array_length(_dirs); _d++) {
        var _cell = aventure_grille_cellules(_cx, _cy, _dirs[_d][0], _dirs[_d][1]);
        if (_cell[1 * 3 + 1].x >= _cell[4 * 3 + 1].x) return false;
        if (_cell[1 * 3 + 0].y >= _cell[1 * 3 + 2].y) return false;
        var _base = aventure_cadre_1v1(_cx, _cy);
        for (var _t = 0; _t < array_length(_tailles); _t++) {
            var _gw = _tailles[_t][0];
            var _gh = _tailles[_t][1];
            for (var _col = 0; _col < 6; _col++) {
                for (var _slot = 0; _slot < 3; _slot++) {
                    var _p = _cell[_col * 3 + _slot];
                    var _gx = combat_colonne_x(_col, _gw);
                    var _gy = combat_ligne_y(_slot, _gh);
                    var _sx = (_p.x - _base.x) / _base.w * _gw;
                    var _sy = (_p.y - _base.y) / _base.h * _gh;
                    if (abs(_sx - _gx) > 0.05 || abs(_sy - _gy) > 0.05) return false;
                    for (var _z = 0; _z < array_length(_zooms); _z++) {
                        var _zoom = _zooms[_z];
                        var _camx = _gx;
                        var _camy = _gy - 8;
                        var _biais = _gw * 0.10 / max(_zoom, 1);
                        if (_col <= 2) _camx -= _biais;
                        else _camx += _biais;
                        var _hud = aventure_ecran_hud(_gx, _gy, _camx, _camy, _zoom, _gw, _gh);
                        var _monde = aventure_ecran_monde(_p.x, _p.y, _base, _camx, _camy, _zoom, _gw, _gh);
                        if (abs(_hud.x - _monde.x) > 0.05 || abs(_hud.y - _monde.y) > 0.05) return false;
                    }
                }
            }
        }
    }
    return true;
}

function aventure_mise_tests() {
    var _ok = 0;
    var _total = 4;
    var _cj = aventure_cases_camp(true, true, true, "joueur");
    var _ce = aventure_cases_camp(true, false, false, "ennemi");
    if (_cj[0] == 1 && _cj[1] == 1 && _cj[2] == 1 && _ce[0] == 4 && _ce[1] == 4 && _ce[2] == 4) _ok++;
    var _occ = [
        { col: 1, slot: 0 },
        { col: 1, slot: 2 },
        { col: 1, slot: 1 },
        { col: 4, slot: 0 }
    ];
    var _vide = [];
    var _g = aventure_grille_chercher(800, 1000, 1200, 1000, _occ, _vide);
    if (is_struct(_g) && _g.score == 4) _ok++;
    var _mur = [{ l: 560, t: 760, r: 810, b: 1260 }];
    var _g2 = aventure_grille_chercher(800, 1000, 1200, 1000, _occ, _mur);
    if (is_struct(_g2) && _g2.score == 4 && (abs(_g2.cx - 1000) > 1 || abs(_g2.cy - 1000) > 1)) _ok++;
    if (aventure_placements_comme_1v1()) _ok++;
    return { ok: _ok, total: _total };
}

function aventure_reprendre_apres_combat() {
    var _ctrl = instance_find(obj_aventure, 0);
    var _rid = "";
    if (variable_global_exists("aventure_rencontre_id")) _rid = string(global.aventure_rencontre_id);
    if (instance_exists(_ctrl)) {
        aventure_appliquer_resultat(_ctrl);
        var _encore = false;
        if (variable_instance_exists(_ctrl, "slot") && is_array(_ctrl.slot.rencontres)) {
            var _src = _ctrl.slot.rencontres;
            for (var i = 0; i < array_length(_src); i++) {
                if (string(_src[i].id) == _rid) {
                    _encore = true;
                    var _corps_pos = aventure_corps_par_id(_rid);
                    if (_corps_pos != noone) {
                        _src[i].x = _corps_pos.av_x;
                        _src[i].y = _corps_pos.av_y;
                    }
                }
            }
        }
        var _corps = aventure_corps_par_id(_rid);
        if (!_encore && _corps != noone) instance_destroy(_corps);
        with (obj_av_corps) visible = true;
        if (instance_exists(_ctrl.joueur)) {
            _ctrl.joueur.visible = true;
            _ctrl.slot.x = _ctrl.joueur.av_x;
            _ctrl.slot.y = _ctrl.joueur.av_y;
            _ctrl.slot.dir_x = _ctrl.dir_x;
            _ctrl.slot.dir_y = _ctrl.dir_y;
        }
        _ctrl.en_combat = false;
        _ctrl.mise = false;
        _ctrl.contact_id = "";
        _ctrl.herbe_gel = false;
        if (instance_exists(_ctrl.joueur)) {
            _ctrl.herbe_inst = aventure_herbe_sous(_ctrl.joueur.av_x, _ctrl.joueur.av_y);
            if (instance_exists(_ctrl.herbe_inst)) aventure_herbe_idle(_ctrl.herbe_inst);
        }
        _ctrl.suite_px = -100000;
        _ctrl.suite_py = -100000;
        aventure_ecrire_saves();
    }
    aventure_restaurer_equipe();
    aventure_combat_effacer_scene();
    global.game_paused = false;
    jeu_souris_relacher();
    with (obj_menu_capacites) instance_destroy();
    with (obj_menu_creatures) instance_destroy();
    with (obj_menu_deplacement) instance_destroy();
    with (obj_menu_resume) instance_destroy();
    with (obj_menu_ciblage) instance_destroy();
    with (obj_menu_avertissement) instance_destroy();
    with (obj_menu_actions_creature) instance_destroy();
    with (bouton_parent) instance_destroy();
    with (obj_creature_moov) instance_destroy();
    with (obj_creature) instance_destroy();
    with (obj_dresseur) instance_destroy();
    with (obj_combat) instance_destroy();
    with (obj_turnBasedController) instance_destroy();
}

function aventure_draw_marques() {
    var _cadre = (variable_instance_exists(id, "mise") && mise) || (variable_instance_exists(id, "en_combat") && en_combat);
    if (!_cadre || !variable_instance_exists(id, "grille") || !is_struct(grille) || !is_array(grille.cell)) return;
    draw_set_alpha(0.45);
    draw_set_color(make_color_rgb(232, 206, 120));
    var _cols = [1, 4];
    for (var _ci = 0; _ci < 2; _ci++) {
        for (var _slot = 0; _slot < 3; _slot++) {
            var _p = grille.cell[_cols[_ci] * 3 + _slot];
            if (!is_struct(_p)) continue;
            draw_ellipse(_p.x - 26, _p.y - 10, _p.x + 26, _p.y + 10, true);
        }
    }
    draw_set_alpha(1);
    draw_set_color(c_white);
}

/// @description Sprites de combat dans la room, sur le sol. Le texte et le menu restent en HUD.
function aventure_combat_draw_monde() {
    if (!aventure_combat_sur_place() || !instance_exists(obj_combat)) return;
    var _gw = max(1, display_get_gui_width());
    var _gh = max(1, display_get_gui_height());
    // Échelle du plan large : la vue zoomée agrandit déjà les sprites.
    var _coin = aventure_cadre_coin(instance_find(obj_aventure, 0));
    var _sx = _coin.w / _gw;
    var _sy = _coin.h / _gh;
    var _acteurs = get_tous_acteurs();
    for (var i = 0; i < array_length(_acteurs); i++) {
        var _a = _acteurs[i].acteur;
        if (!instance_exists(_a) || !sprite_exists(_a.sprite_index)) continue;
        var _cell = aventure_grille_monde(_acteurs[i].case_, _acteurs[i].slot);
        var _ox = 0;
        var _oy = 0;
        if (variable_instance_exists(_a, "x_offset")) _ox = _a.x_offset;
        if (variable_instance_exists(_a, "y_offset")) _oy = _a.y_offset;
        if (variable_instance_exists(_a, "vfx_shake") && _a.vfx_shake > 0) {
            _ox += random_range(-_a.vfx_shake, _a.vfx_shake);
            _oy += random_range(-_a.vfx_shake, _a.vfx_shake);
        }
        var _x = _cell.x + _ox * _sx;
        var _y = _cell.y + _oy * _sy;
        draw_set_alpha(0.28);
        draw_set_color(c_black);
        draw_ellipse(_x - 18, _y - 6, _x + 18, _y + 4, false);
        draw_set_alpha(1);
        var _evo = progression_evo_echelle(_a);
        draw_sprite_ext(_a.sprite_index, _a.image_index, _x, _y, _a.image_xscale * _sx * _evo, _a.image_yscale * _sy * _evo, _a.image_angle, c_white, _a.image_alpha);
        progression_evo_dessiner(_a, _x, _y);
    }
    draw_set_alpha(1);
    draw_set_color(c_white);
}

function aventure_grille_monde(_col, _slot) {
    var _g = global.aventure_grille;
    var _i = _col * 3 + _slot;
    if (is_array(_g.cell) && _i >= 0 && _i < array_length(_g.cell) && is_struct(_g.cell[_i])) return _g.cell[_i];
    return { x: _g.cx, y: _g.cy };
}

function aventure_draw_sol() {
    if (!variable_instance_exists(id, "pret") || !pret) return;
    aventure_camera_poser(id);
    aventure_draw_fond(id);
    aventure_draw_marques();
}

function aventure_draw_gui() {
    if (!variable_instance_exists(id, "pret") || !pret) return;
    if (variable_instance_exists(id, "en_combat") && en_combat) return;
    var _z = aventure_hud_zones();
    var _p = _z.panel;
    draw_set_font(fnt_base);
    draw_set_alpha(0.92);
    draw_set_color(make_color_rgb(14, 20, 28));
    draw_rectangle(_p.x1, _p.y1, _p.x2, _p.y2, false);
    draw_set_alpha(1);
    draw_set_color(make_color_rgb(212, 168, 72));
    draw_rectangle(_p.x1, _p.y1, _p.x2, _p.y2, true);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(make_color_rgb(236, 208, 120));
    draw_text(_p.x1 + 12, _p.y1 + 8, "Équipe");
    draw_set_color(make_color_rgb(160, 170, 188));
    var _emp = "Emplacement " + string(global.aventure_slot + 1) + "  ·  boîte " + string(array_length(slot.boite));
    draw_text(_p.x1 + 12, _p.y1 + 28, _emp);

    debug_menu_draw_button(_z.eq_btn.x1, _z.eq_btn.y1, _z.eq_btn.x2, _z.eq_btn.y2, "Équipe", menu == "equipe", true);
    debug_menu_draw_button(_z.dex_btn.x1, _z.dex_btn.y1, _z.dex_btn.x2, _z.dex_btn.y2, "Registre", menu == "registre", true);
    var _admin_on = admin;
    debug_menu_draw_button(_z.admin_btn.x1, _z.admin_btn.y1, _z.admin_btn.x2, _z.admin_btn.y2, _admin_on ? "Fermer" : "Admin", _admin_on, true);
    var _col_on = variable_global_exists("aventure_debug_col") && global.aventure_debug_col;
    debug_menu_draw_button(_z.col_btn.x1, _z.col_btn.y1, _z.col_btn.x2, _z.col_btn.y2, "Collisions", _col_on, true);
    var _sol = aventure_soleil_etat();
    debug_menu_draw_button(_z.soleil_btn.x1, _z.soleil_btn.y1, _z.soleil_btn.x2, _z.soleil_btn.y2, "Soleil", soleil, true);

    draw_set_color(make_color_rgb(236, 208, 120));
    draw_text(_p.x1 + 12, _p.y1 + 132, "Dresseur  " + aventure_dresseur_nom(aventure_dresseur_id(slot)));
    var _niv_h = aventure_niveau(slot);
    var _xp_h = aventure_xp(slot);
    var _courbe_h = aventure_courbe(slot);
    draw_set_color(make_color_rgb(160, 176, 198));
    if (_niv_h >= progression_niveau_max()) {
        draw_text(_p.x1 + 12, _p.y1 + 152, debug_menu_clip_text("Nv." + string(_niv_h) + "   XP max", 290));
    } else {
        var _cout_h = max(1, progression_xp_cout(_niv_h, _courbe_h));
        draw_text(_p.x1 + 12, _p.y1 + 152, debug_menu_clip_text("Nv." + string(_niv_h) + "   XP " + string(_xp_h) + "/" + string(_cout_h), 290));
    }
    var _row_h = 76;
    var _top = _p.y1 + 176;
    var _vis = max(1, floor((_p.y2 - 28 - _top) / _row_h));
    var _reg = slot.equipe;
    var _n = array_length(_reg);
    if (_n == 0) {
        draw_set_color(make_color_rgb(160, 170, 188));
        draw_text(_p.x1 + 12, _top, "Équipe vide. Ouvre la boîte avec C.");
    }
    for (var i = 0; i < _vis; i++) {
        var _idx = hud_scroll + i;
        if (_idx >= _n) break;
        var _id = string(_reg[_idx]);
        var _esp_h = aventure_espece_de(slot, _id);
        var _y = _top + i * _row_h;
        var _hp = aventure_hp(slot, _id);
        var _ratio = clamp(_hp.hp / max(1, _hp.max), 0, 1);
        if (_idx < 2) {
            draw_set_alpha(0.35);
            draw_set_color(make_color_rgb(80, 64, 24));
            draw_rectangle(_p.x1 + 8, _y, _p.x2 - 8, _y + _row_h - 8, false);
            draw_set_alpha(1);
        }
        draw_set_color(c_white);
        var _titre = string(_idx + 1) + "  " + aventure_nom(_esp_h);
        _titre += "  Nv." + string(aventure_niveau(slot));
        if (_idx < 2) _titre += "  · terrain";
        else _titre += "  · banc";
        draw_text(_p.x1 + 12, _y + 2, debug_menu_clip_text(_titre, 250));
        draw_set_color(make_color_rgb(40, 48, 60));
        draw_rectangle(_p.x1 + 12, _y + 22, _p.x1 + 200, _y + 32, false);
        if (_ratio > 0.5) draw_set_color(make_color_rgb(72, 180, 96));
        else if (_ratio > 0.25) draw_set_color(make_color_rgb(220, 180, 60));
        else draw_set_color(make_color_rgb(200, 70, 60));
        draw_rectangle(_p.x1 + 12, _y + 22, _p.x1 + 12 + 188 * _ratio, _y + 32, false);
        draw_set_color(c_white);
        draw_text(_p.x1 + 206, _y + 16, string(_hp.hp) + "/" + string(_hp.max));
        var _calc_h = undefined;
        if (_esp_h != "" && variable_struct_exists(global.data_creatures, _esp_h)) {
            _calc_h = progression_fiche_calcul(global.data_creatures[$ _esp_h], _esp_h, aventure_gen_individu(slot, _id));
        }
        draw_set_color(make_color_rgb(186, 196, 214));
        if (is_struct(_calc_h)) {
            var _sh = _calc_h.stats;
            var _l1 = "ATQ " + string(_sh.attaque) + "   DEF " + string(_sh.defense) + "   VIT " + string(_sh.vitesse);
            var _l2 = "ASP " + string(_sh.attaque_spe) + "   DSP " + string(_sh.defense_spe);
            draw_text(_p.x1 + 12, _y + 36, _l1);
            draw_text(_p.x1 + 12, _y + 52, _l2);
        }
    }

    draw_set_color((col_ok == col_total) ? make_color_rgb(120, 200, 140) : make_color_rgb(220, 90, 80));
    draw_text(_p.x1 + 12, _p.y2 - 22, "Tests " + string(col_ok) + "/" + string(col_total));

    if (admin) {
        var _c = _z.catalog;
        draw_set_alpha(0.94);
        draw_set_color(make_color_rgb(14, 20, 28));
        draw_rectangle(_c.x1, _c.y1, _c.x2, _c.y2, false);
        draw_set_alpha(1);
        draw_set_color(make_color_rgb(212, 168, 72));
        draw_rectangle(_c.x1, _c.y1, _c.x2, _c.y2, true);
        draw_set_color(c_white);
        draw_text(_c.x1 + 12, _c.y1 + 10, "Admin — Entrée la pose en face, Équipe l'ajoute");
        var _ch = aventure_admin_chrome();
        if (!variable_instance_exists(id, "admin_niveau")) admin_niveau = aventure_niveau(slot);
        debug_menu_draw_button(_ch.moins.x1, _ch.moins.y1, _ch.moins.x2, _ch.moins.y2, "−", false, true);
        draw_set_color(make_color_rgb(236, 208, 120));
        draw_text(_ch.moins.x2 + 8, _ch.moins.y1 + 6, "Nv." + string(admin_niveau));
        debug_menu_draw_button(_ch.plus.x1, _ch.plus.y1, _ch.plus.x2, _ch.plus.y2, "+", false, true);
        debug_menu_draw_button(_ch.equipe.x1, _ch.equipe.y1, _ch.equipe.x2, _ch.equipe.y2, "Équipe", false, true);
        var _lignes = aventure_admin_lignes(id);
        for (var _li = 0; _li < array_length(_lignes); _li++) {
            var _ligne = _lignes[_li];
            var _on = (_ligne.idx == admin_focus);
            draw_set_color(_on ? make_color_rgb(55, 85, 140) : make_color_rgb(28, 36, 52));
            draw_rectangle(_ligne.x1, _ligne.y1, _ligne.x2, _ligne.y2, false);
            draw_set_color(c_white);
            draw_set_valign(fa_middle);
            draw_text(_ligne.x1 + 8, (_ligne.y1 + _ligne.y2) * 0.5, aventure_nom(_ligne.id));
            draw_set_valign(fa_top);
        }
    }

    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(make_color_rgb(190, 200, 220));
    draw_text(16, 12, "ZQSD · Espace guide · Échap menu · C équipe · R registre · Tab admin · ← → niveau · F2 soleil · F9 hub");
    if (soleil) {
        var _pan = _z.soleil_pan;
        var _cx = (_pan.x1 + _pan.x2) * 0.5;
        var _cy = _pan.y1 + 148;
        var _ray = 78;
        draw_set_alpha(0.94);
        draw_set_color(make_color_rgb(14, 20, 28));
        draw_rectangle(_pan.x1, _pan.y1, _pan.x2, _pan.y2, false);
        draw_set_alpha(1);
        draw_set_color(make_color_rgb(212, 168, 72));
        draw_rectangle(_pan.x1, _pan.y1, _pan.x2, _pan.y2, true);
        draw_set_color(c_white);
        draw_text(_pan.x1 + 12, _pan.y1 + 10, "Soleil — tour sur 360°");
        draw_set_color(make_color_rgb(28, 36, 52));
        draw_circle(_cx, _cy, _ray, false);
        draw_set_color(make_color_rgb(212, 168, 72));
        draw_circle(_cx, _cy, _ray, true);
        draw_circle(_cx, _cy, 3, false);
        var _mx = _cx + lengthdir_x(_ray - 10, _sol.ang);
        var _my = _cy + lengthdir_y(_ray - 10, _sol.ang);
        draw_line(_cx, _cy, _mx, _my);
        draw_set_color(make_color_rgb(255, 214, 120));
        draw_circle(_mx, _my, 7, false);
        draw_set_halign(fa_center);
        draw_set_color(c_white);
        draw_text(_cx, _pan.y1 + 28, aventure_soleil_nom(_sol.elev) + "  " + string(floor(_sol.ang)) + "°");
        draw_set_halign(fa_left);
        var _cyc_on = variable_global_exists("aventure_soleil_cycle") && global.aventure_soleil_cycle;
        debug_menu_draw_button(_pan.x1 + 16, _pan.y2 - 52, _pan.x2 - 16, _pan.y2 - 16, _cyc_on ? "Cycle en cours" : "Lancer le cycle", _cyc_on, true);
    }
    draw_set_color(c_white);
    aventure_menu_draw(id);
    data_toast_draw();
}
