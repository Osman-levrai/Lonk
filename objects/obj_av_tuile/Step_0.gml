if (!aventure_tuile_voir()) exit;
if (!tuile_anim_boucle) {
    var _dt = delta_time / 1000;
    if (_dt < 0) _dt = 0;
    if (_dt > 50) _dt = 50;
    tuile_anim_temps += _dt;
    var _suivi = instance_exists(obj_aventure) && variable_instance_exists(obj_aventure, "herbe_inst") && obj_aventure.herbe_inst == id;
    if (!_suivi && tuile_anim_temps >= tuile_frames_total && tuile_anim == "pousser" && tuile_issue != "combat") aventure_herbe_idle(id);
}
if (tuile_volant) aventure_volant_pas();
if (tuile_popup_pres) {
    aventure_popup_tuile_pas();
    if (tuile_popup_p > 0.02 || tuile_popup_alpha < 0.98) depth = -tuile_popup_sol;
}
if (tuile_popup_pres && (tuile_popup_p > 0.02 || tuile_popup_alpha < 0.98)) exit;
if (tuile_fige && (!tuile_herbe || joueur_est_dessus == aventure_herbe_pieds())) exit;
aventure_tuile_profondeur();
