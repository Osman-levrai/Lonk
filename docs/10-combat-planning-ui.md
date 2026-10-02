# Panneau priorité & planification (UI)

Interface joueur en **mode ordre dynamique** : explique quelle action donne quelle **priorité d'exécution** et quel **report de vitesse** s'applique au tour suivant.

> Voir aussi [`09-combat-ordre-dynamique.md`](09-combat-ordre-dynamique.md) pour la file globale et `priorite_report_vitesse`.

## Quand s'affiche le panneau

| Condition | |
|-----------|---|
| `combat_ordre_dynamique_active()` | Planification globale |
| `etat_combat == "PLANNING"` | Tour de choix |
| Camp humain à la tête de `planning_global` | Pas pendant le tour IA |

Script : [`scr_combat_planning_ui.gml`](../scripts/scr_combat_planning_ui/scr_combat_planning_ui.gml)  
Rendu : `combat_planning_ui_draw()` depuis `obj_turnBasedController/Draw_64.gml`.

## Contenu du panneau (droite de l'écran)

1. **Vitesse ce tour** — `get_final_stat(vitesse) × combat_vitesse_mult_ce_tour` si `priorite_report_vitesse` est actif.
2. **Ex-aequo planification** — combattants à la même vitesse effective dans la file : choix **simultanés** ; à la résolution, ordre **aléatoire** dans le groupe (pas de re-tri de la file en cours de tour).
3. **Vos actions** — capacités, déplacement, switch, capture regroupées par **priorité d'exécution** (décroissante).
   - Option **verrouillée** (⊘) + message court (PP, brûlure, réserve vide, etc.).
   - Option utilisable : **tour suivant** `vit × (1 − P/10)` quand le report est actif.
4. **Déjà planifié ce tour** — actions déjà dans `actions_joueur` / `actions_ennemi`, regroupées par priorité (plusieurs entrées = même rang d'exécution).

La validation reste via le **menu combat à gauche** (Capacités, Déplacement, Changer, Capturer).

## Priorités fixes (alignées `resolve_turn`)

| Action | Priorité |
|--------|----------|
| Capture | 4 |
| Switch | **+6** |
| Déplacement | 2 |
| Capacité | `move.priorite` + `combat_trigger_get_priority_for_action` |

## Verrouillages affichés

| Action | Raisons typiques |
|--------|------------------|
| Capacité | PP à 0 |
| Déplacement | Brûlure, `can_move`, aucune case libre |
| Switch | Dresseur, réserve vide |
| Capture | Pas combat sauvage, pas équipe joueur |

Les avertissements **non bloquants** (ex. brûlure avec confirmation) restent gérés par `menu_avertissement` — le panneau peut afficher « bloqué » seulement quand l'action est réellement impossible.

## Données file planif

`planning_global[]` inclut `tie_group_id` : index de groupe pour une **même vitesse effective** après tri (voir `combat_planning_build_global_queue`).

## Détail capacité (sous-menu)

`obj_menu_capacites/Draw_64.gml` reprend pour la capacité sélectionnée : priorité d'exécution + multiplicateur du prochain cycle planif.

## Tests manuels

1. Combat libre → preset **Dyn. vitesse** → lancer combat : panneau droit visible à chaque choix joueur.
2. Activer/désactiver **Report priorité → vitesse** : lignes « tour suivant » apparaissent / disparaissent.
3. Créature brûlée : déplacement ⊘ avec message brûlure.
4. Deux unités même vitesse : bannière « choix simultané » avec les deux noms.
5. Après un premier choix (IA ou joueur rapide) : section « Déjà planifié » mise à jour.

## Tests automatiques (debug)

Dans GameMaker, exécuter une fois :

```gml
combat_planning_ui_run_self_tests();
```

Sortie dans la **console debug** (`[planning_ui] All self-tests passed.` ou détail des échecs).

## Fichiers

| Fichier | Rôle |
|---------|------|
| `scr_combat_planning_ui.gml` | Collecte options, regroupement, dessin |
| `scr_combat_planning.gml` | Priorité, vitesse effective, `tie_group_id` |
| `obj_turnBasedController/Draw_64.gml` | Appel draw |
| `obj_menu_capacites` | Acteur via `combat_get_acteur_planification`, détail move |
| `obj_combat/Step_0.gml` | Dresseur vs créature en mode global |
