// ============================================================
// scr_data_fiche — Fiche entité data (créature / dresseur) réutilisable
// ============================================================

function data_fiche_state_create() {
    return {
        scroll_y: 0,
        expanded: {},
        last_type: "",
        last_id: "",
        content_h: 0
    };
}

function data_fiche_sync_id(_state, _type, _id) {
    if (_state.last_type != _type || _state.last_id != _id) {
        _state.last_type = _type;
        _state.last_id = _id;
        _state.scroll_y = 0;
        _state.expanded = {};
    }
}

function data_fiche_wrap_lines(_text, _max_w) {
    draw_set_font(fnt_base);
    if (!is_string(_text) || _text == "") return [""];
    var _lines = [];
    var _paras = string_split(_text, "\n");
    for (var p = 0; p < array_length(_paras); p++) {
        var _para = _paras[p];
        if (_para == "") {
            array_push(_lines, "");
            continue;
        }
        var _cur = "";
        var _words = string_split(_para, " ");
        for (var i = 0; i < array_length(_words); i++) {
            var _w = _words[i];
            var _try = (_cur == "") ? _w : (_cur + " " + _w);
            if (string_width(_try) > _max_w && _cur != "") {
                array_push(_lines, _cur);
                _cur = _w;
            } else {
                _cur = _try;
            }
        }
        if (_cur != "") array_push(_lines, _cur);
    }
    return _lines;
}

function data_fiche_push_block(_rows, _key, _title, _body, _max_w, _collapse_max = 3) {
    if (_title != "") {
        array_push(_rows, { key: _key + "_t", kind: "title", text: _title, h: 22 });
    }
    var _lines = data_fiche_wrap_lines(_body, _max_w);
    var _expandable = (array_length(_lines) > _collapse_max);
    array_push(_rows, {
        key: _key,
        kind: "body",
        lines: _lines,
        expandable: _expandable,
        collapse_max: _collapse_max,
        h: 0
    });
}

function data_fiche_build_rows(_type, _id, _max_w) {
    var _rows = [];
    if (_id == "" || !is_string(_id)) {
        data_fiche_push_block(_rows, "empty", "", "Sélectionnez une entrée dans le catalogue ou un slot.", _max_w, 99);
        return { title: "Fiche", subtitle: "", sprite: -1, rows: _rows };
    }
    data_init();
    var _title = "";
    var _subtitle = "";
    var _spr = -1;

    if (_type == "creature") {
        if (!variable_struct_exists(global.data_creatures, _id)) {
            data_fiche_push_block(_rows, "err", "", "Créature inconnue : " + _id, _max_w, 99);
            return { title: _id, subtitle: "", sprite: -1, rows: _rows };
        }
        var _c = global.data_creatures[$ _id];
        _title = combat_libre_nom("creature", _id);
        _subtitle = data_creature_types_label(_c);
        _spr = combat_libre_sprite("creature", _id);
        var _desc = combat_libre_texte_data(variable_struct_exists(_c, "description") ? _c.description : "");
        if (_desc != "") data_fiche_push_block(_rows, "desc", "Description", _desc, _max_w);
        if (variable_struct_exists(_c, "stats") && is_struct(_c.stats)) {
            var _st = data_fiche_format_stats_body(_c.stats);
            if (_st != "") data_fiche_push_block(_rows, "stats", "Statistiques", _st, _max_w, 99);
        }
        var _tid = variable_struct_exists(_c, "talent") ? string(_c.talent) : "none";
        if (_tid == "none" || _tid == "") {
            data_fiche_push_block(_rows, "talent", "Talent", "Aucun talent.", _max_w, 99);
        } else if (variable_struct_exists(global.data_talents, _tid)) {
            var _tal = global.data_talents[$ _tid];
            var _tn = combat_libre_texte_data(_tal.nom);
            var _td = combat_libre_texte_data(_tal.description);
            data_fiche_push_block(_rows, "talent", "Talent — " + _tn, _td, _max_w);
        } else {
            data_fiche_push_block(_rows, "talent", "Talent", _tid, _max_w, 99);
        }
        if (variable_struct_exists(_c, "taux_capture")) {
            data_fiche_push_block(_rows, "cap", "Capture", "Taux : " + string(round(_c.taux_capture * 100)) + "%", _max_w, 99);
        }
        if (variable_struct_exists(_c, "moves") && is_array(_c.moves)) {
            array_push(_rows, { key: "moves_h", kind: "title", text: "Capacités", h: 22 });
            for (var mi = 0; mi < array_length(_c.moves); mi++) {
                var _mid = _c.moves[mi];
                if (!is_string(_mid) || _mid == "") continue;
                var _mb = data_fiche_move_body(_mid);
                data_fiche_push_block(_rows, "move_" + string(mi), "", _mb, _max_w);
            }
        }
        return { title: _title, subtitle: _subtitle, sprite: _spr, rows: _rows };
    }

    if (!variable_struct_exists(global.data_dresseurs, _id)) {
        data_fiche_push_block(_rows, "err", "", "Dresseur inconnu : " + _id, _max_w, 99);
        return { title: _id, subtitle: "", sprite: -1, rows: _rows };
    }
    var _d = global.data_dresseurs[$ _id];
    _title = combat_libre_nom("dresseur", _id);
    _subtitle = data_creature_types_label(_d);
    _spr = combat_libre_sprite("dresseur", _id);
    var _dd = combat_libre_texte_data(variable_struct_exists(_d, "description") ? _d.description : "");
    if (_dd != "") data_fiche_push_block(_rows, "desc", "Description", _dd, _max_w);
    if (variable_struct_exists(_d, "stats") && is_struct(_d.stats)) {
        var _std = data_fiche_format_stats_body(_d.stats);
        if (_std != "") data_fiche_push_block(_rows, "stats", "Statistiques", _std, _max_w, 99);
    }
    var _dtid = variable_struct_exists(_d, "talent") ? string(_d.talent) : "none";
    if (_dtid != "none" && variable_struct_exists(global.data_talents, _dtid)) {
        var _dtal = global.data_talents[$ _dtid];
        data_fiche_push_block(_rows, "talent", "Talent — " + combat_libre_texte_data(_dtal.nom),
            combat_libre_texte_data(_dtal.description), _max_w);
    }
    if (variable_struct_exists(_d, "moves") && is_array(_d.moves)) {
        array_push(_rows, { key: "moves_h", kind: "title", text: "Capacités dresseur", h: 22 });
        for (var dj = 0; dj < array_length(_d.moves); dj++) {
            var _mb2 = data_fiche_move_body(_d.moves[dj]);
            data_fiche_push_block(_rows, "move_" + string(dj), "", _mb2, _max_w);
        }
    }
    return { title: _title, subtitle: _subtitle, sprite: _spr, rows: _rows };
}

function data_fiche_move_body(_move_id) {
    if (!is_string(_move_id) || _move_id == "") return "(vide)";
    if (!variable_struct_exists(global.data_moves, _move_id)) return _move_id;
    var _m = global.data_moves[$ _move_id];
    var _nom = combat_libre_texte_data(_m.nom);
    var _puis = variable_struct_exists(_m, "attaque") ? string(_m.attaque) : "?";
    var _cat = variable_struct_exists(_m, "categorie") ? string(_m.categorie) : "";
    var _typ = variable_struct_exists(_m, "type") ? string(_m.type) : "";
    var _prio = variable_struct_exists(_m, "priorite") ? string(_m.priorite) : "0";
    var _head = _nom + "  [" + _typ + " · " + _cat + " · " + _puis + " · prio " + _prio + "]";
    if (variable_struct_exists(_m, "effect_id") && string(_m.effect_id) != "") {
        _head += "\nEffet : " + string(_m.effect_id);
    }
    var _md = combat_libre_texte_data(variable_struct_exists(_m, "description") ? _m.description : "");
    if (_md != "") _head += "\n" + _md;
    return _head;
}

function data_fiche_row_visible_lines(_row, _state) {
    if (_row.kind == "title") return [_row.text];
    var _exp = _row.expandable && variable_struct_exists(_state.expanded, _row.key) && _state.expanded[$ _row.key];
    var _max = _exp ? array_length(_row.lines) : min(_row.collapse_max, array_length(_row.lines));
    var _out = [];
    for (var i = 0; i < _max; i++) array_push(_out, _row.lines[i]);
    if (_row.expandable && !_exp && array_length(_row.lines) > _row.collapse_max) {
        array_push(_out, "… (cliquer pour afficher tout)");
    } else if (_row.expandable && _exp) {
        array_push(_out, "(cliquer pour réduire)");
    }
    return _out;
}

function data_fiche_measure(_fiche, _state, _line_h = 18) {
    var _h = 0;
    for (var r = 0; r < array_length(_fiche.rows); r++) {
        var _row = _fiche.rows[r];
        if (_row.kind == "title") {
            _row.h = 22;
        } else {
            var _vis = data_fiche_row_visible_lines(_row, _state);
            _row.h = array_length(_vis) * _line_h + 6;
        }
        _h += _row.h + 4;
    }
    return _h + 8;
}

/// @description Dessin fiche dans un panneau ; retourne hauteur contenu.
function data_fiche_draw(_x1, _y1, _x2, _y2, _type, _id, _state) {
    data_fiche_sync_id(_state, _type, _id);
    var _pad = 12;
    var _ix1 = _x1 + _pad;
    var _ix2 = _x2 - _pad;
    var _iw = _ix2 - _ix1;
    var _line_h = 18;
    var _f = data_fiche_build_rows(_type, _id, _iw);

    draw_set_alpha(1);
    draw_set_color(make_color_rgb(12, 16, 28));
    draw_rectangle(_x1, _y1, _x2, _y2, false);
    draw_set_color(DBG_MENU_COL_BORDER);
    draw_rectangle(_x1, _y1, _x2, _y2, true);

    var _head_h = 88;
    var _content_y1 = _y1 + _head_h;
    var _view_h = _y2 - _content_y1 - _pad;

    var _sx = _ix1 + 4;
    var _sy = _y1 + _pad;
    if (_f.sprite != -1 && sprite_exists(_f.sprite)) {
        draw_sprite_ext(_f.sprite, 0, _sx + 40, _sy + 40, 1.75, 1.75, 0, c_white, 1);
    }
    draw_set_font(fnt_base);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(DBG_MENU_COL_ACCENT);
    draw_text(_ix1 + 92, _sy + 8, _f.title);
    draw_set_color(DBG_MENU_COL_MUT);
    if (_f.subtitle != "") {
        debug_menu_draw_text_clipped(_ix1 + 92, _sy + 30, _f.subtitle, _ix2 - _ix1 - 96, 36);
    }
    draw_set_color(make_color_rgb(40, 52, 78));
    draw_line(_x1 + 8, _content_y1 - 4, _x2 - 8, _content_y1 - 4);

    _state.content_h = data_fiche_measure(_f, _state, _line_h);
    var _max_scroll = max(0, _state.content_h - _view_h);
    _state.scroll_y = clamp(_state.scroll_y, 0, _max_scroll);

    var _cy = _content_y1 - _state.scroll_y;
    var _mx = device_mouse_x_to_gui(0);
    var _my = device_mouse_y_to_gui(0);

    for (var r = 0; r < array_length(_f.rows); r++) {
        var _row = _f.rows[r];
        var _rh = _row.h;
        if (_cy + _rh < _content_y1 || _cy > _y2 - _pad) {
            _cy += _rh + 4;
            continue;
        }
        if (_row.kind == "title") {
            draw_set_color(DBG_MENU_COL_ACCENT);
            draw_text(_ix1, _cy, _row.text);
        } else {
            var _vis = data_fiche_row_visible_lines(_row, _state);
            var _hit = (_row.expandable && point_in_rectangle(_mx, _my, _ix1, _cy, _ix2, _cy + _rh)
                && _my >= _content_y1 && _my <= _y2 - _pad);
            if (_hit) {
                draw_set_color(DBG_MENU_COL_SEL);
                draw_rectangle(_ix1 - 4, _cy - 2, _ix2, _cy + _rh, false);
            }
            draw_set_color(_hit ? DBG_MENU_COL_TEXT : DBG_MENU_COL_MUT);
            for (var li = 0; li < array_length(_vis); li++) {
                draw_text(_ix1, _cy + li * _line_h, _vis[li]);
            }
        }
        _cy += _rh + 4;
    }

    if (_max_scroll > 0) {
        draw_set_color(DBG_MENU_COL_MUT);
        draw_set_halign(fa_right);
        draw_text(_ix2, _y2 - 22, "Molette / PgUp·PgDn");
        draw_set_halign(fa_left);
    }

    draw_set_color(c_white);
    return _f;
}

/// @description Scroll, clic expand ; appeler dans Step avec même rect que draw.
function data_fiche_step(_x1, _y1, _x2, _y2, _type, _id, _state) {
    data_fiche_sync_id(_state, _type, _id);
    var _pad = 12;
    var _ix1 = _x1 + _pad;
    var _ix2 = _x2 - _pad;
    var _iw = _ix2 - _ix1;
    var _head_h = 88;
    var _content_y1 = _y1 + _head_h;
    var _view_h = _y2 - _content_y1 - _pad;
    var _mx = device_mouse_x_to_gui(0);
    var _my = device_mouse_y_to_gui(0);
    var _in = point_in_rectangle(_mx, _my, _x1, _y1, _x2, _y2) && !debug_menu_point_in_nav(_mx, _my);

    if (_in) {
        var _wheel = mouse_wheel_up() - mouse_wheel_down();
        if (_wheel != 0) {
            _state.scroll_y -= _wheel * 28;
        }
        if (keyboard_check_pressed(vk_pageup)) _state.scroll_y -= _view_h * 0.5;
        if (keyboard_check_pressed(vk_pagedown)) _state.scroll_y += _view_h * 0.5;
    }

    var _f = data_fiche_build_rows(_type, _id, _iw);
    data_fiche_measure(_f, _state);
    var _max_scroll = max(0, _state.content_h - _view_h);
    _state.scroll_y = clamp(_state.scroll_y, 0, _max_scroll);

    if (_in && mouse_check_button_pressed(mb_left) && debug_menu_mouse_ready()) {
        var _cy = _content_y1 - _state.scroll_y;
        for (var r = 0; r < array_length(_f.rows); r++) {
            var _row = _f.rows[r];
            if (_row.kind != "body" || !_row.expandable) {
                _cy += _row.h + 4;
                continue;
            }
            if (point_in_rectangle(_mx, _my, _ix1, _cy, _ix2, _cy + _row.h)
                && _my >= _content_y1 && _my <= _y2 - _pad) {
                var _was = variable_struct_exists(_state.expanded, _row.key) && _state.expanded[$ _row.key];
                _state.expanded[$ _row.key] = !_was;
                break;
            }
            _cy += _row.h + 4;
        }
    }
}
