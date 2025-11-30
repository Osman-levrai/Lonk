player = player_parent;
interact_key = ord("E");

// Variables de dialogue
langue = "fr";
visible_dialogue = false;
dialogue_index = 0;
dialogue_vitesse = 2; // plus petit = plus rapide

// Boîte de dialogue
box_x1 = 50;
box_y1 = 400;
box_x2 = 750;
box_y2 = 500;
max_width = box_x2 - box_x1 - 40;

// Texte animé
dialogue_complet = "";
dialogue_affiche = "";
char_index = 0;
char_timer = 0;

// Structure de dialogues
dialogues = ds_map_create();

var fr = [
    { texte: "Bonjour, aventurier ! Bonjour, aventurier ! Bonjour, aventurier ! Bonjour, aventurier ! Bonjour, aventurier !Bonjour, aventurier ! Bonjour, aventurier !", emotion: 0, type: "typewriter" },
    { texte: "Il fait beau aujourd’hui, non ?", emotion: 1, type: "typewriter" },
    { texte: "Bonne route et à bientôt !", emotion: 2, type: "typewriter" }
];
dialogues[? "fr"] = fr;
