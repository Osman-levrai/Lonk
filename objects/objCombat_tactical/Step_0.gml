// Create Event de objManagerCombat

if(mob_peut_bouger){
	if((!interface_fils.actif || interface_fils.tjrs_visible) && InputCheck(INPUT_VERB.PAUSE) &&  !menu_deja_activer && _enfant.actuel && interface_fils.timer_reset <=0){
		interface_fils.activer();
	}
	if((personnage1.record || personnage2.record)){
		
		if(InputReleased(INPUT_VERB.DODGE)){auto_ralenti_record = (auto_ralenti_record == false)}
	}
	if((InputCheck(INPUT_VERB.RALENTI)|| ((personnage1.record || personnage2.record) && auto_ralenti_record))){
		if(personnage1.is_special_switch || personnage2.is_special_switch && temps_combo_timer >0){
			temps_combo_timer --;
			room_speed = defaultRoomSpeed / RALENTISSEMENT_CHOIX;
		}else if(ralenti >0){
			room_speed = defaultRoomSpeed / RALENTISSEMENT;
			ralenti -= 1 * RALENTISSEMENT;
		}
	} else if((personnage1.combo_mode || personnage2.combo_mode)){
		room_speed = defaultRoomSpeed /RALENTISSEMENT_CHOIX
	}else{
		room_speed = defaultRoomSpeed;
	}
}