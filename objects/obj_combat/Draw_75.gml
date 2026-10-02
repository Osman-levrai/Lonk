// Draw GUI End — rappel hub, et la colonne gauche au-dessus du ciblage.
combat_draw_hint_hub();
if (variable_instance_exists(id, "menu_ciblage") && instance_exists(menu_ciblage)
&& menu_ciblage.actif && menu_ciblage.mode_ciblage == "planning") {
    combat_menu_draw_racine(id);
}
