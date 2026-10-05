event_inherited();
if (!instance_exists(obj_turnBasedController)) jeu_souris_tick();
if (global.game_paused) exit;
var dx = 0;
var dy = 0;
if(actuel && !entrain_viser){
	

	if (InputCheck(INPUT_VERB.LEFT))  dx -= 1;
	if (InputCheck(INPUT_VERB.RIGHT)) dx += 1;
	if (InputCheck(INPUT_VERB.UP))    dy -= 1;
	if (InputCheck(INPUT_VERB.DOWN))  dy += 1;

	// === Mouvement (normalisé pour diagonales) ===
	if (dx != 0 || dy != 0 )
	{
	    var mag = point_distance(0, 0, dx, dy);
	    var nx = dx / mag;
	    var ny = dy / mag;
	    mx = nx * vitesse;
		my = ny * vitesse;

		move_with_collision(mx, my);

	    // Mise à jour **seulement** si on a bien une entrée
	    last_dir_x = nx;
	    last_dir_y = ny;
	    // On marque que le joueur est actif (si tu utilises ça ailleurs)
	    is_active = true;
		if(state == "IDLE"){sprite_index = get_dir_sprite(nx, ny, false);}
	}
	if (dx == 0 && dy == 0 && state == "IDLE"){
		sprite_index = get_dir_sprite(last_dir_x, last_dir_y, true);
	}
	switch (state)
	{
	    case "IDLE":
	        // ==== Dodge déclenché ici ====
	        if (InputPressed(INPUT_VERB.DODGE))
	        {
	            state = "DODGE";
				array_push(historique_option, state);
				vitesse = 0;
	            invulnerable = true;
	            dodge.dodge_timer = dodge.dodge_duration;

	            sprite_index = sprite_dodge;

	            // direction du dodge = last_dir
	            dodge_x = dx;
	            dodge_y = dy;
	        }

	        break;



	    // ------------------------------------------------
	    case "DODGE":
	    // ------------------------------------------------
	        dodge.dodge_actif();
	        break;
		}
}else if(play || record){
	
}
else if(!following_path){
	sprite_index = get_dir_sprite(last_dir_x, last_dir_y, true);
}
if (hit_timer > 0) {
	path_end()
    hit_timer--;
    in_knockback = true;
	if(!has_changed){changer_actuel = actuel; has_changed = true;}
	actuel = false;
    if (hit_timer == 0) {
		actuel = changer_actuel;
		vitesse = vitesse_max;
		sprite_index = sprite_initial;
        state = "IDLE"; // ou ton état normal
		has_changed = false;
	}
}
// --- application du pull ---
if (pull_x != 0 || pull_y != 0) {
    move_with_collision(pull_x, pull_y);
    pull_x = 0;
    pull_y = 0;
}

if (!place_meeting(x, y, obj_plat))
{
   last_pos_x = x
	last_pos_y = y
} 
if(combo_mode){

	gold_amount = lerp(gold_amount, 1, 0.25);
	gold_pulse += 0.2;
} else{gold_amount = lerp(gold_amount, 0, 0.05)}


