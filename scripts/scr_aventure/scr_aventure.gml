// ============================================================
// scr_aventure — Test aventure (vue de haut, Pokédex, équipe, caméra)
// voir docs/18-aventure.md
// carte.room : room GameMaker éditée à la main. Le sol est celui de la room.
// Boîte des pieds : 28×18 (AVENTURE_BOX_HW 14, AVENTURE_BOX_H 18).
// Les chiffres des tests sont les mêmes que tools/test_menu_combat.py.
// ============================================================

#macro AVENTURE_BOX_HW 14
#macro AVENTURE_BOX_H 18
#macro AVENTURE_VITESSE 2.75
#macro AVENTURE_VUE_W 1366
#macro AVENTURE_VUE_H 768
#macro AVENTURE_CAM_AHEAD 56
#macro AVENTURE_HERO_SCALE 2
#macro AVENTURE_SUITE_ECART 56
#macro AVENTURE_SUITE_MARGE 12
#macro AVENTURE_SUITE_PAS 16
#macro AVENTURE_SUITE_VIT 4.5
#macro AVENTURE_MISE_VIT 4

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
            }
        }
    }
    if (!is_array(global.aventure_saves.slots)) global.aventure_saves.slots = [0, 0];
    while (array_length(global.aventure_saves.slots) < 2) array_push(global.aventure_saves.slots, 0);
    global.aventure_saves_ok = true;
}

function aventure_ecrire_saves() {
    if (!variable_global_exists("aventure_saves") || !is_struct(global.aventure_saves)) return;
    var _json = json_stringify(global.aventure_saves);
    var _b = buffer_create(1, buffer_grow, 1);
    buffer_write(_b, buffer_text, _json);
    buffer_save(_b, aventure_chemin());
    buffer_delete(_b);
}

function aventure_slot_neuf() {
    data_init();
    var _ids = aventure_registre_ids();
    var _copie = [];
    var _eq = [];
    var _box = [];
    var _hp = {};
    var _max = aventure_equipe_max();
    for (var i = 0; i < array_length(_ids); i++) {
        var _id = _ids[i];
        array_push(_copie, _id);
        if (array_length(_eq) < _max) array_push(_eq, _id);
        else array_push(_box, _id);
        var _st = global.data_creatures[$ _id].stats;
        _hp[$ _id] = variable_struct_exists(_st, "hp") ? _st.hp : 1;
    }
    var _d = aventure_data();
    var _x = 180;
    var _y = 560;
    if (variable_struct_exists(_d, "joueur") && is_struct(_d.joueur)) {
        if (variable_struct_exists(_d.joueur, "x")) _x = _d.joueur.x;
        if (variable_struct_exists(_d.joueur, "y")) _y = _d.joueur.y;
    }
    return {
        x: _x,
        y: _y,
        dir_x: 0,
        dir_y: 1,
        registre: _copie,
        pokedex: _copie,
        pris: _copie,
        equipe: _eq,
        boite: _box,
        hp: _hp,
        rencontres: [],
        savoir: {},
        dresseur: aventure_dresseur_defaut()
    };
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
        _noms += aventure_nom(_reg[i]);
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

function aventure_qui_bloque(_boite, _murs, _acteurs) {
    var _i;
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

/// @description Murs de la room : obj_colision, et calques solide / collision / murs.
function aventure_murs_depuis_room() {
    var _murs = [];
    var _vu = {};
    with (obj_colision) {
        _vu[$ string(id)] = true;
        array_push(_murs, aventure_boite_inst(id));
    }
    var _layers = layer_get_all();
    for (var i = 0; i < array_length(_layers); i++) {
        var _lid = _layers[i];
        if (!tiled_est_collision(layer_get_name(_lid))) continue;
        var _tm = layer_tilemap_get_id(_lid);
        if (_tm != -1) aventure_murs_tilemap(_tm, _murs);
        var _els = layer_get_all_elements(_lid);
        for (var e = 0; e < array_length(_els); e++) {
            if (layer_get_element_type(_els[e]) != layerelementtype_sprite) continue;
            array_push(_murs, aventure_boite_element(_els[e]));
        }
    }
    with (all) {
        var _prend = layer != -1;
        if (object_index == obj_aventure || object_index == obj_av_corps || object_index == obj_av_mur || object_index == obj_av_spawn) _prend = false;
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

function aventure_hp(_slot, _id) {
    var _max = 1;
    var _sid = string(_id);
    if (variable_struct_exists(global.data_creatures, _sid)) {
        var _st = global.data_creatures[$ _sid].stats;
        if (is_struct(_st) && variable_struct_exists(_st, "hp")) _max = _st.hp;
    }
    var _hp = _max;
    if (is_struct(_slot) && variable_struct_exists(_slot, "hp") && is_struct(_slot.hp) && variable_struct_exists(_slot.hp, _sid)) {
        _hp = _slot.hp[$ _sid];
    }
    return { hp: _hp, max: _max };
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

function aventure_slot_assurer(_slot) {
    if (!is_struct(_slot)) return;
    if (!variable_struct_exists(_slot, "savoir") || !is_struct(_slot.savoir)) _slot.savoir = {};
    if (!variable_struct_exists(_slot, "dresseur") || !variable_struct_exists(global.data_dresseurs, string(_slot.dresseur))) {
        _slot.dresseur = aventure_dresseur_defaut();
    }
    if (!variable_struct_exists(_slot, "hp") || !is_struct(_slot.hp)) _slot.hp = {};
    if (!variable_struct_exists(_slot, "rencontres") || !is_array(_slot.rencontres)) _slot.rencontres = [];
    var _a_equipe = variable_struct_exists(_slot, "equipe") && is_array(_slot.equipe);
    var _max = aventure_equipe_max();
    if (!_a_equipe) {
        var _legacy = [];
        if (variable_struct_exists(_slot, "registre")) _legacy = aventure_ids_propres(_slot.registre);
        if (array_length(_legacy) == 0 && variable_struct_exists(_slot, "pokedex")) {
            _legacy = aventure_ids_propres(_slot.pokedex);
        }
        var _eq = [];
        var _box = [];
        for (var i = 0; i < array_length(_legacy); i++) {
            if (array_length(_eq) < _max) array_push(_eq, _legacy[i]);
            else array_push(_box, _legacy[i]);
        }
        _slot.equipe = _eq;
        _slot.boite = _box;
        _slot.pokedex = _legacy;
        _slot.pris = _legacy;
        return;
    }
    var _eq2 = aventure_ids_propres(_slot.equipe);
    var _trop = [];
    while (array_length(_eq2) > _max) {
        var _dernier = array_length(_eq2) - 1;
        array_push(_trop, _eq2[_dernier]);
        array_delete(_eq2, _dernier, 1);
    }
    var _box2 = [];
    for (var t = array_length(_trop) - 1; t >= 0; t--) array_push(_box2, _trop[t]);
    var _src_box = variable_struct_exists(_slot, "boite") ? aventure_ids_propres(_slot.boite) : [];
    for (var b = 0; b < array_length(_src_box); b++) {
        if (!aventure_contient(_eq2, _src_box[b])) array_push(_box2, _src_box[b]);
    }
    _slot.equipe = _eq2;
    _slot.boite = _box2;
    var _dex = [];
    if (variable_struct_exists(_slot, "pokedex")) _dex = aventure_ids_propres(_slot.pokedex);
    if (array_length(_dex) == 0) {
        for (var e = 0; e < array_length(_eq2); e++) array_push(_dex, _eq2[e]);
        for (var f = 0; f < array_length(_box2); f++) {
            if (!aventure_contient(_dex, _box2[f])) array_push(_dex, _box2[f]);
        }
    }
    _slot.pokedex = _dex;
    if (!variable_struct_exists(_slot, "pris") || !is_array(_slot.pris)) {
        var _pris = [];
        for (var p = 0; p < array_length(_eq2); p++) array_push(_pris, _eq2[p]);
        for (var q = 0; q < array_length(_box2); q++) {
            if (!aventure_contient(_pris, _box2[q])) array_push(_pris, _box2[q]);
        }
        _slot.pris = _pris;
    } else {
        _slot.pris = aventure_ids_propres(_slot.pris);
    }
}

function aventure_ajouter_vu(_slot, _id) {
    var _sid = string(_id);
    if (_sid == "" || !variable_struct_exists(global.data_creatures, _sid)) return;
    aventure_slot_assurer(_slot);
    if (!aventure_contient(_slot.pokedex, _sid)) array_push(_slot.pokedex, _sid);
}

function aventure_ajouter_pris(_slot, _id) {
    var _sid = string(_id);
    if (_sid == "" || !variable_struct_exists(global.data_creatures, _sid)) return "";
    aventure_ajouter_vu(_slot, _sid);
    if (aventure_contient(_slot.equipe, _sid) || aventure_contient(_slot.boite, _sid)) return "deja";
    if (!aventure_contient(_slot.pris, _sid)) array_push(_slot.pris, _sid);
    var _st = global.data_creatures[$ _sid].stats;
    _slot.hp[$ _sid] = (is_struct(_st) && variable_struct_exists(_st, "hp")) ? _st.hp : 1;
    if (array_length(_slot.equipe) < aventure_equipe_max()) {
        array_push(_slot.equipe, _sid);
        return "equipe";
    }
    array_push(_slot.boite, _sid);
    return "boite";
}

function aventure_deplacer(_slot, _depuis, _idx) {
    aventure_slot_assurer(_slot);
    var _src = (_depuis == "boite") ? _slot.boite : _slot.equipe;
    if (_idx < 0 || _idx >= array_length(_src)) return;
    var _id = string(_src[_idx]);
    if (_depuis == "equipe") {
        _slot.equipe = aventure_retirer_id(_slot.equipe, _id);
        if (!aventure_contient(_slot.boite, _id)) array_push(_slot.boite, _id);
    } else {
        if (array_length(_slot.equipe) >= aventure_equipe_max()) {
            data_toast("L'équipe est pleine (" + string(aventure_equipe_max()) + ")");
            return;
        }
        _slot.boite = aventure_retirer_id(_slot.boite, _id);
        if (!aventure_contient(_slot.equipe, _id)) array_push(_slot.equipe, _id);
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
    _inst.depth = -_inst.av_y;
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

function aventure_appliquer_resultat(_ctrl) {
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
        var _ou = aventure_ajouter_pris(_ctrl.slot, _cid);
        if (_ou == "equipe") data_toast(aventure_nom(_cid) + " rejoint l'équipe");
        else if (_ou == "boite") data_toast(aventure_nom(_cid) + " rejoint la boîte");
        else if (_ou == "deja") data_toast(aventure_nom(_cid) + " est déjà dans la collection");
    }
    if (_res == "victoire" || _res == "capture") {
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
    _inst.depth = -_inst.av_y;
}

function aventure_hero_animer(_inst, _mode, _dx, _dy) {
    if (!instance_exists(_inst)) return;
    var _suf = "d";
    var _flip = false;
    var _ax = abs(_dx);
    var _ay = abs(_dy);
    if (_mode == "attack") {
        _suf = "d";
        _flip = (_dx < 0);
    } else if (_ax > _ay * 0.85) {
        _suf = (_dy < -0.2) ? "us" : "ds";
        _flip = (_dx < 0);
    } else if (_dy < 0) {
        _suf = "u";
    }
    var _nom = "spr_c_adv_iddle_" + _suf;
    if (_mode == "run") _nom = "spr_c_adv_walk_" + _suf;
    else if (_mode == "attack") _nom = "spr_c_adv_attack1_d";
    var _spr = asset_get_index(_nom);
    if (_spr == -1) _spr = asset_get_index("spr_c_adv_iddle_d");
    var _prev = _inst.sprite_index;
    if (_spr != -1) _inst.sprite_index = _spr;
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
    if (_cadre && variable_instance_exists(_ctrl, "grille") && is_struct(_ctrl.grille)) {
        aventure_cadre_mesurer(_ctrl);
        // Le plan large reste les deux colonnes du milieu. Le zoom de combat (le même que rapide et libre)
        // resserre cette vue : le sol et les sprites suivent cam_zoom.
        var _vue = combat_cam_vue_monde(aventure_cadre_coin(_ctrl));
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
    var _tx = _ctrl.joueur.av_x + _ctrl.cam_lx * AVENTURE_CAM_AHEAD;
    var _ty = _ctrl.joueur.av_y + _ctrl.cam_ly * AVENTURE_CAM_AHEAD;
    var _b = aventure_camera_borner(_tx, _ty, AVENTURE_VUE_W, AVENTURE_VUE_H, _ctrl.carte_w, _ctrl.carte_h);
    if (_snap || !variable_instance_exists(_ctrl, "cam_pret") || !_ctrl.cam_pret) {
        _ctrl.cam_x = _b.x;
        _ctrl.cam_y = _b.y;
        _ctrl.cam_pret = true;
    } else {
        var _dt = delta_time / 1000000;
        if (_dt < 0) _dt = 0;
        if (_dt > 0.05) _dt = 0.05;
        var _t = 1 - exp(-10 * _dt);
        _ctrl.cam_x = lerp(_ctrl.cam_x, _b.x, _t);
        _ctrl.cam_y = lerp(_ctrl.cam_y, _b.y, _t);
    }
}

/// @description Branche la vue 0 sur notre caméra et pose le coin.
/// La taille de marche n'est posée qu'une fois : la rappeler à chaque image fige le défilement.
/// En mise en place, la vue cadre le milieu du groupe. En combat, combat_cam_vue_monde la zoome.
function aventure_camera_poser(_ctrl) {
    if (!instance_exists(_ctrl) || !variable_instance_exists(_ctrl, "cam_x")) return;
    view_enabled = true;
    view_visible[0] = true;
    var _vw = AVENTURE_VUE_W;
    var _vh = AVENTURE_VUE_H;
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
        view_xport[0] = 0;
        view_yport[0] = 0;
        view_wport[0] = AVENTURE_VUE_W;
        view_hport[0] = AVENTURE_VUE_H;
        view_wview[0] = AVENTURE_VUE_W;
        view_hview[0] = AVENTURE_VUE_H;
    }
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
    var _x1 = 48;
    var _x2 = _gw - 360;
    var _y1 = 64;
    var _y2 = _gh - 36;
    var _mid = (_x1 + _x2) * 0.5;
    return {
        x1: _x1, y1: _y1, x2: _x2, y2: _y2, mid: _mid, row: 36, vis: 8, y0: _y1 + 52,
        eq: { x1: _x1 + 16, x2: _mid - 10 },
        box: { x1: _mid + 10, x2: _x2 - 16 }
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
    if (variable_struct_exists(_c, "stats") && is_struct(_c.stats)) {
        var _st = _c.stats;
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

function aventure_menu_step(_ctrl) {
    if (_ctrl.menu == "") return;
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
        var _dl = aventure_colonne_lignes(_ids, _ctrl.dr_scroll, _rg.liste.x1, _rg.y0, _rg.x2 - 16, _rg.vis, _rg.row);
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
        var _depuis = (_ctrl.eq_col == 1) ? "boite" : "equipe";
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
        _depuis = (_ctrl.eq_col == 1) ? "boite" : "equipe";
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
                aventure_deplacer(_ctrl.slot, _depuis, _lignes[i].idx);
            }
        }
        var _lignes_b = aventure_colonne_lignes(_autre_ids, _autre_scroll, _autre.x1, _g.y0, _autre.x2, _g.vis, _g.row);
        for (var j = 0; j < array_length(_lignes_b); j++) {
            if (aventure_clic(_lignes_b[j].x1, _lignes_b[j].y1, _lignes_b[j].x2, _lignes_b[j].y2)) {
                _ctrl.eq_col = (_autre_nom == "boite") ? 1 : 0;
                _ctrl.eq_i = _lignes_b[j].idx;
                aventure_deplacer(_ctrl.slot, _autre_nom, _lignes_b[j].idx);
            }
        }
        if ((InputPressed(INPUT_VERB.ACCEPT) || InputPressed(INPUT_VERB.ACTION)) && _n > 0) {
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

function aventure_menu_draw(_ctrl) {
    if (_ctrl.menu == "") return;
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
        var _ddl = aventure_colonne_lignes(_dids, _ctrl.dr_scroll, _rd.liste.x1, _rd.y0, _rd.x2 - 16, _rd.vis, _rd.row);
        for (var di = 0; di < array_length(_ddl); di++) {
            var _seldr = (_ddl[di].idx == _ctrl.dr_i);
            var _choisi = (string(_ddl[di].id) == aventure_dresseur_id(_ctrl.slot));
            draw_set_color(_seldr ? make_color_rgb(55, 85, 140) : make_color_rgb(28, 36, 52));
            draw_rectangle(_ddl[di].x1, _ddl[di].y1, _ddl[di].x2, _ddl[di].y2, false);
            draw_set_color(_choisi ? make_color_rgb(236, 208, 120) : c_white);
            var _marque_d = _choisi ? "  · en jeu" : "";
            draw_text(_ddl[di].x1 + 8, _ddl[di].y1 + 6, aventure_dresseur_nom(_ddl[di].id) + _marque_d);
        }
        return;
    }
    if (_ctrl.menu == "equipe") {
        var _g = aventure_equipe_geom();
        draw_set_color(make_color_rgb(14, 20, 28));
        draw_rectangle(_g.x1, _g.y1, _g.x2, _g.y2, false);
        draw_set_color(make_color_rgb(212, 168, 72));
        draw_rectangle(_g.x1, _g.y1, _g.x2, _g.y2, true);
        draw_set_color(c_white);
        draw_text(_g.x1 + 16, _g.y1 + 12, "Équipe  " + string(array_length(_ctrl.slot.equipe)) + "/" + string(aventure_equipe_max()) + "   ·   dresseur " + aventure_dresseur_nom(aventure_dresseur_id(_ctrl.slot)));
        draw_text(_g.mid + 10, _g.y1 + 12, "Boîte  " + string(array_length(_ctrl.slot.boite)));
        draw_set_color(make_color_rgb(160, 170, 188));
        draw_text(_g.x1 + 16, _g.y2 - 26, "Les deux premiers sont sur le terrain, avec le dresseur. Échap menu");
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
                draw_set_color(c_white);
                var _etiquette = aventure_nom(_lignes[i].id);
                if (c == 0 && _lignes[i].idx < 2) _etiquette += "  · terrain";
                else if (c == 0) _etiquette += "  · banc";
                draw_text(_lignes[i].x1 + 8, _lignes[i].y1 + 6, _etiquette);
            }
        }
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

    var _lead = (array_length(slot.equipe) > 0) ? string(slot.equipe[0]) : "";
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
    hud_scroll = 0;
    intro = 0;
    intro_id = "";
    contact_id = "";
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
    depth = 10000;
    pret = true;
    global.game_paused = false;
    global.jeu_souris_reste = 0;
    aventure_camera_init(id);
}

function aventure_poser(_ctrl, _creature_id) {
    var _cid = string(_creature_id);
    if (_cid == "" || !variable_struct_exists(global.data_creatures, _cid)) return;
    var _face = aventure_devant(_ctrl.joueur.av_x, _ctrl.joueur.av_y, _ctrl.dir_x, _ctrl.dir_y, 64);
    var _obs = aventure_boites_obstacles(noone);
    var _spot = aventure_chercher_libre(_face.x, _face.y, _ctrl.murs, _obs);
    if (_spot == undefined) {
        data_toast("Pas de place libre devant toi");
        return;
    }
    var _enc = {
        id: "enc_" + string(current_time) + "_" + string(irandom(9999)),
        creature: _cid,
        x: _spot.x,
        y: _spot.y
    };
    array_push(_ctrl.slot.rencontres, _enc);
    aventure_spawn_corps(_spot.x, _spot.y, "rencontre", _cid, _enc.id, aventure_nom(_cid));
    aventure_ecrire_saves();
    data_toast(aventure_nom(_cid) + " est sur la carte");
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
    aventure_slot_assurer(_ctrl.slot);
    for (var j = 0; j < array_length(_ctrl.slot.equipe); j++) {
        var _rid = string(_ctrl.slot.equipe[j]);
        var _hp = aventure_hp(_ctrl.slot, _rid);
        if (_hp.hp > 0 && variable_struct_exists(global.data_creatures, _rid)) array_push(_eq, _rid);
    }
    if (array_length(_eq) == 0) {
        data_toast("Aucune créature de l'équipe ne peut combattre");
        _ctrl.intro = 0;
        _ctrl.mise = false;
        aventure_hero_animer(_ctrl.joueur, "idle", _ctrl.dir_x, _ctrl.dir_y);
        return;
    }
    aventure_ajouter_vu(_ctrl.slot, _enc.creature);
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
        catalog: { x1: 16, y1: _gh - 292, x2: _x1 - 12, y2: _gh - 16 }
    };
}

function aventure_admin_lignes(_ctrl) {
    var _z = aventure_hud_zones();
    var _ids = _ctrl.admin_ids;
    var _n = array_length(_ids);
    var _vis = 6;
    var _row = 36;
    var _x1 = _z.catalog.x1 + 12;
    var _x2 = _z.catalog.x2 - 12;
    var _y = _z.catalog.y1 + 40;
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
        if (menu == "equipe" || menu == "registre" || menu == "dresseur") menu = "racine";
        else if (menu == "racine") menu = "";
        else if (admin) admin = false;
        else {
            menu = "racine";
            menu_i = 0;
            admin = false;
        }
    }
    if (keyboard_check_pressed(ord("C"))) {
        menu = (menu == "equipe") ? "" : "equipe";
        admin = false;
    }
    if (keyboard_check_pressed(ord("R"))) {
        menu = (menu == "registre") ? "" : "registre";
        admin = false;
    }

    var _z = aventure_hud_zones();
    if (aventure_clic(_z.eq_btn.x1, _z.eq_btn.y1, _z.eq_btn.x2, _z.eq_btn.y2)) {
        menu = (menu == "equipe") ? "" : "equipe";
        admin = false;
    }
    if (aventure_clic(_z.dex_btn.x1, _z.dex_btn.y1, _z.dex_btn.x2, _z.dex_btn.y2)) {
        menu = (menu == "registre") ? "" : "registre";
        admin = false;
    }
    if (menu != "") {
        aventure_menu_step(id);
        return;
    }

    if (keyboard_check_pressed(vk_tab)) admin = !admin;

    if (aventure_clic(_z.admin_btn.x1, _z.admin_btn.y1, _z.admin_btn.x2, _z.admin_btn.y2)) admin = !admin;
    if (aventure_clic(_z.col_btn.x1, _z.col_btn.y1, _z.col_btn.x2, _z.col_btn.y2)) {
        global.aventure_debug_col = !global.aventure_debug_col;
    }

    admin_ids = aventure_catalog();
    if (admin_focus >= array_length(admin_ids)) admin_focus = max(0, array_length(admin_ids) - 1);

    var _mx = device_mouse_x_to_gui(0);
    var _my = device_mouse_y_to_gui(0);
    var _row_h = 76;
    var _top = _z.panel.y1 + 148;
    var _vis = max(1, floor((_z.panel.y2 - 28 - _top) / _row_h));
    var _reg_n = array_length(slot.equipe);
    var _max_hud = max(0, _reg_n - _vis);
    if (point_in_rectangle(_mx, _my, _z.panel.x1, _z.panel.y1, _z.panel.x2, _z.panel.y2)) {
        var _wh = mouse_wheel_down() - mouse_wheel_up();
        if (_wh != 0) hud_scroll = clamp(hud_scroll + _wh, 0, _max_hud);
    }
    if (hud_scroll > _max_hud) hud_scroll = _max_hud;
    if (hud_scroll < 0) hud_scroll = 0;

    if (admin) {
        var _na = array_length(admin_ids);
        if (InputPressed(INPUT_VERB.UP) && admin_focus > 0) admin_focus--;
        if (InputPressed(INPUT_VERB.DOWN) && admin_focus < _na - 1) admin_focus++;
        var _vis_a = 6;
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
        if ((InputPressed(INPUT_VERB.ACCEPT) || InputPressed(INPUT_VERB.ACTION)) && _na > 0) {
            aventure_poser(id, admin_ids[admin_focus]);
        }
        aventure_hero_animer(joueur, "idle", dir_x, dir_y);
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
    var _dep = aventure_avancer(joueur.av_x, joueur.av_y, _v.x, _v.y, murs, _obs);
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
        if (!variable_struct_exists(global.data_creatures, _id)) continue;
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
        if (!aventure_contient(_ids, av_creature)) instance_destroy();
    }
    for (var i = 0; i < array_length(_ids); i++) {
        var _sid = "suite_" + _ids[i];
        if (aventure_corps_par_id(_sid) != noone) continue;
        var _inst = aventure_spawn_corps(_ctrl.joueur.av_x, _ctrl.joueur.av_y, "equipe", _ids[i], _sid, "");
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
    var _bloques = aventure_suite_bloques(_ctrl);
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
        var _dep = aventure_avancer(_c.av_x, _c.av_y, _dxs, _dys, _ctrl.murs, []);
        _c.av_x = _dep.x;
        _c.av_y = _dep.y;
        aventure_animer_corps(_c, _mode, _ctrl.dir_x, _ctrl.dir_y);
    }
    _ctrl.suite_px = _px;
    _ctrl.suite_py = _py;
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

/// @description Plan large identique au 1vs1 : vue 1366×768 centrée sur le terrain.
function aventure_cadre_1v1(_cx, _cy) {
    return {
        x: _cx - AVENTURE_VUE_W * 0.5,
        y: _cy - AVENTURE_VUE_H * 0.5,
        w: AVENTURE_VUE_W,
        h: AVENTURE_VUE_H,
        cx: _cx,
        cy: _cy
    };
}

/// @description Le zoom 1 montre le terrain comme un combat de test, pas un cadrage serré du groupe.
function aventure_cadre_mesurer(_ctrl) {
    var _cx = 0;
    var _cy = 0;
    if (is_struct(_ctrl.grille)) {
        _cx = _ctrl.grille.cx;
        _cy = _ctrl.grille.cy;
    }
    var _v = aventure_cadre_1v1(_cx, _cy);
    _ctrl.vue_w = _v.w;
    _ctrl.vue_h = _v.h;
    _ctrl.vue_cx = _v.cx;
    _ctrl.vue_cy = _v.cy;
}

/// @description Case du 1vs1, en pixels de la room. Joueur à gauche, ennemi à droite, quelle que soit l'approche.
function aventure_grille_cellule(_cx, _cy, _dx, _dy, _col, _slot) {
    var _along = combat_colonne_x(_col, AVENTURE_VUE_W) - AVENTURE_VUE_W * 0.5;
    var _lat = combat_ligne_y(_slot, AVENTURE_VUE_H) - AVENTURE_VUE_H * 0.5;
    return { x: _cx + _along, y: _cy + _lat };
}

function aventure_grille_cellules(_cx, _cy, _dx, _dy) {
    var _cell = [];
    for (var _col = 0; _col < 6; _col++) {
        for (var _slot = 0; _slot < 3; _slot++) {
            array_push(_cell, aventure_grille_cellule(_cx, _cy, _dx, _dy, _col, _slot));
        }
    }
    return _cell;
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
        draw_sprite_ext(_a.sprite_index, _a.image_index, _x, _y, _a.image_xscale * _sx, _a.image_yscale * _sy, _a.image_angle, c_white, _a.image_alpha);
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

    draw_set_color(make_color_rgb(236, 208, 120));
    draw_text(_p.x1 + 12, _p.y1 + 132, "Dresseur  " + aventure_dresseur_nom(aventure_dresseur_id(slot)));
    var _row_h = 76;
    var _top = _p.y1 + 168;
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
        var _titre = string(_idx + 1) + "  " + aventure_nom(_id);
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
        var _st = undefined;
        if (variable_struct_exists(global.data_creatures, _id)) _st = global.data_creatures[$ _id].stats;
        draw_set_color(make_color_rgb(186, 196, 214));
        if (is_struct(_st)) {
            var _l1 = "ATQ " + string(_st.attaque) + "   DEF " + string(_st.defense) + "   VIT " + string(_st.vitesse);
            var _l2 = "ASP " + string(_st.attaque_spe) + "   DSP " + string(_st.defense_spe);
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
        draw_text(_c.x1 + 12, _c.y1 + 10, "Admin — placer une créature devant toi");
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
    draw_text(16, 12, "ZQSD · Espace guide · Échap menu · C équipe · R registre · Tab admin · F9 hub");
    draw_set_color(c_white);
    aventure_menu_draw(id);
    data_toast_draw();
}
