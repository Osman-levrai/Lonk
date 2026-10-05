if (!actif || timer_reset > 0) exit;

action_validee = false;
var gw = debug_menu_gw();
var gh = debug_menu_gh();
var _tab_y = 78;
var _tab_click = debug_menu_tabs_mouse(tab_labels, gw * 0.5, _tab_y, phase_max);

if (_tab_click >= 0 && _tab_click != phase) {
    phase = _tab_click;
    if (phase < 2) {
        slot_focus = 0;
        catalogue_scroll = 0;
        pane = "slots";
    } else {
        load_options_focus_from_globals();
        debug_menu_form_reset(menu_form);
    }
    exit;
}

var _nav_act = debug_menu_nav_step(true, true);
var _want_prev = _nav_act.prev;
var _want_next = _nav_act.next;

if (_want_prev) {
    if (phase < 2 && pane == "catalogue") {
        pane = "slots";
    } else {
        reculer_phase();
    }
    exit;
}

var _py2 = debug_menu_content_bottom();
var _py = 120;

if (phase < 2) {
    var px_slots = gw * 0.03;
    var pw_slots = gw * 0.28;
    var px_cat = gw * 0.32;
    var pw_cat = gw * 0.28;

    var _slots = slot_labels();
    var _cat = catalogue_lines();
    var _cat_n = array_length(_cat);
    var _sn = array_length(_slots);

    if (InputPressed(INPUT_VERB.LEFT) || InputPressed(INPUT_VERB.RIGHT)) {
        pane = (pane == "slots") ? "catalogue" : "slots";
    }

    if (pane == "slots") {
        var _nav_s = debug_menu_list_step(slot_focus, _sn, 0, _sn);
        slot_focus = _nav_s.focus;
        if (_nav_s.back) { reculer_phase(); exit; }
        if (_nav_s.confirm) pane = "catalogue";
    } else {
        var _nav2 = debug_menu_list_step(catalogue_focus, _cat_n, catalogue_scroll, catalogue_visible);
        catalogue_focus = _nav2.focus;
        catalogue_scroll = _nav2.scroll;
        if (_nav2.back) pane = "slots";

        if (_nav2.confirm && _cat_n > 0) {
            var _ids = combat_libre_liste_ids(liste_type());
            assigner_slot(_ids[catalogue_focus]);
        }
    }

    var _clk = debug_menu_list_mouse(_sn, 0, px_slots, _py + 28, px_slots + pw_slots, _py2, 40);
    var _clk2 = debug_menu_list_mouse(_cat_n, catalogue_scroll, px_cat, _py + 28, px_cat + pw_cat, _py2, 34);
    if (_clk >= 0) {
        slot_focus = _clk;
        pane = "catalogue";
    } else {
        slot_focus = debug_menu_list_suivre(slot_focus, array_length(_slots), 0, px_slots, _py + 28, px_slots + pw_slots, _py2, 40);
    }
    if (_clk2 >= 0) {
        catalogue_focus = _clk2;
        pane = "catalogue";
        var _ids2 = combat_libre_liste_ids(liste_type());
        if (catalogue_focus < array_length(_ids2)) assigner_slot(_ids2[catalogue_focus]);
    } else {
        catalogue_focus = debug_menu_list_suivre(catalogue_focus, _cat_n, catalogue_scroll, px_cat, _py + 28, px_cat + pw_cat, _py2, 34);
    }

    if (pane == "catalogue" && keyboard_check_pressed(ord("V"))) vider_slot();

    var px_f = gw * 0.62;
    var pw_f = gw * 0.35;
    var _ft = fiche_type_actuel();
    data_fiche_step(px_f, _py, px_f + pw_f, _py2, _ft.type, _ft.id, fiche_state);

    if (_want_next) avancer_phase();
    exit;
}

if (phase == 2) {
    var _rows2 = phase2_menu_rows();
    var _f2 = debug_menu_form_step(menu_form, _rows2, id);
    if (_f2.back && menu_form.tier == "navigate") {
        reculer_phase();
        exit;
    }
    if (_want_next && menu_form.tier == "navigate") avancer_phase();
    exit;
}

// Phase 3 — gameplay
var _rows3 = phase3_menu_rows();
var _f3 = debug_menu_form_step(menu_form, _rows3, id);
if (_f3.back && menu_form.tier == "navigate") {
    reculer_phase();
    exit;
}
ordre_preview_step();
if (_want_next && menu_form.tier == "navigate") lancer_combat();
