// En combat tour par tour, le comportement overworld hérité de player_parent
// (déplacement, sprites directionnels, dodge) ne doit pas s'exécuter :
// il écraserait le sprite et l'échelle définis par les données du combat.
if (instance_exists(obj_turnBasedController)) exit;

event_inherited()
