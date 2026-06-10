// obj_zone — Room Start : applique la définition de la zone (zones.json, clé = nom de la room)
popups = [];
data_init();

var _nom_room = room_get_name(room);
zone_actuelle = undefined;
if (is_struct(global.data_zones) && variable_struct_exists(global.data_zones, _nom_room)) {
    zone_actuelle = global.data_zones[$ _nom_room];
}

// --- OST de la zone ---
var _ost_nom = (zone_actuelle != undefined && variable_struct_exists(zone_actuelle, "ost")) ? zone_actuelle.ost : "";
var _ost_idx = (_ost_nom != "") ? asset_get_index(_ost_nom) : -1;
if (_ost_idx != ost_actuel) {
    if (ost_instance != -1) { audio_stop_sound(ost_instance); ost_instance = -1; }
    if (_ost_idx != -1) ost_instance = audio_play_sound(_ost_idx, 1, true);
    ost_actuel = _ost_idx;
}

if (zone_actuelle == undefined) exit;

// --- Mobs sauvages (capturables, mêmes taux que le combat TB) ---
if (variable_struct_exists(zone_actuelle, "mobs")) {
    var _mobs = zone_actuelle.mobs;
    for (var i = 0; i < array_length(_mobs); i++) {
        var _def = _mobs[i];
        var _mob = instance_create_depth(_def.x, _def.y, 0, obj_ennemie_TestD1);
        mob_creature_attach(_mob, _def.creature);
    }
}

// --- Dresseurs ennemis ---
if (variable_struct_exists(zone_actuelle, "dresseurs")) {
    var _drs = zone_actuelle.dresseurs;
    for (var i = 0; i < array_length(_drs); i++) {
        var _def = _drs[i];
        var _d = instance_create_depth(_def.x, _def.y, 0, obj_dresseur_ow);
        _d.ow_id          = _def.id;
        _d.dresseur_id    = _def.dresseur;
        _d.combat_id      = variable_struct_exists(_def, "combat") ? _def.combat : "";
        _d.cinematique_id = variable_struct_exists(_def, "cinematique") ? _def.cinematique : "";
        _d.configurer();
    }
}
