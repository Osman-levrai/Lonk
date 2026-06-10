// obj_ballade_des_morts - Create Event
event_inherited();

nom = { fr: "Ballade des morts", eng: "Ballad of the Dead", jap: "死者のバラード" };
type = "Enfer";
range = "all"; // Affecte tout le terrain
priorite = 5;
base_power = 0;
special = true;

description = "Ressuscite temporairement les créatures de type Enfer tombées.";
effect_id = "resurrection_enfer";
