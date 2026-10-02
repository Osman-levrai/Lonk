# Combat tour par tour

## Machine à états

`obj_turnBasedController` pilote `etat_combat` :

- **PLANNING** : joueur (et IA) remplissent les actions
- **ORDRE_EGALITE** (mode dynamique seulement) : choix d’ordre entre combattants empilés même camp, ex-aequo de vitesse — voir [09-combat-ordre-dynamique.md](09-combat-ordre-dynamique.md)
- **RESOLVING** : exécution séquentielle de `actions_queue` (tri priorité / vitesse dans `resolve_turn`)
- **FIN** : victoire / défaite / capture — carte GUI dès que le combat est décidé, puis retour (détail ci-dessous)

**Ordre statique vs dynamique** : en dynamique, la **planification** suit une file globale par vitesse (`scr_combat_planning`) ; la **résolution** reste dans `resolve_turn`. Détail : [09-combat-ordre-dynamique.md](09-combat-ordre-dynamique.md). Panneau joueur priorité / report vitesse : [10-combat-planning-ui.md](10-combat-planning-ui.md).

Point d’entrée données : `global.combat_id` → `combats.json` → construction équipes via `scr_creatures_data`.

## Écran de fin

Dessin : `combat_fin_draw` dans `scr_combat_hud`. Décision : `combat_check_fin` + `combat_fin_couper` dans `scr_combat_ai`.

Le combat passe en **FIN dès que le résultat est connu**, sans attendre le reste de la file :

1. Juste après `apply_action_logic` (le coup qui met K.O., ou la capture réussie, a déjà été appliqué). Le retour de dash et les actions suivantes ne jouent pas.
2. Au début de `RESOLVING`, avant le prochain effet de talent ou la prochaine action — un dresseur déjà K.O. ne laisse pas partir le coup d’après.
3. Quand la file est vide, puis **encore après** les statuts / effets de fin de tour : un K.O. arrivé là ouvre l’écran au lieu d’un nouveau tour de planification.

Règle inchangée : dresseur ennemi à 0 PV → `victoire` ; dresseur joueur à 0 PV → `defaite` ; capture réussie → `capture` (posé avant la coupe). Les deux dresseurs à 0 : la victoire est lue en premier.

| Résultat | Titre | Phrase |
|----------|--------|--------|
| `victoire` | VICTOIRE | L'adversaire est K.O. |
| `defaite` | DÉFAITE | Votre dresseur est K.O. |
| `capture` | CAPTURÉ | La créature rejoint le PC. |

La carte montre les deux camps (dresseur en tête, puis l’équipe) avec PV et le nombre de K.O. Le dresseur a un repère coloré. En capture, sa ligne adverse est marquée **PC**.

| Action | Effet |
|--------|--------|
| **Continuer** ou Entrée | Enregistre le résultat (`global.combat_dernier_resultat`). Une victoire marque le dresseur overworld vaincu, puis retour à `combat_retour_room` ou à `Home`. |
| **Menu debug** ou **F9** | `combat_quitter_vers_hub()` — retour au hub **sans** marquer la victoire. |

Au lancement du jeu, le même écran s’affiche en aperçu (pastilles Victoire / Défaite / Capturé). Voir [08-debug-menus.md](08-debug-menus.md).

## Structure d’une action

Chaque entrée de file ressemble à :

```gml
{
  type_action: "capacite" | "deplacement" | "switch" | "capture" | "read" | "passer",
  acteur: <instance>,
  priority: <number>,
  vitesse: <stat finale>,
  data: <struct ou index selon type>,
  cout_pa: <number>,             // points d'action payés à la planification
  pa_source: "reel" | "potentiel",
  read_ref: <struct>             // action bonus d'une read (annulée si read ratée)
}
```

`read` et `passer` sont planifiés mais **retirés de la file** au début de `resolve_turn` (`combat_read_resoudre`) — voir [15-points-action-read.md](15-points-action-read.md).

`combat_debug_priority_info` documente la priorité dans la console debug.

### Priorités des types d’action (résolution)

| Type | Priorité |
|------|----------|
| `switch` | **+6** |
| `capture` | +4 |
| `deplacement` | +2 |
| `capacite` | `move.priorite` (+ triggers) |

Les capacités restent en **−5…+5** dans les données ; le switch est volontairement au-dessus de cette échelle.

**Planification jeu** : mode **statique** (séquence par camp) puis **une** résolution `resolve_turn` — voir [11-vision-roadmap.md](11-vision-roadmap.md).

## Résolution des dégâts (offensif)

Pipeline simplifié (`scr_combat_resolution`) :

1. `BEFORE_ATTACK` (hooks)
2. Choix cibles / multi-hit
3. Triggers move (`combat_trigger_*`) si marqué
4. Calcul base : ATK/DEF (phys ou spé), bonus zone case, affinité type
5. Modificateurs : STAB (`maitrise_type`), combo héroïque, malus multi-attaques
6. Talents réception (`recevoir_degats`, pion sacrificiel…)
7. `ON_DAMAGE_DEALT` (attaquant, dégâts modifiables) puis `ON_DAMAGE_TAKEN` (cible)
8. Application HP, statuts, VFX
9. `ON_HIT_DEALT` ; si K.O. : `notify_death_hooks` puis `ON_KO_DEALT` ; après toutes les cibles : `AFTER_ATTACK`. Fin de tour : `ON_TURN_END` pour chaque acteur présent. Les effets `effets` des moves (langage d'effets) sont exécutés sur ces mêmes hooks — [14-effets.md](14-effets.md).

Formule debug (voir `combat_debug_compute_damage`) :

```
ceil((ATK × Puissance × Zone_ATK × Affinité) / (3 × DEF × Zone_DEF))
```

## Déplacement & grille

**Rendu GUI** (`obj_combat`) : fond uni `combat_hud_fond_terrain` (fixe), puis `scr_draw_terrain` — zones joueur/ennemi, séparateur et labels G/C/D via `combat_hud_draw_terrain_zones` (même transform que la grille : `combat_cam_transform_pos`). La frontière entre camps est entre les colonnes 2 et 3, pas au milieu écran pendant un zoom.

- Cases numérotées ; poids pour poussée
- Statuts : entrave, `mouvement_inverse` (déplacement inversé — `scr_move_effects` / `combat_deplacement_case_effective`)
- Talent terrain : placement via `obj_menu_ciblage` mode `terrain_place` (fix input : `input_attente_relachement`, bloquer souris si direction clavier tenue)

## Switch

- `out_index` / `in_index` dans l’équipe
- Hooks `ON_SWITCH` sur sortant et entrant
- `combat_trigger_on_acteur_retire` purge triggers liés

## Capacités non offensives

`categorie` NON_OFFENSIF : buffs, statuts, terrain — souvent `combat_apply_non_offensif` puis `handle_custom_move_effects` pour `effect_id`.

## Moves documentés (Lockpin / héroïque)

| Move | Comportement |
|------|----------------|
| `combo_heroique` | +10 % dégâts cumulables si même cible réattaquée |
| `inversement_heroique` | Statut `mouvement_inverse` 2 tours (priorité +3) |
| `reprise_de_volee` | Statut `reprise_volee` — renvoie 1ère attaque SPECIAL |

Implémentation : `scr_move_effects.gml`, intégration résolution et VFX sprite boost.

## Triggers (`effets_triggers`)

Fichier : `scr_combat_triggers.gml`.

Concept : une capacité pose une **marque** persistante (liste sur `obj_combat`) avec :

- `move_key` (id move)
- `source`, `cible`
- portée (`par_cible`, `global_unique_par_lanceur`, …)
- règles d’activation au tour suivant

Utilisé pour mécaniques « marquer puis déclencher » sans hardcoder chaque move dans le controller.

## Talents

Création : `talent_create(id, owner)` lit `talents.json`, indexe effets par hook.

Émission : `emit_combat_hook` / `run_talent_hook_on_actor`.

Debug : `combat_debug_log_hook`, `combat_debug_log_talent_effet`.

## IA

`scr_combat_ai.gml` — choix actions ennemi en planning.

## Animations & caméra

Script : `scr_combat_camera` (`combat_cam_update`, appelé chaque step par `obj_turnBasedController`). Le terrain, les PV et les points d'action suivent `combat_cam_transform_pos`. Les menus de choix suivent la **créature du tour** à l'écran — [15-points-action-read.md](15-points-action-read.md).

- Config par créature/dresseur : `sprites_combat` dans JSON (`camera.zoom`, `camera.zoom_impact`)
- Dash phased : `dash_sub_phase`, `impact_hold_frames` sur controller
- `combat_acteur_boost_sprite` pour surcouches talent
- Flag graphique `camera_zoom` off → zoom bloqué à 1

Le déplacement vers la cible est lent (lerp ~0,065) pour que le zoom **entre** dans le terrain au lieu de couper.

### Zoom du tour

| Moment | Zoom | Où regarde la caméra |
|--------|------|----------------------|
| Début du choix (racine, capacités, équipe…) | **1,72** | La créature qui doit agir. Le cadre est décalé pour laisser le menu sur le côté extérieur (joueur → créature un peu à droite, ennemi → un peu à gauche). |
| Page **Déplacement**, ou placement de terrain | **1,12** | Centre du terrain, pour voir les cases. |
| Visée d'une capacité (`menu_ciblage`, mode `planning`) | **1,28** | La créature, assez large pour cliquer les cibles. |
| Résolution d'un **déplacement** | **1,12** | Le personnage qui se déplace (`vfx_cam_zoom` forcé, le suivi ne rezoom pas). |
| Résolution d'une capacité | `sprites_combat.camera.zoom`, puis punch `zoom_impact` | L'attaquant. |

Dès qu'on quitte la page Déplacement, le zoom créature revient.

### Trois caméras au repos

En **planification**, si aucune touche, aucun clic et la souris ne bouge pas pendant **2,6 s**, un plan est tiré au hasard. À la fin du plan, un autre est choisi (pas le même deux fois de suite). Bouger ou cliquer revient tout de suite au zoom du tour.

Ça ne se lance pas pendant un déplacement, une visée, un placement de terrain, ni pendant une animation de coup. Le choix d'ordre (`ORDRE_EGALITE`) remet la vue large (`combat_cam_reset`) pour garder le panneau dans le couloir entre les zones.

| Id | Plan | Zoom | Mouvement |
|----|------|------|-----------|
| `defile` | Défilement | **1,55** | Travelling du bord gauche du terrain vers le bord droit (~8 s), légère vague verticale. |
| `mob` | Gros plan aléatoire | **1,88** | Un combattant vivant, **n'importe quel camp**. La case vient de `get_tous_acteurs` (pas du champ `case_` de l'instance). Tant que les deux camps ont un vivant, le camp **alterne** ; le premier plan cadre l'autre camp que la créature qui choisit. Dans le camp, une personne au hasard, pas deux fois de suite s'il y en a une autre. Petit balancement (~3,8 s). |
| `tour` | Tour du terrain | **1,16** | Ellipse lente autour du centre (~9 s), vue plus globale. |

## Fichiers à modifier selon le besoin

| Besoin | Fichier(s) |
|--------|------------|
| Nouveau coup | `moves.json` + éventuellement `scr_move_effects` |
| Nouveau talent | `talents.json` (+ hook existant ou extension enum) |
| Nouveau statut | `status.json` + `scr_combat_status` |
| Ordre / dégâts | `scr_combat_resolution` |
| Marque persistante | `effets_triggers` + `scr_combat_triggers` |
| Feedback joueur | `scr_combat_vfx`, `scr_creature_sprites` |
| Menu de planification | `scr_combat_menu` (pages) + `obj_menu_ciblage` (visée) — [15](15-points-action-read.md) |
