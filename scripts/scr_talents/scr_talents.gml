// ============================================================
// scr_talents — Moteur de talents data-driven
//
// Les talents sont définis dans datafiles/data/talents.json sous
// forme d'effets déclaratifs branchés sur les hooks de combat :
//   { "hook": "ON_TURN_START", "action": "boost_stat", "stat": "vitesse", "valeur": 1 }
//
// Actions supportées (extensibles) :
//   - boost_stat          : palier de boost sur le porteur (stat, valeur)
//   - reduction_degats    : multiplie les dégâts subis (valeur, ex: 0.8)
//   - multiplicateur_stat : multiplie une stat en permanence (stat, valeur)
// ============================================================

/// @description Convertit un nom de hook JSON vers l'enum COMBAT_HOOK.
/// @param {string} _str Nom du hook (ex: "ON_TURN_START")
/// @returns {real} Valeur de l'enum, ou -1 si inconnu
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
    }
    return -1;
}

/// @description Crée l'instance de talent depuis sa définition dans talents.json.
/// @param {string} _talent_id Id du talent ("none" = aucun)
/// @param {Id.Instance} _owner Porteur du talent
/// @param {string} _layer Layer de création (défaut "Instances")
/// @returns {Id.Instance} L'instance obj_talent configurée, ou noone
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
        // Handler générique appelé par run_talent_hook_on_actor (mode 3)
        _talent.on_hook = method(_talent, __talent_on_hook);
    } else {
        show_debug_message("[TALENT] Talent absent de talents.json : " + string(_talent_id));
    }
    return _talent;
}

/// @description Handler générique des talents (self = instance obj_talent).
///              Filtre par porteur selon le hook, puis applique les effets déclarés.
/// @param {real} _hook Hook de combat (enum COMBAT_HOOK)
/// @param {Id.Instance} _acteur Acteur source du hook
/// @param {struct} _ctx Contexte du hook
/// @returns {undefined}
function __talent_on_hook(_hook, _acteur, _ctx) {
    // Le talent ne réagit que pour son porteur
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
        case COMBAT_HOOK.BEFORE_ATTACK:
            if (_ctx.acteur != owner) return;
            break;
    }
    if (owner == noone || !instance_exists(owner)) return;
    // Un porteur KO ne déclenche plus ses effets (sauf à sa propre mort)
    if (_hook != COMBAT_HOOK.ON_DEATH && owner.hp <= 0) return;

    var _key = "h" + string(_hook);
    if (!variable_struct_exists(effets_par_hook, _key)) return;

    var _list = effets_par_hook[$ _key];
    for (var i = 0; i < array_length(_list); i++) {
        __talent_appliquer_effet(_list[i], _ctx);
    }
}

/// @description Applique un effet déclaratif de talent (self = instance obj_talent).
/// @param {struct} _effet L'effet (action, stat, valeur...)
/// @param {struct} _ctx Contexte du hook
/// @returns {undefined}
function __talent_appliquer_effet(_effet, _ctx) {
    var _label = is_struct(nom) ? (nom[$ global.langue] ?? "Talent") : "Talent";

    switch (_effet.action) {
        case "boost_stat":
            apply_combat_boost(owner, "boost_" + _effet.stat, _effet.valeur, owner, _label);
            break;

        case "reduction_degats":
            if (variable_struct_exists(_ctx, "damage")) {
                _ctx.damage = floor(_ctx.damage * _effet.valeur);
            }
            break;

        case "multiplicateur_stat":
            if (variable_struct_exists(_ctx, "stat_name") && _ctx.stat_name == _effet.stat) {
                _ctx.value *= _effet.valeur;
            }
            break;

        default:
            show_debug_message("[TALENT] Action inconnue : " + string(_effet.action));
    }
}
