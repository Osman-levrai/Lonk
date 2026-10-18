/// @description Hooks talents data-driven — extensions terrain / statuts.
// Effets au nouveau format (conditions / cibles / actions) : voir docs/14-effets.md (scr_effects).

/// @description Crée l'instance de talent depuis sa définition dans talents.json.
function talent_create(_talent_id, _owner, _layer = "Instances") {
    if (is_undefined(_talent_id) || _talent_id == "none" || _talent_id == "") return noone;
    data_init();

    var _talent = instance_create_layer(0, 0, _layer, obj_talent);
    _talent.talent_id = _talent_id;
    _talent.owner = _owner;

    if (is_struct(global.data_talents) && variable_struct_exists(global.data_talents, _talent_id)) {
        var _def = global.data_talents[$ _talent_id];
        _talent.nom         = _def.nom;
        _talent.description = _def.description;

        var _effets = _def.effets;
        for (var i = 0; i < array_length(_effets); i++) {
            var _e = _effets[i];
            var _hook = talent_hook_from_string(_e.hook);
            if (_hook == -1) {
                show_debug_message("[TALENT] Hook inconnu : " + string(_e.hook) + " (" + _talent_id + ")");
                continue;
            }
            var _key = "h" + string(_hook);
            if (!variable_struct_exists(_talent.effets_par_hook, _key)) {
                _talent.effets_par_hook[$ _key] = [];
            }
            array_push(_talent.effets_par_hook[$ _key], _e);
        }
        _talent.on_hook = method(_talent, __talent_on_hook);
    } else {
        show_debug_message("[TALENT] Talent absent de talents.json : " + string(_talent_id));
    }
    return _talent;
}

function talent_hook_from_string(_str) {
    switch (_str) {
        case "ON_TURN_START":               return COMBAT_HOOK.ON_TURN_START;
        case "BEFORE_ATTACK":               return COMBAT_HOOK.BEFORE_ATTACK;
        case "ON_DAMAGE_TAKEN":             return COMBAT_HOOK.ON_DAMAGE_TAKEN;
        case "ON_SWITCH":                   return COMBAT_HOOK.ON_SWITCH;
        case "ON_DEATH":                    return COMBAT_HOOK.ON_DEATH;
        case "ON_DEATH_FRIEND":             return COMBAT_HOOK.ON_DEATH_FRIEND;
        case "ON_DEATH_FRIEND_AND_PRESENT": return COMBAT_HOOK.ON_DEATH_FRIEND_AND_PRESENT;
        case "ON_STAT_QUERY":               return COMBAT_HOOK.ON_STAT_QUERY;
        case "HAS_STATUT":
        case "GET_STATUT":                  return COMBAT_HOOK.HAS_STATUT;
        case "IN_TERRAIN":                  return COMBAT_HOOK.IN_TERRAIN;
        case "ENTER_TERRAIN":               return COMBAT_HOOK.ENTER_TERRAIN;
        case "LEAVE_TERRAIN":               return COMBAT_HOOK.LEAVE_TERRAIN;
        case "ON_TURN_END":                 return COMBAT_HOOK.ON_TURN_END;
        case "AFTER_ATTACK":                return COMBAT_HOOK.AFTER_ATTACK;
        case "ON_HIT_DEALT":                return COMBAT_HOOK.ON_HIT_DEALT;
        case "ON_KO_DEALT":                 return COMBAT_HOOK.ON_KO_DEALT;
        case "ON_DAMAGE_DEALT":             return COMBAT_HOOK.ON_DAMAGE_DEALT;
        case "ON_BOOST":                    return COMBAT_HOOK.ON_BOOST;
        case "ON_MOVE":                     return COMBAT_HOOK.ON_MOVE;
    }
    return -1;
}

/// @description Vérifie si un effet déclaratif s'applique (terrain / statut requis).
function __talent_effet_condition_ok(_effet, _hook) {
    if (variable_struct_exists(_effet, "terrain_id") && _effet.terrain_id != "") {
        if (_hook != COMBAT_HOOK.IN_TERRAIN && _hook != COMBAT_HOOK.ENTER_TERRAIN) return false;
        if (!combat_acteur_dans_terrain_id(owner, _effet.terrain_id)) return false;
    }
    if (variable_struct_exists(_effet, "statut_id") && _effet.statut_id != "") {
        if (_hook != COMBAT_HOOK.HAS_STATUT) return false;
        if (combat_statut_stacks(owner, _effet.statut_id) <= 0) return false;
    }
    return true;
}

function __talent_on_hook(_hook, _acteur, _ctx) {
    switch (_hook) {
        case COMBAT_HOOK.ON_TURN_START:
            if (!is_struct(_ctx) || !variable_struct_exists(_ctx, "action") || _ctx.action.acteur != owner) return;
            break;
        case COMBAT_HOOK.ON_DAMAGE_TAKEN:
            if (_ctx.cible != owner) return;
            break;
        case COMBAT_HOOK.ON_SWITCH:
            if (_ctx.creature_in != owner) return;
            break;
        case COMBAT_HOOK.ON_DEATH:
            if (_ctx.dead != owner) return;
            break;
        case COMBAT_HOOK.ON_DEATH_FRIEND:
        case COMBAT_HOOK.ON_DEATH_FRIEND_AND_PRESENT:
            if (_ctx.ally != owner) return;
            break;
        case COMBAT_HOOK.ON_STAT_QUERY:
        case COMBAT_HOOK.HAS_STATUT:
        case COMBAT_HOOK.IN_TERRAIN:
        case COMBAT_HOOK.ENTER_TERRAIN:
        case COMBAT_HOOK.LEAVE_TERRAIN:
        case COMBAT_HOOK.BEFORE_ATTACK:
        case COMBAT_HOOK.ON_TURN_END:
        case COMBAT_HOOK.AFTER_ATTACK:
        case COMBAT_HOOK.ON_HIT_DEALT:
        case COMBAT_HOOK.ON_KO_DEALT:
        case COMBAT_HOOK.ON_DAMAGE_DEALT:
        case COMBAT_HOOK.ON_MOVE:
            if (_ctx.acteur != owner) return;
            break;
        case COMBAT_HOOK.ON_BOOST:
            if (_ctx[$ "receveur"] != owner) return;
            break;
    }
    if (owner == noone || !instance_exists(owner)) return;
    if (_hook != COMBAT_HOOK.ON_DEATH && owner.hp <= 0) return;

    var _key = "h" + string(_hook);
    if (!variable_struct_exists(effets_par_hook, _key)) return;

    var _list = effets_par_hook[$ _key];
    var _label = is_struct(nom) ? (nom[$ global.langue] ?? "Talent") : "Talent";
    for (var i = 0; i < array_length(_list); i++) {
        if (effects_is_dsl(_list[i])) {
            effects_run_entry(_list[i], _hook, _ctx, owner, _label, talent_id + "#" + string(_hook) + ":" + string(i));
            continue;
        }
        if (!__talent_effet_condition_ok(_list[i], _hook)) continue;
        __talent_appliquer_effet(_list[i], _ctx);
    }
}

function __talent_appliquer_effet(_effet, _ctx) {
    var _label = is_struct(nom) ? (nom[$ global.langue] ?? "Talent") : "Talent";
    combat_debug_log_talent_effet(_effet, _ctx, _label);

    switch (_effet.action) {
        case "boost_stat":
            if (!variable_struct_exists(_effet, "stat")) {
                show_debug_message("[TALENT] boost_stat sans champ « stat » — effet ignoré");
                break;
            }
            apply_combat_boost(owner, "boost_" + _effet.stat, _effet.valeur, owner, _label);
            break;

        case "reduction_degats":
            if (variable_struct_exists(_ctx, "damage") && variable_struct_exists(_effet, "valeur")) {
                _ctx.damage = floor(_ctx.damage * _effet.valeur);
            }
            break;

        case "multiplicateur_stat":
            if (variable_struct_exists(_effet, "stat")
            && variable_struct_exists(_ctx, "stat_name") && _ctx.stat_name == _effet.stat
            && variable_struct_exists(_ctx, "value") && variable_struct_exists(_effet, "valeur")) {
                _ctx.value *= _effet.valeur;
            }
            break;

        case "poser_terrain":
            if (variable_struct_exists(_effet, "terrain_id") && !combat_terrain_existe(_effet.terrain_id)) {
                var _w = variable_struct_exists(_effet, "terrain_w") ? _effet.terrain_w : 2;
                var _h = variable_struct_exists(_effet, "terrain_h") ? _effet.terrain_h : 2;
                var _t = variable_struct_exists(_effet, "terrain_tours") ? _effet.terrain_tours : 3;
                var _sl = variable_instance_exists(owner, "slot_visual") ? owner.slot_visual : owner.slot;
                combat_terrain_placer_direct(_effet.terrain_id, owner.case_, _sl, _w, _h, _t, owner);
            }
            break;

        default:
            show_debug_message("[TALENT] Action inconnue : " + string(_effet.action));
    }
}
