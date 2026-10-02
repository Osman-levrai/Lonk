# Vision produit & plan d’exécution (jeu jouable)

Carte de travail pour livrer un **jeu exécutable** : mécaniques ajoutées **une par une**, chacune **activable / désactivable**, avec un **outil de test et de contenu** en parallèle.

Références : [03-combat](03-combat.md), [09 ordre dynamique](09-combat-ordre-dynamique.md), [10 UI planif.](10-combat-planning-ui.md), [08 menus debug](08-debug-menus.md), [07 Lonk Engine](07-engine.md).  
**Plan global fichiers & alignement vision** : [12-plan-global-modifications.md](12-plan-global-modifications.md).

**Décision produit (figée)** : **planification statique** (mode A) = chemin principal du jeu. Le mode dynamique reste un **preset de test** optionnel dans combat libre, pas une branche de design séparée.

---

## 1. North star

| Pilier | Traduction technique |
|--------|----------------------|
| **Lisible** | UI combat, F8, panneau ordre / priorité, tells visibles quand le système existe |
| **Intelligent** | IA + tells + Lecture (futur) ; **aléa sur le choix ennemi** (80/15/5), **pas** sur l’exécution des coups (pas de miss / dégâts random) |
| **Spectaculaire** | VFX combat, ruées (futur), replay (futur) |

**Cible terrain** : 2 créatures + dresseur par camp, 3 zones (avant / milieu / arrière).

---

## 2. Tour de jeu : statique = modèle cible

### 2.1 Ce que fait le mode statique (jeu)

1. Camp humain : chaque combattant du camp choisit **dans l’ordre de la séquence terrain** (`init_sequence` → `sequence[]`).
2. Camp adverse : idem (IA ou P2).
3. Quand toutes les intentions sont enregistrées → **`resolve_turn` une seule fois** : tri **priorité**, puis **vitesse**, puis exécution séquentielle.

C’est l’équivalent fonctionnel du design « choix puis résolution commune » : la planification est **séquentielle par camp**, la **résolution est unique et partagée** pour tout le monde.

### 2.2 Mode dynamique (test uniquement)

- **Planification** : file globale par vitesse (qui choisit en premier).
- **Résolution** : **identique** — toujours `resolve_turn` en fin de cycle, pas d’exécution immédiate après chaque choix (**hors scope**, ne pas implémenter).

Le dynamique ne remplace pas le modèle §2.1 : il sert à **tester** ordre de saisie, report priorité→vitesse, UI doc 10.

---

## 3. Priorités d’actions (figées runtime)

Les **moves** restent en **−5…+5** dans `moves.json`. Les **types d’action** ont des priorités fixes à la résolution :

| Action | Priorité | Notes |
|--------|----------|--------|
| **Switch** | **+6** | Au-dessus de tout move standard |
| Capture (TB sauvage) | +4 | Mid-combat sauvage actuel |
| Déplacement | +2 | |
| Capacité | `move.priorite` + triggers | |

Source unique : `combat_action_priority_from_type_data` + `combat_action_apply_priority_speed` (`scr_combat_planning`, `scr_combat_resolution`). UI : doc 10.

Capture « fin de combat, Lien 3 » = mécanique **future** (`capture_puzzle`), distincte de la capture TB.

---

## 4. Inventaire Lonk (état actuel)

### 4.1 Déjà jouable

| Domaine | État |
|---------|------|
| Grille, 2 créatures + dresseur, menus TB | ✅ |
| Moves, types, talents, hooks, statuts, terrain, triggers | ✅ |
| Planif **statique** + resolve batch | ✅ |
| Planif dynamique + flags test | ✅ (optionnel) |
| Combat libre, F8, Lonk Engine JSON | ✅ |
| `dresseurs.json` | ✅ profils, équipes, stats — **base des « classes »** (talents / moves signature / répartition stats) sans système classe séparé |
| Capture TB sauvage | ✅ |

### 4.2 À construire (design complet)

| Domaine | Flag / données prévus |
|---------|------------------------|
| Mods zone ×1,2 attaque/défense | `zone_combat_mods` |
| Coût priorité → puissance move | `priorite_cout_puissance` |
| Lien dresseur | `lien` |
| Lecture | `lecture` |
| Tells + tirage IA | `tells_ia`, `ia_demonstration` |
| Ruée | `ruee` |
| Doctrine / Désorienté | `doctrine` |
| Capture puzzle | `capture_puzzle` |
| Boss règles | `combats.json` / scénarios |

**Bestiaire évolutif** : pas un menu isolé en priorité — **progression par adversaire / scénario** (ce que représente l’ennemi, tells appris, doctrine). Intégré au flux scénarios + save joueur plus tard.

**Ex-aequo** : partiel (`ORDRE_EGALITE` en dynamique) ; à stabiliser si besoin en statique.

---

## 5. Registre des mécaniques (contrat dev)

Pour chaque nouvelle brique :

1. Clé `global.combat_libre.test.mecaniques.<id>` + `combat_test_mecanique_active`.
2. Garde unique dans le code métier (pas de `if` éparpillés).
3. JSON dédié si besoin + `data_init`.
4. Case menu combat libre (étape 4).
5. Doc (`03` ou `NN-…`) + entrée AGENTS.md.
6. Test : `*_run_self_tests()` ou scénario reproductible.

```mermaid
flowchart LR
  JSON[datafiles JSON]
  Libre[combat_libre.test]
  Scen[scenarios.json]
  Reg[mecaniques flags]
  Plan[planif statique]
  Res[resolve_turn]
  JSON --> Reg
  Libre --> Reg
  Scen --> Libre
  Reg --> Plan
  Reg --> Res
```

---

## 6. Plan pour faire le jeu (exécutable, ordre de livraison)

> **Ordre de référence à jour** : [13-lonk-studio-plan.md §12](13-lonk-studio-plan.md) (boucle de lecture d'abord : G0 fondations → G1 Lien → G2 IA lisible → G3 Lecture → G4 ruées → G5 capture → G6 compréhension). Les étapes ci-dessous restent valables comme contenu, mais leur ordre est remplacé par celui du doc 13.

Objectif : à chaque étape, **Home → combat (ou OW) → combat jouable** avec les systèmes précédents intacts.

### Étape 0 — Socle (fait / maintenance)

- [x] Statique par défaut (preset Pokémon / custom `ordre_equipes: statique`).
- [x] Priorités actions (switch **+6**).
- [ ] Documenter preset **jeu** vs **test dynamique** dans [08-debug-menus](08-debug-menus.md) (1 paragraphe).

### Étape 1 — Boucle combat fiable (P0)

**But** : une partie TB statique sans surprise inexplicable.

| Tâche | Livrable |
|-------|----------|
| Audit zones | Modificateurs avant/milieu/arrière appliqués aux dégâts / défense si `zone_combat_mods` on |
| Flag `zone_combat_mods` | off par défaut custom, on dans preset « jeu complet » futur |
| Stabiliser resolve | Switch +6 visible F8 / HUD ; checklist doc 03 |
| Scénarios | Schéma `scenarios.json` + chargement 1 clic combat libre |

**Critère done** : 10 combats manuels types (tableur design) passent sans bug ordre / zone.

### Étape 2 — Outil contenu & test illimité (P0, parallèle)

| Tâche | Livrable |
|-------|----------|
| B1 Engine | Éditeur `scenarios.json` (équipes, flags, `combats.json` id optionnel) |
| B3 Menu | Liste scénarios dans `obj_menu_tb_libre` |
| B2 | Export / import JSON scénario ↔ `global.combat_libre` |
| Fiche | `scr_data_fiche` : priorité move, talent, dresseur |

**Critère done** : créer un nouveau combat test sans toucher au GML.

### Étape 3 — Dresseur & Lien (P1)

| Tâche | Livrable |
|-------|----------|
| Ressource Lien 0–3, reset début combat | `lien` flag |
| Coût switch = 1 (gratuit si KO) | branche `confirmer_action` / switch |
| UI jauge Lien | HUD combat |
| 1 ordre dresseur simple | move ou action dédiée, coût 1 (`regles.json` → `lien.cout_ordre`) |

**Critère done** : combat libre avec Lien on, switch payant, ordre consomme Lien.

### Étape 4 — Compréhension ennemi (P2)

| Tâche | Livrable |
|-------|----------|
| Tell struct (sprite/son/texte) | données ennemi ou `combats.json` |
| `tells_ia` + tirage 80/15/5 + anti-série | `scr_combat_ai` |
| `lecture` : pari 1/tour, ± Lien | UI avant validation tour |
| Désorienté / doctrine | `doctrine` flag, après N lectures réussies |

**Critère done** : joueur voit un tell, peut parier, IA pas 100 % prévisible mais explicable au récap.

### Étape 5 — Signature (P3+)

| Bloc | Contenu minimal vertical |
|------|---------------------------|
| Ruée | 1 pattern, 3 réactions, 1 hook, flag `ruee` |
| Capture puzzle | condition + Lien 3, flag `capture_puzzle` |
| Boss | 1 entrée `combats.json` avec règle scriptée ou talent boss |
| `priorite_cout_puissance` | champ move + appliqué en calcul dégâts |

Intro progressive joueur (**§14 design**) : **hors scope** de ce plan — contenu scénarios / OW plus tard.

---

## 7. Matrice mécaniques (référence)

| # | Mécanique | Flag | Phase |
|---|-----------|------|-------|
| A | Zones ×1,2 | `zone_combat_mods` | 1 |
| B | Priorité + vitesse | (core) + `priorite_report_vitesse` (test dyn.) | 0 |
| C | Coût prio → puissance | `priorite_cout_puissance` | 5 |
| D | Lien | `lien` | 3 |
| E | Lecture | `lecture` | 4 |
| F | Tells / aléa choix IA | `tells_ia`, `ia_demonstration` | 4 |
| G | Ruée | `ruee` | 5 |
| H | Doctrine | `doctrine` | 4–5 |
| I | Capture puzzle | `capture_puzzle` | 5 |
| J | Boss | données combat | 5 |

**Retiré du plan** : `planif_simultanee` (redondant avec statique + resolve batch), exécution immédiate post-choix.

---

## 8. IA & aléa

1. Couche actuelle : `scr_combat_ai` (styles, difficulté).
2. Tell écrit avant commit IA → UI Lecture.
3. Si `tells_ia` : `ia_roll_fidelite()` 80/15/5 + anti-série sur **quel move l’IA choisit**.
4. Si `ia_demonstration` : ouverture pédagogique une fois par pouvoir (save « déjà vu »).

---

## 9. Talents & hooks

Rester sur `talents.json` + `COMBAT_HOOK`. Quand la combinatoire grossit :

- 1 proc / hook / tour / acteur
- chaîne max 2 niveaux
- `counter_hint` pour bestiaire / scénario

---

## 10. Tests

| Niveau | Outil |
|--------|--------|
| Unitaire | `combat_planning_ui_run_self_tests()`, futurs tests Lien / IA |
| Scénario | `scenarios.json` + combat libre |
| Manuel | checklists 03, 09, 10 |
| Batch | B6 (plus tard) : N combats CSV |

Critères design §16 (défaite inexplicable, Lecture inutilisée, etc.) s’appliquent **quand** les systèmes existent.

---

## 11. Décisions ouvertes (rappel)

| # | Sujet | Note |
|---|--------|------|
| 1 | Dresseur touché / K.O. | Proto : touché −1 Lien |
| 2 | Capture mid vs fin | TB actuel = mid ; puzzle = fin + Lien |
| 3–9 | Talents, ruée, PvP, plateforme | Voir design §17 ; pas bloquant étapes 1–2 |

**Switch priorité** : **+6** (figé).

---

## 12. Prochaines actions (immédiat)

1. **Étape 1** : audit `zone_combat_mods` + flag + doc `03-combat`.
2. **Étape 2** : spec + fichier `datafiles/data/scenarios.json` + load dans combat libre.
3. **Engine** : onglet scénarios (B1).
4. Garder **ordre_equipes statique** comme défaut preset « jeu » dans combat libre (vérifier `combat_libre_appliquer_test_options`).

---

## 13. Liens code

| Sujet | Fichier |
|-------|---------|
| Flags | `scr_combat_libre.gml` |
| Planif statique | `obj_combat` `init_sequence`, `confirmer_action` |
| Planif dynamique (test) | `scr_combat_planning.gml` |
| Priorités | `scr_combat_resolution.gml`, `scr_combat_planning.gml` |
| Menu test | `obj_menu_tb_libre`, `scr_debug_menu.gml` |
| Engine | `tools/lonk_engine/core.js` |
