if (!actif && !tjrs_visible) exit;

if (screen == "fin_apercu") {
    var _idx = variable_instance_exists(id, "fin_idx") ? fin_idx : 0;
    combat_fin_draw(combat_fin_apercu_modele(_idx));
    data_toast_draw();
    exit;
}

debug_menu_draw_backdrop();

var gw = debug_menu_gw();
var gh = debug_menu_gh();
var px1 = gw * 0.28;
var py1 = 100;
var px2 = gw * 0.72;
var py2 = debug_menu_content_bottom();

if (screen == "scenarios") {
    debug_menu_draw_header("Scénarios de test", "datafiles/data/scenarios.json · F5 recharge les données · F6 en combat relance");
    debug_menu_panel(px1, py1, px2, py2, "Choisir un scénario");
    var _labels = [];
    for (var i = 0; i < array_length(sc_ids); i++) array_push(_labels, scenario_nom(sc_ids[i]) + "  [" + sc_ids[i] + "]");
    if (array_length(_labels) == 0) {
        draw_set_color(DBG_MENU_COL_MUT);
        draw_text(px1 + 16, py1 + 40, "Aucun scénario dans scenarios.json");
    } else {
        var _sd = debug_menu_draw_list(_labels, sc_focus, sc_scroll, px1, py1 + 28, px2, py2 - 60, 44);
        sc_scroll = _sd.scroll;
        draw_set_color(DBG_MENU_COL_MUT);
        debug_menu_draw_text_clipped(px1 + 16, py2 - 52, scenario_objectif(sc_ids[sc_focus]), px2 - px1 - 32, 44);
    }
    debug_menu_draw_footer("↑↓ choisir · Entrée lancer · Échap retour");
    debug_menu_draw_nav_bar();
    var _nv = debug_menu_nav_button_layout();
    debug_menu_draw_button(_nv.prev.x1, _nv.prev.y1, _nv.prev.x2, _nv.prev.y2, "Retour", false, true);
    debug_menu_draw_button(_nv.next.x1, _nv.next.y1, _nv.next.x2, _nv.next.y2, "Lancer", true, array_length(sc_ids) > 0);
    data_toast_draw();
    exit;
}

if (screen == "aventure") {
    aventure_hub_draw(id);
    exit;
}

debug_menu_draw_header("LONK — Menu debug", "Tests overworld & combat · Z/Q/S/D ou flèches pour bouger en jeu · F5 recharge les données");

debug_menu_panel(px1, py1, px2, py2, "Choisir une action");
var _draw = debug_menu_draw_list(hub_items, focus, list_scroll, px1, py1 + 28, px2, py2, 44);
list_scroll = _draw.scroll;

if (variable_global_exists("data_validation") && array_length(global.data_validation) > 0) {
    draw_set_color(c_orange);
    draw_text(px1, py1 - 20, string(array_length(global.data_validation)) + " problème(s) de données — voir sortie [VALIDATION]");
}

debug_menu_draw_footer("↑↓ choisir une ligne · Entrée ou Continuer pour lancer");
debug_menu_draw_nav_bar();
var _nav = debug_menu_nav_button_layout();
var _can_go = (focus >= 0 && focus < array_length(hub_items));
debug_menu_draw_button(_nav.next.x1, _nav.next.y1, _nav.next.x2, _nav.next.y2, "Continuer", true, _can_go);
data_toast_draw();
