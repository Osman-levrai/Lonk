function scr_pause_tactical(){
	obj_enfant_irreel.actuel = false;
	obj_maman_irreel.pause = true;
	obj_maman_irreel.actuel = false;
	objCombat_tactical.mob_peut_bouger = false;
	objCombat_tactical.desactiver_ennemies();
}