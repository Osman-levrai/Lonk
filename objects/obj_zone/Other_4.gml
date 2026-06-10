// obj_zone — Room Start
popups = [];
data_init();

var _nom_room = room_get_name(room);
zone_actuelle = undefined;
if (is_struct(global.data_zones) && variable_struct_exists(global.data_zones, _nom_room)) {
    zone_actuelle = global.data_zones[$ _nom_room];
}

// OST
var _ost_nom = (zone_actuelle != undefined && variable_struct_exists(zone_actuelle, "ost")) ? zone_actuelle.ost : "";
var _ost_idx = (_ost_nom != "") ? asset_get_index(_ost_nom) : -1;
if (_ost_idx != ost_actuel) {
    if (ost_instance != -1) { audio_stop_sound(ost_instance); ost_instance = -1; }
    if (_ost_idx != -1) ost_instance = audio_play_sound(_ost_idx, 1, true);
    ost_actuel = _ost_idx;
}

// Restaurer la position du joueur après un combat
overworld_restaurer_position_joueur();

if (zone_actuelle == undefined) exit;

// Mobs sauvages (capturables) — skip si déjà vaincu/capturé
if (variable_struct_exists(zone_actuelle, "mobs")) {
    for (var i = 0; i < array_length(zone_actuelle.mobs); i++) {
        var _def = zone_actuelle.mobs[i];
        var _mid = variable_struct_exists(_def, "id") ? _def.id : ("mob_" + string(i));
        if (ow_est_vaincu(_mid)) continue;
        var _mob = instance_create_depth(_def.x, _def.y, 0, obj_ennemie_TestD1);
        _mob.ow_id = _mid;
        mob_creature_attach(_mob, _def.creature);
    }
}

// Dresseurs ennemis
if (variable_struct_exists(zone_actuelle, "dresseurs")) {
    for (var i = 0; i < array_length(zone_actuelle.dresseurs); i++) {
        var _def = zone_actuelle.dresseurs[i];
        var _d = instance_create_depth(_def.x, _def.y, 0, obj_dresseur_ow);
        _d.ow_id          = _def.id;
        _d.dresseur_id    = _def.dresseur;
        _d.combat_id      = variable_struct_exists(_def, "combat") ? _def.combat : "";
        _d.cinematique_id = variable_struct_exists(_def, "cinematique") ? _def.cinematique : "";
        if (variable_struct_exists(_def, "portee")) _d.portee_interaction = _def.portee;
        _d.configurer();
    }
}

// PNJ ennemis (demander ou forcer)
if (variable_struct_exists(zone_actuelle, "pnj_ennemis")) {
    for (var i = 0; i < array_length(zone_actuelle.pnj_ennemis); i++) {
        var _def = zone_actuelle.pnj_ennemis[i];
        if (ow_est_vaincu(_def.id)) {
            // Afficher l'état vaincu à la même position
            var _v = instance_create_depth(_def.x, _def.y, 0, obj_pnj_ennemie);
            _v.ow_id = _def.id;
            _v.vaincu = true;
            _v.sprite_nom = variable_struct_exists(_def, "sprite") ? _def.sprite : "spr_ennemie_testD1";
            _v.configurer();
            continue;
        }
        var _pnj = instance_create_depth(_def.x, _def.y, 0, obj_pnj_ennemie);
        _pnj.ow_id           = _def.id;
        _pnj.nom             = variable_struct_exists(_def, "nom") ? _def.nom : { fr: _def.id, eng: _def.id, jap: "" };
        _pnj.sprite_nom      = variable_struct_exists(_def, "sprite") ? _def.sprite : "spr_ennemie_testD1";
        _pnj.comportement    = variable_struct_exists(_def, "comportement") ? _def.comportement : "demander";
        _pnj.combat_type     = variable_struct_exists(_def, "combat_type") ? _def.combat_type : "tb";
        _pnj.combat_id       = variable_struct_exists(_def, "combat") ? _def.combat : "";
        _pnj.creature_id     = variable_struct_exists(_def, "creature") ? _def.creature : "";
        _pnj.dialogue_avant  = variable_struct_exists(_def, "dialogue_avant") ? _def.dialogue_avant : "";
        _pnj.cinematique_id  = variable_struct_exists(_def, "cinematique") ? _def.cinematique : "";
        _pnj.portee          = variable_struct_exists(_def, "portee") ? _def.portee : 100;
        _pnj.configurer();
    }
}
