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
    data_init();
    if (array_length(global.ow_equipe) == 0) {
        if (instance_exists(player_parent)) {
            var _p = instance_find(player_parent, 0);
            if (_p != noone) zone_popup("Il vous faut au moins une créature !", _p.x, _p.y - 40, c_yellow);
        }
        return;
    }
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
    if (variable_struct_exists(_d, "stats")) {
        _mob.max_hp = _d.stats.hp;
        _mob.hp = _mob.max_hp;
    }
    creature_ow_appliquer(_mob, _creature_id, 0, 1, true);
}

/// @description Override HP overworld depuis zones.json (hp ou max_hp).
function ow_appliquer_hp(_inst, _def) {
    if (!instance_exists(_inst) || !is_struct(_def)) return;
    if (variable_struct_exists(_def, "max_hp")) {
        _inst.max_hp = max(1, real(_def.max_hp));
        _inst.hp = variable_struct_exists(_def, "hp")
            ? clamp(real(_def.hp), 0, _inst.max_hp)
            : _inst.max_hp;
        return;
    }
    if (variable_struct_exists(_def, "hp")) {
        _inst.max_hp = max(1, real(_def.hp));
        _inst.hp = _inst.max_hp;
    }
}

/// @description Barre de vie au-dessus d'une entité overworld.
function ow_draw_barre_hp(_x, _y, _sprite, _hp, _max_hp, _yscale = 1) {
    if (_max_hp <= 0) return;
    var bar_width = 40;
    var bar_height = 5;
    var bar_offset_y = sprite_get_bbox_top(_sprite) * abs(_yscale) - 12;
    var bx1 = _x - bar_width / 2;
    var bx2 = _x + bar_width / 2;
    var by1 = _y + bar_offset_y;
    var by2 = by1 + bar_height;
    var hp_ratio = clamp(_hp / _max_hp, 0, 1);
    var col = merge_color(c_red, c_lime, hp_ratio);
    draw_set_color(c_black);
    draw_rectangle(bx1 - 1, by1 - 1, bx2 + 1, by2 + 1, false);
    draw_set_color(make_color_rgb(40, 40, 40));
    draw_rectangle(bx1, by1, bx2, by2, false);
    draw_set_color(col);
    draw_rectangle(bx1, by1, bx1 + (bar_width * hp_ratio), by2, false);
    draw_set_color(c_white);
}

/// @description Ajoute une créature à l'équipe du joueur (max 6), sinon au PC.
function ow_capturer_creature(_creature_id) {
    data_init();
    if (_creature_id == "") return false;
    if (array_length(global.ow_equipe) < 6) {
        array_push(global.ow_equipe, _creature_id);
        return true;
    }
    if (instance_exists(obj_pc)) {
        array_push(obj_pc.creatures, _creature_id);
        return true;
    }
    return false;
}

function overworld_tenter_capture(_mob) {
    if (!instance_exists(_mob) || _mob.creature_id == "") return false;
    var _chance = capture_chance(_mob.taux_capture, _mob.hp, _mob.max_hp);
    if (random(1) < _chance) {
        ow_capturer_creature(_mob.creature_id);
        if (variable_instance_exists(_mob, "ow_id") && _mob.ow_id != "") ow_marquer_vaincu(_mob.ow_id);
        zone_popup("Capturé !", _mob.x, _mob.y - 32, c_aqua);
        instance_destroy(_mob);
        return true;
    }
    zone_popup("Raté...", _mob.x, _mob.y - 32, c_red);
    return false;
}

/// @description Action déclenchée à la fin d'un dialogue (choix ou fin.action).
function ow_dialogue_action(_pnj, _action) {
    if (_action == "" || _action == "rien") return;
    if (_action == "combat" || _action == "combat_force") {
        if (instance_exists(_pnj) && variable_instance_exists(_pnj, "lancer_combat")) _pnj.lancer_combat();
        return;
    }
    if (string_pos("dialogue:", _action) == 1) {
        dialogue_lancer(string_delete(_action, 1, 9), _pnj);
    }
}

/// @description Applique la section fin d'un dialogue JSON (sans choix).
function ow_dialogue_appliquer_fin(_pnj, _fin) {
    if (!is_struct(_fin)) return;
    if (variable_struct_exists(_fin, "action")) ow_dialogue_action(_pnj, _fin.action);
}

function zone_popup(_texte, _x, _y, _col = c_white) {
    if (!instance_exists(obj_zone)) return;
    array_push(obj_zone.popups, { texte: _texte, x: _x, y: _y, col: _col, timer: 90 });
}

function __dialogue_acteur_def(_acteur_id) {
    data_init();
    if (_acteur_id == "" || _acteur_id == undefined) return undefined;
    if (!is_struct(global.data_acteurs) || !variable_struct_exists(global.data_acteurs, _acteur_id)) return undefined;
    return global.data_acteurs[$ _acteur_id];
}

/// @description Résout { sprite } ou { etiquette } vers un asset sprite.
function dialogue_resoudre_sprite_ref(_acteur_def, _ref, _fallback = noone) {
    if (_ref == undefined) return _fallback;
    if (is_string(_ref)) {
        var _s = asset_get_index(_ref);
        return (_s != -1) ? _s : _fallback;
    }
    if (!is_struct(_ref)) return _fallback;
    if (variable_struct_exists(_ref, "sprite") && is_string(_ref.sprite)) {
        var _s2 = asset_get_index(_ref.sprite);
        return (_s2 != -1) ? _s2 : _fallback;
    }
    if (variable_struct_exists(_ref, "etiquette") && is_struct(_acteur_def)
        && variable_struct_exists(_acteur_def, "sprites") && is_array(_acteur_def.sprites)) {
        var _sprites = _acteur_def.sprites;
        for (var i = 0; i < array_length(_sprites); i++) {
            if (_sprites[i].etiquette == _ref.etiquette) {
                var _sn = _sprites[i].sprite;
                var _s3 = asset_get_index(_sn);
                return (_s3 != -1) ? _s3 : _fallback;
            }
        }
    }
    return _fallback;
}

function dialogue_vitesse_etiquette(_acteur_def, _ref, _fallback) {
    if (!is_struct(_ref) || !variable_struct_exists(_ref, "etiquette") || !is_struct(_acteur_def)) return _fallback;
    if (!variable_struct_exists(_acteur_def, "sprites") || !is_array(_acteur_def.sprites)) return _fallback;
    var _sprites = _acteur_def.sprites;
    for (var i = 0; i < array_length(_sprites); i++) {
        if (_sprites[i].etiquette == _ref.etiquette && variable_struct_exists(_sprites[i], "vitesse"))
            return real(_sprites[i].vitesse);
    }
    return _fallback;
}

function dialogue_son_id_vers_asset(_acteur_def, _son_id) {
    if (_son_id == "" || _son_id == undefined || !is_struct(_acteur_def)) return -1;
    if (!variable_struct_exists(_acteur_def, "sons") || !is_array(_acteur_def.sons)) return -1;
    var _sons = _acteur_def.sons;
    for (var i = 0; i < array_length(_sons); i++) {
        if (_sons[i].id == _son_id) {
            var _nom = _sons[i].sound;
            var _idx = asset_get_index(_nom);
            if (_idx != -1) return _idx;
            return zone_sound_from_name(_nom);
        }
    }
    return -1;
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
        if (variable_struct_exists(_struct, "parole") && is_struct(_struct.parole)
            && variable_struct_exists(_struct.parole, "sprite") && is_string(_struct.parole.sprite)) {
            var _ps = asset_get_index(_struct.parole.sprite);
            _struct.parole.sprite = (_ps != -1) ? _ps : noone;
        }
        if (variable_struct_exists(_struct, "attente") && is_struct(_struct.attente)
            && variable_struct_exists(_struct.attente, "sprite") && is_string(_struct.attente.sprite)) {
            var _as = asset_get_index(_struct.attente.sprite);
            _struct.attente.sprite = (_as != -1) ? _as : noone;
        }
    };
    if (variable_struct_exists(_d, "casting")) {
        for (var i = 0; i < array_length(_d.casting); i++) _resoudre(_d.casting[i]);
    }
    if (variable_struct_exists(_d, "lignes")) {
        for (var j = 0; j < array_length(_d.lignes); j++) {
            var _ln = _d.lignes[j];
            _resoudre(_ln);
            if (variable_struct_exists(_ln, "acteurs")) {
                var _names = variable_struct_get_names(_ln.acteurs);
                for (var a = 0; a < array_length(_names); a++) {
                    var _ast = _ln.acteurs[$ _names[a]];
                    if (is_struct(_ast)) _resoudre(_ast);
                }
            }
        }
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

/// @description Garantit le contrôleur de zone persistant (OST, spawns data-driven).
function zone_ensure_controller() {
    if (!instance_exists(obj_zone)) instance_create_depth(0, 0, -10000, obj_zone);
}

/// @description Résout un nom de son JSON vers l'index d'asset (fallback sur les constantes GM).
function zone_sound_from_name(_nom) {
    if (_nom == "") return -1;
    var _idx = asset_get_index(_nom);
    if (_idx != -1) return _idx;
    // asset_get_index peut échouer sur certains builds ; les constantes compilent toujours
    switch (_nom) {
        case "snd_ambiant_test1":    return snd_ambiant_test1;
        case "snd_speach_text_test": return snd_speach_text_test;
        default:                     return -1;
    }
}

/// @description Depth overworld standard : pieds du sprite devant le fond.
function zone_apply_depth(_inst) {
    with (_inst) {
        if (sprite_index != -1) depth = -bbox_bottom;
    }
}

/// @description Lance ou coupe l'OST de la zone (gère preload + reprise si coupée).
function zone_play_ost(_ctrl, _ost_nom) {
    with (_ctrl) {
        ost_pending_nom = _ost_nom;
        alarm[0] = 1;
    }
}

/// @description Alarme obj_zone — lecture OST (retry si le stream n'est pas prêt).
function zone_ost_alarm() {
    audio_group_load(audiogroup_default);

    var _ost_nom = variable_instance_exists(id, "ost_pending_nom") ? ost_pending_nom : "";
    var _ost_idx = zone_sound_from_name(_ost_nom);

    if (_ost_idx == -1) {
        if (_ost_nom != "") show_debug_message("[ZONE] OST introuvable : " + _ost_nom);
        if (ost_instance != -1) { audio_stop_sound(ost_instance); ost_instance = -1; }
        ost_actuel = -1;
        exit;
    }

    var _playing = (ost_instance != -1 && audio_is_playing(ost_instance));
    if (_ost_idx == ost_actuel && _playing) exit;

    if (ost_instance != -1) {
        audio_stop_sound(ost_instance);
        ost_instance = -1;
    }

    ost_instance = audio_play_sound(_ost_idx, 100, true);
    if (ost_instance == -1) {
        if (!variable_instance_exists(id, "ost_retries")) ost_retries = 0;
        ost_retries++;
        if (ost_retries < 15) {
            alarm[0] = 5;
            exit;
        }
        show_debug_message("[ZONE] audio_play_sound échoué : " + _ost_nom);
        ost_retries = 0;
        exit;
    }

    ost_retries = 0;
    audio_sound_gain(ost_instance, 1.0, 0);
    ost_actuel = _ost_idx;
}

/// @description Logique Room Start overworld (OST + spawns zones.json).
function zone_on_room_enter(_ctrl) {
    data_init();

    var _nom_room = room_get_name(room);
    var _zone = undefined;
    if (is_struct(global.data_zones) && variable_struct_exists(global.data_zones, _nom_room)) {
        _zone = global.data_zones[$ _nom_room];
    }

    with (_ctrl) {
        zone_actuelle = _zone;

        var _ost_nom = (_zone != undefined && variable_struct_exists(_zone, "ost")) ? _zone.ost : "";
        zone_play_ost(_ctrl, _ost_nom);

        overworld_restaurer_position_joueur();

        if (_zone == undefined) exit;

        zone_spawn_sprites(_zone);

        if (variable_struct_exists(_zone, "mobs")) {
            for (var i = 0; i < array_length(_zone.mobs); i++) {
                var _def = _zone.mobs[i];
                var _mid = variable_struct_exists(_def, "id") ? _def.id : ("mob_" + string(i));
                if (ow_est_vaincu(_mid)) continue;
                var _mob = instance_create_depth(_def.x, _def.y, 0, obj_mob_ow);
                _mob.ow_id = _mid;
                _mob.creature_id = _def.creature;
                _mob.configurer(_def);
                zone_apply_depth(_mob);
            }
        }

        if (variable_struct_exists(_zone, "dresseurs")) {
            for (var i = 0; i < array_length(_zone.dresseurs); i++) {
                var _def = _zone.dresseurs[i];
                var _d = instance_create_depth(_def.x, _def.y, 0, obj_dresseur_ow);
                _d.ow_id          = _def.id;
                _d.dresseur_id    = _def.dresseur;
                _d.combat_id         = variable_struct_exists(_def, "combat") ? _def.combat : "";
                _d.cinematique_id    = variable_struct_exists(_def, "cinematique") ? _def.cinematique : "";
                _d.dialogue_avant    = variable_struct_exists(_def, "dialogue_avant") ? _def.dialogue_avant : "";
                _d.dialogue_victoire = variable_struct_exists(_def, "dialogue_victoire") ? _def.dialogue_victoire : "";
                if (variable_struct_exists(_def, "portee")) _d.portee_interaction = _def.portee;
                _d.configurer();
                zone_apply_depth(_d);
            }
        }

        if (variable_struct_exists(_zone, "pnj_ennemis")) {
            for (var i = 0; i < array_length(_zone.pnj_ennemis); i++) {
                var _def = _zone.pnj_ennemis[i];
                if (ow_est_vaincu(_def.id)) {
                    var _v = instance_create_depth(_def.x, _def.y, 0, obj_pnj_ennemie);
                    _v.ow_id = _def.id;
                    _v.vaincu = true;
                    _v.sprite_nom = variable_struct_exists(_def, "sprite") ? _def.sprite : "spr_ennemie_testD1";
                    _v.dialogue_victoire = variable_struct_exists(_def, "dialogue_victoire") ? _def.dialogue_victoire : "";
                    _v.configurer();
                    zone_apply_depth(_v);
                    continue;
                }
                var _pnj = instance_create_depth(_def.x, _def.y, 0, obj_pnj_ennemie);
                _pnj.ow_id           = _def.id;
                _pnj.sprite_nom      = variable_struct_exists(_def, "sprite") ? _def.sprite : "spr_ennemie_testD1";
                _pnj.comportement    = variable_struct_exists(_def, "comportement") ? _def.comportement : "demander";
                _pnj.combat_type     = variable_struct_exists(_def, "combat_type") ? _def.combat_type : "tb";
                _pnj.combat_id       = variable_struct_exists(_def, "combat") ? _def.combat : "";
                _pnj.creature_id     = variable_struct_exists(_def, "creature") ? _def.creature : "";
                _pnj.dialogue_avant     = variable_struct_exists(_def, "dialogue_avant") ? _def.dialogue_avant : "";
                _pnj.dialogue_victoire  = variable_struct_exists(_def, "dialogue_victoire") ? _def.dialogue_victoire : "";
                _pnj.cinematique_id     = variable_struct_exists(_def, "cinematique") ? _def.cinematique : "";
                _pnj.deplacement        = variable_struct_exists(_def, "deplacement") ? _def.deplacement : "statique";
                _pnj.vitesse_ow         = variable_struct_exists(_def, "vitesse") ? _def.vitesse : 1.2;
                _pnj.portee_aggro       = variable_struct_exists(_def, "portee_aggro") ? _def.portee_aggro : 220;
                _pnj.portee             = variable_struct_exists(_def, "portee") ? _def.portee : 100;
                _pnj.ow_hp_def          = _def;
                _pnj.configurer();
                zone_apply_depth(_pnj);
            }
        }
    }
}

/// @description Spawn les sprites de décor/collision définis dans zones.json → sprites[]
function zone_spawn_sprites(_zone) {
    if (!is_struct(_zone) || !variable_struct_exists(_zone, "sprites")) return;
    for (var i = 0; i < array_length(_zone.sprites); i++) {
        var _def = _zone.sprites[i];
        var _spr_nom = _def.sprite;
        var _spr = asset_get_index(_spr_nom);
        if (_spr == -1) continue;
        var _sx = variable_struct_exists(_def, "scale_x") ? _def.scale_x : 1;
        var _sy = variable_struct_exists(_def, "scale_y") ? _def.scale_y : 1;
        var _masque = variable_struct_exists(_def, "masque") ? _def.masque : "auto";

        if (_masque == "aucun") {
            var _vis = instance_create_depth(_def.x, _def.y, 0, obj_zone_decor);
            _vis.appliquer(_def);
            zone_apply_depth(_vis);
            continue;
        }

        var _use_box = (_masque == "box") || (_masque == "auto" && (variable_struct_exists(_def, "mask_boxes") || variable_struct_exists(_def, "mask_box")));
        if (_use_box) {
            var _boxes = [];
            if (variable_struct_exists(_def, "mask_boxes") && is_array(_def.mask_boxes)) {
                for (var bi = 0; bi < array_length(_def.mask_boxes); bi++)
                    array_push(_boxes, _def.mask_boxes[bi]);
            } else if (variable_struct_exists(_def, "mask_box") && _def.mask_box != undefined) {
                array_push(_boxes, _def.mask_box);
            } else {
                array_push(_boxes, {
                    l: sprite_get_bbox_left(_spr),
                    t: sprite_get_bbox_top(_spr),
                    r: sprite_get_bbox_right(_spr),
                    b: sprite_get_bbox_bottom(_spr)
                });
            }

            var _vis2 = instance_create_depth(_def.x, _def.y, 0, obj_zone_decor);
            _vis2.appliquer(_def);
            zone_apply_depth(_vis2);

            for (var ci = 0; ci < array_length(_boxes); ci++) {
                var _box = _boxes[ci];
                var _bw = (_box.r - _box.l + 1) * _sx;
                var _bh = (_box.b - _box.t + 1) * _sy;
                var _col_box = instance_create_depth(_def.x + _box.l * _sx, _def.y + _box.t * _sy, 0, obj_colision);
                _col_box.image_xscale = _bw / 16;
                _col_box.image_yscale = _bh / 16;
                _col_box.visible = false;
                zone_apply_depth(_col_box);
            }
            continue;
        }

        var _col = instance_create_depth(_def.x, _def.y, 0, obj_colision);
        _col.sprite_index = _spr;
        _col.image_xscale = _sx;
        _col.image_yscale = _sy;
        if (_masque == "custom" && variable_struct_exists(_def, "mask_sprite") && _def.mask_sprite != "") {
            var _msk = asset_get_index(_def.mask_sprite);
            if (_msk != -1) _col.mask_index = _msk;
        } else {
            _col.mask_index = _spr;
        }
        zone_apply_depth(_col);
    }
}

function cinematique_lancer(_cine_id) {
    data_init();
    if (!is_struct(global.data_cinematiques) || !variable_struct_exists(global.data_cinematiques, _cine_id)) return;
    if (instance_exists(obj_cinematique)) return;
    var _c = instance_create_depth(0, 0, -9999, obj_cinematique);
    _c.cine_id = _cine_id;
    _c.etapes = global.data_cinematiques[$ _cine_id].etapes;
}
