/// === RÉFÉRENCE JOUEUR ===
player = player_parent;

/// === VARIABLES D'ÉTAT ===
parle_au_pnj = false;

/// === DIALOGUE STATE ===
langue = "fr";
visible_dialogue = false;
dialogue_index = 0;

/// === TEXTE ===
dialogue_complet = "";
dialogue_affiche = "";
char_index = 0;
char_timer = 0;
dialogue_vitesse = 1;

/// === BOX ===
box_x1 = 50;
box_y1 = 400;
box_x2 = 750;
box_y2 = 520;
max_width = box_x2 - box_x1 - 40;

/// === SPRITES DE DIALOGUE (OPTIONNEL) ===
sprites_dialogue = [
    spr_dialogue_nour_normal
];
sprite_dialogue_index = -1;

/// === DIALOGUES STRUCTURÉS (STYLE TWINE) ===
dialogues = [
    {
        id: "intro",
        condition: function() {
            return parle_au_pnj;
        },
        lignes: [
            { texte: "Bonjour, aventurier !", sprite: 0 },
            { texte: "Il fait beau aujourd’hui.", sprite: 0 }
        ]
    },
    {
        id: "deja_vu",
        condition: function() {
            return parle_au_pnj;
        },
        lignes: [
            { texte: "Ah, c’est encore toi.", sprite: 0 }
        ]
    }
];

/// === DIALOGUE ACTIF ===
dialogue_actif = noone;
