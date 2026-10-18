// scr_creatures_data.gml - Contient les définitions de types et effets spéciaux

// Énumation des Types (si pas encore définie ailleurs)
enum TYPE_EXT {
    ENFER,
    CELESTE,
    // ...
}

/// @function handle_custom_move_effects(_move, _acteur, _cibles)
function handle_custom_move_effects(_move, _acteur, _cibles) {
    if (!variable_instance_exists(_move, "effect_id")) return;
    
    var _eff = _move.effect_id;
    if (!is_string(_eff) || _eff == "") return;
    
    // --- BALLADE DES MORTS ---
    if (_eff == "resurrection_enfer") {
        var _eq = (obj_combat.dresseur_joueur == _acteur || array_contains(obj_combat.equipe_joueur.creatures, _acteur)) ? obj_combat.equipe_joueur : obj_combat.equipe_ennemi;
        
        for (var i = 0; i < array_length(_eq.creatures); i++) {
            var _c = _eq.creatures[i];
            if (_c.hp <= 0 && (_c.type == "Enfer" || (variable_instance_exists(_c, "types") && array_contains(_c.types, "Enfer")))) {
                _c.hp = 1; // Ressuscite avec 1 HP
                _c.xp_versee = false;
                _c.vfx_shake = 20;
                show_debug_message("!!! BALLADE DES MORTS : " + string(_c.name) + " revient à la vie !");
                
                // On pourrait ajouter un timer pour les tuer à la fin du tour si besoin
                _c.is_temp_revive = true; 
            }
        }
    }
    
    // --- CHATIMENT (BRULURE INFERNALE) ---
    if (_eff == "brulure_infernale") {
        for (var i = 0; i < array_length(_cibles); i++) {
            var _c = _cibles[i];
            if (instance_exists(_c)) {
                _c.can_move = false; // Entrave le personnage
                _c.image_blend = c_orange; // Feedback visuel
                show_debug_message("!!! CHATIMENT : " + string(_c.name) + " est entravé !");
            }
        }
    }

    // --- ZEUS : FOUDRE VIVE ---
    if (_eff == "zeus_foudre_vive") {
        apply_combat_boost(_acteur, "boost_vitesse", 1, _acteur, "Foudre vive");
    }

    // --- ZEUS : JUGEMENT CÉLESTE (taunt au prochain tour) ---
    if (_eff == "zeus_jugement") {
        var _move_nom = instance_exists(obj_combat) ? obj_combat.langue_get(_move.nom) : "Jugement céleste";
        for (var j = 0; j < array_length(_cibles); j++) {
            var _cj = _cibles[j];
            if (instance_exists(_cj) && _cj.hp > 0) {
                combat_statut_apply(_cj, "taunt_pending", 1, _acteur, _move_nom);
            }
        }
    }

    // --- ZEUS : AMBROISIE (buff stats prochain tour) ---
    if (_eff == "zeus_ambroisie") {
        combat_statut_apply(_acteur, "ambroisie_pending", 1, _acteur, "Ambroisie");
    }

    // --- POSÉIDON : REDIRECTION ---
    if (_eff == "redirection_poseidon") {
        for (var r = 0; r < array_length(_cibles); r++) {
            var _cr = _cibles[r];
            if (!instance_exists(_cr) || _cr.hp <= 0) continue;
            if (_cr == _acteur) continue;
            _acteur.combat_redirige_vers = _cr;
            combat_statut_popup(_acteur, "Redirection → " + string(_cr.name[$ global.langue]));
            break;
        }
    }

    // --- LOCKPIN : INVERSEMENT HÉROÏQUE ---
    if (_eff == "inversement_heroique") {
        var _camp = get_actor_team(_acteur);
        if (_camp == "") return;
        var _adv = (_camp == "joueur") ? "ennemi" : "joueur";
        var _move_nom = instance_exists(obj_combat) ? obj_combat.langue_get(_move.nom) : "Inversement héroïque";
        var _all = get_tous_acteurs();
        for (var iv = 0; iv < array_length(_all); iv++) {
            if (_all[iv].equipe != _adv) continue;
            var _adv_a = _all[iv].acteur;
            if (!instance_exists(_adv_a) || _adv_a.hp <= 0) continue;
            combat_statut_apply(_adv_a, "mouvement_inverse", 2, _acteur, _move_nom);
        }
        combat_statut_popup(_acteur, "Mouvements adverses inversés");
    }

    // --- LOCKPIN : REPRISE DE VOLÉE (feedback) ---
    if (_eff == "reprise_de_volee") {
        combat_statut_popup(_acteur, "Prêt à renvoyer une attaque spéciale");
    }
}

/// @function check_sacrifice_talent(_cible, _degats)
/// @return {real} Le nouveau montant de dégâts à infliger à la cible initiale
function check_sacrifice_talent(_cible, _degats) {
    if (variable_instance_exists(_cible, "talent_id") && _cible.talent_id == "pion_sacrificiel") {
        if (_degats >= _cible.hp && !_cible.has_used_sacrifice) {
            
            // Cherche un allié à sacrifier (autre que lui-même)
            var _equipe = (obj_combat.dresseur_joueur == _cible || array_contains(obj_combat.equipe_joueur.creatures, _cible)) ? obj_combat.equipe_joueur : obj_combat.equipe_ennemi;
            var _sacrifice = noone;
            
            for (var i = 0; i < array_length(_equipe.creatures); i++) {
                var _alli = _equipe.creatures[i];
                if (instance_exists(_alli) && _alli != _cible && _alli.hp > 0) {
                    _sacrifice = _alli;
                    break;
                }
            }
            
            if (_sacrifice != noone) {
                show_debug_message("!!! PION SACRIFICIEL : Hadès sacrifie " + string(_sacrifice.name) + " pour survivre !");
                _sacrifice.hp = 0; // Il meurt direct
                _sacrifice.vfx_damage_pop = "SACRIFICE";
                _sacrifice.vfx_damage_timer = 60;
                
                _cible.has_used_sacrifice = true;
                return 0; // Pas de dégâts pour Hadès
            }
        }
    }
    return _degats;
}

/// @description STAB — talent Maîtrise du type. Le coefficient est regles.json → formule.stab (voir docs/16-formule.md).
function combat_talent_maitrise_type_mult(_acteur, _move) {
    if (!instance_exists(_acteur) || !instance_exists(_move)) return 1.0;
    if (!instance_exists(_acteur.talent) || !variable_instance_exists(_acteur.talent, "talent_id")) return 1.0;
    if (_acteur.talent.talent_id != "maitrise_type") return 1.0;

    var _types = combat_get_defender_types(_acteur);
    for (var i = 0; i < array_length(_types); i++) {
        if (_types[i] == _move.type) return regle_get("formule.stab", 1.2);
    }
    return 1.0;
}

function combat_combo_heroique_key(_move, _cible) {
    var _mid = (variable_instance_exists(_move, "move_id")) ? _move.move_id : string(_move);
    return _mid + ":" + string(_cible);
}

/// @description Bonus cumulable Combo héroïque (+10 % par frappe précédente sur la même cible).
function combat_combo_heroique_mult(_acteur, _move, _cible) {
    if (!instance_exists(_move) || !variable_instance_exists(_move, "effect_id")) return 1.0;
    if (_move.effect_id != "combo_heroique") return 1.0;
    if (!instance_exists(_acteur) || !instance_exists(_cible)) return 1.0;

    if (!variable_instance_exists(_acteur, "combat_combo_tracker") || !is_struct(_acteur.combat_combo_tracker)) {
        _acteur.combat_combo_tracker = {};
    }
    var _key = combat_combo_heroique_key(_move, _cible);
    var _stacks = variable_struct_exists(_acteur.combat_combo_tracker, _key) ? _acteur.combat_combo_tracker[$ _key] : 0;
    return 1.0 + 0.1 * _stacks;
}

function combat_combo_heroique_register_hit(_acteur, _move, _cible) {
    if (!instance_exists(_move) || !variable_instance_exists(_move, "effect_id")) return;
    if (_move.effect_id != "combo_heroique") return;
    if (!instance_exists(_acteur) || !instance_exists(_cible)) return;

    if (!variable_instance_exists(_acteur, "combat_combo_tracker") || !is_struct(_acteur.combat_combo_tracker)) {
        _acteur.combat_combo_tracker = {};
    }
    var _key = combat_combo_heroique_key(_move, _cible);
    var _stacks = variable_struct_exists(_acteur.combat_combo_tracker, _key) ? _acteur.combat_combo_tracker[$ _key] : 0;
    _acteur.combat_combo_tracker[$ _key] = _stacks + 1;
}

/// @description Renvoie la première attaque spéciale vers l'attaquant (statut reprise_volee).
function combat_appliquer_reprise_volee(_move, _cibles, _attaquant) {
    if (!instance_exists(_move) || _move.categorie != TYPE_MOOV.SPECIAL) return _cibles;
    if (!instance_exists(_attaquant)) return _cibles;

    var _out = [];
    for (var i = 0; i < array_length(_cibles); i++) {
        var _c = _cibles[i];
        if (!instance_exists(_c)) continue;
        if (combat_statut_stacks(_c, "reprise_volee") > 0) {
            combat_statut_remove(_c, "reprise_volee");
            combat_statut_popup(_c, "Reprise de volée !");
            if (instance_exists(_attaquant) && _attaquant.hp > 0) {
                array_push(_out, _attaquant);
            }
            continue;
        }
        array_push(_out, _c);
    }
    return _out;
}

/// @description Inverse la case de destination si le statut mouvement_inverse est actif.
function combat_deplacement_case_effective(_acteur, _case_visee) {
    if (!instance_exists(_acteur)) return _case_visee;
    if (combat_statut_stacks(_acteur, "mouvement_inverse") <= 0) return _case_visee;

    var _delta = _case_visee - _acteur.case_;
    if (_delta == 0) return _case_visee;
    return clamp(_acteur.case_ - _delta, 0, 5);
}
