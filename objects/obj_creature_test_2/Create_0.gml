// Inherit the parent event
event_inherited();

//		HUD		//
name =  {
    fr: "Zouglou 2",
	eng: "jbh",
	jap: ""
}
description = {
    fr: "Creature de con",
	eng: "jbh",
	jap: ""
}

image_xscale = 2
image_yscale = 2
type = TYPE.OCEAN

//		STATS		//
attaque =50
defense = 50
attaque_spe = 10
defense_spe = 10
vitesse = 50
hp = 100
hp_max = 100

//		ALEATOIRE		//
talent_attaque = 0
talent_defense = 0
talent_attaque_spe = 0
talent_defense_spe = 0
talent_vitesse = 0
talent_hp  = 0

//		AMELIORATION		//
ajout_attaque = 0
ajout_defense = 0
ajout_attaque_spe = 0
ajout_defense_spe = 0
ajout_vitesse = 0
ajout_hp = 0

//		NIVEAU		//
niveau = 1
experience = 0
exp_next = 10
nb_move_possible = 3

var move = instance_create_layer(0, 0, "Instances", obj_charge);
var move1 = instance_create_layer(0, 0, "Instances", obj_charge_duo);
var move2 = instance_create_layer(0, 0, "Instances", obj_charge_radius);
move_pool_act = [move, move1, move2];

move_pool = []
niveau_move_pool = []

//		COMBAT		//
statut = 0

boost_attaque = 0
boost_attaque_spe = 0
boost_defense = 0
boost_defense_spe = 0
boost_vitesse = 0

//		COMPORTEMENT		//
dressseur = noone

//		TALENT		//
talent = noone;