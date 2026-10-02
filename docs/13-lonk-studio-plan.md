# Lonk Studio — plan de l'outil ultime

Objectif : **tout créer et tout tester sans toucher au GML** — talents, moves, sprites, probabilités d'action de l'IA, scénarios, état de combat — avec un aller-retour immédiat entre l'outil et le jeu.

À lire avec : [11 roadmap jeu](11-vision-roadmap.md), [12 plan global](12-plan-global-modifications.md), [07 engine actuel](07-engine.md), [02 données](02-data-json.md), [03 combat](03-combat.md), [05 extension](05-extending.md).

---

## 0. En une phrase

On garde le **Lonk Engine HTML** (il marche, pas de build), on le transforme en **Lonk Studio** ; mais avant tout on rend le **runtime GML entièrement piloté par les données** grâce à un **langage d'effets unique** (talents, moves, statuts, terrain, IA partagent les mêmes briques), sinon aucun outil ne pourra « tout créer ».

---

## 1. Constat (audit du dépôt)

| Domaine | Ce qui existe | Ce qui bloque « tout créer » |
|---------|---------------|-------------------------------|
| **Talents** | `talents.json`, 13 hooks (`manifest.hooks`), 4 actions : `boost_stat`, `multiplicateur_stat`, `reduction_degats`, `poser_terrain` | 5 talents sur 11 ont `effets: []` : leur logique est **codée en dur** (`roi_des_dieux`, `contagion`, `sang_ancien`, `environnement_marin`, `maitrise_type`). Pas de conditions (PV, zone, type de move…), pas de cibles, pas de limites de proc. |
| **Moves** | 22 moves, champs riches (`effets_stats`, `effets_statuts`, `effets_self_*`, `effets_triggers`, `terrain`, `radius`, `vampirisme_pct`, `effets_dispel`) | 10 `effect_id` = **branches GML** (`resurrection_enfer`, `zeus_jugement`, `redirection_poseidon`, `inversement_heroique`…). Aucun champ **VFX / sprite d'attaque** par move. |
| **Sprites** | Engine lit `sprites/*/*.png` + `.yy`, picker, `sprite-editors.js` (OW + `sprites_combat` : dash par phases, hurt, boost) | Un **nouveau sprite** doit être créé comme asset GameMaker puis recompilé (`asset_get_index`). Pas d'import d'image depuis l'outil vers le jeu. |
| **IA** | `scr_combat_ai` : 3 styles codés (`aleatoire`, `agressive`, `defensive`), `irandom` | **Aucun poids**, aucune proba par move, pas de conditions, pas de tells, pas de table fidèle / variation / éclat. |
| **Test** | Combat libre + flags `mecaniques.*`, F8, presets | Pas de scénario sauvegardé, pas d'état initial (PV, statuts, cases), pas de graine aléatoire, pas de manipulation en direct. |
| **Pont outil ↔ jeu** | L'engine écrit dans `datafiles/data/` | `data_init()` ne recharge jamais (garde `if exists return`) ; sandbox fichier **activée** (`option_mac_disable_sandbox: false`) donc le jeu lit une **copie** des JSON → il faut relancer le jeu à chaque modif. |
| **Validation** | — | Aucun contrôle des références cassées (move inexistant, sprite absent, hook inconnu). |

**Conclusion** : le chantier n°1 n'est pas l'interface, c'est le **moteur d'effets data-driven** côté GML. L'interface suit naturellement.

---

## 2. Principes non négociables

1. **Une seule logique de jeu : le GML.** L'outil ne simule pas le combat (pas de moteur de combat en JS → divergence garantie). Il **édite**, **lance**, **observe**.
2. **Registre unique** : chaque hook, condition, cible et action existe dans `datafiles/data/effects_registry.json` (nom, paramètres, types, description FR). L'outil **génère ses formulaires depuis ce registre** ; le GML **vérifie au démarrage** que chaque entrée du registre a un handler. Ajouter une brique = 1 handler GML + 1 entrée registre → elle apparaît partout dans l'outil.
3. **Rétrocompatibilité** (règle AGENTS n°1) : `effect_id`, anciens `effets` de talents, champs legacy des moves restent lus. Le nouveau format s'ajoute ; la migration est progressive.
4. **Tout est activable** : chaque nouvelle mécanique garde sa clé `mecaniques.*` (doc 11 §5).
5. **Reproductible** : tout test a une graine (`random_set_seed`) et peut être rejoué à l'identique.

---

## 3. Architecture cible

```mermaid
flowchart LR
  subgraph studio [Lonk Studio HTML]
    Ed[Studios édition]
    Val[Validateur]
    Launch[Lancer test]
    Obs[Observatoire logs]
  end

  subgraph data [datafiles]
    Reg[effects_registry.json]
    Json[creatures moves talents status terrain]
    IA[ia_profils.json]
    Sc[scenarios.json]
    Spr[sprites_ext png + meta]
  end

  subgraph gm [Jeu GameMaker]
    Eff[Moteur d'effets]
    AI[IA pondérée]
    Lab[Labo en combat]
    Batch[Runner batch]
    Log[logs jsonl]
  end

  Ed --> Json
  Ed --> IA
  Ed --> Sc
  Ed --> Spr
  Reg --> Ed
  Reg --> Eff
  Val --> Json
  Launch --> Sc
  Json --> Eff
  IA --> AI
  Sc --> Lab
  Spr --> Eff
  Eff --> Log
  Batch --> Log
  Log --> Obs
```

---

## 4. Pilier 1 — Langage d'effets universel (le cœur)

Un **effet** = « QUAND [hook], SI [conditions], POUR [cibles], ALORS [actions] », exactement la forme du design §5. Il sert à **tous** les porteurs : talents, moves, statuts, terrains, triggers, puis plus tard dresseur (Lien, ordres), ruées, boss.

### 4.1 Format

```json
{
  "id": "pelage_de_braise_1",
  "hook": "ON_DAMAGE_TAKEN",
  "conditions": [
    { "type": "owner_in_zone", "zone": "avant" },
    { "type": "move_categorie", "valeur": "PHYSIQUE" },
    { "type": "chance", "valeur": 1.0 }
  ],
  "cibles": "attaquant",
  "actions": [
    { "type": "appliquer_statut", "statut": "brulure", "tours": 3 }
  ],
  "limites": { "par_tour": 1, "par_combat": 0, "chaine_max": 2 },
  "feedback": { "popup": { "fr": "Pelage de braise !" }, "sprite": "spr_fx_feu", "son": "" }
}
```

Porteurs :

| Porteur | Champ | Contexte implicite |
|---------|-------|--------------------|
| Talent | `talents.json` → `effets[]` | `owner` = porteur du talent |
| Move | `moves.json` → `effets[]` (nouveau, en plus des champs legacy) | `owner` = lanceur, hook par défaut `ON_HIT_DEALT` |
| Statut | `status.json` → `effets[]` | `owner` = porteur du statut |
| Terrain | `terrain.json` → `effets[]` | `owner` = occupant de la case |
| Dresseur / boss | `dresseurs.json`, `combats.json` → `effets[]` | règles de combat |

### 4.2 Hooks

Existants (gardés tels quels) : `ON_TURN_START`, `BEFORE_ATTACK`, `ON_DAMAGE_TAKEN`, `ON_SWITCH`, `ON_DEATH`, `ON_DEATH_FRIEND`, `ON_DEATH_FRIEND_AND_PRESENT`, `ON_STAT_QUERY`, `HAS_STATUT`, `IN_TERRAIN`, `ENTER_TERRAIN`, `LEAVE_TERRAIN`.

À ajouter (chacun = un `emit_combat_hook` au bon endroit de `scr_combat_resolution`) :

| Hook | Moment |
|------|--------|
| `ON_TURN_END` | fin de tour (statuts, terrain) |
| `AFTER_ATTACK` | après résolution d'un move du porteur |
| `ON_HIT_DEALT` | le porteur touche une cible |
| `ON_KO_DEALT` | le porteur met K.O. |
| `ON_SURVIVE_1HP` | survit à un coup fatal |
| `ON_SWITCH_OUT` | quitte le terrain |
| `ON_ZONE_CHANGE` | change de case (volontaire) |
| `ON_PUSHED` / `ON_PULLED` | déplacement forcé |
| `ON_STATUS_APPLIED` / `ON_STATUS_EXPIRED` | statut posé / fini |
| `ON_PRIORITY_QUERY` | calcul de priorité (talents « +1 à pleine vie ») |
| `ON_TARGET_QUERY` | choix des cibles (redirection, provocation) |
| `ON_DAMAGE_QUERY` | multiplicateur de dégâts sortants (STAB, Sang ancien) |
| Futurs (doc 11) | `ON_LECTURE_OK/KO`, `ON_LIEN_GAIN/SPEND`, `ON_RUEE_ESQUIVE/RATE`, `ON_DOCTRINE_PERCEE` |

### 4.3 Conditions (combinables, toutes doivent être vraies)

`chance`, `owner_hp_below` / `above` (en %), `cible_hp_below`, `owner_has_statut` / `cible_has_statut`, `owner_in_zone` (avant / milieu / arrière), `in_terrain`, `move_type`, `move_categorie`, `move_priorite_min/max`, `move_id`, `owner_is_type`, `cible_is_type`, `cible_n_a_pas_joue` (Roi des dieux), `premier_a_agir`, `tour_min`, `allies_vivants_min`, `ennemis_vivants_min`, `meme_colonne`, `owner_est_dresseur`, `pas_deux_fois_de_suite_sur_cible`, `mecanique_active` (flag).

### 4.4 Cibles

`owner`, `attaquant`, `cible`, `cibles_du_move`, `allies`, `allies_sauf_owner`, `ennemis`, `meme_colonne`, `tous`, `dresseur_allie`, `dresseur_ennemi`, `case` (avec `case_id`).

### 4.5 Actions

| Famille | Actions |
|---------|---------|
| Stats | `boost_stat` (palier), `multiplicateur_stat`, `reset_stats` |
| Dégâts | `reduction_degats`, `multiplicateur_degats`, `degats_fixes`, `degats_pct_pv`, `vampirisme_pct`, `renvoyer_degats_pct` |
| Soins | `soin_pct`, `soin_fixe`, `ressusciter` (PV, temporaire oui/non) |
| Statuts | `appliquer_statut`, `retirer_statut`, `dissiper`, `propager_statuts` (Contagion), `multiplier_effet_statut` |
| Tour / ordre | `sauter_tour`, `ajouter_priorite`, `forcer_dernier`, `redirection_cible`, `provocation` |
| Terrain / zones | `poser_terrain` (tours), `retirer_terrain`, `deplacer` (vers case), `pousser`, `tirer`, `echanger_cases`, `entraver` |
| Équipe | `forcer_switch`, `bloquer_switch` |
| Feedback | `popup`, `vfx`, `son`, `secousse_camera` |
| Futur | `lien_gain`, `lien_perte`, `reveler_talent`, `declencher_ruee` |
| Échappatoire | `script` → appelle un `effect_id` GML existant (pour l'exotique, documenté) |

### 4.6 Garde-fous (design §5)

`limites.par_tour` (défaut 1), `limites.par_combat`, `limites.chaine_max` (défaut 2, profondeur d'effets déclenchés par des effets), compteur dans le moteur. Tout proc appelle `feedback` + `combat_debug_log`.

### 4.7 Migration du code en dur

| Aujourd'hui (GML) | Demain (données) |
|-------------------|------------------|
| `roi_des_dieux` | `BEFORE_ATTACK` + `cible_n_a_pas_joue` + `pas_deux_fois_de_suite_sur_cible` → `sauter_tour` |
| `contagion` | `ON_STATUS_APPLIED` (source = owner) + `meme_colonne` → `propager_statuts` |
| `sang_ancien` | `ON_DAMAGE_QUERY` → `multiplier_effet` sur vampirisme ×2 |
| `environnement_marin` | `ON_SWITCH` + `owner_is_type OCEAN` → `poser_terrain` 3 tours |
| `maitrise_type` | `ON_DAMAGE_QUERY` + `move_type = type owner` → `multiplicateur_degats 1.2` |
| `effect_id` Zeus / Poséidon / Hadès / Lockpin | `effets[]` du move avec `provocation`, `redirection_cible`, `ressusciter`, `appliquer_statut`… |

Règle : on migre **un par un**, avec un test de non-régression (même scénario, même graine, même log avant / après).

### 4.8 Fichiers GML

- Nouveau `scr_effects.gml` : `effects_run(hook, ctx)`, évaluation conditions / cibles / actions, limites, feedback.
- `scr_talents.gml` : `__talent_on_hook` délègue à `effects_run` (anciens effets convertis à la lecture).
- `scr_move_effects.gml` : garde les `effect_id` comme actions `script`.
- `scr_combat_resolution.gml` : ajoute les nouveaux `emit_combat_hook`.
- Doc dédiée : `docs/14-effets.md` (contrat complet, généré en partie depuis le registre).

---

## 5. Pilier 2 — Moves complets

Champs ajoutés à `moves.json` (tous optionnels) :

| Champ | Rôle |
|-------|------|
| `effets[]` | Langage d'effets (§4) — remplace progressivement `effect_id` et complète les `effets_*` legacy |
| `ciblage` | `solo`, `duo`, `zone`, `colonne`, `ligne`, `soi`, `allie`, `tous` + `cases_autorisees` (le `range` actuel reste lu) |
| `vfx` | `{ sprite, ancre: lanceur/cible/case, frame_impact, echelle, son_lancement, son_impact, camera }` |
| `anim_lanceur` | rôle sprite à jouer : `attack_phys`, `attack_spe`, `boost`, ou sprite précis |
| `tags` | libres (`contact`, `projectile`, `son`…) — utilisables en condition |
| `ia` | indices pour l'IA : `role` (`degats`, `protection`, `soin`, `controle`), `tell` |
| `cout_priorite_puissance` | futur (doc 11) |

**Move Studio** : formulaire depuis le registre, aperçu de la carte du move (comme en jeu), aperçu VFX animé, liste « qui utilise ce move », bouton **Tester** (crée un scénario labo avec ce move et lance le jeu).

---

## 6. Pilier 3 — Sprites (vrais assets GameMaker)

**Décision** : les sprites restent de **vrais assets GameMaker**. L'outil les **génère dans le projet** ; il faut ensuite recharger le projet dans GameMaker et recompiler pour les voir en jeu. Les **réglages** d'animation (rôles, FPS, frame d'impact, dash) restent dans les JSON et se rechargent avec F5.

### 6.1 Génération d'assets par l'outil

Pour un sprite `spr_x`, le Studio écrit :

- `sprites/spr_x/<uuid_frame>.png` pour chaque frame + les images de calque attendues par GameMaker ;
- `sprites/spr_x/spr_x.yy` construit **à partir d'un `.yy` existant du projet** (même `resourceVersion`, même structure de séquence), avec origine, bbox, FPS, nombre de frames ;
- l'entrée `resources` correspondante dans `test.yyp` et le dossier d'IDE choisi ;
- la mise à jour de `tools/lonk_manifest.json` (`sprites`, `spritesMeta`).

Garde-fous : refuser d'écraser un sprite existant sans confirmation, sauvegarde `.bak` du `.yyp`, avertir de **fermer ou recharger le projet dans GameMaker** avant écriture (sinon l'IDE peut réécrire ses propres fichiers par-dessus).

Côté runtime, on centralise quand même la résolution dans `sprite_resolve(nom)` (asset ou placeholder magenta + log) : les ≈ 25 `asset_get_index` dispersés passent par là, ce qui donne des erreurs lisibles quand une référence est cassée.

### 6.2 Sprite Studio (outil)

- Import : PNG en bande, frames séparées (assemblées en bande) ou GIF.
- Réglages : nombre de frames, origine (clic sur l'image), FPS, bbox, mise à l'échelle de prévisualisation.
- Lecteur d'animation, pelures d'oignon, frame d'impact marquée.
- **Rôles** : assigner un sprite à un rôle d'une entité (créature : `idle`, `attack_phys`, `attack_spe`, `boost`, `hurt_sprites[]`, `dash` start/run/arrive ; dresseur ; move `vfx` ; statut icône ; terrain ; talent fx ; OW 4 directions).
- **Prévisualisation combat** : timeline d'une attaque (dash aller → frame d'impact → hurt de la cible → retour) avec les vraies durées des `sprites_combat`.
- Bibliothèque : recherche, tags, « sprites non utilisés », « références cassées ».
- Bouton **Créer l'asset GameMaker** (§6.1) ; modifier un sprite existant (ajout / suppression / réordonnancement de frames, origine, FPS).

---

## 7. Pilier 4 — IA et probabilités d'action

### 7.1 Données : `ia_profils.json`

```json
{
  "loup_chasseur": {
    "nom": { "fr": "Chasseur d'arrière-garde" },
    "archetype": "agressif",
    "actions": [
      { "type": "move", "move": "morsure", "poids": 50 },
      { "type": "move", "move": "hurlement", "poids": 20 },
      { "type": "deplacement", "poids": 10 },
      { "type": "switch", "poids": 5 }
    ],
    "modificateurs": [
      { "conditions": [{ "type": "owner_hp_below", "valeur": 0.3 }], "action": "hurlement", "multiplier": 3 },
      { "conditions": [{ "type": "cible_in_zone", "zone": "arriere" }], "action": "morsure", "multiplier": 2 }
    ],
    "ciblage": { "preference": "pv_bas", "zone_preferee": "arriere", "poids_aleatoire": 0.2 },
    "fidelite": { "fidele": 0.80, "variation": 0.15, "eclat": 0.05 },
    "anti_serie": 2,
    "budget_feintes": 2,
    "demonstration": { "tour": 1, "action": "hurlement", "une_fois": true },
    "tells": { "morsure": { "texte": { "fr": "Il grogne en fixant l'arrière." }, "sprite": "", "son": "" } }
  }
}
```

- **Poids** : proba = poids × produit des multiplicateurs actifs, normalisé. Les conditions **réutilisent celles du §4.3** (une seule grammaire).
- Référence du profil : `creatures.json` (`ia_profil`), surchargeable dans `dresseurs.json`, `combats.json`, `scenarios.json`.
- Les 3 styles actuels deviennent 3 profils prédéfinis (`aleatoire`, `agressive`, `defensive`) → rien ne casse.
- Tirage seedé ; chaque décision est loggée : poids bruts, multiplicateurs, proba finale, tirage, catégorie (fidèle / variation / éclat).

### 7.2 IA Studio (outil)

- Tableau des actions avec poids (curseurs) et **proba finale en %** affichée en direct.
- Éditeur de modificateurs (mêmes widgets de conditions que les talents).
- **« Et si ? »** : curseurs d'état (PV owner, zone cible, tour…) → la table de probas se recalcule.
- Table fidélité / variation / éclat avec les presets du design §9 (tutoriel 90/10/0, standard 80/15/5, élite 70/20/10, trompeur 55/20/25, boss).
- Retour terrain : après un batch, compare **probas prévues** vs **fréquences observées**.

### 7.3 Éviter la divergence JS / GML

La formule de poids est volontairement triviale (poids × multiplicateurs, normalisation). Elle est implémentée deux fois (JS pour l'aperçu, GML pour le jeu) **et** couverte par des vecteurs de test partagés `datafiles/tests/ia_vectors.json` exécutés des deux côtés. Si un vecteur échoue d'un côté → le validateur le signale.

---

## 8. Pilier 5 — Scénarios et Labo (manipuler toutes les choses)

### 8.1 `scenarios.json`

```json
{
  "lecture_loup_01": {
    "nom": { "fr": "Loup vise l'arrière" },
    "base_combat": "test_dresseur",
    "joueur": { "dresseur": "dresseur_test", "equipe": ["zouglou", "basilic"] },
    "ennemi": { "dresseur": "hades", "equipe": ["octolus"], "ia_profil": "loup_chasseur" },
    "mecaniques": { "zone_combat_mods": true, "lien": false },
    "ordre_equipes": "statique",
    "graine": 1234,
    "etat_initial": {
      "joueur": [{ "slot": 0, "hp_pct": 0.5, "statuts": [{ "id": "brulure", "tours": 2 }], "case": 0, "boosts": { "attaque": 1 } }],
      "terrain": [{ "case": 3, "terrain": "antre_chaos", "tours": 2 }]
    },
    "script_ia": [{ "tour": 1, "acteur": "ennemi:0", "action": "move:morsure", "cible": "joueur:1" }],
    "objectif": { "fr": "Vérifier que la morsure vise bien l'arrière" }
  }
}
```

- `script_ia` force des actions précises (test déterministe d'un talent ou d'un combo).
- Le menu combat libre et le hub listent les scénarios ; 1 clic = combat lancé.

### 8.2 Labo en combat (in-game)

Panneau (extension du debug F8) pour **manipuler en direct** :

- PV, stats, paliers, statuts, case, terrain de n'importe quel acteur ;
- forcer la prochaine action IA ; voir la table de probas IA du tour ;
- ajouter / retirer une créature, échanger les équipes ;
- **instantané / restauration** de l'état (rejouer un tour autant de fois que voulu) ;
- **« Sauver comme scénario »** : écrit l'état courant dans `scenarios.json` ;
- basculer n'importe quel flag `mecaniques.*` en cours de combat.

---

## 9. Pilier 6 — Pont outil ↔ jeu

| Brique | Détail |
|--------|--------|
| **Sandbox off en dev** | `option_mac_disable_sandbox: true` (et Windows) pour lire / écrire directement `datafiles/` du projet. Build release : sandbox remis. |
| **Rechargement à chaud** | `data_reload()` (vide les `global.data_*` puis `data_init`), touche **F5** en jeu. Modifier dans le Studio → F5 → effet immédiat. |
| **Lancement direct** | Le Studio écrit `datafiles/_launch.json` (`{ scenario: "id" }`) ; au démarrage, `Home` le lit, lance le scénario et efface le fichier. Bouton **Tester** partout dans le Studio. |
| **Logs structurés** | Le jeu écrit `logs/combat_<date>.jsonl` (un évènement par ligne : tour, action, priorité, vitesse, dégâts détaillés, proc d'effet, décision IA). |
| **Observatoire** (Studio) | Lit les logs : timeline du combat, « pourquoi il a fait ça ? », filtres par acteur / effet, comparaison de deux runs. |
| **Runner batch** | Room `rm_batch` : N combats d'un scénario avec graines différentes, IA contre IA, sans animation ; écrit un résumé JSON (victoires, tours moyens, usage des moves, procs de talents, fréquences IA). Le Studio l'affiche en graphiques. |

---

## 10. Pilier 7 — Validation et tests

| Niveau | Où | Contrôle |
|--------|----|----------|
| **Validateur Studio** | panneau permanent | refs cassées (move / talent / statut / terrain / sprite / son / profil IA), hook / action / condition inconnus du registre, textes `fr` vides, poids IA à 0 partout, boucles d'effets probables |
| **Validateur GML** | `data_validate()` après `data_init` | mêmes refs + chaque entrée du registre a un handler ; rapport dans F8 et la console |
| **Tests unitaires GML** | `tests_run_all()` depuis le hub (entrée « Tests ») | regroupe `combat_planning_ui_run_self_tests` + nouveaux tests effets / IA / priorités |
| **Vecteurs partagés** | `datafiles/tests/*.json` | IA (poids → probas), priorités, conditions |
| **Non-régression** | scénarios + graine | même log avant / après une migration |
| **Batch** | `rm_batch` | équilibrage, dominance d'un talent (critères d'arrêt design §16) |

---

## 11. Lonk Studio — organisation de l'interface

On reste sur l'engine actuel (vanilla JS, File System Access API, `start_engine.sh`). Pas de réécriture framework : les studios existants (Room, Dialogue, Acteur, sprites) sont gardés et étendus.

| Groupe | Studios |
|--------|---------|
| **Combat — contenu** | Créatures, Dresseurs, **Moves**, **Talents**, Statuts, Terrain, Types |
| **Effets** | **Effect Builder** (composant partagé : hook → conditions → cibles → actions → limites → feedback, glisser-déposer, phrase lisible générée « QUAND… SI… ALORS… ») |
| **Visuel** | **Sprite Studio**, bibliothèque sprites / sons, prévisualisation combat |
| **IA** | **IA Studio** (profils, poids, « et si ? », tells, fidélité) |
| **Test** | **Scénarios**, bouton Tester, **Observatoire** (logs, batch) |
| **Monde** | Room Studio, Zones, Combats, Dialogues, Acteurs, Cinématiques (existant) |
| **Système** | Registre (lecture), Validateur, Mécaniques (liste des flags + docs) |

Ergonomie transverse : recherche globale (Ctrl+K), « où est utilisé », duplication d'entrée, historique / annuler (existe : `history.js`), diff avant sauvegarde.

---

## 12. Plan de livraison — gameplay de lecture d'abord

**Décision** : on construit en premier la **boucle de jeu complète du design** (tour, Lien, Lecture, IA lisible, ruée, fin de tour, capture), chaque mécanique arrivant **avec son morceau d'outil** et son flag `mecaniques.*`. Le reste de l'outil (sprites, batch…) vient ensuite.

### 12.1 Le tour de jeu visé

```mermaid
flowchart LR
  Int[Intentions IA + tells] --> Plan[Choix joueur statique]
  Plan --> Lect[Lecture optionnelle]
  Lect --> Res[Résolution priorité puis vitesse]
  Res --> Ev[Évènements : ruée]
  Ev --> Fin[Fin de tour : statuts, terrain, Lien, verdict Lecture]
  Fin --> Int
```

Point technique clé : pour qu'un **tell** soit visible et qu'une **Lecture** ait un sens, l'IA doit **décider son intention au début du tour**, avant que le joueur choisisse. Son action réelle est ensuite tirée selon la table fidèle / variation / éclat. Aujourd'hui l'IA décide après le joueur (planification statique par camp) : c'est le premier changement de structure.

Toutes les valeurs chiffrées du design (Lien de départ 1, max 3, coûts, gains, pertes, ×1,5 Désorienté, 1 ruée par tour…) vont dans un fichier **`datafiles/data/regles.json`**, réglable depuis l'outil et surchargeable par scénario.

### 12.2 Étapes

| Étape | Gameplay (GML) | Outil livré avec | Critère « fini » |
|-------|----------------|------------------|------------------|
| **G0 — Fondations courtes** | sandbox off en dev, `data_reload` + F5, `regles.json`, noyau du moteur d'effets (`effects_registry.json`, `scr_effects.gml`, hooks et actions dont la boucle a besoin), `data_validate` | Validateur + lecture du registre ; `scenarios.json` minimal + bouton Tester | une valeur de `regles.json` modifiée dans l'outil → F5 → effet en combat |
| **G1 — Lien** | jauge 0–3 (départ 1), switch coûte 1 (gratuit après K.O.), ordre du dresseur 1, capture 3 (pas de Finish) ; gains / pertes ; hooks `ON_LIEN_GAIN` / `ON_LIEN_SPEND` ; jauge HUD | Réglages Lien (valeurs, flag « dresseur touché −1 ») ; actions `lien_gain` / `lien_perte` dans l'Effect Builder | combat avec Lien actif, switch payant, refus propre si Lien insuffisant |
| **G2 — IA lisible** | intention décidée en début de tour ; `ia_profils.json` (poids, modificateurs, archétype) ; table fidèle / variation / éclat ; anti-série (max 2 surprises) ; budget de feintes ; démonstration (1 fois par pouvoir) ; tells affichés | **IA Studio** : poids, % en direct, « et si ? », presets tutoriel / standard / élite / trompeur / boss, éditeur de tells | le tell annonce l'action, l'action réelle respecte les % réglés (vérifié sur 100 tours) |
| **G3 — Lecture & doctrine** | pari 1 fois par tour avant validation (action, cible ou zone visée) ; juste +1 Lien + bonus, fausse −1 ; doctrine = ensemble de règles d'un profil, percée → **Désorienté** (dégâts ×1,5, fidélité ≥ 90 %, fenêtre de capture) | Éditeur des options de pari et de la doctrine par profil ; bonus de Lecture juste via l'Effect Builder | un joueur peut lire un ennemi standard et sentir le +1 / −1 |
| **G4 — Ruées** | nouvel état `RUEE` entre résolution et fin de tour ; déclenchement par n'importe quel hook + conditions ; annonce obligatoire ; coups typés (latéral, sol, frontal, haut, projectile, vise dresseur) ; réactions esquiver / sauter / parer (+ glisser, briser, interposer en avancé) ; effets à l'impact et à l'esquive ; max 1 par tour (sauf boss) ; mode assisté ; forme + couleur + son | **Ruée Studio** : timeline des coups (glisser les coups sur une frise), réponse parfaite / acceptable par coup, déclencheur, effets impact / esquive, aperçu | une ruée déclenchée par un seuil de PV, annoncée, esquivable, qui donne ½ Lien |
| **G5 — Fin de tour, capture** | ordre de fin de tour formalisé (statuts, terrain, Lien, verdict Lecture) ; capture à 3 Lien (pas de mécanique Finish) ; conditions de capture par espèce (mêmes conditions que les effets) ; choix tuer / capturer ; méthode de capture → trait | Éditeur de conditions de capture + indices par espèce | capturer une créature en remplissant sa condition |
| **G6 — Compréhension** | « Pourquoi il a fait ça ? », récap de défaite (3 moments clés), adaptation visible, bestiaire par adversaire (save) | **Observatoire** : logs `jsonl`, timeline, décisions IA | après une défaite, le récap explique la bascule |

### 12.3 Outil en continu (après ou entre les étapes G)

| Étape | Contenu |
|-------|---------|
| **T1 — Effect Builder complet** | migration des 5 talents codés en dur et des 10 `effect_id`, non-régression scénario + graine |
| **T2 — Sprite Studio** | génération d'assets GameMaker (§6.1), rôles, `vfx` des moves, aperçu combat |
| **T3 — Labo en combat** | manipulation en direct, instantanés, sauver comme scénario |
| **T4 — Batch** | `rm_batch`, IA contre IA, rapports (taux de Lectures réussies visé 70–75 %, usage des réactions de ruée, dominance d'un talent) |

Les zones (`zone_combat_mods`, doc 11) se branchent dès G0 comme conditions `owner_in_zone` / `cible_in_zone` du moteur d'effets.

---

## 13. Ce qu'on ne fait pas

- Moteur de combat en JS dans l'outil (divergence avec le GML).
- Réécriture de l'engine dans un framework (perte des studios existants, rien à gagner aujourd'hui).
- Suppression des `effect_id` / champs legacy (ils restent lus ; l'action `script` les rend appelables depuis les données).
- Système de talents parallèle : tout passe par `scr_effects` + hooks existants.

---

## 14. Décisions

### Validées

1. **Sprites** : vrais assets GameMaker générés par l'outil (recompilation nécessaire) — §6.
2. **Sandbox fichiers désactivée en dev** (F5, lancement direct depuis l'outil), réactivée pour la build release.
3. **Langage d'effets unique** pour talents, moves, statuts, terrain et conditions d'IA, avec migration progressive du code en dur.
4. **Ordre** : boucle de gameplay de lecture d'abord (G0 → G6), outil livré mécanique par mécanique — §12.
5. **Ordres du dresseur** : coût fixe **1 Lien** (`lien.cout_ordre`). **Pas de mécanique Finish** : la seule dépense à 3 Lien est la capture.

### État d'avancement

- **G0 livré** — détail et mode d'emploi : [14-effets.md](14-effets.md) (moteur d'effets, `regles.json`, F5, scénarios, validateur, bouton Tester).

### Encore ouvertes (design §17, non bloquantes pour G0–G1)

| Sujet | Valeur provisoire (dans `regles.json`) |
|-------|----------------------------------------|
| Dresseur touché −1 Lien / dresseur K.O. | flag, désactivé par défaut |
| Lecture sur l'action ou sur la doctrine | action (type de move, cible, zone) en G3 ; doctrine = somme des Lectures |
| Abri (+5) deux tours de suite | interdit par défaut (`protection_consecutive: false`) |
| Nombre de réactions de ruée au lancement | 3 de base + interposer |
