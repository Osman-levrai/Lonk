if (!actif) exit;

var gw = debug_menu_gw();
var gh = debug_menu_gh();
var _py = 120;
var _py2 = debug_menu_content_bottom();

debug_menu_draw_backdrop();

var _phase_names = [
    "Composer l'équipe joueur",
    "Composer l'équipe adverse",
    "Mode & difficulté du bot",
    "Gameplay — presets & options"
];
debug_menu_draw_header("Combat sur mesure", "Étape " + string(phase + 1) + " / 4 — " + _phase_names[phase]);
debug_menu_draw_tabs(tab_labels, phase, gw * 0.5, 78, 10, phase_max);

if (phase < 2) {
    var px_slots = gw * 0.03;
    var pw_slots = gw * 0.28;
    var px_cat = gw * 0.32;
    var pw_cat = gw * 0.28;
    var px_f = gw * 0.62;
    var pw_f = gw * 0.35;

    var _slots = slot_labels();
    debug_menu_panel(px_slots, _py, px_slots + pw_slots, _py2, (pane == "slots") ? "Équipe" : "Équipe");
    debug_menu_draw_list(_slots, slot_focus, 0, px_slots, _py + 28, px_slots + pw_slots, _py2, 40);

    var _cat = catalogue_lines();
    debug_menu_panel(px_cat, _py, px_cat + pw_cat, _py2, (pane == "catalogue") ? "Catalogue" : "Catalogue");
    var _dc = debug_menu_draw_list(_cat, catalogue_focus, catalogue_scroll, px_cat, _py + 28, px_cat + pw_cat, _py2, 34);
    catalogue_scroll = _dc.scroll;

    var _ft = fiche_type_actuel();
    data_fiche_draw(px_f, _py, px_f + pw_f, _py2, _ft.type, _ft.id, fiche_state);

    debug_menu_draw_footer("Clic équipe ou catalogue, dans les deux sens · ←→ · Fiche : clic texte long · Tab = Suivant");
} else if (phase == 2) {
    var ox1 = gw * 0.18;
    var ox2 = gw * 0.82;
    debug_menu_panel(ox1, 118, ox2, _py2, "Mode & bot");
    debug_menu_form_draw(menu_form, phase2_menu_rows(), ox1, ox2, id);
    debug_menu_draw_footer("Souris : survol · clic entre · sortir de la zone quitte · ↑↓ · Échap");
} else {
    var ox1 = gw * 0.18;
    var ox2 = gw * 0.82;
    debug_menu_panel(ox1, 118, ox2, _py2, "Gameplay");
    debug_menu_form_draw(menu_form, phase3_menu_rows(), ox1, ox2, id);
    ordre_preview_draw();
    debug_menu_draw_footer("Souris : survol · sortir de la zone quitte le sous-menu · Suivant = lancer");
}

debug_menu_draw_nav_bar();
var _nav = debug_menu_nav_button_layout();
debug_menu_draw_button(_nav.prev.x1, _nav.prev.y1, _nav.prev.x2, _nav.prev.y2, "Précédent", false, true);
var _next_lbl = (phase >= 3) ? "Lancer le combat" : "Suivant";
debug_menu_draw_button(_nav.next.x1, _nav.next.y1, _nav.next.x2, _nav.next.y2, _next_lbl, true, true);
