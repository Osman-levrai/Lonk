// obj_dresseur_hades - Create Event
event_inherited();

name = { fr: "Hadès", eng: "Hades", jap: "ハデス" };

// Stats
hp     = 40;
hp_max = 40;
attaque     = 20;
defense     = 20;
attaque_spe = 50;
defense_spe = 30;
vitesse     = 40;

// Types (Enfer = 1, Celeste = 2 par exemple, à adapter selon vos enums)
types = ["Enfer", "Céleste"];

// Capacité 1 : Ballade des morts
var move1 = instance_create_layer(0, 0, "Instances", obj_ballade_des_morts);

// Capacité 2 : Chatiment
var move2 = instance_create_layer(0, 0, "Instances", obj_chatiment);

move_pool_act = [move1, move2];

// Talent Unique
talent_id = "pion_sacrificiel";
talent_description = "Protège Hadès du premier KO en sacrifiant un allié.";
has_used_sacrifice = false;
