// ============================================================
// scr_debug_menu — UI partagée menus debug / hub (Draw GUI)
// Doc : docs/08-debug-menus.md
// ============================================================

#macro DBG_MENU_COL_BG       make_color_rgb(10, 12, 20)
#macro DBG_MENU_COL_PANEL     make_color_rgb(16, 20, 34)
#macro DBG_MENU_COL_BORDER    make_color_rgb(70, 95, 150)
#macro DBG_MENU_COL_ACCENT    make_color_rgb(255, 210, 90)
#macro DBG_MENU_COL_TEXT      make_color_rgb(230, 235, 245)
#macro DBG_MENU_COL_MUT       make_color_rgb(130, 145, 175)
#macro DBG_MENU_COL_SEL       make_color_rgb(50, 75, 130)
#macro DBG_MENU_COL_SEL_BRD   make_color_rgb(255, 220, 120)

function debug_menu_gw() { return display_get_gui_width(); }
function debug_menu_gh() { return display_get_gui_height(); }

function debug_menu_draw_backdrop() {
    var gw = debug_menu_gw();
    var gh = debug_menu_gh();
    draw_set_alpha(0.97);
    draw_set_color(DBG_MENU_COL_BG);
    draw_rectangle(0, 0, gw, gh, false);
    draw_set_alpha(0.15);
    draw_set_color(make_color_rgb(80, 120, 200));
    draw_rectangle(0, 0, gw, gh * 0.45, false);
    draw_set_alpha(1);
}

function debug_menu_draw_header(_title, _subtitle = "") {
    var gw = debug_menu_gw();
    draw_set_font(fnt_base);
    draw_set_halign(fa_center);
    draw_set_valign(fa_top);
    draw_set_color(DBG_MENU_COL_ACCENT);
    draw_text(gw * 0.5, 28, _title);
    if (_subtitle != "") {
        draw_set_color(DBG_MENU_COL_MUT);
        draw_text(gw * 0.5, 54, _subtitle);
    }
    draw_set_halign(fa_left);
}

function debug_menu_draw_footer(_hint) {
    var gw = debug_menu_gw();
    var gh = debug_menu_gh();
    draw_set_font(fnt_base);
    draw_set_halign(fa_center);
    draw_set_color(DBG_MENU_COL_MUT);
    draw_text(gw * 0.5, gh - 36, _hint);
    draw_set_halign(fa_left);
}

function debug_menu_panel(_x1, _y1, _x2, _y2, _title = "") {
    draw_set_alpha(1);
    draw_set_color(DBG_MENU_COL_PANEL);
    draw_rectangle(_x1, _y1, _x2, _y2, false);
    draw_set_color(DBG_MENU_COL_BORDER);
    draw_rectangle(_x1, _y1, _x2, _y2, true);
    if (_title != "") {
        draw_set_font(fnt_base);
        draw_set_halign(fa_left);
        draw_set_color(DBG_MENU_COL_ACCENT);
        draw_text(_x1 + 12, _y1 + 8, _title);
    }
}

/// @description Dessine une liste verticale ; retourne index cliqué (-1 si aucun).
function debug_menu_draw_list(_items, _focus, _scroll, _x1, _y1, _x2, _y2, _row_h = 40) {
    var _visible = max(1, floor((_y2 - _y1 - 8) / _row_h));
    var _count = array_length(_items);
    var _max_scroll = max(0, _count - _visible);
    _scroll = clamp(_scroll, 0, _max_scroll);

    var _clicked = -1;
    var mx = device_mouse_x_to_gui(0);
    var my = device_mouse_y_to_gui(0);
    var _click = mouse_check_button_pressed(mb_left);

    draw_set_font(fnt_base);
    draw_set_halign(fa_left);
    draw_set_valign(fa_middle);

    for (var i = 0; i < _visible; i++) {
        var _idx = _scroll + i;
        if (_idx >= _count) break;
        var _y = _y1 + 4 + i * _row_h;
        var _sel = (_idx == _focus);
        var _hov = point_in_rectangle(mx, my, _x1, _y, _x2, _y + _row_h) && !debug_menu_point_in_nav(mx, my);
        if (_sel) {
            draw_set_alpha(0.85);
            draw_set_color(DBG_MENU_COL_SEL);
            draw_rectangle(_x1 + 6, _y, _x2 - 6, _y + _row_h - 4, false);
            draw_set_color(DBG_MENU_COL_SEL_BRD);
            draw_rectangle(_x1 + 6, _y, _x2 - 6, _y + _row_h - 4, true);
            draw_set_alpha(1);
        } else if (_hov) {
            draw_set_alpha(0.55);
            draw_set_color(make_color_rgb(36, 48, 78));
            draw_rectangle(_x1 + 6, _y, _x2 - 6, _y + _row_h - 4, false);
            draw_set_color(DBG_MENU_COL_BORDER);
            draw_rectangle(_x1 + 6, _y, _x2 - 6, _y + _row_h - 4, true);
            draw_set_alpha(1);
        }
        draw_set_color(_sel ? DBG_MENU_COL_TEXT : DBG_MENU_COL_MUT);
        var _tw = _x2 - _x1 - 24;
        debug_menu_draw_text_clipped(_x1 + 16, _y + 4, _items[_idx], _tw, _row_h - 8);
        if (_click && point_in_rectangle(mx, my, _x1, _y, _x2, _y + _row_h)) _clicked = _idx;
    }

    if (_count > _visible) {
        draw_set_color(DBG_MENU_COL_MUT);
        draw_text(_x2 - 80, _y2 - 20, string(_scroll + 1) + "–" + string(min(_count, _scroll + _visible)) + "/" + string(_count));
    }

    draw_set_valign(fa_top);
    return { clicked: _clicked, scroll: _scroll, max_scroll: _max_scroll, visible: _visible };
}

function debug_menu_clip_text(_text, _max_w) {
    draw_set_font(fnt_base);
    if (string_width(_text) <= _max_w) return _text;
    var _ell = "…";
    var _out = _text;
    while (string_length(_out) > 1 && string_width(_out + _ell) > _max_w) {
        _out = string_copy(_out, 1, string_length(_out) - 1);
    }
    return _out + _ell;
}

function debug_menu_draw_text_clipped(_x, _y, _text, _max_w, _max_h = 999) {
    draw_set_font(fnt_base);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_text_ext(_x, _y, debug_menu_clip_text(_text, _max_w), 16, _max_w);
}

function debug_menu_draw_text_clipped_center(_cx, _cy, _text, _max_w) {
    draw_set_font(fnt_base);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_text(_cx, _cy, debug_menu_clip_text(_text, _max_w));
}

/// @description Navigation clavier liste (focus, scroll). _consume_pause=false si géré par le formulaire.
function debug_menu_list_step(_focus, _count, _scroll, _visible, _changed_focus = false, _consume_pause = true) {
    var _max_scroll = max(0, _count - _visible);
    var _back = _consume_pause && InputPressed(INPUT_VERB.PAUSE);
    var _confirm = InputPressed(INPUT_VERB.ACCEPT);
    var _up = InputPressed(INPUT_VERB.UP);
    var _down = InputPressed(INPUT_VERB.DOWN);

    if (_count <= 0) return { focus: 0, scroll: 0, confirm: false, back: _back };

    if (_up) {
        if (_focus > 0) _focus--;
        else _focus = _count - 1;
        _changed_focus = true;
    }
    if (_down) {
        if (_focus < _count - 1) _focus++;
        else _focus = 0;
        _changed_focus = true;
    }

    if (_changed_focus) {
        if (_focus < _scroll) _scroll = _focus;
        if (_focus >= _scroll + _visible) _scroll = _focus - _visible + 1;
    }

    _scroll = clamp(_scroll, 0, _max_scroll);
    return { focus: _focus, scroll: _scroll, confirm: _confirm, back: _back };
}

/// @description Ligne sous le curseur (-1 si aucune). Une fois par pas : le déplacement est mémorisé.
function debug_menu_souris_suivi() {
    var mx = device_mouse_x_to_gui(0);
    var my = device_mouse_y_to_gui(0);
    if (variable_global_exists("debug_menu_souris_ms") && global.debug_menu_souris_ms == current_time) {
        return { x: mx, y: my, bouge: global.debug_menu_souris_bouge };
    }
    var _bouge = false;
    if (variable_global_exists("debug_menu_mx")) {
        _bouge = point_distance(mx, my, global.debug_menu_mx, global.debug_menu_my) > 3;
    }
    global.debug_menu_mx = mx;
    global.debug_menu_my = my;
    global.debug_menu_souris_ms = current_time;
    global.debug_menu_souris_bouge = _bouge;
    return { x: mx, y: my, bouge: _bouge };
}

/// @description Index de ligne sous la souris, sans exiger un clic.
function debug_menu_list_under(_count, _scroll, _x1, _y1, _x2, _y2, _row_h = 40) {
    var mx = device_mouse_x_to_gui(0);
    var my = device_mouse_y_to_gui(0);
    if (debug_menu_point_in_nav(mx, my)) return -1;
    var _visible = max(1, floor((_y2 - _y1 - 8) / _row_h));
    for (var i = 0; i < _visible; i++) {
        var _idx = _scroll + i;
        if (_idx >= _count) break;
        var _y = _y1 + 4 + i * _row_h;
        if (point_in_rectangle(mx, my, _x1, _y, _x2, _y + _row_h)) return _idx;
    }
    return -1;
}

/// @description Si la souris bouge sur une ligne, la sélection la suit. Un curseur immobile laisse le clavier.
function debug_menu_list_suivre(_focus, _count, _scroll, _x1, _y1, _x2, _y2, _row_h = 40) {
    var _h = debug_menu_list_under(_count, _scroll, _x1, _y1, _x2, _y2, _row_h);
    if (debug_menu_souris_suivi().bouge && _h >= 0) return _h;
    return _focus;
}

/// @description Clic souris sur une ligne de liste (-1 si aucun).
function debug_menu_list_mouse(_count, _scroll, _x1, _y1, _x2, _y2, _row_h = 40) {
    if (!mouse_check_button_pressed(mb_left) || !debug_menu_mouse_ready()) return -1;
    return debug_menu_list_under(_count, _scroll, _x1, _y1, _x2, _y2, _row_h);
}

function debug_menu_tabs_layout(_labels, _center_x, _y, _gap = 10) {
    var _n = array_length(_labels);
    var _rects = [];
    var _total = 0;
    draw_set_font(fnt_base);
    var _widths = array_create(_n, 0);
    for (var i = 0; i < _n; i++) {
        _widths[i] = string_width(_labels[i]) + 36;
        _total += _widths[i];
    }
    if (_n > 1) _total += _gap * (_n - 1);
    var _cx = _center_x - _total * 0.5;
    for (var j = 0; j < _n; j++) {
        var _w = _widths[j];
        array_push(_rects, { x1: _cx, y1: _y, x2: _cx + _w, y2: _y + 34 });
        _cx += _w + _gap;
    }
    return _rects;
}

/// @description Index pastille cliquée (-1) ; _max_reachable = étapes déjà visitées.
function debug_menu_tabs_mouse(_labels, _center_x, _y, _max_reachable, _gap = 10) {
    if (!mouse_check_button_pressed(mb_left) || !debug_menu_mouse_ready()) return -1;
    if (debug_menu_point_in_nav(device_mouse_x_to_gui(0), device_mouse_y_to_gui(0))) return -1;
    var _rects = debug_menu_tabs_layout(_labels, _center_x, _y, _gap);
    var mx = device_mouse_x_to_gui(0);
    var my = device_mouse_y_to_gui(0);
    for (var i = 0; i < array_length(_rects); i++) {
        if (i > _max_reachable) break;
        var _r = _rects[i];
        if (point_in_rectangle(mx, my, _r.x1, _r.y1, _r.x2, _r.y2)) return i;
    }
    return -1;
}

/// @description Pastilles d'étapes centrées sur _center_x.
function debug_menu_draw_tabs(_labels, _active, _center_x, _y, _gap = 10, _max_reachable = undefined) {
    if (_max_reachable == undefined) _max_reachable = _active;
    var _rects = debug_menu_tabs_layout(_labels, _center_x, _y, _gap);
    draw_set_font(fnt_base);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    for (var j = 0; j < array_length(_labels); j++) {
        var _r = _rects[j];
        var _on = (j == _active);
        var _done = (j < _active);
        var _can = (j <= _max_reachable);
        if (_on) draw_set_color(DBG_MENU_COL_SEL);
        else if (_done) draw_set_color(make_color_rgb(28, 42, 68));
        else draw_set_color(DBG_MENU_COL_PANEL);
        draw_rectangle(_r.x1, _r.y1, _r.x2, _r.y2, false);
        draw_set_color(_on ? DBG_MENU_COL_SEL_BRD : DBG_MENU_COL_BORDER);
        draw_rectangle(_r.x1, _r.y1, _r.x2, _r.y2, true);
        draw_set_color(_on ? DBG_MENU_COL_TEXT : (_can ? DBG_MENU_COL_MUT : make_color_rgb(90, 98, 120)));
        debug_menu_draw_text_clipped_center((_r.x1 + _r.x2) * 0.5, _r.y1 + 17, _labels[j], _r.x2 - _r.x1 - 12);
    }
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}

function debug_menu_content_bottom() {
    return debug_menu_gh() - 96;
}

function debug_menu_point_in_nav(_mx, _my) {
    return _my >= debug_menu_gh() - 88;
}

function debug_menu_mouse_ready() {
    if (!variable_global_exists("debug_menu_block_mouse_until_release")) {
        global.debug_menu_block_mouse_until_release = false;
    }
    if (global.debug_menu_block_mouse_until_release) {
        if (!device_mouse_check_button(0, mb_left)) {
            global.debug_menu_block_mouse_until_release = false;
        }
        return false;
    }
    return true;
}

function debug_menu_arm_mouse_block() {
    global.debug_menu_block_mouse_until_release = device_mouse_check_button(0, mb_left);
}

function debug_menu_button_hit(_x1, _y1, _x2, _y2, _enabled = true) {
    if (!_enabled || !debug_menu_mouse_ready()) return false;
    var _pad = 8;
    return point_in_rectangle(device_mouse_x_to_gui(0), device_mouse_y_to_gui(0),
        _x1 - _pad, _y1 - _pad, _x2 + _pad, _y2 + _pad)
        && mouse_check_button_pressed(mb_left);
}

/// @description Précédent / Suivant (souris + Tab / N).
function debug_menu_nav_step(_allow_prev = true, _allow_next = true) {
    var _L = debug_menu_nav_button_layout();
    var _prev = _allow_prev && debug_menu_button_hit(_L.prev.x1, _L.prev.y1, _L.prev.x2, _L.prev.y2);
    var _next = _allow_next && (debug_menu_button_hit(_L.next.x1, _L.next.y1, _L.next.x2, _L.next.y2)
        || keyboard_check_pressed(vk_tab) || keyboard_check_pressed(ord("N")));
    return { prev: _prev, next: _next };
}

function debug_menu_draw_nav_bar() {
    var gw = debug_menu_gw();
    var gh = debug_menu_gh();
    draw_set_alpha(1);
    draw_set_color(make_color_rgb(8, 10, 18));
    draw_rectangle(0, gh - 88, gw, gh, false);
    draw_set_color(DBG_MENU_COL_BORDER);
    draw_line(0, gh - 88, gw, gh - 88);
}

/// @description Bouton GUI ; retourne true si clic gauche dans la zone (et activé).
function debug_menu_draw_button(_x1, _y1, _x2, _y2, _label, _primary = false, _enabled = true) {
    var _hover = _enabled && point_in_rectangle(device_mouse_x_to_gui(0), device_mouse_y_to_gui(0), _x1, _y1, _x2, _y2);
    draw_set_alpha(1);
    if (!_enabled) {
        draw_set_color(make_color_rgb(28, 32, 44));
    } else if (_primary) {
        draw_set_color(_hover ? make_color_rgb(75, 110, 175) : make_color_rgb(55, 85, 140));
    } else {
        draw_set_color(_hover ? make_color_rgb(42, 52, 78) : DBG_MENU_COL_PANEL);
    }
    draw_rectangle(_x1, _y1, _x2, _y2, false);
    draw_set_color(_enabled ? (_primary ? DBG_MENU_COL_SEL_BRD : DBG_MENU_COL_BORDER) : make_color_rgb(50, 55, 70));
    draw_rectangle(_x1, _y1, _x2, _y2, true);
    draw_set_font(fnt_base);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_set_color(_enabled ? DBG_MENU_COL_TEXT : DBG_MENU_COL_MUT);
    debug_menu_draw_text_clipped_center((_x1 + _x2) * 0.5, (_y1 + _y2) * 0.5, _label, _x2 - _x1 - 16);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    return _enabled && _hover && mouse_check_button_pressed(mb_left);
}

/// @description Pastilles en flux (retour à la ligne) ; texte tronqué dans chaque pastille.
function debug_menu_pills_flow_layout(_labels, _x1, _y, _x2, _gap = 8, _row_h = 36) {
    var _rects = [];
    var _cx = _x1;
    var _cy = _y;
    var _panel_w = max(80, _x2 - _x1);
    var _max_pill_w = min(240, _panel_w);
    draw_set_font(fnt_base);
    for (var i = 0; i < array_length(_labels); i++) {
        var _inner = string_width(_labels[i]) + 24;
        var _w = min(max(_inner, 56), _max_pill_w);
        if (_cx > _x1 && _cx + _w > _x2) {
            _cx = _x1;
            _cy += _row_h + _gap;
        }
        array_push(_rects, { x1: _cx, y1: _cy, x2: _cx + _w, y2: _cy + _row_h, label: _labels[i] });
        _cx += _w + _gap;
    }
    return _rects;
}

function debug_menu_pills_layout(_labels, _x1, _y, _gap = 8, _x2 = undefined) {
    if (_x2 == undefined) _x2 = _x1 + 2000;
    return debug_menu_pills_flow_layout(_labels, _x1, _y, _x2, _gap);
}

/// @description Pastilles — souris uniquement (clavier via formulaire en mode édition).
function debug_menu_pills_step(_labels, _focus, _x1, _y, _gap = 8) {
    var _clicked = debug_menu_pills_mouse(_labels, _focus, _x1, _y, _gap);
    if (_clicked >= 0) _focus = _clicked;
    return { focus: _focus, clicked: _clicked };
}

function debug_menu_pills_under(_labels, _x1, _y, _gap = 8, _x2 = undefined) {
    if (debug_menu_point_in_nav(device_mouse_x_to_gui(0), device_mouse_y_to_gui(0))) return -1;
    if (_x2 == undefined) _x2 = _x1 + 2000;
    var _rects = debug_menu_pills_flow_layout(_labels, _x1, _y, _x2, _gap);
    var mx = device_mouse_x_to_gui(0);
    var my = device_mouse_y_to_gui(0);
    for (var i = 0; i < array_length(_rects); i++) {
        var _r = _rects[i];
        if (point_in_rectangle(mx, my, _r.x1, _r.y1, _r.x2, _r.y2)) return i;
    }
    return -1;
}

function debug_menu_pills_mouse(_labels, _active, _x1, _y, _gap = 8, _x2 = undefined) {
    if (!mouse_check_button_pressed(mb_left) || !debug_menu_mouse_ready()) return -1;
    return debug_menu_pills_under(_labels, _x1, _y, _gap, _x2);
}

// --- Formulaire hiérarchique : ↑↓ lignes · Entrée = entrer · sortir de la zone ou Échap = quitter ---

function debug_menu_form_create() {
    return { tier: "navigate", row: 0, sub_focus: 0, sub_scroll: 0, scope_arm: false };
}

function debug_menu_form_reset(_form) {
    _form.tier = "navigate";
    _form.row = 0;
    _form.sub_focus = 0;
    _form.sub_scroll = 0;
    _form.scope_arm = false;
}

function debug_menu_form_row_value(_r) {
    return variable_struct_exists(_r, "value") ? _r.value : 0;
}

function debug_menu_form_row_set(_r, _inst, _v) {
    if (!instance_exists(_inst) || !variable_struct_exists(_r, "set")) return;
    method(_inst, _r.set)(_v);
}

function debug_menu_form_row_toggle(_r, _inst, _idx) {
    if (!instance_exists(_inst) || !variable_struct_exists(_r, "toggle")) return;
    method(_inst, _r.toggle)(_idx);
}

function debug_menu_form_row_items(_r) {
    if (variable_struct_exists(_r, "items_lines")) return _r.items_lines;
    return [];
}

function debug_menu_array_index(_arr, _val) {
    for (var i = 0; i < array_length(_arr); i++) {
        if (_arr[i] == _val) return i;
    }
    return -1;
}

function debug_menu_array_contains(_arr, _val) {
    return debug_menu_array_index(_arr, _val) >= 0;
}

function debug_menu_form_dans_scope(_r, _mx, _my) {
    if (!variable_struct_exists(_r, "block_y1")) return false;
    var _x1 = variable_struct_exists(_r, "x1") ? _r.x1 : 0;
    var _x2 = variable_struct_exists(_r, "x2") ? _r.x2 : (_x1 + 800);
    return point_in_rectangle(_mx, _my, _x1 - 8, _r.block_y1, _x2 + 8, _r.block_y2);
}

/// @description La souris était dans le sous-menu et en est sortie.
function debug_menu_quitte_scope(_arm, _inside) {
    if (_inside) return { arm: true, sortir: false };
    if (_arm) return { arm: false, sortir: true };
    return { arm: false, sortir: false };
}

function debug_menu_form_entrer(_form, _r) {
    _form.tier = "edit";
    _form.scope_arm = false;
    if (_r.kind == "pills" || _r.kind == "list") {
        _form.sub_focus = debug_menu_form_row_value(_r);
    } else if (_r.kind == "checklist") {
        _form.sub_focus = 0;
        _form.sub_scroll = 0;
    }
}

function debug_menu_form_visible_indices(_rows) {
    var _out = [];
    for (var i = 0; i < array_length(_rows); i++) {
        var _hidden = variable_struct_exists(_rows[i], "hidden") && _rows[i].hidden;
        if (!_hidden) array_push(_out, i);
    }
    return _out;
}

/// @description Index cliqué sur les pastilles ou la liste visible. -1 sinon.
function debug_menu_form_controle(_r, _scroll, _list_ok) {
    if (!mouse_check_button_pressed(mb_left) || !debug_menu_mouse_ready()) return -1;
    if (_r.kind == "pills") {
        var _x2 = variable_struct_exists(_r, "x2") ? _r.x2 : debug_menu_gw();
        return debug_menu_pills_under(_r.labels, _r.x1, _r.y, 8, _x2);
    }
    if (_r.kind == "checklist" || (_r.kind == "list" && _list_ok)) {
        return debug_menu_list_under(_r.count, _scroll, _r.x1, _r.y1, _r.x2, _r.y2, _r.row_h);
    }
    return -1;
}

/// @description Entre dans la ligne et applique le clic. true = la liste se referme.
function debug_menu_form_appliquer(_form, _r, _inst, _idx) {
    debug_menu_form_entrer(_form, _r);
    _form.sub_focus = _idx;
    _form.scope_arm = true;
    if (_r.kind == "pills") {
        debug_menu_form_row_set(_r, _inst, _idx);
        return false;
    }
    if (_r.kind == "list") {
        debug_menu_form_row_set(_r, _inst, _idx);
        return true;
    }
    if (_r.kind == "checklist") {
        debug_menu_form_row_toggle(_r, _inst, _idx);
    }
    return false;
}

function debug_menu_form_step(_form, _rows, _inst) {
    var _vis = debug_menu_form_visible_indices(_rows);
    var _vn = array_length(_vis);
    if (_vn <= 0) return { back: InputPressed(INPUT_VERB.PAUSE), exit_edit: false };
    if (!variable_struct_exists(_form, "scope_arm")) _form.scope_arm = false;

    var _back_screen = false;
    var _exit_edit = false;
    var _suivi = debug_menu_souris_suivi();
    var _under = -1;
    for (var _ui = 0; _ui < _vn; _ui++) {
        if (debug_menu_form_dans_scope(_rows[_vis[_ui]], _suivi.x, _suivi.y)) _under = _vis[_ui];
    }

    // Clic direct sur un contrôle, même si un autre sous-menu est ouvert.
    var _crow = -1;
    var _cidx = -1;
    for (var _ci = 0; _ci < _vn; _ci++) {
        var _cr = _rows[_vis[_ci]];
        var _sc = 0;
        var _list_ok = (_form.tier == "edit" && _form.row == _vis[_ci]);
        if (_list_ok) _sc = _form.sub_scroll;
        var _hitc = debug_menu_form_controle(_cr, _sc, _list_ok || _cr.kind != "list");
        if (_hitc >= 0) {
            _crow = _vis[_ci];
            _cidx = _hitc;
        }
    }
    if (_crow >= 0) {
        _form.row = _crow;
        _exit_edit = debug_menu_form_appliquer(_form, _rows[_crow], _inst, _cidx);
    } else if (_form.tier == "navigate") {
        if (InputPressed(INPUT_VERB.UP)) {
            var _pos = debug_menu_array_index(_vis, _form.row);
            if (_pos < 0) _pos = 0;
            _pos = (_pos + _vn - 1) mod _vn;
            _form.row = _vis[_pos];
        }
        if (InputPressed(INPUT_VERB.DOWN)) {
            var _pos2 = debug_menu_array_index(_vis, _form.row);
            if (_pos2 < 0) _pos2 = 0;
            _pos2 = (_pos2 + 1) mod _vn;
            _form.row = _vis[_pos2];
        }
        if (!debug_menu_array_contains(_vis, _form.row)) _form.row = _vis[0];

        if (_suivi.bouge && _under >= 0) _form.row = _under;

        if (InputPressed(INPUT_VERB.ACCEPT)) {
            debug_menu_form_entrer(_form, _rows[_form.row]);
        }
        if (InputPressed(INPUT_VERB.PAUSE)) _back_screen = true;

        if (_under >= 0 && mouse_check_button_pressed(mb_left) && debug_menu_mouse_ready()
        && _form.tier == "navigate") {
            _form.row = _under;
            debug_menu_form_entrer(_form, _rows[_form.row]);
        }
    } else {
        if (_under >= 0 && _under != _form.row) {
            _form.row = _under;
            debug_menu_form_entrer(_form, _rows[_under]);
            _form.scope_arm = true;
        }
        var _r = _rows[_form.row];
        var _suivi_e = debug_menu_souris_suivi();
        var _inside = debug_menu_form_dans_scope(_r, _suivi_e.x, _suivi_e.y);
        var _scope = debug_menu_quitte_scope(_form.scope_arm, _inside);
        _form.scope_arm = _scope.arm;
        if (_scope.sortir) _exit_edit = true;

        if (!_exit_edit && _r.kind == "pills") {
            var _labels = _r.labels;
            var _n = array_length(_labels);
            if (InputPressed(INPUT_VERB.LEFT)) _form.sub_focus = max(0, _form.sub_focus - 1);
            if (InputPressed(INPUT_VERB.RIGHT)) _form.sub_focus = min(_n - 1, _form.sub_focus + 1);
            var _rx2e = variable_struct_exists(_r, "x2") ? _r.x2 : debug_menu_gw();
            var _clk = debug_menu_pills_mouse(_labels, _form.sub_focus, _r.x1, _r.y, 8, _rx2e);
            if (_clk >= 0) _form.sub_focus = _clk;
            if (_suivi_e.bouge) {
                var _ph = debug_menu_pills_under(_labels, _r.x1, _r.y, 8, _rx2e);
                if (_ph >= 0) _form.sub_focus = _ph;
            }
            debug_menu_form_row_set(_r, _inst, _form.sub_focus);
        } else if (!_exit_edit && _r.kind == "list") {
            var _cnt = _r.count;
            var _visl = variable_struct_exists(_r, "visible_rows") ? _r.visible_rows : _cnt;
            var _nav = debug_menu_list_step(_form.sub_focus, _cnt, 0, _visl, false, false);
            _form.sub_focus = _nav.focus;
            if (_suivi_e.bouge) {
                var _hl = debug_menu_list_under(_cnt, 0, _r.x1, _r.y1, _r.x2, _r.y2, _r.row_h);
                if (_hl >= 0) _form.sub_focus = _hl;
            }
            var _clkl = debug_menu_list_mouse(_cnt, 0, _r.x1, _r.y1, _r.x2, _r.y2, _r.row_h);
            if (_clkl >= 0) {
                _form.sub_focus = _clkl;
                debug_menu_form_row_set(_r, _inst, _clkl);
                _exit_edit = true;
            } else if (_nav.confirm) {
                debug_menu_form_row_set(_r, _inst, _form.sub_focus);
                _exit_edit = true;
            }
        } else if (!_exit_edit && _r.kind == "checklist") {
            var _cntc = _r.count;
            var _visc = variable_struct_exists(_r, "visible_rows") ? _r.visible_rows : 8;
            var _navc = debug_menu_list_step(_form.sub_focus, _cntc, _form.sub_scroll, _visc, false, false);
            _form.sub_focus = _navc.focus;
            _form.sub_scroll = _navc.scroll;
            if (_suivi_e.bouge) {
                var _hc = debug_menu_list_under(_cntc, _form.sub_scroll, _r.x1, _r.y1, _r.x2, _r.y2, _r.row_h);
                if (_hc >= 0) _form.sub_focus = _hc;
            }
            if (_navc.confirm) debug_menu_form_row_toggle(_r, _inst, _form.sub_focus);
            var _clkc = debug_menu_list_mouse(_cntc, _form.sub_scroll, _r.x1, _r.y1, _r.x2, _r.y2, _r.row_h);
            if (_clkc >= 0) {
                _form.sub_focus = _clkc;
                debug_menu_form_row_toggle(_r, _inst, _clkc);
            }
        }

        if (InputPressed(INPUT_VERB.PAUSE)) _exit_edit = true;
    }

    if (_exit_edit) {
        _form.tier = "navigate";
        _form.sub_focus = 0;
        _form.sub_scroll = 0;
        _form.scope_arm = false;
    }

    if (!debug_menu_array_contains(_vis, _form.row)) _form.row = _vis[0];

    return { back: _back_screen, exit_edit: _exit_edit };
}

function debug_menu_form_draw(_form, _rows, _x1, _x2, _inst) {
    draw_set_font(fnt_base);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    for (var i = 0; i < array_length(_rows); i++) {
        var _r = _rows[i];
        if (variable_struct_exists(_r, "hidden") && _r.hidden) continue;

        var _nav_sel = (_form.tier == "navigate" && _form.row == i);
        var _editing = (_form.tier == "edit" && _form.row == i);
        var _dim = (_form.tier == "edit" && !_editing)
            || (_form.tier == "navigate" && !_nav_sel);

        if (_nav_sel) {
            draw_set_color(DBG_MENU_COL_SEL);
            draw_rectangle(_x1, _r.block_y1, _x2, _r.block_y2, false);
            draw_set_color(DBG_MENU_COL_SEL_BRD);
            draw_rectangle(_x1, _r.block_y1, _x2, _r.block_y2, true);
        } else if (_form.tier == "navigate" && debug_menu_form_dans_scope(_r, device_mouse_x_to_gui(0), device_mouse_y_to_gui(0))) {
            draw_set_alpha(0.55);
            draw_set_color(make_color_rgb(36, 48, 78));
            draw_rectangle(_x1, _r.block_y1, _x2, _r.block_y2, false);
            draw_set_alpha(1);
            draw_set_color(DBG_MENU_COL_BORDER);
            draw_rectangle(_x1, _r.block_y1, _x2, _r.block_y2, true);
        }

        draw_set_color(_dim ? make_color_rgb(90, 100, 120) : DBG_MENU_COL_ACCENT);
        debug_menu_draw_text_clipped(_x1 + 12, _r.block_y1 + 6, _r.label, _x2 - _x1 - 24, 20);

        if (_nav_sel) {
            draw_set_color(DBG_MENU_COL_MUT);
            draw_text(_x2 - 168, _r.block_y1 + 6, "Entrée ▸");
        }
        if (_editing) {
            draw_set_color(make_color_rgb(255, 220, 120));
            draw_text(_x2 - 220, _r.block_y1 + 6, "sortir · Échap");
        }

        if (_r.kind == "pills") {
            var _pf = _editing ? _form.sub_focus : debug_menu_form_row_value(_r);
            var _rx2d = variable_struct_exists(_r, "x2") ? _r.x2 : _x2;
            debug_menu_draw_pills(_r.labels, _pf, _r.x1, _r.y, 8, _dim && !_nav_sel, _rx2d);
        } else if (_r.kind == "list" && _editing) {
            var _items = debug_menu_form_row_items(_r);
            debug_menu_draw_list(_items, _form.sub_focus, 0, _r.x1, _r.y1, _r.x2, _r.y2, _r.row_h);
        } else if (_r.kind == "list") {
            var _items_p = debug_menu_form_row_items(_r);
            var _ix = debug_menu_form_row_value(_r);
            if (_ix < array_length(_items_p)) {
                draw_set_color(DBG_MENU_COL_MUT);
                debug_menu_draw_text_clipped(_r.x1, _r.y1, _items_p[_ix], _x2 - _r.x1 - 16, 36);
            }
        } else if (_r.kind == "checklist") {
            var _items2 = debug_menu_form_row_items(_r);
            var _ff = _editing ? _form.sub_focus : 0;
            var _sc = _editing ? _form.sub_scroll : 0;
            debug_menu_draw_list(_items2, _ff, _sc, _r.x1, _r.y1, _r.x2, _r.y2, _r.row_h);
        }
    }
    draw_set_color(c_white);
}

/// @param _dimmed — pastilles non actives (autre sous-menu ouvert)
function debug_menu_draw_pills(_labels, _active, _x1, _y, _gap = 8, _dimmed = false, _x2 = undefined) {
    var _clicked = -1;
    if (_x2 == undefined) _x2 = _x1 + 2000;
    var _rects = debug_menu_pills_flow_layout(_labels, _x1, _y, _x2, _gap);
    var mx = device_mouse_x_to_gui(0);
    var my = device_mouse_y_to_gui(0);
    var _press = mouse_check_button_pressed(mb_left) && debug_menu_mouse_ready();
    draw_set_font(fnt_base);
    draw_set_alpha(_dimmed ? 0.45 : 1);
    for (var i = 0; i < array_length(_rects); i++) {
        var _r = _rects[i];
        var _on = (i == _active);
        var _hov = point_in_rectangle(mx, my, _r.x1, _r.y1, _r.x2, _r.y2);
        var _w = _r.x2 - _r.x1;
        if (_on) draw_set_color(DBG_MENU_COL_SEL);
        else if (_hov && !_dimmed) draw_set_color(make_color_rgb(36, 48, 78));
        else draw_set_color(DBG_MENU_COL_PANEL);
        draw_rectangle(_r.x1, _r.y1, _r.x2, _r.y2, false);
        draw_set_color((_on || (_hov && !_dimmed)) ? DBG_MENU_COL_SEL_BRD : DBG_MENU_COL_BORDER);
        draw_rectangle(_r.x1, _r.y1, _r.x2, _r.y2, true);
        draw_set_color(_on ? DBG_MENU_COL_TEXT : DBG_MENU_COL_MUT);
        debug_menu_draw_text_clipped_center(_r.x1 + _w * 0.5, (_r.y1 + _r.y2) * 0.5, _r.label, _w - 12);
        if (!_dimmed && _press && point_in_rectangle(mx, my, _r.x1, _r.y1, _r.x2, _r.y2)) _clicked = i;
    }
    draw_set_alpha(1);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    return _clicked;
}

function debug_menu_nav_button_layout() {
    var gw = debug_menu_gw();
    var gh = debug_menu_gh();
    var _bw = min(220, max(180, floor(gw * 0.22)));
    var _bh = 48;
    var _y1 = gh - 76;
    var _y2 = _y1 + _bh;
    return {
        prev: { x1: 20, y1: _y1, x2: 20 + _bw, y2: _y2 },
        next: { x1: gw - 20 - _bw, y1: _y1, x2: gw - 20, y2: _y2 }
    };
}

/// @description Lance la carte overworld principale (zones.json).
function debug_menu_start_overworld() {
    global.game_paused = false;
    global.combat_libre_active = false;
    audio_group_load(audiogroup_default);
    zone_ensure_controller();
    if (room_exists(test_tiled)) {
        room_goto(test_tiled);
    } else if (room_exists(Debug_choix)) {
        room_goto(Debug_choix);
    }
}

/// @description Lance combat TB libre configuré.
function debug_menu_start_combat_libre() {
    global.scenario_pending = undefined;
    global.combat_libre_active = true;
    combat_libre_appliquer_mode(global.combat_libre);
    combat_libre_appliquer_difficulte(global.combat_libre);
    combat_libre_appliquer_ordre_equipes(global.combat_libre);
    combat_libre_appliquer_test_options(global.combat_libre);
    global.game_paused = false;
    room_goto(rm_test_tbRPG);
}

/// @description Combat preset depuis combats.json.
function debug_menu_start_combat_preset(_combat_id, _pvp = false, _ia = "") {
    global.scenario_pending = undefined;
    global.combat_libre_active = false;
    global.combat_id = _combat_id;
    global.combat_pvp = _pvp;
    if (_pvp) {
        global.combat_camp_humain = "";
        global.combat_ia_joueur = false;
        global.combat_ia_ennemi = false;
    } else {
        global.combat_camp_humain = "joueur";
        global.combat_ia_joueur = false;
        global.combat_ia_ennemi = true;
        combat_libre_appliquer_difficulte({ difficulte: variable_global_exists("debug_combat_difficulte") ? global.debug_combat_difficulte : "normal" });
        if (_ia != "") global.combat_ia_type = _ia;
    }
    global.game_paused = false;
    room_goto(rm_test_tbRPG);
}
