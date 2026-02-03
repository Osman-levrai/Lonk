// --- CONFIGURATION ---
// Liste exacte des verbes définis dans ton Input System (__input_config_verbs)
verb_list = [
    "left", 
    "right", 
    "up", 
    "down", 
    "jump", 
    "attack", 
    "dash", 
    "pause" // Ajoute tous tes verbes ici
];

// --- VARIABLES D'ÉTAT ---
selection_index = 0;       // Quelle ligne est sélectionnée (0 = premier verbe)
is_remapping = false;      // Est-ce qu'on est en train d'attendre une touche ?
remapping_verb = "";       // Le nom du verbe qu'on est en train de changer

// --- ESTHÉTIQUE ---
menu_x = display_get_gui_width() / 2;
menu_y = display_get_gui_height() / 4;
line_height = 50;          // Espace entre chaque ligne