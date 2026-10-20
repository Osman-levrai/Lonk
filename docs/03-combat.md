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
| `capture` | CAPTURÉ | La créature rejoint le PC. Depuis le test aventure, elle rejoint l'équipe (6) ou la boîte de l'emplacement. |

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

Les capacités restent en **−5…+5** dans les données ; le switch est volontairement au-dessus de cette échelle. **+5** est la priorité pleine d'un coup : Festin clos est à +5, donc l'abri (Intouchable, jusqu'à la fin du tour) est posé avant les attaques. Sa portée est `soi` : le coup part sur l'utilisateur, sans écran de visée. Il échoue si le coup précédent était déjà celui-ci.

**Provocation** (`taunt`) : tant que le statut tient, chaque attaque physique ou spéciale du camp adverse cible ce combattant (`combat_appliquer_taunt_cibles` regarde l'attaquant, pas seulement la cible déjà visée). Provoc tellurique pose le statut sur l'utilisateur (portée `soi`, priorité 1). Un seul provocateur par camp.

**Brise des sables** : catégorie `TERRAIN`. Le bloc `terrain` (Désert, 3×3, 3 tours) n'est posé que dans ce cas. Une capacité `NON_OFFENSIF` qui porte seulement ce bloc ne pose rien. La fiche du coup affiche la description et ces effets — [14-effets.md](14-effets.md).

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

Formule (voir [16-formule.md](16-formule.md)) : une expression dans `regles.json → formule.expr`, une pour le physique et une pour le spécial. Elle peut lire toutes les stats du lanceur et du receveur, leurs bonus de case, la puissance, l'affinité et le diviseur. Le jeu fait le plafond, puis `formule.stab` et `formule.multi_decay`. L'éditeur Combat → Formule écrit ces expressions. Les défauts reproduisent attaque × puissance × zone / (diviseur × défense × zone).

## Déplacement & grille

**Rendu GUI** (`obj_combat`) : fond uni `combat_hud_fond_terrain` (fixe, tests rapide et libre), puis `scr_draw_terrain` — zones joueur/ennemi, séparateur et labels G/C/D via `combat_hud_draw_terrain_zones` (même transform que la grille : `combat_cam_transform_pos`). La frontière entre camps est entre les colonnes 2 et 3, pas au milieu écran pendant un zoom. Un combat du test aventure ne quitte pas la carte : le sol reste la room, les sprites sont dessinés dessus, et **le même zoom** (`cam_x`, `cam_y`, `cam_zoom`) recadre la vue via `combat_cam_vue_monde`. Le texte et le menu restent en HUD. Voir [18-aventure.md](18-aventure.md).

**Départ** (`cases_joueur` / `cases_ennemi`, index `[créature du haut, créature du bas, dresseur]`) : tout un camp partage la colonne du milieu de **son** terrain. Les trois restent l'un au-dessus de l'autre (haut, dresseur, bas).

| Camp | Colonne | Cases |
|------|---------|--------|
| Joueur | C, milieu du côté gauche | `[1, 1, 1]` |
| Ennemi | C, milieu du côté droit | `[4, 4, 4]` |

Les colonnes G et D de chaque camp restent vides au départ. Un déplacement peut les occuper ensuite.

À l'écran, les six colonnes sont à 8 %, 21 %, 34 %, 66 %, 79 % et 92 % de la largeur, et les trois lignes à 25 %, 50 % et 75 % de la hauteur (`combat_terrain_frac_x` / `combat_terrain_frac_y`). Le test aventure pose les mêmes cases dans la room, joueur à gauche et ennemi à droite, sous une vue 1366×768 centrée sur le terrain. Un zoom qui cadre une case en 1vs1 cadre donc le même point de l'écran.

- Cases numérotées ; poids pour poussée
- `forcage` sur un coup (`push` / `pull`, nombre de cases) déplace la cible après le coup, si la case est libre — [14-effets.md](14-effets.md). Exemple : `bousculade`.
- Statuts : entrave, `mouvement_inverse` (déplacement inversé — `scr_move_effects` / `combat_deplacement_case_effective`)
- Talent terrain : placement via `obj_menu_ciblage` mode `terrain_place` (fix input : `input_attente_relachement`, bloquer souris si direction clavier tenue)

## Switch

- `out_index` / `in_index` dans l’équipe
- Hooks `ON_SWITCH` sur sortant et entrant
- `combat_trigger_on_acteur_retire` purge triggers liés

## Capacités non offensives

`categorie` NON_OFFENSIF : buffs, statuts, terrain — souvent `combat_apply_non_offensif` puis `handle_custom_move_effects` pour `effect_id`.

`contre` sur un coup pose Contre sur le lanceur (part des dégâts, physique / spécial / les deux, durée). La priorité se règle avec `priorite`. Exemple : `parade` (priorité +3, 100 %, les deux, 1 tour). Le statut `contre` déjà posé par un autre coup, comme Riposte, continue de tout renvoyer.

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

`scr_combat_ai.gml` — choix des actions du camp IA en planification.

| `ia_type` | Choix |
|-----------|--------|
| `aleatoire` | Coup et cible au hasard |
| `agressive` | Plus grosse puissance, cible la plus basse en PV |
| `defensive` | Coup non offensif, sinon la plus faible puissance |
| `optimal` | Glouton : le coup qui maximise le score ci-dessous |

**Optimale** (`global.combat_ia_type = "optimal"`). Pour chaque action, le bot évalue les coups jouables avec la même formule que la résolution (affinité, zones, STAB, combo, malus multi-attaques). Il lit les actions déjà posées et, pour un adversaire qui n'a pas encore choisi, suppose son meilleur coup.

| Situation | Score |
|-----------|--------|
| Dégâts | PV réellement retirés |
| K.O. du dresseur adverse | +100 000 (le combat se termine) |
| K.O. d'une créature | +280, plus si elle menace notre dresseur |
| K.O. d'une créature qui peut achever notre dresseur | +4 000 en plus |
| Priorité du coup | départage |

Un coup qui part après notre K.O. vaut 0. Toucher un allié retire le score. Les soins de vampirisme, les baisses de stats et les statuts (poison, brûlure, provocation) s'ajoutent, sans passer devant un K.O.

Le déplacement ne remplace un coup que si la colonne fait passer un K.O. à portée, ou si le gain de zone paie le tour sauté. Le switch ne sort une créature que si elle ne peut presque plus frapper, ou si elle est basse et le banc est en meilleur état. L'IA optimale ne Read pas.

Hub : **Affronter l'IA optimale** (preset `test_dresseur`). Combat sur mesure : pastille **Optimale**. Scénario : `"ia_type": "optimal"`.

## Animations & caméra

Script : `scr_combat_camera` (`combat_cam_update`, appelé chaque step par `obj_turnBasedController`). Le test rapide, le test libre et le test aventure lisent la même caméra. En rapide et en libre, le plateau est en HUD : `combat_cam_transform_pos`. En aventure, le sol est dans la room : `combat_cam_vue_monde` applique ce zoom à la vue, et les positions de grille restent celles du plan large pour ne pas zoomer deux fois. Si ce plan dépasse la room, il est ramené sur les tuiles (`aventure_cam_gui_bornes`) : le bord du travelling montre la carte, pas un hors-champ inventé. Les menus de choix suivent la **créature du tour** à l'écran — [15-points-action-read.md](15-points-action-read.md).

- Config par créature/dresseur : `sprites_combat` dans JSON (`camera.zoom`, `camera.zoom_impact`)
- Dash phased : `dash_sub_phase`, `impact_hold_frames` sur controller
- `combat_acteur_boost_sprite` pour surcouches talent
- Flag graphique `camera_zoom` off → zoom bloqué à 1

Le déplacement vers la cible est lent (lerp ~0,065) pour que le zoom **entre** dans le terrain au lieu de couper.

### Zoom du tour

| Moment | Zoom | Où regarde la caméra |
|--------|------|----------------------|
| Prise de décision (racine, capacités, équipe, déplacement, pose, visée, Read) | **1** | Centre du terrain. Tout le plateau reste à l'écran. Toucher un bouton ne zoome pas. |
| Résolution d'un **déplacement** | **1,12** | Le personnage qui se déplace (`vfx_cam_zoom` forcé, le suivi ne rezoom pas). |
| Résolution d'une capacité | `sprites_combat.camera.zoom`, puis punch `zoom_impact` | L'attaquant. |
| **Analyse**, fiche (A / E, flèches, survol) | **1,32** | Toute la zone, décalée pour laisser le panneau. L'anneau doré marque la personne lue. |
| **Analyse**, spécifications (Entrée) | **2,15** | Cette personne, gros plan à côté du panneau. Détail : [17-analyse.md](17-analyse.md). |

Une animation de coup reprend la caméra même si l'analyse est ouverte. À la fin du coup, la décision retrouve le plan global. Ces zooms sont les mêmes en test rapide, en test libre et en test aventure. En aventure, ils déplacent la vue de la room au lieu de laisser le sol fixe.

### Trois caméras au repos

En **planification**, si aucune touche, aucun clic et la souris ne bouge pas pendant **2,6 s**, un plan est tiré au hasard. À la fin du plan, un autre est choisi (pas le même deux fois de suite). Bouger ou cliquer revient tout de suite au plan global.

Ça ne se lance pas pendant un déplacement, une visée, un placement de terrain, une animation de coup, ni pendant l'analyse. Le choix d'ordre (`ORDRE_EGALITE`) remet la vue large (`combat_cam_reset`) pour garder le panneau dans le couloir entre les zones.

| Id | Plan | Zoom | Mouvement |
|----|------|------|-----------|
| `defile` | Défilement | **1,55** | Travelling du bord gauche du terrain vers le bord droit (~8 s), légère vague verticale. |
| `mob` | Gros plan aléatoire | **1,88** | Un combattant vivant, **n'importe quel camp**. La case vient de `get_tous_acteurs` (pas du champ `case_` de l'instance). Tant que les deux camps ont un vivant, le camp **alterne** ; le premier plan cadre l'autre camp que la créature qui choisit. Dans le camp, une personne au hasard, pas deux fois de suite s'il y en a une autre. Petit balancement (~3,8 s). |
| `tour` | Tour du terrain | **1,16** | Ellipse lente autour du centre (~9 s), vue plus globale. |

Sur le combat d'aventure (horizon), les mêmes trois plans et les mêmes zooms de coup ou d'analyse sont demandés. Le regard 3D suit `cam_x` / `cam_y` dès le zoom 1, et il n'est pas ramené au centre de la carte : ce bornage figeait le travelling. `combat_cam_zoom_scene` garde 85 % de l'écart au-dessus de 1, parce que la perspective grossit déjà le premier plan. Le défilement traverse les deux camps en remontant vers l'horizon. Le gros plan regarde un peu au-delà de la créature. Le tour est une ellipse plus courte, pour garder le ciel dans le cadre. Un léger déplacement de souris ne coupe pas ces plans : la perspective faisait bouger le curseur GUI tout seul. Les tests rapide et libre gardent les chiffres du tableau, et leur vue reste bornée à la carte.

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
| Analyse d'un combattant | `scr_combat_analyse` — [17](17-analyse.md) |
