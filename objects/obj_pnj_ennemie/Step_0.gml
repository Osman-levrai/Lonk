// obj_pnj_ennemie — zone d'approche + combat demandé ou forcé

if (cooldown > 0) { cooldown -= 1; exit; }
if (capture_cooldown > 0) capture_cooldown -= 1;
if (vaincu) exit;
if (global.game_paused) exit;
if (instance_exists(obj_cinematique)) exit;
if (!instance_exists(player_parent)) exit;

// Dialogue terminé → lancer le combat en attente
if (attend_dialogue && (!instance_exists(obj_dialogue_manager) || !obj_dialogue_manager.active)) {
    attend_dialogue = false;
    lancer_combat();
    exit;
}

if (instance_exists(obj_dialogue_manager) && obj_dialogue_manager.active) exit;

var _p = instance_nearest(x, y, player_parent);
if (_p == noone) { joueur_proche = false; exit; }

var _dist = point_distance(x, y, _p.x, _p.y);
joueur_proche = (_dist <= portee);

// Mode FORCER : entrée dans la zone → combat immédiat
if (comportement == "forcer" && joueur_proche && etat != "combat_lance") {
    etat = "combat_lance";
    cooldown = 60;
    lancer_combat();
    exit;
}

// Mode DEMANDER : le joueur accepte
if (comportement == "demander" && joueur_proche && InputPressed(INPUT_VERB.ACCEPT)) {
    cooldown = 30;
    etat = "combat_lance";
    if (dialogue_avant != "") {
        attend_dialogue = true;
        dialogue_lancer(dialogue_avant, id);
    } else if (cinematique_id != "") {
        global.combat_source_dresseur = ow_id;
        cinematique_lancer(cinematique_id);
    } else {
        lancer_combat();
    }
}

// Capture temps réel (touche E)
if (creature_id != "" && joueur_proche && capture_cooldown <= 0 && InputPressed(INPUT_VERB.GRAB)) {
    capture_cooldown = 90;
    overworld_tenter_capture(id);
}
