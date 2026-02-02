// Inherit the parent event
event_inherited();

dialogues = [
    {
        id: "intro",
        condition: function() {
            return !global.pnj.parle_au_pnj;
        },
        lignes: [
            { texte: "Mange mon zeub !", sprite: 0 },
            { texte: "GOHHDUJSQHDJsh.", sprite: 0 }
        ]
    },
    {
        id: "deja_vu",
        condition: function() {
            return global.pnj.parle_au_pnj;
        },
        lignes: [
            { texte: "Ah, c’est encore toi.", sprite: 0 }
        ]
    }
];