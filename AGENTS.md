# Lonk — guide pour humains et agents IA

**Lonk** est un RPG type Pokémon en **GameMaker** (projet `test.yyp`), avec overworld, dialogues data-driven, combats au tour par tour sur grille, talents, statuts, terrain et triggers.

Ce fichier est la **porte d’entrée** : lis-le avant toute modification. Le détail est dans `docs/`.

## Règles de travail (impératif)

1. **Ne pas supprimer** des mécaniques ou sections d’outils existantes sans demande explicite — **ajouter / étendre / corriger** en priorité (rétrocompat JSON et GML).
2. **Source de vérité gameplay** : `datafiles/data/*.json` chargés par `data_init()` dans `scripts/scr_creatures_data/scr_creatures_data.gml`.
3. **Ne pas dupliquer** la logique combat : talents → `scr_talents`, effets de coups → `scr_move_effects`, résolution → `scr_combat_resolution`, triggers → `scr_combat_triggers`.
4. **Langues** : champs `{ fr, eng, jap }` via helper `L()` côté engine ; en jeu `global.langue` (souvent `"fr"`).
5. **Commits** : uniquement si l’utilisateur le demande.
6. **Documentation (obligatoire pour le prochain dev / agent)** : toute feature ou contrat gameplay non trivial doit être **écrite ou mise à jour** dans `docs/` (fichier dédié si le sujet le mérite, sinon section dans `02` / `03`). Ajoute un lien dans ce `AGENTS.md` et dans `docs/README.md`. En tête de script GML concerné, renvoie vers le doc (`// voir docs/…`). Ne te fie pas au seul historique de chat.

## Carte rapide du dépôt

| Zone | Rôle |
|------|------|
| `datafiles/data/` | Toutes les BDD JSON du jeu |
| `scripts/scr_*` | Logique métier (hors plugin Input) |
| `objects/obj_*` | Instances (combat, dialogue, overworld, menus) |
| `tools/lonk_engine/` | Éditeur web (hors runtime GM) — voir `docs/07-engine.md` |
| `tools/lonk_manifest.json` | Index sprites/sons/rooms pour l’engine |
| `docs/` | Documentation technique détaillée |

## Flux principaux

```
Overworld (zones.json)
  → PNJ / dresseur / mob → dialogue_lancer(id) ou combat
  → obj_dialogue_manager (texte riche, acteurs, choix)
  → obj_cinematique (étapes : dialogue, combat, message, OST…)

Combat TB
  → global.combat_id + combats.json
  → obj_turnBasedController (planning → résolution)
  → scr_combat_resolution + hooks talents + move_effects + triggers
```

## Fichiers JSON (liste)

| Fichier | Contenu |
|---------|---------|
| `creatures.json` | Stats, moves, talent, sprites OW/combat |
| `moves.json` | Attaques, `effect_id`, `effets_triggers`, statuts |
| `talents.json` | Effets déclaratifs + `hook` |
| `status.json` | Statuts + modifs stats |
| `terrain.json` | Cases terrain combat |
| `types.json` | Matrice d’efficacité |
| `dresseurs.json` | Profils dresseur (équipe, sprite combat) |
| `combats.json` | Rencontres (joueur / ennemi) |
| `zones.json` | Rooms OW : fond, OST, mobs, PNJ, spawn |
| `dialogues.json` | Casting, lignes, `fin.choix` / `fin.action` |
| `acteurs.json` | Registre acteurs dialogue (sons, sprites étiquetés) |
| `cinematiques.json` | Scripts multi-étapes |
| `regles.json` | Chiffres du design (priorités, Lien, Lecture, ruées) — `regle_get()` |
| `aventure.json` | Registre, carte et guide du test aventure — [18-aventure.md](docs/18-aventure.md) |
| `effects_registry.json` | Catalogue du langage d'effets (hooks, conditions, cibles, actions) |
| `scenarios.json` | Combats de test reproductibles (graine, état initial) |

## Scripts GML à connaître

| Script | Rôle |
|--------|------|
| `scr_creatures_data` | `data_init`, création créatures/dresseurs depuis JSON |
| `scr_overworld_data` | Zones, dialogues, cinématiques, `dialogue_from_json` |
| `scr_text_engine` | `draw_text_rich` (tags couleur, shake, wave…) |
| `scr_creature_sprites` / `scr_combat_vfx` | Animations combat (dash phases, hurt aléatoire…) |
| `scr_combat_resolution` | Ordre des actions, dégâts, switch, déplacement |
| `scr_combat_status` | Application statuts |
| `scr_move_effects` | `effect_id` custom (combo héroïque, reprise volée…) |
| `scr_combat_triggers` | Marqueurs persistants sur `effets_triggers` des moves |
| `scr_talents` | `talent_create`, hooks `COMBAT_HOOK.*` |
| `scr_effects` | Moteur d'effets data-driven (conditions / cibles / actions) pour talents et moves |
| `scr_scenarios` | Scénarios de test : lancement, état initial, F6, `_launch.json` |
| `scr_combat_lien` | Points d'action (Lien), coûts, Read du dresseur |
| `scr_combat_menu` | Menu de planification : colonne racine + pages (souris, clavier) |
| `scr_combat_debug` | Console debug combat (F8, F4…) |
| `scr_combat_ai` | IA ennemie (`aleatoire`, `agressive`, `defensive`, `optimal`) |
| `scr_combat_analyse` | Inspection d'un combattant (zoom + panneau) |
| `scr_aventure` | Test aventure : vue de haut, Pokédex, équipe et boîte, caméra — [18-aventure.md](docs/18-aventure.md) |
| `scr_tiled` | TMX / TMJ, seulement si `carte.room` est vide — [18-aventure.md](docs/18-aventure.md) |
| `scr_combat_terrain` | Placement / talents terrain |

## Objets clés

| Objet | Rôle |
|-------|------|
| `obj_turnBasedController` | Machine à états combat TB |
| `obj_combat` | Contexte combat, langue, liste triggers |
| `obj_dialogue_manager` | Dialogue à l’écran |
| `obj_cinematique` | Enchaînement d’étapes |
| `obj_zone` | OST, popups zone |
| `obj_menu_ciblage` | Visée cases / placement terrain (talent marin) |
| `obj_aventure` | Test aventure (carte, HUD, admin) |
| `obj_pnj_*` / `obj_dresseur_ow` / `obj_mob_ow` | Entités overworld |

## Menus debug (démarrage)

- **Hub** : `obj_menu_Home` (room `Home`) — au lancement, aperçu de l'écran de fin (Entrée / Échap → hub), puis overworld, combat sur mesure, raccourcis
- **Combat libre** : `obj_menu_tb_libre` + `scr_combat_libre` + `scr_debug_menu`
- **Overworld test** : `test_tiled` via `debug_menu_start_overworld()`
- Doc : `docs/08-debug-menus.md`

## Debug combat (en combat)

- **Activer** : F8, `, Ctrl+D
- **Quitter vers le hub** : F9 (même en plein combat)
- **Panneau** : F4 (masquer sans désactiver)
- **Pause** résolution : Espace
- **Défilement** : PgUp/PgDn, molette
- **Données** : F5 recharge les JSON (aussi au hub), F6 relance le dernier scénario
- Détail : `docs/06-debug.md`

## Extension typique (checklist)

1. Donnée JSON + entrée dans `data_init` si nouveau fichier
2. Résolution assets (`asset_get_index`) au chargement si strings
3. Hook ou `effect_id` plutôt qu’un `if` dispersé dans le controller. Un talent se rédige dans l'engine. S'il manque le hook ou l'action, on les ajoute à `effects_registry.json` et à `scr_effects` pour pouvoir le régler là. Un script GML n'est là que si le geste ne tient pas dans une action, et cette action l'appelle — [14-effets.md](docs/14-effets.md) §9
4. Log `combat_debug_log` pour les chemins combat
5. Mettre à jour `docs/02-data-json.md`, `docs/03-combat.md` ou un doc thématique (`docs/09-…`) si le contrat change
6. Vérifier que `docs/README.md` et la liste ci-dessous mentionnent le nouveau doc

## Documentation complète

- [Index](docs/README.md)
- [Architecture](docs/01-architecture.md)
- [Données JSON](docs/02-data-json.md)
- [Combat](docs/03-combat.md)
- [Overworld & dialogues](docs/04-overworld-dialogue.md)
- [Comment étendre](docs/05-extending.md)
- [Debug combat F8](docs/06-debug.md)
- [Menus debug hub](docs/08-debug-menus.md)
- [Lonk Engine (outil)](docs/07-engine.md)
- [Ordre dynamique combat](docs/09-combat-ordre-dynamique.md)
- [UI priorité planification](docs/10-combat-planning-ui.md)
- [Vision & roadmap mécaniques / outils](docs/11-vision-roadmap.md)
- [Plan global modifications & vision](docs/12-plan-global-modifications.md)
- [Moteur d'effets, règles, F5, scénarios (G0)](docs/14-effets.md)
- [Points d'action, Read et menu de combat](docs/15-points-action-read.md)
- [Formule des dégâts](docs/16-formule.md)
- [Analyse d'un combattant](docs/17-analyse.md)
- [Test aventure](docs/18-aventure.md)
- [Niveau, nature, PT, PE, évolution](docs/19-progression.md)
- [Lonk Studio — outil ultime (effets, sprites, IA, labo)](docs/13-lonk-studio-plan.md)

## Contexte récent (à ne pas oublier)

- **Livre pop-up** : au combat sur la carte, la caméra descend à 20° au-dessus de l'horizon (perspective GameMaker, ciel en haut, fond qui rapetisse, les deux camps à gauche et à droite). Les tuiles proches se dressent (`tilt_mode`, `pivot`, `tilt_angle`, `height`, `arena_rule`, `delay` sur le tileset, surcharge possible sur un objet). L'herbe reste au sol. Les arbres proches se dressent face à la caméra ; ceux de l'arène disparaissent. Le calque de tuiles est redessiné sur le plan du sol. L'animation en cours reste sur sa case. La lumière suit le soleil après cette inclinaison. Les créatures, les dresseurs et le personnage sont les sprites du 2D, debout sur leur case (animation et sens compris) : le zoom bouge la caméra, pas les sprites, et le fond rapetisse. Les menus restent en 2D d'écran. Les zooms — défilement, gros plan, coup, analyse — déplacent cette caméra, même à zoom 1, et ce regard n'est pas ramené au centre de la carte. Une zone de terrain est un carré au sol autour des cases. Le HUD, le déplacement et le ciblage utilisent la même projection. Les autres combats restent en 2D. La marche reste à plat. Voir [18-aventure.md](docs/18-aventure.md).
- **Room d'aventure** : `aventure.json → carte.room` (`test`) est une room GameMaker. Le test l'ouvre. La carte Tiled `map/futaie arterielle/a.tmx` peut être infinie. Le sol peint dans l'export `rooms/test/test.tmj` prolonge la room, et la marche s'arrête sur ce sol. Les feuilles ne sont créées que dans la vue. Chaque tuile d'un calque `solide` (et de ses sous-calques `solide_Assets`, `solide_tm_…`) bloque avec le masque Tiled (`.tsx`). Sa profondeur, comme celle du personnage, est le pixel visible le plus bas. L'image interne est 1366×768, agrandie à la taille de l'écran. **F2** tourne le soleil sur 360° : l'ombre est la silhouette, partie du bas visible, le ciel passe du jour à la nuit. Une tuile nommée `volant`, ou qui porte la propriété Tiled `volant` (son poids), suit un vent irrégulier. Seul le personnage joué la plie en marchant dedans. Sa profondeur est le pixel visible le plus bas, après l'inclinaison. Une animation Tiled est jouée. Le calque source est masqué pour ne pas dessiner la tuile deux fois. L'herbe sauvage est dans le tileset `herbes_zone_a.tsx` (la carte cite `herbes-zone-a.tsx`, tiret ou souligné ; depuis l'IDE, `map/futaie arterielle/`). L'exécutable n'embarque pas ce dossier : il lit `datafiles/maps/` et `datafiles/rooms/test/test.yy`. Silhouette et sprite volant sont en cache, une tuile hors vue ne se dessine pas, les murs du pas sont une grille de 64 px. Pour l'herbe, idle = l'animation de la tuile, `agite` puis combat si `creature` est posé. Seul le calque `herbu` lance une créature. `agite` ne boucle que sur `herbu`, et seulement si la touffe a une `creature`. La tuile 0 cite `basilic` (chance 1, agite 67). Pendant l'agitation, l'herbe passe devant le joueur. La vue de marche est dézoomée et suit le joueur. Le calque `herbu` de la room `test` ne contient que cette tuile 0, à (672, 152) — `docs/18-aventure.md`.
- **IA optimale** : `ia_type` `"optimal"` dans `scr_combat_ai`. Glouton sur la formule réelle, les K.O. et les coups déjà posés. Hub « Affronter l'IA optimale », pastille Optimale du combat sur mesure — `docs/03-combat.md`.
- **Lockpin** : talent `maitrise_type` (STAB ×1,2), moves `combo_heroique`, `inversement_heroique`, `reprise_de_volee`, statuts `mouvement_inverse`, `reprise_volee` — logique dans `scr_move_effects` + `scr_combat_resolution`.
- **Acteurs dialogue** : `acteurs.json` + casting `acteur_id` + overrides par ligne `lignes[].acteurs`.
- **Sprites combat** : structure `sprites_combat` (dash par phases, hurt list, boost…) — `scr_creature_sprites`, `scr_combat_vfx`.
- **Triggers** : `effets_triggers` sur moves, runtime `scr_combat_triggers`.
- **Fix ciblage terrain** : `obj_menu_ciblage` — relâchement input en mode `terrain_place`.
- **G0 (fondations)** : nouveau format d'effets (`actions[]`) pour talents/moves via `scr_effects` ; hooks `ON_TURN_END`, `ON_DAMAGE_DEALT`, `ON_HIT_DEALT`, `ON_KO_DEALT`, `AFTER_ATTACK` ; `regles.json` ; sandbox off + F5 recharge ; scénarios (hub, F6, bouton Tester) ; validateur — `docs/14-effets.md`. Décisions : ordre du dresseur = 1 Lien, pas de Finish.
- **Points d'action / Read** : chaque action coûte des points (`regles.json → lien.cout_*`, +1/tour, max 3). Tant qu'il en reste, le même acteur enchaîne ; **Passer** clôt son tour. Ligne « Ce tour » au-dessus du menu. Flags `points_action`, `read`, `points_action_partages` ; read du dresseur = prédiction → 2 actions potentielles annulées si ratée — `docs/15-points-action-read.md`.
- **Menu combat** : une seule UI (`scr_combat_menu`). La page Capacités ne montre que les coups et Retour. La page **Résumé** prend tout l'écran (talent, capacités, descriptions). Échap recule, **F9** revient au hub — `docs/15-points-action-read.md`.
- **Formule** : l'expression des dégâts (`regles.json → formule.expr`) se réécrit dans l'engine (Combat → Formule) avec les stats du lanceur et du receveur, relue au F5 — `docs/16-formule.md`.
- **Ordre dynamique** : planif globale `scr_combat_planning` (vitesse, tous camps) ; résolution `resolve_turn` + `ORDRE_EGALITE` ; mécanique option `priorite_report_vitesse` — `docs/09-combat-ordre-dynamique.md`.
- **Écran de fin** : `combat_fin_couper` dès le K.O. ou la capture (les actions suivantes ne jouent pas). Carte `combat_fin_draw` (camps, PV, Continuer / Menu debug). Au lancement de `Home`, le même écran en aperçu — `docs/03-combat.md`, `docs/08-debug-menus.md`.
- **Choix d'ordre** : panneau dans le couloir entre les zones, sans voile — `docs/09-combat-ordre-dynamique.md`.
- **Menu debug** : le survol suit la souris ; un sous-menu se quitte en sortant le curseur de sa zone (Échap reste possible) — `docs/08-debug-menus.md`.
- **Souris en jeu** : touche ou manette → la souris se tait 30 s si elle ne bouge pas, 2 s dès qu'elle bouge — `docs/15-points-action-read.md`.
- **Caméra** : pendant la prise de décision (boutons, pose, visée), plan global zoom **1** sur tout le terrain. Les gros plans restent l'analyse et la résolution d'un coup. Au repos après 2,6 s : trois plans (`defile`, `mob`, `tour`) ; le plan `mob` cadre un vivant des **deux** camps — `docs/03-combat.md`. Menus collés à la créature du tour ; page Déplacement = cercles sur les cases + Annuler en bas — `docs/15-points-action-read.md`.
- **Analyse** : A ou LT ouvre la zone gauche, E ou RT la zone droite. Ensuite A / ← et E / → défilent les vivants ; au bout du camp, on passe dans l'autre. Entrée entre dans les spécifications. Un survol de 2 s ouvre la fiche, sauf pendant un sous-menu ou une visée (le clic non plus, pour laisser la souris viser). Les capacités ne s'affichent que chez l'ennemi, et un coup ou une stat restent `??` tant que l'adversaire ne les a pas montrés ; le test aventure l'écrit dans la sauvegarde. Pendant l'action, le bandeau montre l'attaque ou l'attaque spéciale, la vitesse, et la défense qui répond — `docs/17-analyse.md`.
- **Départ sur la grille** : chaque camp est aligné sur la colonne du milieu de son terrain. Joueur `[1, 1, 1]`, ennemi `[4, 4, 4]`. Haut, dresseur et bas restent sur trois lignes — `docs/03-combat.md`.
- **Lonk Engine** : Ctrl+K ouvre une palette (pages et entrées, y compris type et genre), le volet se filtre, Ctrl+B le masque, la barre du bas garde le statut et les raccourcis. Les listes Créatures, Attaques, Talents et Dresseurs se classent par type, par genre ou de A à Z — `docs/07-engine.md`.
- **Béni des Dieux** (`beni_des_dieux`) : double les paliers positifs reçus (`ON_BOOST` + `multiplier_boost`). Ange le porte. Le signe et la stat se règlent dans l'engine — `docs/14-effets.md`.
- **Fiche Gourmandise, Ange, Kraken, Vampire Sylvain, Poupée Vaudou** : soins sur dégâts, vol de palier, Intouchable, Contre, purge, Vaudou (`ON_MOVE`). Tout se règle dans Effets avancés. Invocation lunaire pose Belialuin — `docs/14-effets.md`.
- **Provoc, Festin clos, Brise des sables** : Provoc (`range` `soi`, statut `taunt`) force tout le camp adverse à l'attaquer. Festin clos est un abri Intouchable à priorité +5, porté `soi`, qui échoue s'il est répété. Brise des sables est une capacité `TERRAIN` qui pose Désert. `parade` est un contre prioritaire (part des dégâts, physique / spécial / les deux). `bousculade` pousse d'une case ; le champ `forcage` choisit `push` ou `pull` et le nombre de cases. Les deux se règlent dans l'engine — `docs/03-combat.md`, `docs/14-effets.md`.
- **Terrains** : `terrain.json → regles[]` (pose à l'entrée, dégâts, stats, soins, poison, affinités). Une zone n'agit que sur qui est dessus. Océan se pose 2×2 sous la première créature Océan. Antre du chaos garde le swap, Environnement marin garde la résistance 20 %. Belialuin annule les immunités, y compris Intouchable — `docs/02-data-json.md`.
- **Progression** : chaque créature naît avec les bases de l'espèce. Nature et PT (0–15) sont tirés à la génération, les PE partent de 0, et deux exemplaires de la même espèce ne partagent pas ce tirage. L'XP d'un K.O. est la moyenne des gains calculés pour chaque entité vivante de notre terrain, versée au dresseur. Ses créatures restent à son niveau. Six courbes d'XP, choisies par espèce dans l'engine. L'évolution par niveau joue un flash générique. Les coups s'apprennent par niveau ou par objet. Page **Évolution** — [19-progression.md](docs/19-progression.md).
- **Read** : on peut prédire Passer, et Passer pendant le bonus clôt le tour. Si la read est juste, le potentiel non dépensé s'ajoute aux points d'action — [15-points-action-read.md](docs/15-points-action-read.md).
- **Test aventure** : hub « Test aventure », aventurier Brys adolescent (`spr_brys_*`, taille réelle), caméra rebranchée chaque fin de step, room GameMaker `carte.room` (tuiles de l'éditeur, `obj_colision` et calque `solide`), animations à 15 images/s à partir de la vitesse du Play, collisions des pieds, les deux créatures du terrain marchent derrière (le banc reste au menu, sans fondu, sans bloquer). Au contact, tout le monde se place au milieu de son camp, sur les mêmes fractions d'écran qu'un 1vs1. Le tour par tour reste sur la carte et reprend le même zoom que les tests rapide et libre (`combat_cam_vue_monde` sur le sol, `combat_cam_transform_pos` sur le HUD). Après le combat, le défilement suit de nouveau l'aventurier. Pokédex (engine + touche R, coups et stats masqués tant qu'ils ne sont pas découverts), équipe de 6 et boîte (touche C, les deux premières sur le terrain), dresseur du milieu choisi dans le menu (Échap), deux emplacements effaçables, admin pour poser une créature (niveau en face, ou l'ajouter à l'équipe), capture des combats sauvages dans l'emplacement, plusieurs exemplaires de la même espèce, dialogue `aventure_guide` — `docs/18-aventure.md`.
