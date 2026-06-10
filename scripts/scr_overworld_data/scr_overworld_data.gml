// ============================================================
// scr_overworld_data — Overworld data-driven
//
// Relie l'overworld (combat temps réel) aux bases JSON :
//   - zones.json        : OST, mobs sauvages et dresseurs par room
//   - dialogues.json    : dialogues compatibles obj_dialogue_manager
//   - cinematiques.json : scènes scriptées (dialogue / combat / message / ost)
//
// La capture en temps réel utilise les MÊMES taux que le combat
// tour par tour (taux_capture dans creatures.json).
// ============================================================

/// @description Formule de capture commune (temps réel ET tour par tour).
/// @param {real} _taux Taux de base de la créature (creatures.json)
/// @param {real} _hp PV actuels
/// @param {real} _hp_max PV max
/// @returns {real} Chance entre 0.05 et 0.95
function capture_chance(_taux, _hp, _hp_max) {
    return clamp(_taux + (1 - _hp / max(1, _hp_max)) * (1 - _taux), 0.05, 0.95);
}

/// @description Attache l'identité d'une créature (creatures.json) à un mob temps réel.
/// @param {Id.Instance} _mob Instance du mob overworld (ex: obj_ennemie_TestD1)
/// @param {string} _creature_id Id de la créature dans creatures.json
/// @returns {undefined}
function mob_creature_attach(_mob, _creature_id) {
    data_init();
    if (!instance_exists(_mob) || !variable_struct_exists(global.data_creatures, _creature_id)) return;
    var _d = global.data_creatures[$ _creature_id];

    _mob.creature_id  = _creature_id;
    _mob.creature_nom = _d.nom;
    _mob.taux_capture = variable_struct_exists(_d, "taux_capture") ? _d.taux_capture : 0.3;
}

/// @description Tente une capture en temps réel (mêmes taux qu'en combat TB).
///              Succès : la créature rejoint le PC et le mob disparaît.
/// @param {Id.Instance} _mob Le mob ciblé (doit avoir creature_id)
/// @returns {bool} true si capturé
function overworld_tenter_capture(_mob) {
    if (!instance_exists(_mob) || _mob.creature_id == "") return false;

    var _chance = capture_chance(_mob.taux_capture, _mob.hp, _mob.max_hp);
    show_debug_message("[CAPTURE OW] Chance : " + string(_chance));

    if (random(1) < _chance) {
        if (instance_exists(obj_pc)) array_push(obj_pc.creatures, _mob.creature_id);
        zone_popup("Capturé !", _mob.x, _mob.y - 32, c_aqua);
        instance_destroy(_mob);
        return true;
    }
    zone_popup("Raté...", _mob.x, _mob.y - 32, c_red);
    return false;
}

/// @description Affiche un petit texte flottant dans le monde (géré par obj_zone).
/// @param {string} _texte Texte à afficher
/// @param {real} _x Position x monde
/// @param {real} _y Position y monde
/// @param {constant.Color} _col Couleur
/// @returns {undefined}
function zone_popup(_texte, _x, _y, _col = c_white) {
    if (!instance_exists(obj_zone)) return;
    array_push(obj_zone.popups, { texte: _texte, x: _x, y: _y, col: _col, timer: 90 });
}

/// @description Résout récursivement les noms de sprites (strings) d'un dialogue JSON.
/// @param {struct} _d Le dialogue (copie modifiable)
/// @returns {undefined}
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

/// @description Construit un dialogue exploitable par obj_dialogue_manager depuis dialogues.json.
/// @param {string} _dialogue_id Id du dialogue
/// @returns {struct|undefined} Le struct de dialogue, ou undefined si inconnu
function dialogue_from_json(_dialogue_id) {
    data_init();
    if (!is_struct(global.data_dialogues) || !variable_struct_exists(global.data_dialogues, _dialogue_id)) {
        show_debug_message("[DATA] Dialogue inconnu : " + string(_dialogue_id));
        return undefined;
    }
    // Copie profonde pour ne pas modifier la base globale (résolution sprites)
    var _d = json_parse(json_stringify(global.data_dialogues[$ _dialogue_id]));
    if (!variable_struct_exists(_d, "box")) _d.box = { x: 50, y: 400, w: 700, h: 120 };
    if (!variable_struct_exists(_d, "casting")) _d.casting = [];
    __dialogue_resoudre_sprites(_d);
    return _d;
}

/// @description Lance un dialogue défini dans dialogues.json.
/// @param {string} _dialogue_id Id du dialogue
/// @param {Id.Instance} _pnj PNJ source (optionnel, pour le son de voix)
/// @returns {undefined}
function dialogue_lancer(_dialogue_id, _pnj = noone) {
    var _d = dialogue_from_json(_dialogue_id);
    if (_d == undefined) return;
    if (!instance_exists(obj_dialogue_manager)) {
        instance_create_depth(0, 0, -9999, obj_dialogue_manager);
    }
    obj_dialogue_manager.demarrer_dialogue(_d, _pnj);
}

/// @description Lance une cinématique définie dans cinematiques.json.
/// @param {string} _cine_id Id de la cinématique
/// @returns {undefined}
function cinematique_lancer(_cine_id) {
    data_init();
    if (!is_struct(global.data_cinematiques) || !variable_struct_exists(global.data_cinematiques, _cine_id)) {
        show_debug_message("[DATA] Cinématique inconnue : " + string(_cine_id));
        return;
    }
    if (instance_exists(obj_cinematique)) return; // une seule à la fois

    var _c = instance_create_depth(0, 0, -9999, obj_cinematique);
    _c.cine_id = _cine_id;
    _c.etapes = global.data_cinematiques[$ _cine_id].etapes;
}
