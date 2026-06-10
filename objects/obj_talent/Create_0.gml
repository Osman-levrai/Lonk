owner = noone;
talent_id = "base_talent";

// Chaque talent peut enregistrer des handlers selon COMBAT_HOOK.
// Le moteur appelle hook_handlers["h" + string(COMBAT_HOOK.*)].
hook_handlers = {};

// Exemple : petit buff de vitesse au début du tour de son porteur.
hook_handlers[$ "h" + string(COMBAT_HOOK.ON_TURN_START)] = function(_owner, _ctx) {
    if (!is_struct(_ctx) || !variable_struct_exists(_ctx, "action")) return;
    if (!is_struct(_ctx.action) || !variable_struct_exists(_ctx.action, "acteur")) return;
    if (_ctx.action.acteur != _owner) return;
    if (_owner.hp <= 0) return;
    apply_combat_boost(_owner, "boost_vitesse", 1, _owner, "Talent");
};

// Exemple : réduction des dégâts subis.
hook_handlers[$ "h" + string(COMBAT_HOOK.ON_DAMAGE_TAKEN)] = function(_owner, _ctx) {
    if (_ctx.cible != _owner) return;
    _ctx.damage = floor(_ctx.damage * 0.9);
};

// Exemple : action de talent visible qui force une pause du moteur.
hook_handlers[$ "h" + string(COMBAT_HOOK.BEFORE_ATTACK)] = function(_owner, _ctx) {
    if (_ctx.acteur != _owner) return;
    queue_talent_action(_owner, _owner, spr_test_buff, "Talent: préparation d'attaque", -1);
};

