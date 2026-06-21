// obj_pnj_ennemie — interaction via dialogue, déplacement configurable

if (cooldown > 0) { cooldown -= 1; exit; }
if (capture_cooldown > 0) capture_cooldown -= 1;
if (global.game_paused) exit;
if (instance_exists(obj_cinematique)) exit;
if (instance_exists(obj_dialogue_manager) && obj_dialogue_manager.active) exit;
if (!instance_exists(player_parent)) exit;

var _p = instance_nearest(x, y, player_parent);
if (_p == noone) { joueur_proche = false; exit; }

var _dist = point_distance(x, y, _p.x, _p.y);
joueur_proche = (_dist <= portee);

// Déplacement overworld (statique | errance | poursuite)
if (!vaincu) {
    var _bouge = false;
    if (deplacement == "statique") {
        creature_ow_appliquer(id, creature_id, facing_x, facing_y, true);
    } else if (deplacement == "poursuite" && _dist <= portee_aggro) {
        var _dir = point_direction(x, y, _p.x, _p.y);
        x += lengthdir_x(vitesse_ow, _dir);
        y += lengthdir_y(vitesse_ow, _dir);
        facing_x = lengthdir_x(1, _dir);
        facing_y = lengthdir_y(1, _dir);
        _bouge = true;
    } else if (deplacement == "errance") {
        if (wander_timer <= 0) {
            wander_tx = home_x + random_range(-wander_radius, wander_radius);
            wander_ty = home_y + random_range(-wander_radius, wander_radius);
            wander_timer = irandom_range(40, 120);
        } else {
            wander_timer -= 1;
            if (point_distance(x, y, wander_tx, wander_ty) > 8) {
                var _dir2 = point_direction(x, y, wander_tx, wander_ty);
                x += lengthdir_x(vitesse_ow * 0.6, _dir2);
                y += lengthdir_y(vitesse_ow * 0.6, _dir2);
                facing_x = lengthdir_x(1, _dir2);
                facing_y = lengthdir_y(1, _dir2);
                _bouge = true;
            }
        }
    }
    if (creature_id != "") creature_ow_appliquer(id, creature_id, facing_x, facing_y, !_bouge);
    depth = -bbox_bottom;
}

// Forcer : dialogue auto à l'entrée dans la zone (une fois)
if (!vaincu && comportement == "forcer" && joueur_proche && !dialogue_force_fait && dialogue_avant != "") {
    dialogue_force_fait = true;
    cooldown = 30;
    dialogue_lancer(dialogue_avant, id);
    exit;
}

// Interaction [ESPACE] → dialogue (avant combat ou après victoire)
if (joueur_proche && InputPressed(INPUT_VERB.ACCEPT)) {
    cooldown = 30;
    var _dlg = vaincu ? dialogue_victoire : dialogue_avant;
    if (_dlg != "") {
        dialogue_lancer(_dlg, id);
    } else if (!vaincu && cinematique_id != "") {
        global.combat_source_dresseur = ow_id;
        cinematique_lancer(cinematique_id);
    }
}

// Capture temps réel (touche E) — créatures sauvages RT uniquement
if (!vaincu && creature_id != "" && combat_type == "rt" && joueur_proche
&& capture_cooldown <= 0 && InputPressed(INPUT_VERB.GRAB)) {
    capture_cooldown = 90;
    overworld_tenter_capture(id);
}
