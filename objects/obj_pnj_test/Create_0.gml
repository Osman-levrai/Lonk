event_inherited();

dialogues = [
    {
        id: "intro",
        condition: function(_i) { return !_i.parle_au_pnj; },
        box: { x: 50, y: 600, w: 700, h: 120, sprite: spr_rpg_proto_menu },
        casting: [
            { nom: "PNJ", idle_spr: spr_dialogue_nour_normal, speak_spr: spr_dialogue_nour_normal, bg_sprite: spr_rpg_proto_menu, x: 200, y: 550, scale_x: 1 },
            { nom: "GOH", idle_spr: spr_dialogue_nour_normal, speak_spr: spr_dialogue_nour_normal, bg_sprite: spr_rpg_proto_menu, x: 400, y: 550, scale_x: 1 }
        ],
        lignes: [
            { id: 0, texte: { fr: "ZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBB", en: "" } },
            { id: 1, texte: { fr: "ZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBB", en: "" } },
            { id: 1, texte: { fr: "ZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBB", en: "" } }
        ]
    },
    {
        id: "repeat",
        condition: function(_i) { return _i.parle_au_pnj; },
        box: { x: 50, y: 400, w: 700, h: 120, sprite: spr_rpg_proto_menu },
        casting: [
            { nom: "PNJ", idle_spr: spr_dialogue_nour_normal, speak_spr: spr_dialogue_nour_normal, bg_sprite: spr_rpg_proto_menu, x: 200, y: 550, scale_x: 1 },
            { nom: "GOH", idle_spr: spr_dialogue_nour_normal, speak_spr: spr_dialogue_nour_normal, bg_sprite: spr_rpg_proto_menu, x: 400, y: 550, scale_x: 1 }
        ],
        lignes: [
            { id: 0, texte: { fr: "ZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBB", en: "" } },
            { id: 1, texte: { fr: "ZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBBZOBBBB", en: "" } }
        ]
    }
];