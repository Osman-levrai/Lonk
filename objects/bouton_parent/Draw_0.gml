// En combat 3D, ce sprite serait plaqué sur le sol (spr_hud_config_test compris).
// Le menu le dessine en GUI via dessiner_boutons_gui.
if (variable_global_exists("aventure_horizon") && global.aventure_horizon) exit;
if (sprite_index == spr_hud_config_test || sprite_index == spr_hud_config_attaque || sprite_index == spr_hud_config_controle) exit;
draw_self();
