# 14 — Moteur d'effets, règles, rechargement et scénarios (G0)

Fondations de l'étape **G0** du plan [13-lonk-studio-plan.md](13-lonk-studio-plan.md) §12 : de quoi créer un talent ou un effet de move **sans écrire de GML**, régler les chiffres du jeu dans un fichier, recharger sans recompiler, et lancer un combat de test précis depuis l'outil.

| Morceau | Fichier(s) |
|---------|-----------|
| Moteur d'effets | `scripts/scr_effects/scr_effects.gml` |
| Catalogue (conditions, cibles, actions, hooks) | `datafiles/data/effects_registry.json` |
| Règles chiffrées | `datafiles/data/regles.json` + `regle_get()` (`scr_creatures_data`) |
| Rechargement F5, toast, validation | `data_reload()`, `data_toast()`, `data_validate()` (`scr_creatures_data`) |
| Scénarios de test | `datafiles/data/scenarios.json` + `scripts/scr_scenarios/scr_scenarios.gml` |
| Outil | `tools/lonk_engine/effect-builder.js`, `validator.js`, groupe **Labo** de la nav |

---

## 1. Format d'un effet

Un effet est une entrée du tableau `effets` d'un **talent** (`talents.json`) ou d'un **move** (`moves.json`) :

```json
{
  "hook": "ON_DAMAGE_TAKEN",
  "conditions": [{ "type": "chance", "pct": 30 }],
  "cibles": "attaquant",
  "actions": [{ "type": "appliquer_statut", "statut": "brulure", "tours": 2 }],
  "limites": { "par_tour": 1 },
  "feedback": { "popup": { "fr": "Riposte !", "eng": "Riposte!", "jap": "" } }
}
```

Lecture : *quand* le porteur va subir des dégâts, *si* 30 % de chance, *alors* l'attaquant reçoit Brûlure 2 tours, une fois par tour, avec un message.

- **Détection** : une entrée est au nouveau format si elle a un tableau `actions`. Sinon c'est l'ancien format (`"action": "boost_stat"`, …) traité comme avant par `__talent_appliquer_effet`. Les deux formats cohabitent dans le même tableau.
- **Porteur** (`owner`) : la créature qui a le talent, ou le **lanceur** du move.
- **Ordre d'exécution** (`effects_run_entry`) : chaîne max → conditions (toutes vraies) → limites → résolution des cibles → actions dans l'ordre → message.
- **Condition inversée** : `"non": true` sur une condition.

### Exemples livrés

- `talents.json` → `exemple_riposte`, `exemple_achevement` (non attribués à une créature ; utilisés par les scénarios `test_riposte`, `test_achevement` via `etat_initial[].talent`).

---

## 2. Hooks

Hooks existants + nouveaux (ajoutés **en fin** d'`enum COMBAT_HOOK`, `macros.gml`) :

| Hook | Émis où | Porteur filtré sur | Contexte |
|------|---------|--------------------|----------|
| `ON_TURN_START` | début de tour | `ctx.acteur` | — |
| `ON_TURN_END` (nouveau) | `effects_fin_de_tour()` après `combat_statuts_fin_tour()` (controller Step) | `ctx.acteur` | `tour` |
| `BEFORE_ATTACK` | avant résolution d'une capacité, puis `effects_run_move` après la redirection | `ctx.acteur` | `move`, `cibles`, `annule` |
| `ON_DAMAGE_DEALT` (nouveau) | par cible, avant `ON_DAMAGE_TAKEN` | `ctx.acteur` (attaquant) | `cible`, `move`, **`damage` modifiable** |
| `ON_DAMAGE_TAKEN` | par cible | `ctx.cible` | `attaquant`, `move`, **`damage` modifiable** |
| `ON_HIT_DEALT` (nouveau) | par cible, après application des dégâts | `ctx.acteur` | `cible`, `move`, `damage` |
| `ON_KO_DEALT` (nouveau) | par cible mise K.O., après `notify_death_hooks` | `ctx.acteur` | `cible`, `dead`, `move` |
| `AFTER_ATTACK` (nouveau) | fin de capacité (offensive ou non offensive) | `ctx.acteur` | `move`, `cibles` |
| `ON_SWITCH`, `ON_DEATH`, `ON_DEATH_FRIEND(_AND_PRESENT)`, `ON_STAT_QUERY`, terrain… | inchangés | | |
| `ON_BOOST` | `apply_combat_boost`, avant d'écrire le palier, sur la créature qui le reçoit | `ctx.receveur` | `delta` modifiable, `stat`, `source`, `raison` |
| `ON_MOVE` | `update_actor_case`, quand la case change vraiment | `ctx.acteur` | `avant`, `apres`, `delta` |

Les **effets de move** sont exécutés par `effects_run_move(move, hook, ctx, lanceur)` sur `BEFORE_ATTACK` (après taunt, redirection et reprise de volée), `ON_DAMAGE_DEALT`, `ON_HIT_DEALT`, `ON_KO_DEALT` et `AFTER_ATTACK`. Si une action pose `ctx.annule`, la capacité s'arrête là. `move_create` copie `effets` sur l'instance (`move.effets`). Le coup joué est retenu sur `dernier_move_id`.

---

## 3. Catalogue

Le **registre** `effects_registry.json` décrit chaque élément (libellé, phrase, paramètres, `requis`, `ref` vers un JSON). L'outil construit ses menus à partir de lui ; le jeu l'utilise pour la validation. **Ajouter une condition ou une action** = une entrée dans le registre + un `case` dans `scr_effects.gml` (`__effects_condition_eval` ou `effects_apply_action`).

### Rôles (`qui` dans les conditions, et cibles uniques)

`owner` (porteur), `attaquant`, `cible`, `mort`, `entrant`.

### Cibles

`owner`, `attaquant`, `cible`, `cibles_du_move`, `mort`, `entrant`, `allies`, `allies_sauf_owner`, `ennemis`, `tous`, `dresseur_allie`, `dresseur_ennemi`, `en_face` (vivant de l'autre camp, même ligne : haut, dresseur ou bas).

### Conditions

| type | paramètres |
|------|-----------|
| `chance` | `pct` |
| `hp_sous` / `hp_dessus` | `qui`, `pct` |
| `a_statut` | `qui`, `statut` |
| `dans_zone` | `qui`, `zone` = `avant` / `milieu` / `arriere` / `adverse` (joueur : case 2/1/0 ; ennemi : 3/4/5) |
| `dans_terrain` | `qui`, `terrain` |
| `est_type` | `qui`, `type_creature` |
| `move_type` / `move_categorie` / `move_id` | `type_move` / `categorie` / `move` |
| `priorite_min` / `priorite_max` | `valeur` |
| `boost_min` | `qui`, `stat`, `valeur` |
| `meme_camp` | `qui` |
| `tour_min` | `valeur` (compteur `global.effects_tour`, 1 au début du combat) |
| `mecanique_active` | `mecanique` (flags du combat libre) |
| `coup_precedent` | aucun — vrai si `dernier_move_id` est déjà ce coup |

### Actions

| type | effet | paramètres |
|------|-------|-----------|
| `boost_stat` | paliers via `apply_combat_boost` (±6) | `stat`, `valeur` |
| `appliquer_statut` / `retirer_statut` | `combat_statut_apply` / `combat_statut_remove` | `statut`, `tours` |
| `soin_pct` / `degats_pct_pv` | % PV max (K.O. → `notify_death_hooks`) | `pct` |
| `multiplicateur_degats` / `reduction_degats` | `ctx.damage ×= valeur` (hooks avec `damage`) | `valeur` |
| `multiplicateur_stat` | `ctx.value ×=` si `ctx.stat_name == stat` (`ON_STAT_QUERY`) | `stat`, `valeur` |
| `poser_terrain` | `combat_terrain_placer_direct` sous le porteur | `terrain`, `w`, `h`, `tours` |
| `popup` | message au-dessus du porteur | `texte` |
| `multiplier_boost` | `ctx.delta ×= valeur` puis arrondi, sur `ON_BOOST` | `valeur`, `signe` (`positif` / `negatif` / `tous`), `stat` (`toutes` ou une stat) |
| `soin_sur_degats` | soigne le porteur de `ceil(dégâts × pct / 100)` sur `ON_DAMAGE_DEALT` | `pct` |
| `annuler_coup` | pose `ctx.annule` (lu après `BEFORE_ATTACK`) | — |
| `voler_boost` | transfère tout le palier positif d'une stat, avant les dégâts si le hook est `BEFORE_ATTACK` | `stat` = `plus_haut` (ordre attaque, défense, attaque spéciale, défense spéciale, vitesse) ou une stat |
| `retirer_malus` | remet à 0 les paliers négatifs, sans passer par `ON_BOOST` | — |
| `retirer_tous_statuts` | `combat_statut_clear_all` | — |
| `meme_deplacement` | applique `ctx.delta` si la case d'arrivée est libre et entre 0 et 5 | — |

Un statut peut aussi porter `annule_degats: true` (les dégâts d'un coup et le poison de fin de tour tombent à 0) ou `contre: true` avec `contre_pct` (renvoie cette part des dégâts reçus ; le renvoi passe par `ON_DAMAGE_DEALT`, et un contre n'en déclenche pas un autre). Sans liste de catégories, ce statut renvoie tout, comme avant. `tours: -1` dure jusqu'à la fin du combat.

Un coup peut porter la propriété `contre` : `{ "pct": 1, "tours": 1, "categories": ["PHYSIQUE", "SPECIAL"] }`. À la résolution, `combat_move_poser_contre` pose le statut Contre sur le lanceur avec cette part et ces catégories. `priorite` du coup le fait passer avant les attaques du tour : les coups physiques ou spéciaux reçus ensuite sont renvoyés. Une liste vide ne renvoie rien. L'engine (fiche Attaque, section Contre) coche la part, les tours, et physique / spécial / les deux. Exemple : `parade`.

Un coup peut porter `forcage` : `{ "sens": "push", "blocs": 1 }`. `push` éloigne la cible du lanceur, `pull` la rapproche, d'autant de cases, en s'arrêtant au bord (0–5) ou sur une case occupée de la même ligne. L'engine (section Forçage) choisit le sens et le nombre. Exemple : `bousculade`.

Les actions marquées `"contexte": true` dans le registre agissent sur la valeur en cours ou sur le porteur, pas sur les cibles.

### Limites

- `par_tour`, `par_combat` : compteurs par (porteur, entrée), remis à zéro par `effects_combat_reset()` (controller Create).
- `chaine_max` : profondeur d'effets imbriqués (un effet qui en déclenche un autre). Défaut `regles.json` → `talents.chaine_max` (2).

Les déclenchements et blocages sont tracés dans le debug combat (F8, catégorie talent).

---

## 4. Règles (`regles.json`)

Toutes les valeurs du design (Lien, Lecture, ruées, priorités) vivent ici. Lecture en GML : `regle_get("lien.depart", 1)` (chemin pointé + défaut si absent).

Déjà branché : `priorites_actions.switch` (6), `.capture` (4), `.deplacement` (2) dans `combat_action_priority_from_type_data`, `combat_action_apply_priority_speed` et le debug ; `equipe.max` (6) pour les scénarios. Le reste (Lien, Lecture, ruée) est préparé pour G1–G4.

Décisions figées : **ordre du dresseur = 1 Lien** (`lien.cout_ordre`), **pas de Finish**, capture = 3.
Coûts appliqués en jeu (`cout_attaque`, `cout_deplacement`, `cout_read`, `regen_par_tour`, `lecture.points_potentiels`) : voir [15-points-action-read.md](15-points-action-read.md). Aujourd'hui un ordre du dresseur est une capacité et paie `cout_attaque` (= 1).

La formule de dégâts (`formule.expr`, `formule.diviseur`, `formule.stab`, `formule.multi_decay`) est dans le même fichier. Voir [16-formule.md](16-formule.md).

---

## 5. Rechargement sans recompiler (F5)

- **Sandbox désactivé** sur mac / windows / linux (`options/*/options_*.yy`, `option_*_disable_sandbox: true`). À réactiver pour une build publique si besoin.
- `data_source_dir()` : si le jeu est lancé depuis l'IDE (`GM_build_type == "run"`) et que `<projet>/datafiles/data/moves.json` existe, **toutes les données sont lues dans le dossier du projet** (là où l'engine écrit). Sinon : fichiers inclus (build).
- `data_init()` est gardé par `global.data_loaded` ; `data_reload()` le remet à `false` puis recharge et revalide.
- **F5** au hub (`obj_menu_Home`) et en combat (`obj_turnBasedController`) → `data_reload()` + toast. Les instances déjà créées gardent leurs valeurs : relancer le combat (F6 pour un scénario) pour tout appliquer. Les règles (`regle_get`) sont prises en compte immédiatement.

---

## 6. Validation

- **Jeu** : `data_validate()` à chaque chargement → `global.data_validation` (tableau de messages) + sortie `[VALIDATION] …`. Le hub affiche le nombre de problèmes. Vérifie : moves / talents des créatures, créatures des dresseurs et des scénarios, effets DSL (hook, cibles, types, paramètres requis, références `status.json` / `terrain.json` / `moves.json`).
- **Outil** : Labo → **Validateur** (`validator.js`), mêmes règles + combats, `etat_initial`, taille d'équipe. Clic sur une ligne → ouvre l'entrée.

---

## 7. Scénarios de test (`scenarios.json`)

Un scénario = un combat libre figé, reproductible :

```json
"test_achevement": {
  "nom": { "fr": "Talent DSL : Achèvement" },
  "objectif": { "fr": "Ce qu'on vérifie" },
  "joueur": { "dresseur": "dresseur_test", "equipe": ["lockpin", "zouglou"] },
  "ennemi": { "dresseur": "hades", "equipe": ["pegase", "octolus"] },
  "mode": "p1_ia", "ia_type": "aleatoire", "ordre_equipes": "statique",
  "graine": 3,
  "debug_combat": true,
  "mecaniques": { "terrain": false },
  "etat_initial": [
    { "camp": "joueur", "slot": 0, "talent": "exemple_achevement" },
    { "camp": "ennemi", "slot": 0, "hp_pct": 40, "statuts": [{ "id": "brulure", "tours": 3 }], "boosts": { "vitesse": -1 } }
  ]
}
```

- `graine` ≥ 0 → `random_set_seed` (mêmes jets à chaque lancement) ; `-1` → `randomize()`.
- `mecaniques` : surcharge des flags du combat libre (absent = défaut).
- `etat_initial[]` : `camp`, `slot` (index dans l'équipe, banc compris, ou `"dresseur"`), `talent` (remplace le talent), `hp_pct`, `statuts`, `boosts` (paliers −6…6).

### Lancer

| Depuis | Comment |
|--------|---------|
| Hub | « Scénarios de test (scenarios.json) » → liste → Entrée |
| Combat | **F6** relance le dernier scénario (après F5 si les données ont changé) |
| Engine | Labo → Scénarios → **▶ Tester dans le jeu** : sauvegarde, écrit `datafiles/_launch.json` ; le jeu (lancé depuis GameMaker) le détecte en ~0,5 s au hub ou en combat, recharge les données et lance |

Flux GML : `scenario_lancer(id)` remplit `global.combat_libre` puis `debug_menu_start_combat_libre()` et pose `global.scenario_pending` ; le controller (Create) appelle `scenario_appliquer_au_combat()` (graine + état initial) juste avant la première planification.

---

## 8. Outil (Lonk Engine)

- **Talents** : section « Effets déclaratifs » = anciens effets (haut) + **Effets avancés** (constructeur QUAND / CONDITIONS / CIBLES / ACTIONS / LIMITES / MESSAGE, phrase lisible en direct, problèmes en rouge).
- **Attaques** : section « Effets avancés (langage d'effets) », porteur = lanceur, hook par défaut `ON_HIT_DEALT`.
- **Labo** : Scénarios de test (formulaire + bouton Tester), Validateur, Règles et Registre d'effets (édition JSON directe).

---

## 9. Ajouter un talent

Un talent se rédige dans `talents.json`, et l'engine (Combat → Talents → Effets avancés) doit pouvoir le régler. S'il manque un moment ou un geste, on les ajoute ici : une ligne dans `effects_registry.json`, un `case` dans `scr_effects.gml` (ou un hook en fin de `COMBAT_HOOK` + `talent_hook_from_string`). Le constructeur les affiche tout seul.

Un script GML à part reste l'exception, quand le geste ne tient pas dans une action. Dans ce cas l'action du registre appelle ce script, pour que l'engine puisse encore l'attacher, changer ses chiffres, et le limiter.

`beni_des_dieux` (« Béni des Dieux ») est l'exemple : à chaque palier **positif** reçu, `ON_BOOST` multiplie `delta` par 2 (`signe: positif`, `stat: toutes`). Un +1 devient +2, puis le plafond ±6 s'applique. Un malus n'est pas doublé. Pour doubler aussi les malus, passer `signe` à `tous` dans l'engine. Pour une seule stat, choisir `attaque`, `defense`, `attaque_spe`, `defense_spe` ou `vitesse`. Ange porte ce talent.

La fiche des cinq créatures utilise les mêmes gestes. Les noms de coups absents de la feuille ont été choisis : Larcin, Festin clos, Maléfice, Bénédiction, Sceau céleste, Étau, Purge, Sève, Riposte, Invocation lunaire, Aiguille. Les talents sans nom sont Gourmandise, Double attaque et Hémophage. Vaudou et Béni des Dieux gardent le nom écrit.

| Créature | Talent | Coups |
|----------|--------|-------|
| `gourmandise` | `gourmandise` — `soin_sur_degats` 30 % | `larcin`, `festin_clos`, `malefice` |
| `ange` | `beni_des_dieux` | `benediction`, `sceau_celeste` |
| `kraken` | `double_attaque` — attaque ×2 | `etau`, `purge` |
| `vampire_sylvain` | `hemophage` — 50 % des dégâts, contres compris | `seve`, `riposte` |
| `poupee_vaudou` | `vaudou` — `ON_MOVE` + `meme_deplacement`, `chaine_max` 1 | `invocation_lunaire`, `aiguille` |

Choix de lecture, parce que la feuille ne les chiffre pas : PP 3, sprite `spr_sandbag_idle_sd`, capture 0,3. Hémophage soigne 50 %, comme Griffe vampirique. Contre renvoie 100 % (`contre_pct`) pendant 3 tours. Ensorcelé et Jouvence durent 3 tours. Bénédiction (×1,3 via `stat_mods`, pas un palier) dure tout le combat. Festin clos est un abri : priorité +5, portée `soi` (sans visée), Intouchable jusqu'à la fin du tour, et il échoue si le coup précédent est le même. Larcin vole le palier positif le plus haut ; l'engine peut épingler la stat. La ligne Spectre de Purge était vide : le coup est physique, il inflige 20 et retire malus et statuts. La portée `solo` vise n'importe quel vivant sauf soi. Invocation lunaire a la portée `all` pour partir sans visée. Provoc tellurique (portée `soi`) pose Provocation sur l'utilisateur : chaque attaque physique ou spéciale du camp adverse le cible. Brise des sables est une capacité `TERRAIN` et pose Désert en 3×3 pendant 3 tours. Invocation lunaire pose `Belialuin` en 2×2 pendant 3 tours : +15 % de dégâts si l'attaquant Ténèbres ou Arcane est sur la zone, et les immunités (types et Intouchable) y sont annulées. Les autres zones de la feuille sont dans `terrain.json → regles` — [02-data-json.md](02-data-json.md).

## 10. Prochaines étapes

- **G1 Lien** : lire `regles.json → lien`, actions `lien_gain` / `lien_perte` à ajouter au registre.
- **T1** : migrer les talents codés en dur (`roi_des_dieux`, `contagion`, `sang_ancien`, `environnement_marin`, `maitrise_type`) vers ce format, avec un scénario + graine de non-régression par talent.
