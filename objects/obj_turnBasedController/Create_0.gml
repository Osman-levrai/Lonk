// Charge les bases de données (creatures / moves / dresseurs / talents / combats)
data_init();

// Configuration choisie depuis le menu Home (avec valeurs par défaut)
if (!variable_global_exists("combat_id"))  global.combat_id  = "test_dresseur";
if (!variable_global_exists("combat_pvp")) global.combat_pvp = false;

// --- Construction du combat depuis combats.json ---
var _setup = combat_construire(global.combat_id);
equipe_joueur    = _setup.equipe_joueur;
equipe_ennemi    = _setup.equipe_ennemi;
dresseur_joueur  = _setup.dresseur_joueur;
dresseur_ennemie = _setup.dresseur_ennemie;
type_combat      = _setup.type; // "dresseur" ou "sauvage"
global.combat_type = type_combat; // lu par obj_combat à sa création

combat = instance_create_layer(0, 0, "Instances", obj_combat);
combat.equipe_joueur = equipe_joueur;
combat.dresseur_joueur = dresseur_joueur
combat.dresseur_ennemie = dresseur_ennemie
combat.equipe_ennemi = equipe_ennemi;

// --- Initialisation visuelle ---
var i;
for (i = 0; i < array_length(equipe_joueur.creatures); i++) {
    var c = equipe_joueur.creatures[i];
    c.visible = false; 
    c.image_xscale = abs(c.image_xscale); // Garde l'échelle (ex: 2)
}
for (i = 0; i < array_length(equipe_ennemi.creatures); i++) {
    var c = equipe_ennemi.creatures[i];
    c.visible = false;
    c.image_xscale = -abs(c.image_xscale); // Miroir tout en gardant l'échelle
}

dresseur_joueur.visible = false;
dresseur_ennemie.visible = false;
dresseur_ennemie.image_xscale = -abs(dresseur_ennemie.image_xscale);

timer_enable = 240 // timer temps réel
timer = 0

action_1 = [];
tours_fini = false;

// --- Système de Résolution pas-à-pas ---
global.animation_speed = 1.0; 
actions_queue = [];
talent_actions_queue = [];
etat_combat = "PLANNING"; // "PLANNING", "RESOLVING", "ANIMATING", "FIN"
current_action = noone;
current_text = "";
timer_resolution = 0;

// Résultat de combat : "" tant que le combat est en cours, puis "victoire" / "defaite"
combat_resultat = "";

combat.activer();