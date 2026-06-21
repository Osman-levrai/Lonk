// obj_zone — contrôleur persistant des zones (zones.json)
// À chaque Room Start : applique l'OST de la zone et fait apparaître
// les mobs sauvages (capturables) et les dresseurs ennemis définis en JSON.

popups = [];          // textes flottants { texte, x, y, col, timer }
zone_actuelle = undefined;
ost_actuel      = -1;    // asset de musique en cours
ost_instance    = -1;    // instance audio en cours
ost_pending_nom = "";
ost_retries     = 0;

// Mémoire des dresseurs / PNJ vaincus (persiste entre les rooms)
if (!variable_global_exists("dresseurs_vaincus")) global.dresseurs_vaincus = {};
if (!variable_global_exists("pnj_vaincus")) global.pnj_vaincus = {};
