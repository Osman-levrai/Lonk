// Choc au contact quand le mob est en aggro (course / attaque)
if (!peut_jouer || !aggro_actif) exit;
if (ow_state != "aggro" && ow_state != "attaque") exit;

var _j = other;
if (!variable_instance_exists(_j, "actuel") || !_j.actuel) exit;

mob_ow_appliquer_choc_joueur(id, _j);
