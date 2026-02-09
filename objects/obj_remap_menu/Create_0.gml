// On utilise tes ENUMS/MACROS ici
verb_list = [
    INPUT_VERB.LEFT, 
    INPUT_VERB.RIGHT, 
    INPUT_VERB.GRAB, 
    INPUT_VERB.ATTACK, 
    INPUT_VERB.SWITCH,
	INPUT_VERB.SPECIAL,
	INPUT_VERB.SHIELD
];

// Pour l'affichage, il faudra une liste de noms correspondante (car on ne peut pas afficher un Enum directement)
verb_names = ["GAUCHE", "DROITE", "GRAB", "ATTAQUE", "SWITCH", "SPECIAL", "SHIELD"];

parent =noone;
selection = 0;
menu_x = display_get_gui_width() / 2;
menu_y = 100;
sep = 50;

verb_being_mapped = undefined;

