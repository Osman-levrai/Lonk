// ============================================================
// scr_combat_ai — IA ennemie, fin de combat, gestion des KO
//
// Boucle de combat tour par tour :
//   - L'IA remplit automatiquement les actions du camp ennemi
//   - On vérifie victoire/défaite (KO d'un dresseur)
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
    var _nb = min(_combat.nb_actives, array_length(_equipe.creatures));
    for (var i = 0; i < _nb; i++) {
        var _c = _equipe.creatures[i];
        if (instance_exists(_c) && _c.hp > 0) array_push(_liste, _c);
    }
    if (instance_exists(_dresseur) && _dresseur.hp > 0) array_push(_liste, _dresseur);
    return _liste;
}

/// @description Choisit les cibles d'une attaque selon sa portée, côté joueur (adversaire de l'IA).
/// @param {struct|Id.Instance} _move Le move choisi (possède .range)
/// @returns {array<Id.Instance>} Les cibles
function ai_choisir_cibles(_move) {
    var _adversaires = ai_cibles_vivantes("joueur");
    if (array_length(_adversaires) == 0) return [];

    switch (_move.range) {
        case "solo":
            return [ _adversaires[irandom(array_length(_adversaires) - 1)] ];

        case "double":
            if (array_length(_adversaires) <= 2) return _adversaires;
            var _i1 = irandom(array_length(_adversaires) - 1);
            var _i2 = _i1;
            while (_i2 == _i1) _i2 = irandom(array_length(_adversaires) - 1);
            return [ _adversaires[_i1], _adversaires[_i2] ];

        // zone / double_colle / ennemies / all : on frappe tout le camp adverse vivant
        default:
            return _adversaires;
    }
}

/// @description Fait jouer tout le tour du camp ennemi (remplit actions_ennemi) puis lance la résolution.
/// @param {Id.Instance} _combat L'instance obj_combat
/// @returns {undefined}
function ai_jouer_tour_ennemi(_combat) {
    _combat.tour_actuel = "ennemi";
    _combat.init_sequence();
    _combat.actions_ennemi = [];

    var _seq = _combat.sequence;
    for (var s = 0; s < array_length(_seq); s++) {
        var _etape = _seq[s];

        // Détermine l'acteur de cette étape
        var _acteur = noone;
        if (string_pos("creature", _etape) > 0) {
            var _idx = get_creature_index(_etape);
            if (_idx < array_length(_combat.equipe_ennemi.creatures)) {
                _acteur = _combat.equipe_ennemi.creatures[_idx];
            }
        } else {
            _acteur = _combat.dresseur_ennemie;
        }

        // Un acteur KO ou inexistant ne joue pas
        if (!instance_exists(_acteur) || _acteur.hp <= 0) continue;

        // Choisit une attaque disponible au hasard
        var _pool = _acteur.move_pool_act;
        if (!is_array(_pool) || array_length(_pool) == 0) continue;
        var _move = _pool[irandom(array_length(_pool) - 1)];
        if (!instance_exists(_move)) continue;

        var _cibles = ai_choisir_cibles(_move);
        if (array_length(_cibles) == 0) continue;

        array_push(_combat.actions_ennemi, {
            acteur      : _acteur,
            type_action : "capacite",
            data        : { move: _move, cibles: _cibles }
        });
    }

    // Tout est prêt : on déclenche la résolution du tour
    obj_turnBasedController.tours_fini = true;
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

    for (var i = 0; i < min(_nb_actives, _total); i++) {
        var _active = _equipe.creatures[i];
        if (instance_exists(_active) && _active.hp > 0) continue;

        // Cherche une réserviste vivante
        for (var r = _nb_actives; r < _total; r++) {
            var _reserve = _equipe.creatures[r];
            if (instance_exists(_reserve) && _reserve.hp > 0) {
                // Swap dans le tableau d'équipe
                _equipe.creatures[i] = _reserve;
                _equipe.creatures[r] = _active;

                // La nouvelle créature prend la case/slot de l'ancienne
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
