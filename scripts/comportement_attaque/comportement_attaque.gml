function comportement_attaque() {

    if (cible_ennemi != noone) {

        var dir = point_direction(x, y, cible_ennemi.x, cible_ennemi.y);

        vx += lengthdir_x(vitesse_max * 0.4, dir);
        vy += lengthdir_y(vitesse_max * 0.4, dir);
		move_with_collision(vx, vy)
        // Si proche → attaque
        if (point_distance(x, y, cible_ennemi.x, cible_ennemi.y) < 25) {
            if (attack_timer <= 0) {
                state = "ATTACK";
            }
        }
    }
}
function comportement_defensif() {

    if (cible_ennemi != noone) {

        var dist = point_distance(x, y, cible_ennemi.x, cible_ennemi.y);
        var dir_fuite = point_direction(cible_ennemi.x, cible_ennemi.y, x, y);

        // Trop proche → on fuit
        if (dist < rayon_fuite) {
            vx += lengthdir_x(vitesse_max * 0.6, dir_fuite);
            vy += lengthdir_y(vitesse_max * 0.6, dir_fuite);
        }

        // Distance moyenne → shield possible
        else if (dist < rayon_detection) {
            if (!shield_obj.visible) {
                shield_obj.activer_shield();
            }
        }
    }
}
function comportement_controle() {

    if (cible_ennemi != noone) {

        var dist = point_distance(x, y, cible_ennemi.x, cible_ennemi.y);
        var dir = point_direction(x, y, cible_ennemi.x, cible_ennemi.y);

        // Trop loin → on se rapproche
        if (dist > 60) {
            vx += lengthdir_x(vitesse_max * 0.3, dir);
            vy += lengthdir_y(vitesse_max * 0.3, dir);
        }

        // Trop proche → léger recul
        if (dist < 40) {
            var back = dir + 180;
            vx += lengthdir_x(vitesse_max * 0.3, back);
            vy += lengthdir_y(vitesse_max * 0.3, back);
        }

        // Zone idéale → attaque ponctuelle
        if (dist > 40 && dist < 60) {
            if (attack_timer <= 0) {
                state = "ATTACK";
            }
        }
    }
}

function scr_coop_choose_state() {

    if (coop_target == noone) return "IDLE";

    var d_enemy = point_distance(x, y, coop_target.x, coop_target.y);
    var d_ally  = point_distance(x, y, coop_ally.x, coop_ally.y);

    switch (type_comportement) {

        case "attaque":
            if (d_enemy > coop_spacing_attack) return "CHASE";
            return "ATTACK";

        case "defensif":
            if (d_enemy < coop_spacing_defense) return "FLEE";
            return "GUARD";

        case "controle":
            if (d_enemy > coop_spacing_control) return "CHASE";
            if (d_enemy < coop_spacing_control - 15) return "FLEE";
            return "CONTROL";
    }

    return "IDLE";
}
