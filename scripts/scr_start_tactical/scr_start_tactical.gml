function scr_start_tactical(){
	obj_enfant_irreel.actuel = true;
	obj_maman_irreel.pause = false;
	objCombat_tactical.mob_peut_bouger = true;
	objCombat_tactical.activer_ennemmies();
}