event_inherited();
pause_le_jeu = false;

// Move en cours de ciblage
move_ref         = noone;
// Cibles déjà sélectionnées (pour double)
cibles_selectionnees = [];
// Curseur sur le terrain : { equipe: "joueur"/"ennemi", slot: 0/1/2 }
curseur = { equipe: "ennemi", slot: 0 };

sous_index = 0; // index parmi les acteurs sur la case courante
actif = false;
// Pas de boutons obj_menu_parent ici — navigation manuelle sur le terrain
index_actuel = 0
function ouvrir(_move) {
    move_ref             = _move;
    cibles_selectionnees = [];

    // Démarre le curseur sur la première case ennemie occupée
    var eq_adv = (obj_combat.tour_actuel == "joueur") ? obj_combat.equipe_ennemi : obj_combat.equipe_joueur;
    var cases_adv = (obj_combat.tour_actuel == "joueur") ? obj_combat.cases_ennemi : obj_combat.cases_joueur;
    curseur_zone = cases_adv[0]; // case de la première créature adverse
	if(obj_combat.tour_actuel == "joueur"){index_actuel = 4} else{index_actuel = 1}
    actif   = true;
    visible = true;
    timer_reset = 20;
    index = 0;
}

// Retourne le label de position d'un slot
_slot_label = function(_slot) {
    if (_slot == 0) return "Haut";
    if (_slot == 1) return "Milieu";
    return "Bas";
};

// Retourne l'acteur correspondant au curseur actuel
_acteur_du_curseur = function() {
    var eq  = (curseur.equipe == "joueur") ? obj_combat.equipe_joueur : obj_combat.equipe_ennemi;
    var dr  = (curseur.equipe == "joueur") ? obj_combat.dresseur_joueur : obj_combat.dresseur_ennemie;
    if (curseur.slot == 1) return dr;
    var idx = (curseur.slot == 0) ? 0 : 1;
    if (idx < array_length(eq.creatures)) return eq.creatures[idx];
    return noone;
};

curseur_zone = 3; // démarre sur G_ennemi par défaut
_slot_actuel = 4

cooldown_switch_clavier = 400
cooldown_switch_timer = 0;