sprites = spr_c_adv_peinture;

pinceau_controller = instance_create_layer(0, 0, "Instances_1", obj_paint_controller)
paint_index = 0; // type de peinture

// (frame start, x, y, w, h, lifetime, damage,
//  knockback_force, knockback_duration, hit_stun,
//  shield_knockback, shield_lag)
list_hitbox_attack = instance_create_layer(0, 0, "Instances", obj_attack)
scr_add_hitbox_to_attack(list_hitbox_attack, [0.2, 0, 0, 0.2, 0.2, 3, 1, 
								0.1, 1, 2,
								6, 60]);

image_index_precedent =0
obj_ = noone;

function peindre()
{
    // sprite attaque
    obj_.sprite_index = sprites;

    // position devant le perso (en pixels)
    var px = obj_.x + obj_.last_dir_x * 10;
    var py = obj_.y + obj_.last_dir_y * 10;

	var sign_direction_x = abs(obj_.last_dir_x)/obj_.last_dir_x 
	var sign_direction_y = abs(obj_.last_dir_x)/obj_.last_dir_x 
    // hitbox (inchangé)
    scr_create_hitboxs(
        list_hitbox_attack,
        px,
        py,
        obj_
    );
    // conversion PIXEL → GRILLE
    var gx = px div 16;
    var gy = py div 16;

    // 🎨 peinture
	pinceau_controller.scr_paint_at(gx, gy+1, paint_index)
	pinceau_controller.scr_paint_at(gx+1, gy+1, paint_index)
	pinceau_controller.scr_paint_at(gx-1, gy+1, paint_index)
	pinceau_controller.scr_paint_at(gx, gy+2, paint_index)
	pinceau_controller.scr_paint_at(gx+1, gy+2, paint_index)
	pinceau_controller.scr_paint_at(gx-1, gy+2, paint_index)

    obj_.image_index_precedent = obj_.image_index;

    // fin attaque
    if (InputReleased(INPUT_VERB.SPECIAL)) {
        obj_.state = "IDLE";
        obj_.vitesse = obj_.vitesse_max;
        obj_.sprite_index = obj_.sprite_inital;
    }
}

