event_inherited();
var dx = 0;
var dy = 0;
if(actuel){
	

	if (InputCheck(INPUT_VERB.LEFT))  dx -= 1;
	if (InputCheck(INPUT_VERB.RIGHT)) dx += 1;
	if (InputCheck(INPUT_VERB.UP))    dy -= 1;
	if (InputCheck(INPUT_VERB.DOWN))  dy += 1;

	// === Mouvement (normalisé pour diagonales) ===
	if (dx != 0 || dy != 0)
	{
	    var mag = point_distance(0, 0, dx, dy);
	    var nx = dx / mag;
	    var ny = dy / mag;

	    var mx = nx * vitesse;
		var my = ny * vitesse;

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
	sprite_index = get_dir_sprite(0, 0, false);
}
else if(!following_path){
	sprite_index = get_dir_sprite(last_dir_x, last_dir_y, true);
}
if (hit_timer > 0) {
	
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
if(hspeed != 0 && in_knockback){hspeed *= poid;}
if(vspeed != 0 && in_knockback){vspeed *= poid;}
if(vspeed  == 0 && hspeed ==0 && in_knockback){in_knockback = false;}