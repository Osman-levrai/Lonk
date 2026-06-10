// obj_dresseur_ow — interaction joueur → cinématique ou combat tour par tour

if (cooldown > 0) { cooldown -= 1; exit; }
if (vaincu) exit;
if (global.game_paused) exit;
if (instance_exists(obj_cinematique)) exit;
if (!instance_exists(player_parent)) exit;

var _p = instance_nearest(x, y, player_parent);
if (_p == noone || point_distance(x, y, _p.x, _p.y) > portee_interaction) exit;

if (InputPressed(INPUT_VERB.ACCEPT)) {
    cooldown = 30;
    global.combat_source_dresseur = ow_id;
    if (cinematique_id != "") {
        cinematique_lancer(cinematique_id);
    } else if (combat_id != "") {
        overworld_lancer_combat_tb(combat_id);
    }
}
