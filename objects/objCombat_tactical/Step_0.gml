// Create Event de objManagerCombat

if(mob_peut_bouger){
	if((!interface_fils.actif || interface_fils.tjrs_visible) && InputCheck(INPUT_VERB.PAUSE) &&  !menu_deja_activer && _enfant.actuel && interface_fils.timer_reset <=0){
		interface_fils.activer();
	}
	if(InputCheck(INPUT_VERB.RALENTI) && ralenti >0){
		room_speed = defaultRoomSpeed / RALENTISSEMENT;
		ralenti -= 1 * RALENTISSEMENT;
	} else{
		room_speed = defaultRoomSpeed;
	}
}