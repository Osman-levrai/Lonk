aventure_gui_ortho();
// Draw GUI End — rappel hub, analyse, et la colonne gauche au-dessus du ciblage.
// voir docs/17-analyse.md
combat_draw_hint_hub();
combat_analyse_draw();
if (!combat_analyse_ouverte() && variable_instance_exists(id, "menu_ciblage") && instance_exists(menu_ciblage)
&& menu_ciblage.actif && menu_ciblage.mode_ciblage == "planning") {
    combat_menu_draw_racine(id);
}
