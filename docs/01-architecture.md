# Architecture

## Vue d’ensemble

```
┌─────────────────────────────────────────────────────────┐
│  Rooms GameMaker (overworld, tactical, UI…)             │
├─────────────────────────────────────────────────────────┤
│  Objects (instances) — état, input, draw                │
├─────────────────────────────────────────────────────────┤
│  Scripts scr_* — logique réutilisable                   │
├─────────────────────────────────────────────────────────┤
│  datafiles/data/*.json — contenu modifiable             │
└─────────────────────────────────────────────────────────┘
```

Le jeu vise une séparation **données / code** : le contenu (créatures, dialogues, zones) vit dans JSON ; le code interprète des champs déclaratifs (`hook`, `effect_id`, `effets_triggers`).

## Chargement des données

- **Point unique** : `data_init()` dans `scr_creatures_data.gml` (guard `global.data_loaded`) ; `data_reload()` (F5) recharge tout.
- Chaque fichier devient `global.data_<nom>` (ex. `global.data_dialogues`, `global.data_regles`, `global.data_scenarios`).
- Lecture via `data_load_json("data/<fichier>.json")` : en Run depuis l'IDE (sandbox off), lit directement `<projet>/datafiles/` ; sinon les included datafiles. Voir [14-effets.md](14-effets.md) §5.
- `data_validate()` vérifie les références croisées à chaque chargement (`global.data_validation`).

## Couches overworld

| Couche | Responsabilité |
|--------|----------------|
| `zones.json` | Définition par room : `fond`, `ost`, dimensions, listes `mobs`, `dresseurs`, `pnj_ennemis`, `spawn_joueur` |
| `scr_overworld_data` | Spawn depuis zone, OST (`obj_zone`), `dialogue_lancer`, `cinematique_lancer` |
| Entités | `obj_mob_ow`, `obj_dresseur_ow`, `obj_pnj_ennemie` — champs `dialogue_avant`, `dialogue_victoire`, `cinematique` |
| `obj_dialogue_manager` | UI dialogue + typewriter + choix |
| `obj_cinematique` | Séquence d’étapes (`dialogue`, `combat`, `message`, `attendre`, `ost`) |

Depth overworld : `zone_apply_depth` utilise `-bbox_bottom` pour le tri Y.

## Couche combat tour par tour (TB)

| Composant | Rôle |
|-----------|------|
| `global.combat_id` | Id dans `combats.json` au lancement |
| `obj_turnBasedController` | États : `PLANNING`, résolution, `FIN` |
| `obj_combat` | Référence globale combat, `combat_triggers_list`, helpers langue |
| Planning | Menus tactiques, file `actions_joueur` / `actions_ennemi` |
| Résolution | `combat_resoudre_tour()` dans `scr_combat_resolution` |

Ordre d’une action (priorité fixe puis vitesse) :

1. Capture (4)
2. Switch (3)
3. Déplacement (2)
4. Capacité (priorité du move)
5. Égalité → vitesse finale → tirage 50 %

## Système de hooks (talents)

Les talents sont des instances `obj_talent` créées par `talent_create(talent_id, owner)`.

Les effets dans `talents.json` ont un champ `hook` (string) mappé vers l’enum `COMBAT_HOOK` (défini côté projet, utilisé dans `scr_talents` et `scr_combat_resolution`).

`emit_combat_hook(hook, acteur, ctx)` parcourt les acteurs concernés et appelle `on_hook` sur leurs talents.

Hooks courants :

- `ON_TURN_START`, `BEFORE_ATTACK`, `ON_DAMAGE_TAKEN`, `ON_SWITCH`
- `ON_STAT_QUERY`, `HAS_STATUT`, `IN_TERRAIN`, `ENTER_TERRAIN`, `LEAVE_TERRAIN`
- `ON_DEATH`, `ON_DEATH_FRIEND`, …

## Effets de coups (`effect_id`)

Les moves peuvent référencer un `effect_id` traité dans `scr_move_effects.gml` (et parfois `scr_combat_resolution` pour le timing).

Exemples documentés : combo héroïque, inversement de mouvement, reprise de volée, effets Zeus/Hades, etc.

## Triggers (`effets_triggers`)

Persistants sur la durée du combat — voir `scr_combat_triggers.gml`. Stockés dans `obj_combat.combat_triggers_list`. Liés aux moves via JSON `effets_triggers` (portée `par_cible`, `global_unique_par_lanceur`, activation sur marque, etc.).

## Rendu & VFX combat

- `scr_creature_sprites` : choix sprite/frame (idle, attaque phys/spé, hurt aléatoire, boost, dash phased)
- `scr_combat_vfx` : config caméra / fond depuis `sprites_combat` JSON
- `scr_combat_hud`, `scr_combat_camera` : UI et zoom

## Input

Le projet embarque le package **Input** (nombreux scripts `Input*` / `__Input*`). En gameplay Lonk, les verbes sont typiquement `INPUT_VERB.ACCEPT`, `UP`, `DOWN`, etc.

## Outil hors jeu

`tools/lonk_engine/` — éditeur HTML pour JSON et rooms. **Ne s’exécute pas dans GameMaker** ; nécessite serveur local (`tools/start_engine.sh`). Voir [07-engine.md](07-engine.md).

## Fichiers à ne pas confondre

| Terme | Signification |
|-------|----------------|
| `casting[]` (dialogue) | Acteurs à l’écran pendant un dialogue |
| `acteur` (combat) | Instance créature ou dresseur en combat |
| `acteurs.json` | Registre **narratif** réutilisable (sons, sprites étiquetés) |
