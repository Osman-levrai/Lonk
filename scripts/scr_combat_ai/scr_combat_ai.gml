// ============================================================
// scr_combat_ai — IA ennemie, fin de combat, gestion des KO
// voir docs/03-combat.md (écran de fin immédiat)
//
// Boucle de combat tour par tour :
//   - L'IA remplit automatiquement les actions du camp ennemi
//   - On vérifie victoire/défaite (KO d'un dresseur)
//   - combat_fin_couper ouvre l'écran dès que le résultat est connu
//   - On remplace les créatures actives KO par des réservistes
// ============================================================

/// @description Retourne la liste des acteurs vivants d'un camp (créatures actives + dresseur).
/// @param {string} _camp "joueur" ou "ennemi"
/// @returns {array<Id.Instance>} Acteurs vivants ciblables
function ai_cibles_vivantes(_camp) {
    var _combat = obj_combat;
    var _equipe   = (_camp == "joueur") ? _combat.equipe_joueur  : _combat.equipe_ennemi;
    var _dresseur = (_camp == "joueur") ? _combat.dresseur_joueur : _combat.dresseur_ennemie;

    var _liste = [];
    var _nb = obj_combat.nb_actives;
    for (var i = 0; i < _nb; i++) {
        var _c = combat_get_creature(_camp, i);
        if (instance_exists(_c) && _c.hp > 0) array_push(_liste, _c);
    }
    if (instance_exists(_dresseur) && _dresseur.hp > 0) array_push(_liste, _dresseur);
    return _liste;
}

/// @description Choisit les cibles d'une attaque selon sa portée (adversaire du camp acteur).
/// @param {struct|Id.Instance} _move Le move choisi (possède .range)
/// @param {string} _camp_acteur "joueur" ou "ennemi"
/// @param {string} [_ia_type] Type d'IA (aleatoire, agressive, defensive)
/// @returns {array<Id.Instance>} Les cibles
function ai_choisir_cibles(_move, _camp_acteur = "ennemi", _ia_type = "aleatoire") {
    var _adv = (_camp_acteur == "joueur") ? "ennemi" : "joueur";
    var _adversaires = ai_cibles_vivantes(_adv);
    if (array_length(_adversaires) == 0) return [];

    var _result = [];

    switch (_move.range) {
        case "solo":
            if (_ia_type == "agressive") {
                var _low = _adversaires[0];
                for (var _li = 1; _li < array_length(_adversaires); _li++) {
                    if (_adversaires[_li].hp < _low.hp) _low = _adversaires[_li];
                }
                _result = [_low];
            } else {
                _result = [_adversaires[irandom(array_length(_adversaires) - 1)]];
            }
            break;

        case "ligne":
            _result = get_acteurs_en_ligne(1, _adv);
            break;

        case "double":
            if (array_length(_adversaires) <= 2) _result = _adversaires;
            else {
                var _i1 = irandom(array_length(_adversaires) - 1);
                var _i2 = _i1;
                while (_i2 == _i1) _i2 = irandom(array_length(_adversaires) - 1);
                _result = [_adversaires[_i1], _adversaires[_i2]];
            }
            break;

        default:
            _result = _adversaires;
            break;
    }

    return combat_appliquer_taunt_cibles(_move, _result);
}

/// @description Choisit une capacité selon le profil d'IA.
function ai_choisir_move(_acteur, _ia_type = "aleatoire") {
    var _pool = _acteur.move_pool_act;
    if (!is_array(_pool) || array_length(_pool) == 0) return noone;

    if (_ia_type == "defensive") {
        for (var _di = 0; _di < array_length(_pool); _di++) {
            var _md = _pool[_di];
            if (instance_exists(_md) && combat_move_is_non_offensif(_md)) return _md;
        }
        var _min = _pool[0];
        var _min_val = infinity;
        for (var _mi = 0; _mi < array_length(_pool); _mi++) {
            var _mm = _pool[_mi];
            if (!instance_exists(_mm)) continue;
            if (_mm.attaque < _min_val) { _min_val = _mm.attaque; _min = _mm; }
        }
        return _min;
    }

    if (_ia_type == "agressive") {
        var _best = _pool[0];
        var _best_val = -1;
        for (var _ai = 0; _ai < array_length(_pool); _ai++) {
            var _ma = _pool[_ai];
            if (!instance_exists(_ma)) continue;
            var _val = combat_move_is_non_offensif(_ma) ? 0 : _ma.attaque;
            if (_val > _best_val) { _best_val = _val; _best = _ma; }
        }
        return _best;
    }

    return _pool[irandom(array_length(_pool) - 1)];
}

/// @description Planifie une action pour un acteur (file globale dynamique).
/// @returns {bool} true si une action a été enregistrée (la file avance via commit)
function ai_planifier_un_acteur(_combat, _acteur) {
    if (!instance_exists(_acteur)) return false;
    var _camp = get_actor_team(_acteur);
    if (_camp == "") return false;

    var _ia_type = (variable_global_exists("combat_ia_type")) ? global.combat_ia_type : "aleatoire";
    var _equipe = (_camp == "joueur") ? _combat.equipe_joueur : _combat.equipe_ennemi;

    if (!combat_acteur_est_vivant(_acteur)) {
        if (combat_reserve_vivante_disponible(_camp)) {
            var _out_idx = -1;
            for (var ci = 0; ci < _combat.nb_actives; ci++) {
                if (combat_get_creature(_camp, ci) == _acteur) {
                    _out_idx = ci;
                    break;
                }
            }
            if (_out_idx >= 0) {
                for (var r = _combat.nb_actives; r < array_length(_equipe.creatures); r++) {
                    if (combat_acteur_est_vivant(_equipe.creatures[r])) {
                        combat_planning_commit_action(_combat, _acteur, "switch", {
                            out_index: _out_idx,
                            in_index: r
                        });
                        return true;
                    }
                }
            }
        }
        return false;
    }

    var _move = ai_choisir_move(_acteur, _ia_type);
    if (!instance_exists(_move)) return false;

    if (combat_move_is_terrain(_move)) {
        var _dims = combat_terrain_move_dims(_move);
        var _case0 = _acteur.case_;
        var _slot0 = variable_instance_exists(_acteur, "slot_visual") ? _acteur.slot_visual : _acteur.slot;
        var _adv = ai_cibles_vivantes((_camp == "joueur") ? "ennemi" : "joueur");
        if (array_length(_adv) > 0) {
            _case0 = _adv[0].case_;
            _slot0 = variable_instance_exists(_adv[0], "slot_visual") ? _adv[0].slot_visual : _adv[0].slot;
        }
        var _anc = combat_terrain_clamp_anchor(_case0, _slot0, _dims.w, _dims.h);
        combat_planning_commit_action(_combat, _acteur, "capacite", {
            move: _move,
            cibles: [],
            terrain_anchor: _anc
        });
        return true;
    }

    var _cibles = ai_choisir_cibles(_move, _camp, _ia_type);
    if (array_length(_cibles) == 0) return false;

    combat_planning_commit_action(_combat, _acteur, "capacite", {
        move: _move,
        cibles: _cibles
    });
    return true;
}

/// @description Remplit les actions d'un camp (joueur ou ennemi) selon l'IA.
/// @param {Id.Instance} _combat Instance obj_combat
/// @param {string} _camp "joueur" ou "ennemi"
/// @param {bool} _finir_tour Si true, déclenche la résolution après planification
function ai_jouer_tour_camp(_combat, _camp, _finir_tour = true) {
    _combat.tour_actuel = _camp;
    _combat.init_sequence();

    if (_camp == "joueur") {
        _combat.actions_joueur = [];
    } else {
        _combat.actions_ennemi = [];
    }

    var _ia_type = (variable_global_exists("combat_ia_type")) ? global.combat_ia_type : "aleatoire";
    var _dresseur = (_camp == "joueur") ? _combat.dresseur_joueur : _combat.dresseur_ennemie;
    var _equipe   = (_camp == "joueur") ? _combat.equipe_joueur : _combat.equipe_ennemi;

    var _seq = _combat.sequence;
    for (var s = 0; s < array_length(_seq); s++) {
        var _etape = _seq[s];
        var _acteur = noone;

        if (string_pos("creature", _etape) > 0) {
            var _idx = get_creature_index(_etape);
            _acteur = combat_get_creature(_camp, _idx);
        } else if (instance_exists(_dresseur) && _combat.type_combat != "sauvage") {
            _acteur = _dresseur;
        }

        if (!instance_exists(_acteur) || _acteur.hp <= 0) {
            if (string_pos("creature", _etape) > 0 && combat_reserve_vivante_disponible(_camp)) {
                var _out_idx = get_creature_index(_etape);
                for (var r = _combat.nb_actives; r < array_length(_equipe.creatures); r++) {
                    if (combat_acteur_est_vivant(_equipe.creatures[r])) {
                        var _sw = {
                            acteur      : _acteur,
                            type_action : "switch",
                            data        : { out_index: _out_idx, in_index: r }
                        };
                        if (combat_action_payer(_sw)) combat_actions_camp_push(_combat, _sw);
                        break;
                    }
                }
            }
            continue;
        }

        var _tours_ia = 0;
        while (_tours_ia < 8) {
            _tours_ia++;
            if (combat_pa_actif() && combat_pa_get(_acteur) <= 0) break;

            var _move = ai_choisir_move(_acteur, _ia_type);
            if (!instance_exists(_move)) break;

            var _cout_paye = 0;
            var _paye = false;
            if (combat_move_is_terrain(_move)) {
                var _dims = combat_terrain_move_dims(_move);
                var _case0 = _acteur.case_;
                var _slot0 = variable_instance_exists(_acteur, "slot_visual") ? _acteur.slot_visual : _acteur.slot;
                var _adv = ai_cibles_vivantes((_camp == "joueur") ? "ennemi" : "joueur");
                if (array_length(_adv) > 0) {
                    _case0 = _adv[0].case_;
                    _slot0 = variable_instance_exists(_adv[0], "slot_visual") ? _adv[0].slot_visual : _adv[0].slot;
                }
                var _anc = combat_terrain_clamp_anchor(_case0, _slot0, _dims.w, _dims.h);
                var _act_t = {
                    acteur      : _acteur,
                    type_action : "capacite",
                    data        : { move: _move, cibles: [], terrain_anchor: _anc }
                };
                if (combat_action_payer(_act_t)) {
                    combat_actions_camp_push(_combat, _act_t);
                    _paye = true;
                    _cout_paye = _act_t.cout_pa;
                }
            } else {
                var _cibles = ai_choisir_cibles(_move, _camp, _ia_type);
                if (array_length(_cibles) == 0) break;
                var _act = {
                    acteur      : _acteur,
                    type_action : "capacite",
                    data        : { move: _move, cibles: _cibles }
                };
                if (combat_action_payer(_act)) {
                    combat_actions_camp_push(_combat, _act);
                    _paye = true;
                    _cout_paye = _act.cout_pa;
                }
            }
            if (!_paye || !combat_pa_reprendre(_acteur, "capacite", _cout_paye)) break;
        }
    }

    if (_finir_tour) {
        obj_turnBasedController.tours_fini = true;
    }
}

/// @description Fait jouer tout le tour du camp ennemi puis lance la résolution.
function ai_jouer_tour_ennemi(_combat) {
    ai_jouer_tour_camp(_combat, "ennemi", true);
}

/// @description Ajoute une créature valide à une équipe (ignore ids vides / inconnus).
function __combat_equipe_ajouter_creature(_eq, _creature_id, _layer) {
    if (_creature_id == "" || !is_string(_creature_id)) return;
    data_init();
    if (!variable_struct_exists(global.data_creatures, _creature_id)) return;
    var _c = creature_create(_creature_id, 0, 0, _layer);
    if (instance_exists(_c)) _eq.ajout(_c);
}

/// @description Résout la liste de créatures joueur : OW si dispo, sinon JSON du combat.
function __combat_ids_joueur(_def_joueur) {
    if (variable_global_exists("ow_equipe") && array_length(global.ow_equipe) > 0) {
        return global.ow_equipe;
    }
    if (variable_struct_exists(_def_joueur, "equipe") && is_array(_def_joueur.equipe)) {
        return _def_joueur.equipe;
    }
    return [];
}

/// @description Construit un combat complet depuis sa définition dans combats.json.
///              Type "dresseur" : équipe + dresseur ennemis.
///              Type "sauvage"  : la créature sauvage occupe le slot central ennemi
///              (slot dresseur) et peut être capturée.
/// @param {string} _combat_id Id du combat (ex: "test_dresseur")
/// @param {string} _layer Layer de création (défaut "Instances")
/// @returns {struct|undefined} { type, equipe_joueur, equipe_ennemi, dresseur_joueur, dresseur_ennemie }
function combat_construire(_combat_id, _layer = "Instances") {
    data_init();
    if (!is_struct(global.data_combats) || !variable_struct_exists(global.data_combats, _combat_id)) {
        show_debug_message("[DATA] Combat inconnu : " + string(_combat_id) + " — repli sur le premier combat");
        var _ids = variable_struct_get_names(global.data_combats);
        if (array_length(_ids) == 0) return undefined;
        _combat_id = _ids[0];
    }
    var _def = global.data_combats[$ _combat_id];

    // Camp joueur — équipe overworld si dispo, sinon equipe JSON
    var _eq_j = instance_create_layer(0, 0, _layer, obj_equipe);
    var _ids_j = __combat_ids_joueur(_def.joueur);
    for (var i = 0; i < array_length(_ids_j); i++) {
        __combat_equipe_ajouter_creature(_eq_j, _ids_j[i], _layer);
    }
    var _dr_j = noone;
    var _did_j = (variable_global_exists("ow_dresseur") && string(global.ow_dresseur) != "")
        ? global.ow_dresseur
        : ((variable_struct_exists(_def.joueur, "dresseur")) ? string(_def.joueur.dresseur) : "");
    if (_did_j != "") {
        _dr_j = dresseur_create(_did_j, 200, 0, _layer);
    }
    if (!instance_exists(_dr_j)) {
        _dr_j = dresseur_create("dresseur_test", 200, 0, _layer);
    }

    // Camp ennemi
    var _eq_e = instance_create_layer(0, 0, _layer, obj_equipe);
    var _dr_e = noone;
    if (_def.type == "dresseur") {
        var _ids_e = (variable_struct_exists(_def.ennemi, "equipe") && is_array(_def.ennemi.equipe))
            ? _def.ennemi.equipe : [];
        for (var j = 0; j < array_length(_ids_e); j++) {
            __combat_equipe_ajouter_creature(_eq_e, _ids_e[j], _layer);
        }
        if (variable_struct_exists(_def.ennemi, "dresseur") && string(_def.ennemi.dresseur) != "") {
            _dr_e = dresseur_create(_def.ennemi.dresseur, 600, 0, _layer);
        }
    } else {
        // Combat sauvage : créature seule (slot central ennemi, capturable)
        var _wild = (variable_struct_exists(_def.ennemi, "creature")) ? string(_def.ennemi.creature) : "";
        if (_wild != "") {
            _dr_e = creature_create(_wild, 600, 0, _layer);
        }
    }

    if (!instance_exists(_dr_e) && array_length(_eq_e.creatures) == 0) {
        show_debug_message("[COMBAT] Camp ennemi vide pour : " + string(_combat_id));
        return undefined;
    }
    if (!instance_exists(_dr_j) && array_length(_eq_j.creatures) == 0) {
        show_debug_message("[COMBAT] Camp joueur vide pour : " + string(_combat_id));
        return undefined;
    }

    return {
        type             : _def.type,
        equipe_joueur    : _eq_j,
        equipe_ennemi    : _eq_e,
        dresseur_joueur  : _dr_j,
        dresseur_ennemie : _dr_e
    };
}

/// @description Tente de capturer la créature sauvage (combat type "sauvage" uniquement).
///              Chance = taux_capture de la créature + bonus selon ses PV manquants.
///              Succès : fin de combat ("capture"). Overworld : PC. Aventure : l'emplacement (équipe ou boîte).
/// @param {Id.Instance} _acteur L'acteur qui lance la capture
/// @returns {undefined}
function combat_tenter_capture(_acteur) {
    var _ctrl = obj_turnBasedController;
    var _cible = obj_combat.dresseur_ennemie; // créature sauvage (slot central)

    if (obj_combat.type_combat != "sauvage" || !instance_exists(_cible) || _cible.hp <= 0) return;

    var _taux = variable_instance_exists(_cible, "taux_capture") ? _cible.taux_capture : 0.3;
    var _chance = capture_chance(_taux, _cible.hp, _cible.hp_max); // même formule qu'en overworld
    show_debug_message("[CAPTURE] Chance : " + string(_chance));

    if (random(1) < _chance) {
        // Succès : PC de l'overworld, ou emplacement aventure si on y retourne.
        if (variable_instance_exists(_cible, "data_id")) {
            if (variable_global_exists("combat_retour_room") && global.combat_retour_room == rm_aventure) {
                global.aventure_capture_id = string(_cible.data_id);
            } else {
                ow_capturer_creature(_cible.data_id);
            }
        }
        _ctrl.combat_resultat = "capture";
        _ctrl.actions_queue = []; // le combat s'arrête immédiatement
    } else {
        queue_talent_action(_acteur, _cible, spr_test_debuff, "La capture a échoué !", 45);
    }
}

/// @description Vérifie la condition de fin de combat (KO d'un dresseur).
/// @returns {string} "victoire" (dresseur ennemi KO), "defaite" (dresseur joueur KO), ou "" (combat en cours)
function combat_check_fin() {
    if (!instance_exists(obj_combat)) return "";
    var _dj = obj_combat.dresseur_joueur;
    var _de = obj_combat.dresseur_ennemie;

    if (instance_exists(_de) && _de.hp <= 0) return "victoire";
    if (instance_exists(_dj) && _dj.hp <= 0) return "defaite";
    return "";
}

/// @description Passe en FIN dès que le combat est décidé (KO ou capture).
///              Vide les files : le coup décisif a déjà été appliqué, les actions suivantes ne jouent pas.
///              voir docs/03-combat.md
/// @param {Id.Instance} _ctrl obj_turnBasedController
/// @returns {bool} true si l'écran de fin est affiché
function combat_fin_couper(_ctrl) {
    if (!instance_exists(_ctrl) || _ctrl.etat_combat == "FIN") return instance_exists(_ctrl);
    if (_ctrl.combat_resultat == "") _ctrl.combat_resultat = combat_check_fin();
    if (_ctrl.combat_resultat == "") return false;

    _ctrl.actions_queue = [];
    _ctrl.talent_actions_queue = [];
    _ctrl.current_text = "";
    _ctrl.current_stats = "";
    _ctrl.etat_combat = "FIN";
    combat_debug_log("Fin immédiate : " + _ctrl.combat_resultat, COMBAT_DBG_CAT_INFO);
    return true;
}

/// @description Remplace les créatures actives KO par une réserviste vivante (si disponible).
///              Permet de garder le terrain rempli entre deux tours.
/// @returns {undefined}
function combat_remplacer_ko() {
    if (!instance_exists(obj_combat)) return;
    __combat_remplacer_ko_equipe(obj_combat.equipe_joueur, obj_combat.cases_joueur);
    __combat_remplacer_ko_equipe(obj_combat.equipe_ennemi, obj_combat.cases_ennemi);
}

/// @description Pour une équipe, échange chaque créature active KO avec une réserviste vivante.
/// @param {Id.Instance} _equipe Instance obj_equipe
/// @param {array} _cases Tableau des cases de l'équipe (référence)
/// @returns {undefined}
function __combat_remplacer_ko_equipe(_equipe, _cases) {
    var _nb_actives = obj_combat.nb_actives;
    var _total = array_length(_equipe.creatures);
    var _is_ennemi = (_equipe == obj_combat.equipe_ennemi);
    var _is_joueur = (_equipe == obj_combat.equipe_joueur);

    for (var i = 0; i < min(_nb_actives, _total); i++) {
        var _active = _equipe.creatures[i];
        if (instance_exists(_active) && _active.hp > 0) continue;

        // Joueur : choix manuel au prochain tour de planification (pas d'auto-switch)
        if (_is_joueur) continue;

        // IA : remplace automatiquement par une réserviste vivante
        for (var r = _nb_actives; r < _total; r++) {
            var _reserve = _equipe.creatures[r];
            if (instance_exists(_reserve) && _reserve.hp > 0) {
                _equipe.creatures[i] = _reserve;
                _equipe.creatures[r] = _active;

                _reserve.case_       = _cases[i];
                _reserve.slot_visual = (i == 0) ? 0 : 2;
                _reserve.x_offset    = 0;
                _reserve.y_offset    = 0;
                _reserve.image_alpha = 1;
                _reserve.image_xscale = _is_ennemi ? -abs(_reserve.image_xscale) : abs(_reserve.image_xscale);
                break;
            }
        }
    }
}
