// Charge les bases de données (creatures.json / moves.json / dresseurs.json)
data_init();

// --- Équipe Joueur ---
    equipe_joueur = instance_create_layer(0, 0, "Instances", obj_equipe);
    equipe_joueur.ajout(creature_create("zouglou"));
    equipe_joueur.ajout(creature_create("basilic"));
    equipe_joueur.ajout(creature_create("cerbere")); // 3ème pour switch

    // --- Équipe Ennemi ---
    equipe_ennemi = instance_create_layer(0, 0, "Instances", obj_equipe);
    equipe_ennemi.ajout(creature_create("octolus"));
    equipe_ennemi.ajout(creature_create("pegase"));
    equipe_ennemi.ajout(creature_create("lockpin")); // 3ème pour switch

dresseur_joueur = dresseur_create("dresseur_test", 200, 0)
dresseur_ennemie = dresseur_create("dresseur_test", 600, 0)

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