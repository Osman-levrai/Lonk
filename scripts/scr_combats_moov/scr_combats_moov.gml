// ================================================
// Table des types (attaquant → défenseur)
// Ordre : Enfer Zodiac Céleste Ténèbres Héroïque Chaos Océan Maudit Arcane Sylvestre Tellurique Brasier
// ================================================
function get_multiplicateur_type(_type_attaque, _type_defense) {
    var table = [
    //  Enf  Zod  Cel  Ten  Her  Cha  Oce  Mau  Arc  Syl  Tel  Bra
        [1,   1,   0.5, 2,   0.5, 1,   0.5, 2,   1,   0.5, 0.5, 2  ], // Enfer
        [1,   1,   0.5, 1,   0.5, 2,   1,   2,   2,   1,   1,   1  ], // Zodiac
        [2,   2,   0,   2,   0.5, 0.5, 1,   2,   1,   0.5, 1,   1  ], // Céleste
        [0.5, 1,   1,   1,   2,   0.5, 0.5, 2,   1,   2,   1,   0.5], // Ténèbres
        [2,   2,   2,   1,   0.5, 1,   0.5, 2,   1,   0,   0.5, 0.5], // Héroïque
        [0.5, 0.5, 2,   2,   1,   1,   1,   2,   2,   1,   1,   1  ], // Chaos
        [1,   1,   1,   1,   2,   1,   1,   2,   0.5, 0.5, 2,   2  ], // Océan
        [0,   2,   2,   2,   2,   2,   2,   1,   2,   2,   2,   2  ], // Maudit
        [1,   0.5, 1,   0.5, 1,   0.5, 2,   2,   1,   1,   2,   2  ], // Arcane
        [2,   1,   0,   0.5, 2,   0.5, 2,   2,   1,   1,   0.5, 0.5], // Sylvestre
        [1,   1,   1,   1,   2,   0.5, 2,   2,   0.5, 0.5, 1,   2  ], // Tellurique
        [0.5, 1,   1,   2,   2,   1,   0.5, 2,   0.5, 2,   1,   0.5], // Brasier
    ];
    return table[_type_attaque][_type_defense];
}

// ================================================
// Boost de zone
// 0=G_soi 1=C_soi 2=D_soi 3=G_ennemi 4=C_ennemi 5=D_ennemi
// ================================================
function get_boost_zone(_case, _categorie) {
    // Zone adverse = malus
    var dans_zone_adverse = (_case >= 3);

    // Gauche de sa zone = 0, Droite = 2
    var est_gauche = (_case == 0 || _case == 3);
    var est_droite = (_case == 2 || _case == 5);

    var boost_atk     = 0;
    var boost_atk_spe = 0;
    var boost_def     = 0;
    var boost_def_spe = 0;

    if (est_gauche && !dans_zone_adverse) {
        boost_atk_spe = 0.20;
        boost_def     = 0.20;
    } else if (est_droite && !dans_zone_adverse) {
        boost_atk     = 0.20;
        boost_def_spe = 0.20;
    } else if (dans_zone_adverse) {
        boost_atk_spe = -0.20;
        boost_def     = -0.20;
        boost_atk     = -0.20;
        boost_def_spe = -0.20;
    }

    if (_categorie == TYPE_MOOV.PHYSIQUE) return 1 + boost_atk;
    if (_categorie == TYPE_MOOV.SPECIAL)  return 1 + boost_atk_spe;
    return 1;
}

// ================================================
// Calcule la stat effective avec boosts en paliers (±10% par palier)
// ================================================
function get_stat_effective(_acteur, _stat_nom) {
    var base_ = _acteur[$ _stat_nom];
    var boost = _acteur[$ "boost_" + _stat_nom];
    return base_ * (1 + boost * 0.10);
}

// ================================================
// Calcule les dégâts d'un move sur une cible
// ================================================
function calculer_degats(_attaquant, _cible, _move) {
    if (_move.categorie == TYPE_MOOV.STATS || _move.categorie == TYPE_MOOV.NOTHING) return 0;

    // Stats effectives avec boosts de paliers
    var atk, def;
    if (_move.categorie == TYPE_MOOV.PHYSIQUE) {
        atk = get_stat_effective(_attaquant, "attaque");
        def = get_stat_effective(_cible,     "defense");
    } else { // SPECIAL
        atk = get_stat_effective(_attaquant, "attaque_spe");
        def = get_stat_effective(_cible,     "defense_spe");
    }

    // Boost de zone de l'attaquant
    var boost_zone = get_boost_zone(_attaquant.case_, _move.categorie);

    // Formule de base
    var degats = (atk * _move.attaque * boost_zone) / (6 * def);

    // Multiplicateur de type
    var multi_type = get_multiplicateur_type(_move.type, _cible.type);
    degats *= multi_type;

    // Critique
    var critique = 1;
    if (random(1) < _move.chance_critique) {
        critique = 1.5;
        // Les talents pourront modifier ça plus tard
    }
    degats *= critique;

    // Précision
    if (random(1) > _move.accuracy) return -1; // -1 = raté

    // Talent de l'attaquant (hook modulable)
    if (_attaquant.talent != noone && variable_instance_exists(_attaquant.talent, "modifier_degats_attaque")) {
        degats = _attaquant.talent.modifier_degats_attaque(degats, _attaquant, _cible, _move);
    }

    // Talent de la cible (hook modulable)
    if (_cible.talent != noone && variable_instance_exists(_cible.talent, "modifier_degats_recu")) {
        degats = _cible.talent.modifier_degats_recu(degats, _attaquant, _cible, _move);
    }

    return floor(degats);
}

// ================================================
// Résout un déplacement
// ================================================
function resoudre_deplacement(_acteur, _case_cible) {
    // Trouve la case actuelle de l'acteur
    var case_actuelle = _acteur.case_;
    var direction_ = sign(_case_cible - case_actuelle); // -1 ou +1

    // Vérifie si la case cible est libre
    if (case_libre(_case_cible)) {
        _acteur.case_ = _case_cible;
        // Met à jour le tableau de cases de l'équipe
        _maj_cases_equipe(_acteur, _case_cible);
        return true;
    }
    return false; // Case occupée → perd son tour
}

// ================================================
// Résout le push (déplacement forcé par poids)
// ================================================
function resoudre_push(_attaquant, _cible, _move) {
    var poids_att = variable_instance_exists(_attaquant, "poids") ? _attaquant.poids : 50;
    var poids_cib = variable_instance_exists(_cible,     "poids") ? _cible.poids     : 50;

    if (poids_att <= poids_cib) return false; // Trop lourd, pas de push

    var direction_   = sign(_cible.case_ - _attaquant.case_);
    var case_poussee = _cible.case_ + direction_;

    // Hors terrain
    if (case_poussee < 0 || case_poussee > 5) return false;

    if (case_libre(case_poussee)) {
        _cible.case_ = case_poussee;
        _maj_cases_equipe(_cible, case_poussee);
        return true;
    }
    return false;
}

// ================================================
// Met à jour le tableau cases_joueur / cases_ennemi
// ================================================
function _maj_cases_equipe(_acteur, _nouvelle_case) {
    // Cherche dans joueur
    for (var i = 0; i < array_length(obj_combat.cases_joueur); i++) {
        if (obj_combat.equipe_joueur.creatures[i] == _acteur
        ||  obj_combat.dresseur_joueur == _acteur) {
            obj_combat.cases_joueur[i] = _nouvelle_case;
            return;
        }
    }
    // Cherche dans ennemi
    for (var i = 0; i < array_length(obj_combat.cases_ennemi); i++) {
        if (obj_combat.equipe_ennemi.creatures[i] == _acteur
        ||  obj_combat.dresseur_ennemie == _acteur) {
            obj_combat.cases_ennemi[i] = _nouvelle_case;
            return;
        }
    }
}

// ================================================
// Résout une action complète (capacite ou deplacement)
// ================================================
function resoudre_action(_action) {
    var acteur = _action.acteur;
    var type   = _action.type_action;

    if (type == "deplacement") {
        var succes = resoudre_deplacement(acteur, _action.data);
        if (!succes) {
            show_debug_message(acteur.name[$ global.langue] + " ne peut pas se déplacer — tour perdu");
        }
        return;
    }

    if (type == "capacite") {
        var move   = _action.data.move;
        var cibles = _action.data.cibles;

        // Move de stats : applique les boosts
        if (move.categorie == TYPE_MOOV.STATS) {
            for (var i = 0; i < array_length(cibles); i++) {
                var cible = cibles[i];
                if (move.boost_attaque     != 0) cible.boost_attaque     += move.boost_attaque;
                if (move.boost_defense     != 0) cible.boost_defense     += move.boost_defense;
                if (move.boost_attaque_spe != 0) cible.boost_attaque_spe += move.boost_attaque_spe;
                if (move.boost_defense_spe != 0) cible.boost_defense_spe += move.boost_defense_spe;
                if (move.boost_vitesse     != 0) cible.boost_vitesse     += move.boost_vitesse;
            }
            return;
        }

        // Move offensif
        for (var i = 0; i < array_length(cibles); i++) {
            var cible = cibles[i];

            var degats = calculer_degats(acteur, cible, move);

            if (degats == -1) {
                show_debug_message(acteur.name[$ global.langue] + " rate son attaque !");
                continue;
            }

            // Applique les dégâts
            cible.hp = max(0, cible.hp - degats);
            show_debug_message(acteur.name[$ global.langue]
                + " inflige " + string(degats)
                + " à " + cible.name[$ global.langue]
                + " (HP restants : " + string(cible.hp) + ")");

            // Effets secondaires (chances)
            if (move.luck_burn    > 0 && random(1) < move.luck_burn)     cible.statut = STATUT.BURN;
            if (move.luck_toxic   > 0 && random(1) < move.luck_toxic)    cible.statut = STATUT.TOXIC;
            if (move.luck_paralyser > 0 && random(1) < move.luck_paralyser) cible.statut = STATUT.PARALYSE;

            // Boosts sur la cible (chance)
            if (move.luck_b_attaque     > 0 && random(1) < move.luck_b_attaque)     cible.boost_attaque     += 1;
            if (move.luck_b_defense     > 0 && random(1) < move.luck_b_defense)     cible.boost_defense     += 1;
            if (move.luck_b_attaque_spe > 0 && random(1) < move.luck_b_attaque_spe) cible.boost_attaque_spe += 1;
            if (move.luck_b_defense_spe > 0 && random(1) < move.luck_b_defense_spe) cible.boost_defense_spe += 1;
            if (move.luck_b_vitesse     > 0 && random(1) < move.luck_b_vitesse)     cible.boost_vitesse     += 1;
        }
    }
}

// ================================================
// Trie et résout toutes les actions d'un tour
// ================================================
function resoudre_tour() {
    // Fusionne les deux listes d'actions
    var toutes = [];
    for (var i = 0; i < array_length(obj_combat.actions_joueur); i++)
        array_push(toutes, obj_combat.actions_joueur[i]);
    for (var i = 0; i < array_length(obj_combat.actions_ennemi); i++)
        array_push(toutes, obj_combat.actions_ennemi[i]);

    // Calcule la priorité effective de chaque action
    for (var i = 0; i < array_length(toutes); i++) {
        var a = toutes[i];
        var priorite_effective;

        if (a.type_action == "deplacement") {
            priorite_effective = 2; // Déplacement toujours priorité +2
        } else {
            priorite_effective = a.data.move.priorite;
        }

        toutes[i].priorite_effective = priorite_effective;
        toutes[i].vitesse_effective  = get_stat_effective(a.acteur, "vitesse");
    }

    // Tri : priorité décroissante, puis vitesse décroissante
    // Tri à bulles simple (suffisant pour 6 acteurs max)
    var n = array_length(toutes);
    for (var i = 0; i < n - 1; i++) {
        for (var j = 0; j < n - i - 1; j++) {
            var a = toutes[j];
            var b = toutes[j + 1];
            var swap = false;

            if (a.priorite_effective < b.priorite_effective) {
                swap = true;
            } else if (a.priorite_effective == b.priorite_effective
                    && a.vitesse_effective  <  b.vitesse_effective) {
                swap = true;
            }

            if (swap) {
                toutes[j]     = b;
                toutes[j + 1] = a;
            }
        }
    }

    // Résout dans l'ordre
    for (var i = 0; i < array_length(toutes); i++) {
        resoudre_action(toutes[i]);
    }

    // Vide les listes
    obj_combat.actions_joueur = [];
    obj_combat.actions_ennemi = [];
}