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
    "taux_capture": 0.4,
    "courbe_xp": "moyenne_rapide",
    "xp_base": 64,
    "evolution": { "methode": "niveau", "niveau": 16, "vers": "autre_id" },
    "apprentissage": [
      { "methode": "niveau", "niveau": 12, "move": "charge" },
      { "methode": "objet", "objet": "pierre_eau", "move": "surf" }
    ]
  }
}
```

Runtime : `creature_from_json`, sprites via `scr_creature_sprites`. `courbe_xp`, `xp_base`, `evolution` et `apprentissage` décrivent l'espèce. Le niveau du combat est celui du dresseur. La nature et les PT sont tirés à la génération de chaque créature. Les PE partent de 0. Les stats du JSON sont les bases. Voir [19-progression.md](19-progression.md).

Fiche récente : `gourmandise`, `ange`, `kraken`, `vampire_sylvain`, `poupee_vaudou`. Talents et coups : [14-effets.md](14-effets.md) §9.

## moves.json

Champs importants :

| Champ | Rôle |
|-------|------|
| `type` | Type élémentaire |
| `categorie` | `PHYSIQUE`, `SPECIAL`, `NON_OFFENSIF`, `TERRAIN` (pose le bloc `terrain` : `id`, `w`, `h`, `tours`) |
| `attaque` | Puissance (ou 0 si utilitaire). Entre dans la formule — [16-formule.md](16-formule.md) |
| `pp_max`, `priorite`, `range` | Priorité d'un coup : −5…+5. `solo`, `soi` (l'utilisateur, sans visée), `all`, `ennemies`, multi-cases. |
| `contre` | Optionnel. `{ pct, tours, categories }`. Le coup pose le statut Contre sur le lanceur. `pct` 1 renvoie 100 % des dégâts reçus. `categories` : `PHYSIQUE`, `SPECIAL`, ou les deux. La priorité du coup est le champ `priorite`. |
| `forcage` | Optionnel. `{ sens, blocs }`. `sens` vaut `push` (éloigne) ou `pull` (rapproche). `blocs` est le nombre de cases (1–5), sur la colonne, si la case d'arrivée est libre. |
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
- **Béni des Dieux** (`beni_des_dieux`) : hook `ON_BOOST`, action `multiplier_boost` (×2, paliers positifs, toutes les stats). Ange le porte. Réglable dans l'engine sans script dédié. Voir [14-effets.md](14-effets.md) §9.
- **Fiche** : `gourmandise` (soin 30 % des dégâts), `double_attaque` (attaque ×2), `hemophage` (soin 50 %, contres compris), `vaudou` (même déplacement pour la créature en face). Voir [14-effets.md](14-effets.md) §9.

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

`stat_mods` : multiplicateur de la stat (`attaque_spe: 1.3` sur `benediction`). Appliqués via `scr_combat_status`.

`annule_degats: true` (`intouchable`) annule les dégâts d'un coup et le poison de fin de tour. `contre: true` et `contre_pct` (`contre`) renvoient cette part des dégâts reçus. Voir [14-effets.md](14-effets.md).

Statuts custom dialogue/combat : ex. `mouvement_inverse`, `reprise_volee`, `jouvence`, `ensorcele`.

## terrain.json

Définition des zones (couleurs, `effet`, `regles[]`, sprite). Une zone n'agit que sur les créatures qui sont dessus. L'engine (Combat → Terrain) édite le nom, l'effet historique, les règles et les couleurs.

`effet` historique, lu à part des règles : `swap_atk_def` (Antre du chaos et `Antre du Chaos` : att ↔ att.spé, déf ↔ déf.spé) et `ocean_resist` (`environnement_marin` : −20 % si le coup est faible contre Océan ; le chiffre est `ocean.resist_reduction`).

`regles[]`, lues par `scr_combat_terrain` :

| `type` | Effet |
|--------|--------|
| `poser_si_type` | à l'entrée, pose cette zone (`w`, `h`, `tours`, `-1` = permanente) sous la créature du `type_creature` si aucune zone de cet id n'est déjà posée |
| `degats_type_move` | dégâts des coups dont le type est dans `types`, si l'attaquant ou la cible est sur la zone. `div` divise, sinon `mult` |
| `degats_attaquant_type` | bonus si l'attaquant est sur la zone et a un des `types` |
| `stat` | multiplie `stat` (`si_type` / `sauf_type`) |
| `fin_tour_soin_pct` / `fin_tour_soin_plat` | soin en fin de tour, après le poison |
| `soigne_poison` / `empoisonne` | avant le tick de poison. L'empoisonnement dure tant qu'on reste, puis 2 tours |
| `annule_faiblesses` | affinité > 1 devient 1 (`si_type`) |
| `immunite_types` | affinité 0 contre les `types` (`si_type`) |
| `annule_immunites` | affinité 0 redevient 1, et Intouchable ne bloque plus dégâts ni poison |

Ordre d'affinité sur le défenseur : immunité de type, puis faiblesses annulées, puis immunités annulées. Cité de Lave et Belialuin qui se recouvrent : Belialuin gagne.

Zones de la feuille : `ocean` (pose 2×2 permanente sous la première créature Océan, coups Enfer / Héroïque / Brasier / Ténèbres ÷ 1,5), `Foret` (8 % PV max et poison soigné), `Désert` (vitesse ×1,15 sauf Tellurique, coups Océan ×0,75), `Zone Maudite` (+4 PV sauf Maudit, faiblesses annulées si Maudit), `Fosse de l'Hydre` (empoisonne ; si elle recouvre la Forêt, le poison est reposé), `Miasme Infernal` (défense ×0,8 sauf Enfer), `Antre du Chaos` (swap), `Belialuin` (+15 % si l'attaquant Ténèbres ou Arcane est dessus, immunités annulées), `Cité de Lave` (Brasier immunisé à Arcane et Tellurique). Invocation lunaire pose `Belialuin`.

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
