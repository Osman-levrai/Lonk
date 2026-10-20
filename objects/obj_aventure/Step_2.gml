// Fin de step : changer la taille de la room au Create remet la vue à zéro.
// voir docs/18-aventure.md
if (!variable_instance_exists(id, "pret") || !pret) exit;
aventure_tuiles_rechauffer();
aventure_camera_step(id, false);
if (variable_instance_exists(id, "mise") && mise) aventure_mise_step(id);
else aventure_suite_step(id);
