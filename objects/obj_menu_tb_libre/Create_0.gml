event_inherited();
pause_le_jeu = true;
data_init();
combat_libre_reset();
debug_menu_arm_mouse_block();

boutons = [];

phase = 0;              // 0 joueur, 1 ennemi, 2 mode, 3 test
phase_max = 0;
pane = "slots";
slot_focus = 0;
catalogue_focus = 0;
catalogue_scroll = 0;
catalogue_visible = 8;
fiche_state = data_fiche_state_create();

mode_ids = ["p1_ia", "ia_p1", "p1_p2"];
mode_focus = 0;
diff_focus = 1;
ia_focus = 0;
preset_focus = 0;       // 0 custom, 1 pokemon, 2 dynamique
ordre_focus = 0;        // 0 statique, 1 dynamique (équipe perso.)
gfx_focus = 0;
gfx_scroll = 0;
meca_focus = 0;
meca_scroll = 0;
menu_form = debug_menu_form_create();
ordre_preview_open = false;
ordre_preview_focus = 0;

gui_x = display_get_gui_width() / 2;
gui_y = display_get_gui_height() / 2;

tab_labels = ["Joueur", "Ennemi", "Mode", "Gameplay"];

camp_edit = function() {
    return (phase == 0) ? "joueur" : "ennemi";
};

liste_type = function() {
    return (slot_focus == 0) ? "dresseur" : "creature";
};

fiche_type_actuel = function() {
    if (pane == "catalogue" && phase < 2) {
        var _ids = combat_libre_liste_ids(liste_type());
        if (array_length(_ids) > 0 && catalogue_focus < array_length(_ids)) {
            return { type: liste_type(), id: _ids[catalogue_focus] };
        }
    }
    return { type: liste_type(), id: slot_id_actuel() };
};

camp_data = function(_camp) {
    return (_camp == "joueur") ? global.combat_libre.joueur : global.combat_libre.ennemi;
};

slot_id_actuel = function() {
    var _cd = camp_data(camp_edit());
    if (slot_focus == 0) return _cd.dresseur;
    return _cd.equipe[slot_focus - 1];
};

assigner_slot = function(_id) {
    var _camp = camp_edit();
    if (_camp == "joueur") {
        if (slot_focus == 0) global.combat_libre.joueur.dresseur = _id;
        else global.combat_libre.joueur.equipe[slot_focus - 1] = _id;
    } else {
        if (slot_focus == 0) global.combat_libre.ennemi.dresseur = _id;
        else global.combat_libre.ennemi.equipe[slot_focus - 1] = _id;
    }
    global.combat_libre.preset = "custom";
    global.combat_libre.test.preset = "custom";
    preset_focus = 0;
};

vider_slot = function() {
    assigner_slot("");
};

slot_labels = function() {
    var _cd = camp_data(camp_edit());
    var _lines = [];
    array_push(_lines, "Dresseur : " + combat_libre_nom("dresseur", _cd.dresseur));
    for (var i = 0; i < 3; i++) {
        array_push(_lines, "Créature " + string(i + 1) + " : " + combat_libre_nom("creature", _cd.equipe[i]));
    }
    return _lines;
};

catalogue_lines = function() {
    var _ids = combat_libre_liste_ids(liste_type());
    var _lines = [];
    for (var i = 0; i < array_length(_ids); i++) {
        var _id = _ids[i];
        var _nom = combat_libre_nom(liste_type(), _id);
        var _extra = (liste_type() == "creature") ? combat_libre_type_aff(_id) : "";
        array_push(_lines, _nom + (_extra != "" ? "  [" + _extra + "]" : ""));
    }
    return _lines;
};

graphique_option_lines = function() {
    var _defs = combat_libre_liste_graphismes_test();
    var _g = global.combat_libre.test.graphismes;
    var _lines = [];
    for (var i = 0; i < array_length(_defs); i++) {
        var _k = _defs[i].key;
        var _on = variable_struct_exists(_g, _k) ? _g[$ _k] : true;
        array_push(_lines, (_on ? "[X] " : "[ ] ") + _defs[i].fr + " — " + _defs[i].hint);
    }
    return _lines;
};

mecanique_option_lines = function() {
    var _defs = combat_libre_liste_mecaniques_test();
    var _m = global.combat_libre.test.mecaniques;
    var _lines = [];
    for (var i = 0; i < array_length(_defs); i++) {
        var _k = _defs[i].key;
        var _on = variable_struct_exists(_m, _k) ? _m[$ _k] : (_defs[i][$ "defaut"] ?? true);
        array_push(_lines, (_on ? "[X] " : "[ ] ") + _defs[i].fr + " — " + _defs[i].hint);
    }
    var _dbg = global.combat_libre.test.debug_combat;
    array_push(_lines, (_dbg ? "[X] " : "[ ] ") + "Console debug (F8, suivi auto)");
    return _lines;
};

toggle_graphique_focus = function(_focus) {
    var _defs = combat_libre_liste_graphismes_test();
    if (_focus >= array_length(_defs)) return;
    var _k = _defs[_focus].key;
    var _g = global.combat_libre.test.graphismes;
    _g[$ _k] = !(variable_struct_exists(_g, _k) ? _g[$ _k] : true);
};

toggle_mecanique_focus = function(_focus) {
    var _defs = combat_libre_liste_mecaniques_test();
    if (_focus < array_length(_defs)) {
        var _k = _defs[_focus].key;
        var _m = global.combat_libre.test.mecaniques;
        _m[$ _k] = !(variable_struct_exists(_m, _k) ? _m[$ _k] : (_defs[_focus][$ "defaut"] ?? true));
        return;
    }
    if (_focus == array_length(_defs)) {
        global.combat_libre.test.debug_combat = !global.combat_libre.test.debug_combat;
    }
};

sync_ordre_from_focus = function() {
    global.combat_libre.test.ordre_equipes = (ordre_focus == 1) ? "dynamique" : "statique";
};

on_preset_change = function(_idx) {
    preset_focus = _idx;
    switch (_idx) {
        case 1: combat_libre_appliquer_preset("pokemon"); break;
        case 2: combat_libre_appliquer_preset("dynamique"); break;
        default:
            global.combat_libre.preset = "custom";
            global.combat_libre.test.preset = "custom";
            break;
    }
    appliquer_ordre_slots();
};

on_ordre_change = function(_idx) {
    ordre_focus = _idx;
    sync_ordre_from_focus();
    appliquer_ordre_slots();
};

appliquer_ordre_slots = function() {
    if (ordre_focus == 1 || preset_focus == 2) {
        combat_libre_trier_camp_vitesse("joueur");
        combat_libre_trier_camp_vitesse("ennemi");
    }
};

mode_focus_uses_bot = function() {
    return mode_ids[clamp(mode_focus, 0, array_length(mode_ids) - 1)] != "p1_p2";
};

sync_mode_from_focus = function() {
    mode_focus = clamp(mode_focus, 0, array_length(mode_ids) - 1);
    global.combat_libre.mode = mode_ids[mode_focus];
    if (global.combat_libre.mode == "p1_p2") return;
    global.combat_libre.camp_humain = combat_libre_camp_humain_pour_mode(global.combat_libre.mode);
};

sync_diff_from_focus = function() {
    var _difs = combat_libre_liste_difficultes();
    diff_focus = clamp(diff_focus, 0, array_length(_difs) - 1);
    global.combat_libre.difficulte = _difs[diff_focus];
};

sync_ia_from_focus = function() {
    var _ias = ["aleatoire", "agressive", "defensive"];
    ia_focus = clamp(ia_focus, 0, 2);
    global.combat_libre.ia_type = _ias[ia_focus];
};

appliquer_preset_si_besoin = function() {
    on_preset_change(preset_focus);
    sync_ordre_from_focus();
};

mode_option_labels = function() {
    var _out = [];
    for (var i = 0; i < array_length(mode_ids); i++) {
        var _ml = combat_libre_libelle_mode(mode_ids[i]);
        array_push(_out, string(_ml[$ global.langue]));
    }
    return _out;
};

difficulte_pill_labels = function() {
    var _difs = combat_libre_liste_difficultes();
    var _out = [];
    for (var i = 0; i < array_length(_difs); i++) {
        var _dl = combat_libre_libelle_difficulte(_difs[i]);
        array_push(_out, string(_dl[$ global.langue]));
    }
    return _out;
};

ia_pill_labels = function() {
    var _ias = ["aleatoire", "agressive", "defensive"];
    var _out = [];
    for (var i = 0; i < array_length(_ias); i++) {
        var _il = combat_libre_libelle_ia(_ias[i]);
        array_push(_out, string(_il[$ global.langue]));
    }
    return _out;
};

mode_list_items_fn = function() {
    var _modes = mode_option_labels();
    var _out = [];
    for (var i = 0; i < array_length(_modes); i++) {
        array_push(_out, ((i == mode_focus) ? "● " : "○ ") + _modes[i]);
    }
    return _out;
};

form_set_mode_focus = function(_v) { mode_focus = _v; sync_mode_from_focus(); };
form_set_diff_focus = function(_v) { diff_focus = _v; sync_diff_from_focus(); };
form_set_ia_focus = function(_v) { ia_focus = _v; sync_ia_from_focus(); };
form_set_preset_focus = function(_v) { on_preset_change(_v); };
form_set_ordre_focus = function(_v) { on_ordre_change(_v); };

phase2_menu_rows = function() {
    var ox1 = debug_menu_gw() * 0.18 + 16;
    var ox2 = debug_menu_gw() * 0.82 - 16;
    var _mode_n = array_length(mode_ids);
    return [
        {
            label: "Mode de jeu",
            kind: "list",
            block_y1: 148, block_y2: 268,
            x1: ox1, x2: ox2, y1: 182, y2: 262, row_h: 40,
            count: _mode_n, visible_rows: _mode_n,
            value: mode_focus,
            items_lines: mode_list_items_fn(),
            set: form_set_mode_focus
        },
        {
            label: "Difficulté du bot",
            kind: "pills",
            hidden: !mode_focus_uses_bot(),
            block_y1: 276, block_y2: 348,
            x1: ox1, x2: ox2, y: 304,
            labels: difficulte_pill_labels(),
            value: diff_focus,
            set: form_set_diff_focus
        },
        {
            label: "Style de l'IA",
            kind: "pills",
            hidden: !mode_focus_uses_bot(),
            block_y1: 356, block_y2: 428,
            x1: ox1, x2: ox2, y: 384,
            labels: ia_pill_labels(),
            value: ia_focus,
            set: form_set_ia_focus
        }
    ];
};

phase3_menu_rows = function() {
    var ox1 = debug_menu_gw() * 0.18 + 16;
    var ox2 = debug_menu_gw() * 0.82 - 16;
    var _py2 = debug_menu_content_bottom();
    return [
        {
            label: "Preset d'équipes",
            kind: "pills",
            block_y1: 124, block_y2: 184,
            x1: ox1, x2: ox2, y: 152,
            labels: combat_libre_preset_labels(),
            value: preset_focus,
            set: form_set_preset_focus
        },
        {
            label: "Ordre des slots (vitesse)",
            kind: "pills",
            block_y1: 194, block_y2: 254,
            x1: ox1, x2: ox2, y: 222,
            labels: combat_libre_ordre_labels(),
            value: ordre_focus,
            set: form_set_ordre_focus
        },
        {
            label: "Graphismes",
            kind: "checklist",
            block_y1: 264, block_y2: 360,
            x1: ox1, x2: ox2, y1: 292, y2: 352, row_h: 26,
            count: array_length(combat_libre_liste_graphismes_test()),
            visible_rows: 3,
            items_lines: graphique_option_lines(),
            toggle: toggle_graphique_focus
        },
        {
            label: "Mécaniques & debug",
            kind: "checklist",
            block_y1: 368, block_y2: _py2 - 8,
            x1: ox1, x2: ox2, y1: 396, y2: _py2 - 16, row_h: 26,
            count: array_length(mecanique_option_lines()),
            visible_rows: 6,
            items_lines: mecanique_option_lines(),
            toggle: toggle_mecanique_focus
        }
    ];
};

load_options_focus_from_globals = function() {
    mode_focus = 0;
    for (var mi = 0; mi < array_length(mode_ids); mi++) {
        if (mode_ids[mi] == global.combat_libre.mode) mode_focus = mi;
    }
    var _difs = combat_libre_liste_difficultes();
    diff_focus = 1;
    for (var d = 0; d < array_length(_difs); d++) {
        if (_difs[d] == global.combat_libre.difficulte) diff_focus = d;
    }
    var _ias = ["aleatoire", "agressive", "defensive"];
    ia_focus = 0;
    for (var ia = 0; ia < 3; ia++) {
        if (_ias[ia] == global.combat_libre.ia_type) ia_focus = ia;
    }
    var _pr = global.combat_libre.test.preset;
    if (_pr == "pokemon") preset_focus = 1;
    else if (_pr == "dynamique") preset_focus = 2;
    else preset_focus = 0;
    ordre_focus = (variable_struct_exists(global.combat_libre.test, "ordre_equipes")
        && global.combat_libre.test.ordre_equipes == "dynamique") ? 1 : 0;
};

avancer_phase = function() {
    if (phase >= 3) return;
    phase++;
    phase_max = max(phase_max, phase);
    slot_focus = 0;
    catalogue_scroll = 0;
    pane = "slots";
    if (phase == 2) {
        load_options_focus_from_globals();
        debug_menu_form_reset(menu_form);
    }
    if (phase == 3) {
        load_options_focus_from_globals();
        debug_menu_form_reset(menu_form);
    }
};

reculer_phase = function() {
    if (phase > 0) {
        phase--;
        slot_focus = 0;
        catalogue_scroll = 0;
        pane = "slots";
    } else {
        quitter();
    }
};

lancer_combat = function() {
    sync_mode_from_focus();
    if (mode_focus_uses_bot()) {
        sync_diff_from_focus();
        sync_ia_from_focus();
    }
    appliquer_preset_si_besoin();
    debug_menu_start_combat_libre();
    instance_destroy();
};

ordre_preview_step = function() {
    if (phase != 3 || ordre_focus != 1) return;
    var gw = debug_menu_gw();
    var _bx1 = gw * 0.03;
    var _bx2 = _bx1 + 200;
    var _by1 = debug_menu_content_bottom() - 56;
    var _by2 = _by1 + 40;
    if (debug_menu_button_hit(_bx1, _by1, _bx2, _by2)) {
        ordre_preview_open = !ordre_preview_open;
        if (ordre_preview_open) ordre_preview_focus = 0;
    }
    if (!ordre_preview_open) return;
    var _prev = combat_libre_speed_order_preview();
    var _n = array_length(_prev);
    if (_n <= 0) return;
    if (InputPressed(INPUT_VERB.UP)) ordre_preview_focus = (ordre_preview_focus + _n - 1) mod _n;
    if (InputPressed(INPUT_VERB.DOWN)) ordre_preview_focus = (ordre_preview_focus + 1) mod _n;
    var _px1 = gw * 0.62;
    var _px2 = gw * 0.97;
    var _py1 = 124;
    var _py2 = debug_menu_content_bottom() - 64;
    var _clk = debug_menu_list_mouse(_n, 0, _px1 + 8, _py1 + 36, _px2 - 8, _py2, 32);
    if (_clk >= 0) ordre_preview_focus = _clk;
};

ordre_preview_draw = function() {
    if (phase != 3 || ordre_focus != 1) return;
    var gw = debug_menu_gw();
    var _bx1 = gw * 0.03;
    var _bx2 = _bx1 + 200;
    var _by1 = debug_menu_content_bottom() - 56;
    var _by2 = _by1 + 40;
    debug_menu_draw_button(_bx1, _by1, _bx2, _by2, ordre_preview_open ? "Masquer ordre" : "Ordre vitesse", true, true);
    if (!ordre_preview_open) return;
    var _prev = combat_libre_speed_order_preview();
    var _px1 = gw * 0.62;
    var _px2 = gw * 0.97;
    var _py1 = 124;
    var _py2 = debug_menu_content_bottom() - 64;
    debug_menu_panel(_px1, _py1, _px2, _py2, "Ordre si tout attaque (vit.)");
    var _lines = [];
    for (var i = 0; i < array_length(_prev); i++) {
        var _e = _prev[i];
        var _camp = (_e.camp == "joueur") ? "J" : "E";
        var _why = "";
        if (i > 0 && _prev[i - 1].vit > _e.vit) {
            _why = " (plus lent que " + string(_prev[i - 1].vit) + ")";
        } else if (i > 0 && _prev[i - 1].vit == _e.vit) {
            _why = " (égalité vit.)";
        }
        array_push(_lines, string(i + 1) + ". [" + _camp + "] " + _e.nom + " — Vit " + string(_e.vit) + _why);
    }
    debug_menu_draw_list(_lines, ordre_preview_focus, 0, _px1 + 8, _py1 + 36, _px2 - 8, _py2, 32);
};

quitter = function() {
    if (parent != noone && instance_exists(parent)) {
        parent.tjrs_visible = true;
        parent.activer();
    }
    instance_destroy();
};

activer();
mouse_attente_relachement = false;
input_attente_relachement = false;
focus = 0;
