// ===============================
// Draw GUI Event — obj_menu_parent
// ===============================
aventure_gui_ortho();
if ((object_index == obj_menu_caractere_config || object_index == obj_menu_tactical)
&& aventure_room_mode() && room == aventure_room_cible()) exit;
if (!actif && !tjrs_visible) exit;

dessiner_boutons_gui();
