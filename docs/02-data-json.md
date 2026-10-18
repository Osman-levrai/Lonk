# Données JSON

Tous les fichiers sont sous `datafiles/data/`. Chargement : `data_init()` → `global.data_*`.

## Conventions globales

- **Ids** : clés d’objet JSON en `snake_case` (`intro_hades`, `combo_heroique`).
- **Texte multilingue** : `{ "fr": "...", "eng": "...", "jap": "..." }`.
- **Sprites / sons** : strings `spr_*`, `snd_*` résolues en assets dans GML (`asset_get_index` ou helpers dialogue).
- **Types** : noms enum string (`OCEAN`, `HEROIQUE`, …) → `data_type_from_string`.
- **Rétrocompat** : préférer champs optionnels ; ne pas casser les entrées sans `sprites_combat` / sans `acteur_id`.

## creatures.json

```json
{
  "id_creature": {
    "nom": { "fr": "", "eng": "", "jap": "" },
    "description": { ... },
    "types": ["OCEAN"],
    "sprite": "spr_...",
    "scale": 2,
    "scale_ow": 1,
    "sprites_ow": { },
    "ow_attack": { "damage", "portee", "hit_frame", "anim_speed" },
    "sprites_combat": {
      "bg": { "sprite", "anchor", "x", "y", "scale", "alpha" },
      "camera": { "zoom", "zoom_impact" },
      "idle", "attack", "attack_phys", "attack_spe",
      "boost", "hurt_sprites": [],
      "dash": { phases start/run/arrive pour attack, in, back },
      "impact_hold_frames_phys", "impact_hold_frames_spe", ...
    },
    "stats": { "hp", "attaque", "defense", "attaque_spe", "defense_spe", "vitesse" },
    "moves": ["move_id", ...],
    "talent": "talent_id",
    "taux_capture": 0.4
  }
}
```

Runtime : `creature_from_json`, sprites via `scr_creature_sprites`.

## moves.json

Champs importants :

| Champ | Rôle |
|-------|------|
| `type` | Type élémentaire |
| `categorie` | `PHYSIQUE`, `SPECIAL`, `NON_OFFENSIF`, … |
| `attaque` | Puissance (ou 0 si utilitaire). Entre dans la formule — [16-formule.md](16-formule.md) |
| `pp_max`, `priorite`, `range` | `solo`, multi-cases, etc. |
| `effect_id` | Branche `scr_move_effects` |
| `effets_statuts` | Application statuts |
| `effets_triggers` | Marqueurs persistants (voir combat) |

Exemples `effect_id` (non exhaustif) : `combo_heroique`, `inversement_heroique`, `reprise_de_volee`, talents Zeus/Hades…

## talents.json

```json
{
  "talent_id": {
    "nom": { ... },
    "description": { ... },
    "effets": [
      {
        "hook": "ON_STAT_QUERY",
        "action": "boost_stat" | "multiplicateur_stat" | "reduction_degats" | ...,
        "stat": "attaque",
        "valeur": 1.2,
        "terrain_id": "",
        "statut_id": ""
      }
    ]
  }
}
```

- **Paliers** : souvent `boost_stat` (stacks +/- sur stat combat).
- **Situationnels** : `multiplicateur_stat` + condition terrain/statut via `terrain_id` / `statut_id`.
- **Nouveau format (langage d'effets)** : une entrée avec un tableau `actions` (+ `conditions`, `cibles`, `limites`, `feedback`) est exécutée par `scr_effects`. Les deux formats cohabitent. Les moves acceptent aussi `effets` à ce format (porteur = lanceur). Référence complète : [14-effets.md](14-effets.md).

## regles.json

Valeurs chiffrées du design (priorités d'actions, équipe min/max, Lien, Lecture, ruées, limites des talents). Lecture : `regle_get("lien.depart", 1)`. La formule de dégâts est `formule.expr` (une expression physique, une spéciale) plus `formule.diviseur`, `formule.stab`, `formule.multi_decay`. Voir [14-effets.md](14-effets.md) §4 et [16-formule.md](16-formule.md).

## effects_registry.json

Catalogue des hooks, rôles, cibles, conditions et actions du langage d'effets (libellés, phrases, paramètres). Lu par l'engine (menus du constructeur) et par `data_validate()`.

## aventure.json

Test aventure (vue de haut). `registre` : Pokédex de départ, ids de créatures dans l'ordre d'affichage. Une sauvegarde neuve en met six en équipe (`equipe.max`) et le reste dans la boîte. `dialogue` : id dans `dialogues.json`. `dresseur` : id dans `dresseurs.json`, défaut du milieu de terrain. `pnj` (`creature`, `x`, `y`, `nom`) et `joueur` (`x`, `y`). `carte.room` : nom d'une room GameMaker (en ce moment `test`). Le test l'ouvre et n'y redessine pas de sol. `obj_colision`, `obj_av_spawn` et un calque `solide` y comptent. L'herbe sauvage n'est pas dans ce JSON : elle est dans le tileset Tiled (`map/futaie arterielle/herbes_zone_a.tsx`, propriétés `creature`, `chance`, `agite`, `pousser`, `volant`). L'exécutable lit la copie `datafiles/maps/`, listée par `tilesets_inclus.json`. Voir [18-aventure.md](18-aventure.md). `carte` garde `fond`, `tmx`, `tiled`, `largeur`, `hauteur`, `murs`. Ils ne servent que si `room` est vide : `tmx` vide charge alors le premier fichier de `datafiles/maps/`. La page **Registre** de l'engine édite `registre`. Les deux emplacements de jeu sont un fichier local, pas ce JSON. Chaque emplacement a un `savoir` : par espèce, les coups et les stats déjà vus au combat. Voir [18-aventure.md](18-aventure.md).

## scenarios.json

Combats de test reproductibles : équipes, mode, IA, `graine`, surcharge `mecaniques`, `etat_initial[]` (talent, PV %, statuts, boosts). Lancés depuis le hub, F6 ou le bouton Tester de l'engine. Voir [14-effets.md](14-effets.md) §7.

`maitrise_type` : talent Lockpin — STAB ×1,2 géré dans `combat_talent_maitrise_type_mult` / résolution dégâts.

## status.json

`stat_mods` : modifications par palier. Appliqués via `scr_combat_status`.

Statuts custom dialogue/combat : ex. `mouvement_inverse`, `reprise_volee`.

## terrain.json

Définition cases terrain (couleurs, `effet`, sprite). Utilisé en combat TB + talents `IN_TERRAIN`.

## types.json

`matrix` : tableau 12×12 efficacité type vs type.

## dresseurs.json

Comme créatures (stats, moves, talent, `sprites_combat`) sans taux capture — profil humain.

## combat_libre (runtime, pas un fichier)

Configuré via menu debug → `global.combat_libre` avant `combat_construire_libre()`. Voir `docs/08-debug-menus.md`.

## combats.json

```json
{
  "combat_id": {
    "type": "dresseur" | "creature" | ...,
    "nom": { ... },
    "joueur": { "dresseur": "id", "equipe": ["creature_id"] },
    "ennemi": { "dresseur": "", "equipe": [], "creature": "" }
  }
}
```

## zones.json

Par nom de room :

- `fond`, `ost`, `largeur`, `hauteur`
- `sprites[]` : décor / collision
- `mobs[]`, `dresseurs[]`, `pnj_ennemis[]`
- `spawn_joueur`: `{ x, y }`

Champs entité fréquents : `creature`, `dialogue_avant`, `dialogue_victoire`, `cinematique`, `combat`.

## dialogues.json

```json
{
  "dialogue_id": {
    "should_pause": true,
    "is_cinematic": false,
    "box": { "x", "y", "w", "h", "sprite" },
    "casting": [
      {
        "acteur_id": "hades",
        "nom": "Hadès",
        "idle_spr", "speak_spr", "bg_sprite",
        "son_parole": "parler",
        "x", "y", "scale_x"
      }
    ],
    "lignes": [
      {
        "id": 0,
        "texte": { "fr", "eng", "jap" },
        "duree": 0,
        "vitesse_texte": 1,
        "no_skip": false,
        "box": { ... },
        "acteurs": {
          "0": {
            "x", "y",
            "parole": { "etiquette": "colere" } | { "sprite": "spr_..." },
            "attente": { ... },
            "vitesse_parole": 0.2,
            "vitesse_attente": 0.05,
            "son": "parler"
          }
        }
      }
    ],
    "fin": {
      "choix": [{ "label": { ... }, "action": "combat" | "rien" | "dialogue:autre_id" }],
      "action": "combat_force"
    }
  }
}
```

- `id` sur une ligne = index dans `casting[]` (orateur).
- `fin.action` / choix → `ow_dialogue_action` (`combat`, `combat_force`, `rien`, `dialogue:xxx`).

## acteurs.json

Registre réutilisable :

```json
{
  "hades": {
    "nom": "Hadès",
    "sprite_dialogue": "spr_...",
    "sprite_idle": "spr_...",
    "son_defaut": "parler",
    "sons": [{ "id", "nom", "sound" }],
    "sprites": [{ "etiquette", "sprite", "vitesse" }]
  }
}
```

Fusion au lancement : `demarrer_dialogue` + `charger_ligne` dans `obj_dialogue_manager`.

## cinematiques.json

```json
{
  "id": {
    "nom": { ... },
    "etapes": [
      { "type": "dialogue", "id": "dialogue_id" },
      { "type": "combat", "id": "combat_id" },
      { "type": "message", "texte": { ... } },
      { "type": "attendre", "duree": 60 },
      { "type": "ost", "son": "snd_..." }
    ]
  }
}
```
