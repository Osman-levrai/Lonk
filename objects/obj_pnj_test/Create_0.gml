event_inherited();
save_id = "pnj_01";

dialogues=[
  { id:"intro", condition:function(_i){return !check_npc_state("pnj_01");},
    box:{x:50,y:230,w:540,h:100,sprite:spr_rpg_proto_menu},
    casting:[
      {nom:"PNJ", idle_spr:spr_dialogue_nour_normal, speak_spr:spr_dialogue_nour_normal, bg_sprite:spr_rpg_proto_menu, x:620, y:300, scale_x:1},
      {nom:"GOH", idle_spr:spr_dialogue_nour_normal, speak_spr:spr_dialogue_nour_normal, bg_sprite:spr_rpg_proto_menu, x:320, y:300, scale_x:1}
    ],
    lignes:[
      {id:0,texte:{fr:"[jitter][rainbow] GGGGGGGGGGGGGGGGGGGGGGGGGGGSFSF[/]",en:""}},
      {id:1,texte:{fr:"[c_green][s=2]FZZFDZFFZ[/] [c_green][s=2]FZZFDZFFZ[/] [c_green][s=2]FZZFDZFFZ[/] [c_green][s=2]FZZFDZFFZ[/] [c_green][s=2]FZZFDZFFZ[/] ",en:""},no_skip:true},
      {id:0,texte:{fr:"[jitter]OKKKK[/]",en:""}}
    ]},
  { id:"repeat", condition:function(_i){return check_npc_state("pnj_01");},
    box:{x:50,y:230,w:540,h:100,sprite:spr_box},
    casting:[
      {nom:"PNJ", idle_spr:spr_dialogue_nour_normal, speak_spr:spr_dialogue_nour_normal, bg_sprite:spr_rpg_proto_menu, x:620, y:300, scale_x:1},
      {nom:"GOH", idle_spr:spr_dialogue_nour_normal, speak_spr:spr_dialogue_nour_normal, bg_sprite:spr_rpg_proto_menu, x:320, y:300, scale_x:1}
    ],
    lignes:[
      {id:0,texte:{fr:"[jitter][rainbow] GGGGGGGGGGGGGGGGGGGGGGGGGGGSFSF[/]",en:""}},
      {id:1,texte:{fr:"[c_green][s=2]FZZFDZFFZ[/] [c_green][s=2]FZZFDZFFZ[/] [c_green][s=2]FZZFDZFFZ[/] [c_green][s=2]FZZFDZFFZ[/] [c_green][s=2]FZZFDZFFZ[/] ",en:""}},
      {id:0,texte:{fr:"[jitter]OKKKK[/]",en:""}}
    ]}
];