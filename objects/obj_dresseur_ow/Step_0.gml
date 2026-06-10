// obj_dresseur_ow — interaction joueur → cinématique ou combat tour par tour

if (cooldown > 0) { cooldown -= 1; exit; }
if (vaincu) exit;
if (global.game_paused) exit;
if (instance_exists(obj_cinematique)) exit; // pas pendant une cinématique
if (!instance_exists(player_parent)) exit;

var _p = instance_nearest(x, y, player_parent);
if (_p == noone || point_distance(x, y, _p.x, _p.y) > portee_interaction) exit;

if (InputPressed(INPUT_VERB.ACCEPT)) {
    cooldown = 30;
    // Le contrôleur de fin de combat marquera ce dresseur comme vaincu en cas de victoire
    global.combat_source_dresseur = ow_id;

    if (cinematique_id != "") {
        cinematique_lancer(cinematique_id);
    } else if (combat_id != "") {
        global.combat_id  = combat_id;
        global.combat_pvp = false;
        global.combat_retour_room = room;
        room_goto(rm_test_tbRPG);
    }
}
