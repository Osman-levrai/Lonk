// ============================================================
// scr_overworld_data — Overworld data-driven
// ============================================================

/// @description Formule de capture commune (temps réel ET tour par tour).
function capture_chance(_taux, _hp, _hp_max) {
    return clamp(_taux + (1 - _hp / max(1, _hp_max)) * (1 - _taux), 0.05, 0.95);
}

/// @description Sauvegarde la position du joueur avant un combat (retour au même endroit).
function overworld_sauver_position_joueur() {
    if (!instance_exists(player_parent)) return;
    var _p = instance_find(player_parent, 0);
    if (_p == noone) return;
    global.combat_retour_x = _p.x;
    global.combat_retour_y = _p.y;
    global.combat_retour_pending = true;
}

/// @description Restaure la position du joueur après retour de combat (appelé au Room Start).
function overworld_restaurer_position_joueur() {
    if (!variable_global_exists("combat_retour_pending") || !global.combat_retour_pending) return;
    global.combat_retour_pending = false;
    if (!instance_exists(player_parent)) return;
    // Replace le joueur actif (actuel) à la position sauvegardée
    with (player_parent) {
        var _ok = !variable_instance_exists(id, "actuel") || actuel;
        if (_ok) { x = global.combat_retour_x; y = global.combat_retour_y; }
    }
}

/// @description Prépare le lancement d'un combat TB depuis l'overworld.
function overworld_lancer_combat_tb(_combat_id) {
    overworld_sauver_position_joueur();
    global.combat_id  = _combat_id;
    global.combat_pvp = false;
    global.combat_retour_room = room;
    room_goto(rm_test_tbRPG);
}

/// @description Vérifie si un PNJ/dresseur de zone a déjà été vaincu.
function ow_est_vaincu(_ow_id) {
    if (_ow_id == "") return false;
    if (variable_global_exists("dresseurs_vaincus") && variable_struct_exists(global.dresseurs_vaincus, _ow_id)) return true;
    if (variable_global_exists("pnj_vaincus") && variable_struct_exists(global.pnj_vaincus, _ow_id)) return true;
    return false;
}

/// @description Marque un PNJ/dresseur de zone comme vaincu.
function ow_marquer_vaincu(_ow_id) {
    if (_ow_id == "") return;
    if (!variable_global_exists("pnj_vaincus")) global.pnj_vaincus = {};
    global.pnj_vaincus[$ _ow_id] = true;
}

function mob_creature_attach(_mob, _creature_id) {
    data_init();
    if (!instance_exists(_mob) || !variable_struct_exists(global.data_creatures, _creature_id)) return;
    var _d = global.data_creatures[$ _creature_id];
    _mob.creature_id  = _creature_id;
    _mob.creature_nom = _d.nom;
    _mob.taux_capture = variable_struct_exists(_d, "taux_capture") ? _d.taux_capture : 0.3;
    var _spr = data_sprite_from_string(_d.sprite);
    if (_spr != -1) _mob.sprite_index = _spr;
    if (variable_struct_exists(_d, "scale")) {
        _mob.image_xscale = _d.scale;
        _mob.image_yscale = _d.scale;
    }
}

function overworld_tenter_capture(_mob) {
    if (!instance_exists(_mob) || _mob.creature_id == "") return false;
    var _chance = capture_chance(_mob.taux_capture, _mob.hp, _mob.max_hp);
    if (random(1) < _chance) {
        if (instance_exists(obj_pc)) array_push(obj_pc.creatures, _mob.creature_id);
        if (variable_instance_exists(_mob, "ow_id") && _mob.ow_id != "") ow_marquer_vaincu(_mob.ow_id);
        zone_popup("Capturé !", _mob.x, _mob.y - 32, c_aqua);
        instance_destroy(_mob);
        return true;
    }
    zone_popup("Raté...", _mob.x, _mob.y - 32, c_red);
    return false;
}

function zone_popup(_texte, _x, _y, _col = c_white) {
    if (!instance_exists(obj_zone)) return;
    array_push(obj_zone.popups, { texte: _texte, x: _x, y: _y, col: _col, timer: 90 });
}

function __dialogue_resoudre_sprites(_d) {
    var _resoudre = function(_struct) {
        static _cles = ["idle_spr", "speak_spr", "bg_sprite", "sprite"];
        for (var k = 0; k < array_length(_cles); k++) {
            var _cle = _cles[k];
            if (variable_struct_exists(_struct, _cle) && is_string(_struct[$ _cle])) {
                var _spr = asset_get_index(_struct[$ _cle]);
                _struct[$ _cle] = (_spr != -1) ? _spr : noone;
            }
        }
    };
    if (variable_struct_exists(_d, "casting")) {
        for (var i = 0; i < array_length(_d.casting); i++) _resoudre(_d.casting[i]);
    }
    if (variable_struct_exists(_d, "lignes")) {
        for (var i = 0; i < array_length(_d.lignes); i++) _resoudre(_d.lignes[i]);
    }
    if (variable_struct_exists(_d, "box")) _resoudre(_d.box);
}

function dialogue_from_json(_dialogue_id) {
    data_init();
    if (!is_struct(global.data_dialogues) || !variable_struct_exists(global.data_dialogues, _dialogue_id)) return undefined;
    var _d = json_parse(json_stringify(global.data_dialogues[$ _dialogue_id]));
    if (!variable_struct_exists(_d, "box")) _d.box = { x: 50, y: 400, w: 700, h: 120 };
    if (!variable_struct_exists(_d, "casting")) _d.casting = [];
    __dialogue_resoudre_sprites(_d);
    return _d;
}

function dialogue_lancer(_dialogue_id, _pnj = noone) {
    var _d = dialogue_from_json(_dialogue_id);
    if (_d == undefined) return;
    if (!instance_exists(obj_dialogue_manager)) instance_create_depth(0, 0, -9999, obj_dialogue_manager);
    obj_dialogue_manager.demarrer_dialogue(_d, _pnj);
}

function cinematique_lancer(_cine_id) {
    data_init();
    if (!is_struct(global.data_cinematiques) || !variable_struct_exists(global.data_cinematiques, _cine_id)) return;
    if (instance_exists(obj_cinematique)) return;
    var _c = instance_create_depth(0, 0, -9999, obj_cinematique);
    _c.cine_id = _cine_id;
    _c.etapes = global.data_cinematiques[$ _cine_id].etapes;
}
