# Documentation Lonk

Documentation technique du jeu **Lonk** (GameMaker). Destinée aux développeurs et aux agents IA.

## Par où commencer

1. [AGENTS.md](../AGENTS.md) — règles, carte du projet, checklist
2. [Architecture](01-architecture.md) — couches, objets, cycle de vie
3. [Données JSON](02-data-json.md) — schémas et conventions
4. [Combat](03-combat.md) — tour par tour, dégâts, hooks, triggers  
   → [Ordre dynamique / ex-aequo](09-combat-ordre-dynamique.md)  
   → [Panneau priorité planif.](10-combat-planning-ui.md)
   → [Vision produit & roadmap](11-vision-roadmap.md)  
   → [Plan global modifications](12-plan-global-modifications.md)  
   → [Lonk Studio — plan de l'outil ultime](13-lonk-studio-plan.md)  
   → [Moteur d'effets, règles, F5, scénarios (G0)](14-effets.md)  
   → [Points d'action, Read et menu de combat](15-points-action-read.md)  
   → [Formule des dégâts](16-formule.md)  
   → [Analyse d'un combattant](17-analyse.md)  
   → [Test aventure](18-aventure.md)  
   → [Niveau, nature, PT, PE, évolution](19-progression.md)  
   → Écran de fin immédiat (coupe dès le K.O.) et aperçu au lancement — [03](03-combat.md), [08](08-debug-menus.md)
5. [Overworld & dialogues](04-overworld-dialogue.md) — zones, PNJ, texte riche, acteurs
6. [Extension](05-extending.md) — ajouter créature, move, talent, dialogue
7. [Debug combat F8](06-debug.md) — console en combat
8. [Menus debug hub](08-debug-menus.md) — aperçu de l'écran de fin au lancement, overworld & combat sur mesure
9. [Lonk Engine](07-engine.md) — éditeur web (hors runtime)

## Mise à jour de cette doc (obligatoire)

Chaque programmeur ou agent qui modifie le gameplay, un format JSON, un flux combat/dialogue ou un outil **doit** laisser une trace écrite ici (pas seulement un commentaire de commit).

Quand tu ajoutes ou changes un **contrat JSON**, un **hook**, un **`effect_id`**, un **fichier data** ou une **machine à états** :

1. Mets à jour `02-data-json.md`, `03-combat.md` ou crée / complète un doc numéroté (`09-…`, etc.).
2. Ajoute un lien dans [AGENTS.md](../AGENTS.md) (liste « Documentation complète » + « Contexte récent » si utile).
3. Référence le doc depuis le script GML principal (`// voir docs/…`).
4. Garde les exemples **copiables** (ids réels du repo quand possible).

Si tu ne sais pas où documenter, commence par une section courte dans le fichier le plus proche, puis extrais vers un doc dédié quand ça grossit.
