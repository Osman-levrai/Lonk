if(actif){
	show_debug_message("Zeub")
	visible = true
	x = mere.x
	y = mere.y
	if(InputReleased(INPUT_VERB.CANCEL)){
		show_debug_message("Bas");
		mere.mode_ia = false;
		mere.choix ="BAS"
		mere.temps_instruction = 160;
	}
	else if(InputReleased(INPUT_VERB.ACCEPT)){
		show_debug_message("Droite");
		mere.mode_ia = false;
		mere.choix ="DROITE"
		mere.temps_instruction = 160;
	}
	else if(InputReleased(INPUT_VERB.SPECIAL)){
		show_debug_message("Haut");
		mere.mode_ia = false;
		mere.choix ="HAUT"
		mere.temps_instruction = 160;
	}
	else if(InputReleased(INPUT_VERB.ACTION)){
		show_debug_message("Gauche");
		mere.mode_ia = false;
		mere.choix ="GAUCHE"
		mere.temps_instruction = 160;
	}

} else{
	visible = false;
}