if(is_active){
	obj_menu_tactical.actif = false;
	var actionner = keyboard_check_pressed(vk_enter);
	selection.visible =true;
	hud.visible =true;
	if(peut_bouger){
		if (keyboard_check_pressed(vk_right)) { plan_x += case_taille; _moved = true; }
	    else if (keyboard_check_pressed(vk_left)) { plan_x -= case_taille; _moved = true; }
	    else if (keyboard_check_pressed(vk_up)) { plan_y -= case_taille; _moved = true; }
	    else if (keyboard_check_pressed(vk_down)) { plan_y += case_taille; _moved = true; }
	}
	selection.x = plan_x;
	selection.y = plan_y;
	
	if(actionner && plan_x == round(mere.x / case_taille) * case_taille && plan_y == round(mere.y / case_taille) * case_taille){
		mere.mode_tactical = true;
		mere.pause = false;
		mere.clear_ombre();
		ds_list_clear(mere.directions_enregistrees);
		mere.initier_ombre();
		mere.play = false;
		mere.record = true;
		peut_bouger = false;
	}
	if(keyboard_check_pressed(quitter)){
		mere.play = true;
		mere.pause = false;
		mere.record = false;
	}
	if(mere.play && !mere.pause){
		selection.visible = false;
		hud.visible =false;
		objCombat_tactical.activer_ennemmies();
		objCombat_tactical.mob_peut_bouger = true;
		if(!initalisation){
			scr_start_tactical();
			initalisation = true;
			mere.mode_tactical = false;
		} else{
			room_speed = defaultRoomSpeed;
		}
		obj_menu_tactical.desactiver_boutons();
		
		peut_bouger = false;
		is_active = false;
	}
}