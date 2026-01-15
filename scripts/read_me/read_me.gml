/**
// Documentation Hitbox
// (frame_start,
//  x_offset, y_offset,
//  width, height,
//  lifetime,
//  damage,
//  knockback_force,
//  knockback_duration,
//  hit_stun,
//  shield_knockback,
//  shield_lag)
var list_hitbox_test
array_push(list_hitbox_test,
[
    1,     // frame d’activation
    0, 0,  // offset relatif au joueur
    1, 1,  // taille
    5,     // durée de vie (frames)
    10,    // dégâts
    8,     // force du knockback
    12,    // durée du knockback
    100,   // hitstun
    6,     // knockback sur shield
    60     // shield lag
]);
**\