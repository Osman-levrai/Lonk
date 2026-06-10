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
    
    // --- BALLADE DES MORTS ---
    if (_eff == "resurrection_enfer") {
        var _eq = (obj_combat.dresseur_joueur == _acteur || array_contains(obj_combat.equipe_joueur.creatures, _acteur)) ? obj_combat.equipe_joueur : obj_combat.equipe_ennemi;
        
        for (var i = 0; i < array_length(_eq.creatures); i++) {
            var _c = _eq.creatures[i];
            if (_c.hp <= 0 && (_c.type == "Enfer" || (variable_instance_exists(_c, "types") && array_contains(_c.types, "Enfer")))) {
                _c.hp = 1; // Ressuscite avec 1 HP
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
