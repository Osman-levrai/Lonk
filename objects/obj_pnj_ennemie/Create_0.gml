// obj_pnj_ennemie — PNJ ennemi placé dynamiquement via zones.json
//   "demander" : zone d'approche → le joueur accepte (ESPACE) pour combattre
//   "forcer"   : zone d'approche → combat lancé automatiquement

sound_typing     = snd_speach_text_test;

ow_id            = "";
nom              = { fr: "", eng: "", jap: "" };
sprite_nom       = "spr_ennemie_testD1";
comportement     = "demander";
combat_type      = "tb";        // "tb" | "rt"
combat_id        = "";
creature_id      = "";
dialogue_avant    = "";
dialogue_victoire = "";
cinematique_id    = "";

deplacement       = "statique"; // statique | errance | poursuite
vitesse_ow        = 1.2;
portee_aggro      = 220;
home_x            = 0;
home_y            = 0;
wander_radius     = 80;
wander_timer      = 0;
wander_tx         = 0;
wander_ty         = 0;
facing_x          = 0;
facing_y          = 1;
dialogue_force_fait = false;

portee            = 100;
vaincu            = false;
cooldown          = 0;
joueur_proche     = false;
capture_cooldown  = 0;
taux_capture      = 0.3;
hp                = 50;
max_hp            = 50;

configurer = function() {
    data_init();
    vaincu = ow_est_vaincu(ow_id);
    home_x = x; home_y = y;
    wander_tx = x; wander_ty = y;
    if (sprite_nom != "") {
        var _spr = asset_get_index(sprite_nom);
        if (_spr != -1) sprite_index = _spr;
    }
    if (creature_id != "" && variable_struct_exists(global.data_creatures, creature_id)) {
        mob_creature_attach(id, creature_id);
    }
    if (variable_instance_exists(id, "ow_hp_def")) ow_appliquer_hp(id, ow_hp_def);
    if (vaincu) { image_alpha = 0.45; image_blend = c_gray; }
    depth = -bbox_bottom;
};

lancer_combat = function() {
    global.combat_source_dresseur = ow_id;
    if (combat_type == "rt") {
        data_init();
        if (array_length(global.ow_equipe) == 0) {
            zone_popup("Il vous faut au moins une créature !", x, y - 40, c_yellow);
            return;
        }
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
