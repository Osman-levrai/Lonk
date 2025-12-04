// Create Event de obj_mob_parent

// --- STATISTIQUES ET PARAMÈTRES DU MONDE RÉEL ---
speed_base = 1.5;         // Vitesse de déplacement du mob (pixels par frame)
agro_range = 300;         // Distance en pixels à laquelle le mob commence à détecter et poursuivre.
target = noone;           // Cible actuelle (sera obj_maman ou obj_enfant)

// --- ÉTAT DU MOB ---
state = "IDLE";           // État initial : "IDLE" (immobile)


combat_room_to_go = tactical; // La salle de combat que vous avez créée (doit exister)

mob = obj_ennemie_TestD1;

mob2 = obj_ennemie_parent;


// --- STRUCTURES DE RENCONTRE ---
// Créées ici et nettoyées dans le Destroy Event
encounter_mob_list = ds_list_create(); 
encounter_pos_list = ds_list_create();

ds_list_add(encounter_mob_list, mob);
ds_list_add(encounter_pos_list, [222,20]);
