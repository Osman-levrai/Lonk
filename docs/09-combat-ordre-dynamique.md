# Ordre d'exécution (statique vs dynamique)

Référence pour la **planification** et la **résolution** des actions en combat tour par tour.

> **Maintenir ce fichier** si tu touches à `scr_combat_planning`, `resolve_turn`, `ORDRE_EGALITE`, `global.combat_ordre_dynamique`, `init_sequence` ou le HUD Ordre.

## Activation

| Source | Effet |
|--------|--------|
| Menu **Combat sur mesure** → Gameplay → **Ordre dynamique** | `ordre_equipes = "dynamique"` |
| Preset **Dyn. vitesse** | `ordre_equipes` dynamique + mécanique `priorite_report_vitesse` activée par défaut |
| `combat_libre_appliquer_test_options()` | `global.combat_ordre_dynamique = true` |

Helper : `combat_ordre_dynamique_active()` (`scr_combat_libre.gml`).

## Deux modes

| | **Statique** | **Dynamique** |
|---|--------------|----------------|
| Planification | Par camp : joueur puis ennemi, ordre terrain (haut → dresseur → bas) | **File globale** : tous les combattants triés par vitesse effective, le plus rapide choisit en premier (tous camps mélangés) |
| Résolution | `resolve_turn()` : priorité puis vitesse | Idem + ex-aequo / empilement (ci-dessous) |

## Planification globale (cœur du mode dynamique)

Script : [`scr_combat_planning.gml`](../scripts/scr_combat_planning/scr_combat_planning.gml).

```mermaid
flowchart TD
  start[combat_demarrer_planification]
  dyn{ordre_dynamique?}
  mult[combat_planning_begin_turn_speed_mults]
  build[combat_planning_build_global_queue]
  next[combat_planning_suivant]
  human{Camp humain?}
  menu[activer]
  ia[ai_planifier_un_acteur]
  commit[combat_planning_commit_action]
  done[tours_fini puis resolve_turn]

  start --> dyn
  dyn -->|non| camp[init_sequence par camp]
  dyn -->|oui| mult --> build --> next
  next --> human
  human -->|oui| menu --> commit
  human -->|non| ia --> commit
  commit --> next
  next -->|file vide| done
```

- Entrée : `combat_demarrer_planification` → `combat_planning_start_global`.
- Données sur `obj_combat` : `planning_global[]` (`acteur`, `camp`, `vit`, `tie`, `tie_group_id`), `planning_global_index`.
- UI joueur (priorité par move, report vitesse) : [`10-combat-planning-ui.md`](10-combat-planning-ui.md).
- Vitesse de tri : `combat_planning_vitesse_effective(acteur)`.
- Ex-aequo planif : vitesse égale → tie-break `combat_ordre_tie_index_for_action` (camp + slot terrain).
- `tour_actuel` est mis à jour sur l’entrée courante (menus / IA).

**Ne pas** rappeler `resolve_turn` tant que `tours_fini` n’a pas été consommé : le controller fait `tours_fini = false` avant `resolve_turn()` (voir bug historique ci-dessous).

## Mécanique `priorite_report_vitesse` (optionnelle)

| | |
|---|---|
| Flag | `combat_test_mecanique_active("priorite_report_vitesse")` — case dans **Mécaniques & debug** (combat libre) |
| Défaut custom | `false` |
| Preset dynamique | `true` |

**À la validation d’une action** (humain ou IA, mode dynamique) :

- Priorité du coup : `combat_action_priority_from_type_data` (switch **+6**, capture 4, déplacement 2, move.priorite + triggers).
- Stockage sur l’acteur : `combat_vitesse_mult_prochain_tour = 1 - (priorité / 10)`  
  Ex. priorité **+5** → mult **0,5** au tour suivant ; **−5** → **1,5**.

**Au début de chaque cycle de planification** (`combat_planning_begin_turn_speed_mults`) :

- `combat_vitesse_mult_ce_tour` ← valeur reportée ;
- `combat_vitesse_mult_prochain_tour` ← réinitialisé à `1`.

**Vitesse utilisée** (planif + `combat_action_apply_priority_speed` en résolution si mécanique active) :

`vitesse_effective = get_final_stat(vitesse) × combat_vitesse_mult_ce_tour`

La priorité du coup **ne re-trie pas** la file en cours de tour (report **tour suivant uniquement**).

## Résolution (`resolve_turn`)

Après planification complète :

1. Fusion `actions_joueur` + `actions_ennemi`
2. `combat_action_apply_priority_speed` (vitesse effective si report actif)
3. `combat_sort_actions_turn_order`
4. `combat_ordre_egalite_begin` : ex-aequo cross-camp → aléa ; même camp empilé → panneau `ORDRE_EGALITE`
5. `combat_ordre_finalize_turn` → `RESOLVING`

### Panneau « qui agit en premier »

`combat_ordre_egalite_draw` (`scr_combat_hud`). Plus de voile plein écran.

Le panneau est posé dans le **couloir** entre la zone joueur (cases 0–2) et la zone ennemie (cases 3–5), via `combat_ordre_panel_dans_couloir`. Il se cale du côté du camp qui décide (`ordre_egalite_decider_camp`) et se centre sur la hauteur des créatures empilées. Il reste au-dessus de la bannière de tour (`y` max = hauteur − 92 − hauteur du panneau) et sous les pastilles du haut.

Les PV, les points d'action et les zones restent sur le terrain : le rectangle du panneau ne les recouvre pas. Les empilés sont surlignés en or. **↑↓** échange, un clic sélectionne une ligne, **Entrée** ou **Valider** confirme. À l'ouverture, `combat_cam_reset` ramène la vue large.

Détail ex-aequo exécution : sections historiques du fichier (empilement, HUD, `ORDRE_EGALITE`).

### Bug historique

Si `tours_fini` reste `true` pendant `ORDRE_EGALITE`, `resolve_turn()` bouclait chaque frame. Correctif : consommer `tours_fini` dans `obj_turnBasedController/Step_0.gml` avant `resolve_turn()`, garde `etat_combat == "ORDRE_EGALITE"` en tête de `resolve_turn()`.

## Fichiers

| Fichier | Rôle |
|---------|------|
| `scr_combat_planning.gml` | File globale, vitesse effective, report priorité |
| `scr_combat_resolution.gml` | `resolve_turn`, tri, `ORDRE_EGALITE` |
| `scr_combat_utils.gml` | `combat_demarrer_planification`, `get_acteur_actuel` |
| `obj_combat/Create_0.gml` | `confirmer_action`, `combat_get_acteur_planification` |
| `scr_combat_ai.gml` | `ai_planifier_un_acteur` |
| `scr_combat_hud.gml` | Bannière + preview file planif |
| `scr_combat_planning_ui.gml` | Panneau priorité / vitesse (planif humaine) |
| `scr_combat_libre.gml` | Flag dynamique + mécanique test |

## Checklist de test

1. **Dynamique**, vitesses 80 / 60 / 50 sur le terrain → menus dans l’ordre 80, 60, 50 (peu importe slots).
2. **Statique** → toujours haut → bas par camp, puis camp adverse.
3. **Report ON** : coup priorité +5 → tour suivant, même créature planifie comme vitesse ×0,5.
4. **Report OFF** : pas de mult ; vitesses brutes en planif.
5. Fin planif → HUD ordre exécution + résolution cohérente.
6. Ex-aequo 1v1 → pas de panneau empilé ; aléa silencieux à la résolution.
7. Empilés même camp → panneau dans le couloir central (PV / Lien / zones visibles), ↑↓ ou Valider.
8. Panneau droit : moves groupés par priorité, verrous, report vitesse — voir checklist [10](10-combat-planning-ui.md).
