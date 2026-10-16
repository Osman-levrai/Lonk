if (!actif || timer_reset > 0) exit;

data_reload_handle_input();
if (scenario_poll_launch()) exit;

if (screen == "fin_apercu") {
    combat_fin_apercu_step(id);
    exit;
}

action_validee = false;
var _visible = 9;
var _n = array_length(hub_items);
var gw = debug_menu_gw();
var gh = debug_menu_gh();
var px1 = gw * 0.28;
var py1 = 100;
var px2 = gw * 0.72;
var py2 = debug_menu_content_bottom();

if (screen == "scenarios") {
    var _sn = array_length(sc_ids);
    var _sclk = debug_menu_list_mouse(_sn, sc_scroll, px1, py1 + 28, px2, py2 - 60, 44);
    if (_sclk >= 0) sc_focus = _sclk;
    sc_focus = debug_menu_list_suivre(sc_focus, _sn, sc_scroll, px1, py1 + 28, px2, py2 - 60, 44);
    var _snav = debug_menu_list_step(sc_focus, _sn, sc_scroll, _visible);
    sc_focus = _snav.focus;
    sc_scroll = _snav.scroll;
    if (_snav.back) {
        screen = "hub";
        input_attente_relachement = true;
        exit;
    }
    var _sl = debug_menu_nav_button_layout();
    var _sgo = debug_menu_button_hit(_sl.next.x1, _sl.next.y1, _sl.next.x2, _sl.next.y2, _sn > 0);
    var _sback = debug_menu_button_hit(_sl.prev.x1, _sl.prev.y1, _sl.prev.x2, _sl.prev.y2, true);
    if (_sback) { screen = "hub"; exit; }
    if ((_snav.confirm || _sclk >= 0 || _sgo) && _sn > 0) {
        input_attente_relachement = true;
        scenario_lancer(sc_ids[sc_focus]);
    }
    exit;
}

if (screen == "aventure") {
    aventure_hub_step(id);
    exit;
}

var _clk = debug_menu_list_mouse(_n, list_scroll, px1, py1 + 28, px2, py2, 44);
if (_clk >= 0) focus = _clk;
focus = debug_menu_list_suivre(focus, _n, list_scroll, px1, py1 + 28, px2, py2, 44);

var _nav = debug_menu_list_step(focus, _n, list_scroll, _visible);
focus = _nav.focus;
list_scroll = _nav.scroll;

var _layout = debug_menu_nav_button_layout();
var _btn_continue = debug_menu_button_hit(_layout.next.x1, _layout.next.y1, _layout.next.x2, _layout.next.y2, true);

var _confirm = _nav.confirm || (_clk >= 0) || _btn_continue;

if (_nav.back) {
    // Hub racine : Échap ne ferme pas (menu debug de démarrage)
    input_attente_relachement = true;
    exit;
}

if (!_confirm) exit;
input_attente_relachement = true;

switch (focus) {
    case 0:
        debug_menu_start_overworld();
        break;
    case 1:
        debug_menu_arm_mouse_block();
        var m = instance_create_layer(0, 0, "Instances", obj_menu_tb_libre);
        m.parent = id;
        actif = false;
        visible = false;
        break;
    case 2:
        debug_menu_start_combat_preset("test_dresseur", false);
        break;
    case 3:
        debug_menu_start_combat_preset("test_dresseur", false, "optimal");
        break;
    case 4:
        debug_menu_start_combat_preset("test_dresseur", true);
        break;
    case 5:
        debug_menu_start_combat_preset("test_sauvage", false);
        break;
    case 6:
        var cfg = instance_create_layer(0, 0, "Instances", obj_remap_menu);
        cfg.parent = id;
        actif = false;
        visible = false;
        break;
    case 7:
        sc_ids = scenario_liste_ids();
        sc_focus = 0;
        sc_scroll = 0;
        screen = "scenarios";
        debug_menu_arm_mouse_block();
        break;
    case 8:
        fin_idx = 0;
        screen = "fin_apercu";
        debug_menu_arm_mouse_block();
        break;
    case 9:
        av_focus = 0;
        screen = "aventure";
        aventure_charger_saves();
        debug_menu_arm_mouse_block();
        break;
}
