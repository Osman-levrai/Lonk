// obj_dresseur_ow — interaction via dialogue (pause jeu)

if (cooldown > 0) { cooldown -= 1; exit; }
if (global.game_paused) exit;
if (instance_exists(obj_cinematique)) exit;
if (instance_exists(obj_dialogue_manager) && obj_dialogue_manager.active) exit;
if (!instance_exists(player_parent)) exit;

var _p = instance_nearest(x, y, player_parent);
if (_p == noone || point_distance(x, y, _p.x, _p.y) > portee_interaction) exit;

if (InputPressed(INPUT_VERB.ACCEPT)) {
    cooldown = 30;
    global.combat_source_dresseur = ow_id;
    var _dlg = vaincu ? dialogue_victoire : dialogue_avant;
    if (_dlg != "") {
        dialogue_lancer(_dlg, id);
    } else if (!vaincu && cinematique_id != "") {
        cinematique_lancer(cinematique_id);
    } else if (!vaincu && combat_id != "") {
        lancer_combat();
    }
}
