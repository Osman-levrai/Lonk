# Plan global des modifications (vision & fichiers)

Document pour **voir d’un coup** ce qu’il faut changer pour arriver au jeu visé, et **vérifier qu’on partage la même vision**.  
Plan d’exécution par étapes : [11-vision-roadmap.md](11-vision-roadmap.md).

---

## A. Vision commune — à valider ensemble

Coche mentale : si un point te semble faux, c’est là qu’on recale avant de coder.


| #   | On est d’accord que…                                                                                                    | État Lonk                                                                           |
| --- | ----------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------- |
| V1  | Le **cœur combat** = tour par tour, **planif statique** (séquence par camp), puis **une** résolution priorité → vitesse | ✅ en place                                                                          |
| V2  | Le **dynamique** = variante **test** (ordre de saisie), **même** `resolve_turn` batch — pas un 3ᵉ mode design           | ✅ doc 11                                                                            |
| V3  | **Pas** d’exécution immédiate après chaque choix (style Reverse intent-only)                                            | ✅ hors scope                                                                        |
| V4  | **Switch priorité +6** ; moves −5…+5 ; capture TB +4 ; dépl. +2                                                         | ✅ code + docs                                                                       |
| V5  | **Aléa** = choix **IA** (tells, 80/15/5), **pas** miss / dégâts random à l’exécution                                    | ❌ tells pas encore                                                                  |
| V6  | **Dresseur** commande (Lien, Lecture, ordres) — Il peut aussi frappeer                                                  | ⚠️ menus existent, Lien/Lecture absents                                             |
| V7  | **2 créatures + dresseur** sur terrain ; équipe 6 max, min 1 ; switch banc                                              | ✅                                                                                   |
| V8  | **Zones** avant/milieu/arrière avec mods attaque/défense (×1,2 / inversé camp adverse)                                  | ⚠️ `get_zone_boost` existe mais **toujours actif** — besoin flag `zone_combat_mods` |
| V9  | **Talents** = hooks déclaratifs JSON ; profondeur via combinaisons, pas nouvelles règles par talent                     | ✅ pattern établi                                                                    |
| V10 | **Classes** = contenu **dresseur** (stats, moves, talents), pas un module « classe » séparé au début                    | ✅ `dresseurs.json`                                                                  |
| V11 | **Bestiaire** = connaissance **par adversaire / scénario**, pas écran bestiaire prioritaire                             | ❌ à brancher sur save + scénarios                                                   |
| V12 | **Mécaniques** toutes **on/off** via combat libre (+ futur `scenarios.json`)                                            | ✅ pattern `mecaniques.`*                                                            |
| V13 | **Outil** : créer / dupliquer / lancer des combats **sans recompiler** (Engine + scénarios)                             | ⚠️ JSON oui, scénarios non                                                          |
| V14 | **Ruée, capture puzzle, boss** = après boucle TB + Lien + Lecture jouables                                              | ❌ futur                                                                             |
| V15 | **Intro progressive** contenu joueur = plus tard ; priorité = **jeu exécutable** + outil test                           | ✅ accord doc 11                                                                     |


Si **V1–V4, V7, V9–V10, V12–V13, V15** te vont → on a la même base. Le reste est **ordre de livraison**, pas désaccord de fond.

---



## B. Carte du système (cible)

```mermaid
flowchart TB
  subgraph entree [Entrée joueur / test]
    Home[obj_menu_Home]
    OW[Overworld zones.json]
    Libre[Combat sur mesure]
    Scen[scenarios.json]
  end

  subgraph config [Configuration]
    JSON[datafiles/data]
    Flags[mecaniques on/off]
    Comb[combats.json]
  end

  subgraph combat [Combat TB]
    Plan[PLANNING statique]
    Lect[Lecture optionnelle]
    Res[resolve_turn]
    Ruee[Ruée optionnelle]
    Fin[Victoire / capture / défaite]
  end

  subgraph outil [Lonk Engine]
    Eng[Édition JSON]
    EngSc[Studio scénarios futur]
  end

  Home --> Libre
  Home --> OW
  Scen --> Libre
  Eng --> JSON
  EngSc --> Scen
  Libre --> Flags
  JSON --> Comb
  Comb --> Plan
  OW --> Comb
  Flags --> Plan
  Plan --> Lect
  Lect --> Res
  Res --> Ruee
  Ruee --> Fin
  Res --> Fin
```



**Fil rouge** : tout passe par **données JSON** + **flags** ; le GML ne encode pas du contenu unique non exportable.

---



## C. Ce qu’il faut modifier — par couche

Légende : **🔴 à faire** · **🟡 partiel** · **🟢 OK** · **⚪ option / test**

### C.1 Données (`datafiles/data/`)


| Fichier / nouveau              | Modification                                                                         | Priorité        |
| ------------------------------ | ------------------------------------------------------------------------------------ | --------------- |
| `scenarios.json` **(nouveau)** | Id, nom, équipes, `mecaniques`, `ordre_equipes`, ref `combats.json`, tells, doctrine | P0              |
| `combats.json`                 | Champs boss, tells, poids IA, conditions ruée                                        | P2–P5           |
| `moves.json`                   | `priorite`, futur `cout_priorite_puissance`                                          | P5              |
| `dresseurs.json`               | Ordres dresseur, coûts Lien, archétype IA                                            | P3–P4           |
| `creatures.json`               | Conditions capture puzzle (indices)                                                  | P5              |
| `talents.json`                 | Hooks Lien / Lecture / ruée                                                          | au fil de l’eau |
| `terrain.json`                 | Déjà cases ; lien avec zones 3×2                                                     | P1 audit        |
| Save joueur **(futur)**        | « Pouvoir vu », doctrine, bestiaire par espèce                                       | P4+             |


`data_init()` : charger `scenarios.json` quand le fichier existe.

### C.2 Runtime combat (GML)


| Zone               | Fichiers principaux                                       | Modification                                               | P               |
| ------------------ | --------------------------------------------------------- | ---------------------------------------------------------- | --------------- |
| Planif statique    | `obj_combat`, `scr_combat_utils`                          | Défaut produit ; pas de refonte                            | 🟢              |
| Planif dynamique   | `scr_combat_planning`, UI doc 10                          | Garder preset test uniquement                              | ⚪               |
| Priorités          | `scr_combat_planning`, `scr_combat_resolution`, debug     | Switch +6 fait                                             | 🟢              |
| Zones              | `get_zone_boost`, `scr_combat_resolution`                 | **Garder derrière** `zone_combat_mods` ; doc formules ×1,2 | 🔴 P0           |
| Lien               | **nouveau** `scr_combat_lien.gml` ou section `obj_combat` | 0–3, gains/pertes, switch payant                           | 🔴 P1           |
| Lecture            | **nouveau** `scr_combat_lecture.gml`                      | Pari 1/tour, ± Lien, avant lock planif                     | 🔴 P2           |
| IA tells / aléa    | `scr_combat_ai`                                           | Tell + roll 80/15/5 + anti-série                           | 🔴 P2           |
| IA démo            | `scr_combat_ai` + save                                    | Ouverture une fois par pouvoir                             | 🟡 P2           |
| Ruée               | **nouveau** état controller + QTE                         | Entre resolve et fin tour si hook                          | 🔴 P5           |
| Doctrine           | talents + IA                                              | Désorienté, dégâts ×1,5                                    | 🔴 P4–5         |
| Capture puzzle     | fin combat + Lien 3                                       | Distinct capture TB mid                                    | 🔴 P5           |
| Talents garde-fous | `scr_talents`                                             | 1 proc/hook/tour, chaîne max 2                             | 🟡 quand volume |
| HUD                | `scr_combat_hud`                                          | Lien, tell, lecture, ruée annonce                          | 🔴 P1–P5        |
| Flags              | `scr_combat_libre`                                        | Une clé par mécanique + libellés menu                      | 🔴 continu      |




### C.3 Menus & parcours joueur


| Fichier                     | Modification                                           | P     |
| --------------------------- | ------------------------------------------------------ | ----- |
| `obj_menu_Home`             | Lancer scénario nommé ; distinguer « jeu » vs « labo » | P0    |
| `obj_menu_tb_libre`         | Liste scénarios, import/export, preset statique défaut | P0    |
| `scr_debug_menu`            | `debug_menu_start_*` depuis scénario                   | P0    |
| `obj_combat` menus          | Coût Lien sur switch / ordres ; phase Lecture          | P1–P2 |
| OW `obj_mob_ow` / dresseurs | `combats.json` + flags depuis zone                     | P2+   |




### C.4 Outil (`tools/lonk_engine/`)


| Fichier                                       | Modification                            | P   |
| --------------------------------------------- | --------------------------------------- | --- |
| `core.js`                                     | `DATA_FILES` + NAV : `scenarios.json`   | P0  |
| `inspector.js` / nouveau `scenario-editor.js` | CRUD scénarios, duplication, mécaniques | P0  |
| `combats.json` éditeur                        | Tells, archétype, boss                  | P2  |
| `moves.json`                                  | Afficher coût priorité futur            | P5  |
| Export                                        | Snapshot → JSON scénario pour partage   | P0  |




### C.5 Documentation


| Doc                        | Rôle                                             |
| -------------------------- | ------------------------------------------------ |
| [11](11-vision-roadmap.md) | Étapes & priorités                               |
| **12** (ce fichier)        | Carte modifications + alignement vision          |
| [03](03-combat.md)         | Contrats combat à jour (priorités, zones, Lien…) |
| [02](02-data-json.md)      | Schéma `scenarios.json` quand créé               |
| [08](08-debug-menus.md)    | Preset jeu vs test dynamique                     |


---



```markdown


```

## D. Phases — livrables et fichiers touchés (résumé)



### Phase 0 — Socle (maintenant)

- 🟢 Statique, switch +6, docs 03/09/10/11  
- 🔴 [08-debug-menus](08-debug-menus.md) : paragraphe preset jeu vs dynamique  
- 🔴 Vérifier `combat_libre_appliquer_test_options` → `ordre_equipes: statique` par défaut « jeu »

**Fichiers** : `scr_combat_libre.gml`, `docs/08-debug-menus.md`

---



### Phase 1 — Combat fiable (P0)

**Objectif** : TB statique prévisible ; zones activables.


| Livrable                                                            | Fichiers                                                    |
| ------------------------------------------------------------------- | ----------------------------------------------------------- |
| Flag `zone_combat_mods`                                             | `scr_combat_libre.gml`, menu tb_libre                       |
| `if combat_test_mecanique_active("zone_combat_mods")` autour boosts | `scr_combat_resolution.gml` (`get_zone_boost` ou appelants) |
| UI / F8 mentionnent zone                                            | `scr_combat_debug.gml`, `scr_combat_hud.gml`                |
| Checklist 10 combats                                                | `docs/03-combat.md`                                         |


**Note audit** : `get_zone_boost` applique déjà ×1,2 / ×0,8 selon cases — il faut **documenter la correspondance** avant/arrière/milieu ↔ indices 0–5 grille, et **désactiver** quand flag off (boosts neutres 1.0).

---



### Phase 2 — Scénarios & outil (P0 parallèle)

**Objectif** : tests illimités sans GML.


| Livrable                                   | Fichiers                                                |
| ------------------------------------------ | ------------------------------------------------------- |
| Schéma + exemples `scenarios.json`         | `datafiles/data/scenarios.json`, `docs/02-data-json.md` |
| `data_init` load                           | `scr_creatures_data.gml` ou `scr_overworld_data`        |
| Appliquer scénario → `global.combat_libre` | `scr_combat_libre.gml`                                  |
| UI liste + charger                         | `obj_menu_tb_libre`, `scr_debug_menu.gml`               |
| Engine studio                              | `core.js`, `scenario-editor.js`, `index.html`           |


---



### Phase 3 — Lien dresseur (P1)


| Livrable                        | Fichiers                              |
| ------------------------------- | ------------------------------------- |
| État Lien sur combat / dresseur | `obj_combat` Create, nouveau script   |
| Switch coûte 1 (gratuit KO)     | `confirmer_action`, switch logic      |
| 1 ordre dresseur                | menu + action type `ordre_dresseur` ? |
| Jauge HUD                       | `scr_combat_hud.gml`, `Draw_64`       |
| Flag `lien`                     | `scr_combat_libre.gml`                |


---



### Phase 4 — Compréhension (P2)


| Livrable                            | Fichiers                            |
| ----------------------------------- | ----------------------------------- |
| Struct tell sur combat / IA         | `combats.json`, `scr_combat_ai.gml` |
| `tells_ia`, `ia_demonstration`      | `scr_combat_libre`, IA              |
| Phase Lecture avant fin planif camp | `obj_turnBasedController`, UI       |
| `lecture`, `doctrine`               | scripts dédiés + hooks talents      |


---



### Phase 5 — Signature (P3+)


| Bloc                      | Fichiers clés                                     |
| ------------------------- | ------------------------------------------------- |
| Ruée                      | `obj_turnBasedController` nouvel état, input, VFX |
| Capture puzzle            | fin combat flow, `scr_combat_ai` / OW             |
| Boss                      | `combats.json` + hooks                            |
| Coût priorité → puissance | `moves.json`, formule dégâts                      |


---



## E. Ce qu’on ne modifie pas (volontairement)

- Supprimer planif statique ou dynamique test  
- Fork « mode simultané » séparé  
- Exécution action par action en milieu de planif  
- Réécrire talents en code dur par espèce  
- Intro cinématique / tutoriel OW avant socle combat + scénarios

---



## F. Risques d’écart de vision (à trancher tôt)


| Sujet                   | Option A (doc actuel)           | Option B (à confirmer si tu veux)                                      |
| ----------------------- | ------------------------------- | ---------------------------------------------------------------------- |
| Déplacement priorité    | +2 fixe code                    | +1 design tableau — **aligner données ou code**                        |
| Capture mid-fight       | Garde TB sauvage +4             | Remplacer par fin combat seulement                                     |
| Panneau priorité doc 10 | Surtout mode dynamique          | Étendre au **statique** (même infos moves)                             |
| Zones                   | Grille 6 cases `get_zone_boost` | Modèle 3 zones abstrait avant/milieu/arrière — **mapping à clarifier** |
| PvP                     | Même règles, flag existant      | Inchangé                                                               |


---



## G. Ordre de travail recommandé (une ligne)

> Remplacé par [13-lonk-studio-plan.md §12](13-lonk-studio-plan.md) : G0 fondations → G1 Lien → G2 IA lisible → G3 Lecture → G4 ruées → G5 capture → G6 compréhension. Ancien ordre conservé ci-dessous pour l'historique.

```
Phase 1 zones+flag ∥ Phase 2 scenarios.json+engine
    → Phase 3 Lien
        → Phase 4 tells+Lecture+IA
            → Phase 5 ruée / capture puzzle / boss
```

**Prochaine PR logique** : **Phase 1 + 2** en parallèle (combat correct + usine de tests).

---



## H. Liens

- Exécution détaillée : [11-vision-roadmap.md](11-vision-roadmap.md) §6  
- Contrat mécaniques : [11](11-vision-roadmap.md) §5  
- Index docs : [README.md](README.md)

