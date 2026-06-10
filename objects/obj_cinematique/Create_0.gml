// obj_cinematique — exécuteur de cinématiques data-driven (cinematiques.json)
// Persistant : survit aux changements de room (étape "combat").
// Actions supportées : dialogue, combat, message, attendre, ost.

cine_id = "";
etapes = [];
etape_index = 0;

etat = "";              // "" = prêt à lancer l'étape suivante, "dialogue", "attente"
timer = 0;
message = "";
attendre_combat = false;
