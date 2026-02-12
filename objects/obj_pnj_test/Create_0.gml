event_inherited();

dialogues = [
    {
        id: "intro",
        condition: function(_i) { return !_i.parle_au_pnj; },
        box: { x: 50, y: 400, w: 700, h: 120, sprite: spr_rpg_proto_menu },
        casting: [
            { nom: "Héros", sprite: spr_dialogue_nour_normal, bg_sprite: spr_rpg_proto_menu, x: 200, y: 550, scale_x: 1 }
        ],
        lignes: [
            { id: 0, texte: { fr: "ZZAEDADDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDD", en: "" } },
            { id: 0, texte: { fr: "", en: "" }, sprite: spr_prot_test_rpg }
        ]
    },
    {
        id: "repeat",
        condition: function(_i) { return _i.parle_au_pnj; },
        box: { x: 50, y: 400, w: 700, h: 120, sprite: spr_rpg_proto_menu },
        casting: [
            { nom: "Héros", sprite: spr_dialogue_nour_normal, bg_sprite: spr_rpg_proto_menu, x: 200, y: 550, scale_x: 1 }
        ],
        lignes: [
            { id: 0, texte: { fr: "GOHHH", en: "" } }
        ]
    }
];