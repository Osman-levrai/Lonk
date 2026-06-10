// obj_pnj_ennemie — PNJ ennemi placé dynamiquement via zones.json
//   "demander" : zone d'approche → le joueur accepte (ESPACE) pour combattre
//   "forcer"   : zone d'approche → combat lancé automatiquement

ow_id            = "";
nom              = { fr: "", eng: "", jap: "" };
sprite_nom       = "spr_ennemie_testD1";
comportement     = "demander";
combat_type      = "tb";        // "tb" | "rt"
combat_id        = "";
creature_id      = "";
dialogue_avant   = "";
cinematique_id   = "";

portee           = 100;
vaincu           = false;
cooldown         = 0;
etat             = "idle";
joueur_proche    = false;
capture_cooldown = 0;
taux_capture     = 0.3;
attend_dialogue  = false;

configurer = function() {
    data_init();
    vaincu = ow_est_vaincu(ow_id);
    if (sprite_nom != "") {
        var _spr = asset_get_index(sprite_nom);
        if (_spr != -1) sprite_index = _spr;
    }
    if (creature_id != "" && variable_struct_exists(global.data_creatures, creature_id)) {
        mob_creature_attach(id, creature_id);
    }
    if (vaincu) { image_alpha = 0.45; image_blend = c_gray; }
};

lancer_combat = function() {
    global.combat_source_dresseur = ow_id;
    if (combat_type == "rt") {
        overworld_sauver_position_joueur();
        global.combat_retour_room = room;
        var _ctrl = instance_find(objController, 0);
        if (instance_exists(_ctrl)) {
            ds_list_clear(_ctrl.list_mob);
            ds_list_clear(_ctrl.list_mob_pos);
            ds_list_add(_ctrl.list_mob, id);
            ds_list_add(_ctrl.list_mob_pos, [x, y]);
            _ctrl.combatTactical = true;
        }
        instance_destroy(id);
        room_goto(tactical);
    } else if (combat_id != "") {
        overworld_lancer_combat_tb(combat_id);
    }
};
