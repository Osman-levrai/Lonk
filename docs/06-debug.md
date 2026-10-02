# Debug combat

Implémentation : `scripts/scr_combat_debug/scr_combat_debug.gml`  
Appelée depuis `obj_turnBasedController` (Step : input, Draw GUI : rendu).

## Raccourcis

| Touche | Action |
|--------|--------|
| **F8** | Activer / désactiver le mode debug |
| **`** (backtick) / **²** (AZERTY) | Idem |
| **Ctrl+D** | Idem |
| **F4** | Afficher / masquer le panneau (reste actif) |
| **Espace** | Pause / reprise pendant la résolution |
| **PgUp / PgDn** ou **[ / ]** | Défiler le log |
| **Home** | Haut du log |
| **Fin** | Suivre le bas (nouvelles lignes visibles sans scroller) |
| **Molette** | Défiler (désactive le suivi auto tant que tu n’es pas en bas) |
| **F5** | Recharger toutes les données JSON (aussi au hub) — [14-effets.md](14-effets.md) §5 |
| **F6** | Relancer le dernier scénario de test — [14-effets.md](14-effets.md) §7 |
| **F9** | Quitter le combat et revenir au **menu debug** (room `Home`), même en plein milieu ou sur l'écran de fin. Ne marque pas le dresseur vaincu — **Continuer** le fait. [03-combat.md](03-combat.md), [15-points-action-read.md](15-points-action-read.md) |

## États

`global.combat_debug` :

| Champ | Rôle |
|-------|------|
| `enabled` | Mode actif (logging) |
| `visible` | Panneau F4 |
| `paused` | Freeze résolution (sauf PLANNING/FIN) |
| `lines` / `cats` | Buffer log |
| `scroll` | Position défilement |
| `pin_bottom` | Suivi automatique du bas du log (activé par défaut) |
| `turn_num` | Compteur tours |

## Tests planification UI

Depuis la console GML (ou un script temporaire) :

```gml
combat_planning_ui_run_self_tests();
```

Vérifie priorités fixes, multiplicateur `1 − P/10` et regroupement par priorité. Détail : [`10-combat-planning-ui.md`](10-combat-planning-ui.md).

## Catégories (couleurs UI)

| Macro | Label | Contenu typique |
|-------|-------|-----------------|
| `COMBAT_DBG_CAT_ORDER` | Ordre | Priorité, vitesse, explication tri |
| `COMBAT_DBG_CAT_ACTION` | Action | Capacité, déplacement, switch |
| `COMBAT_DBG_CAT_DAMAGE` | Dégâts | Détail formule, STAB, combo |
| `COMBAT_DBG_CAT_TALENT` | Talent | Hooks, effets déclaratifs |
| `COMBAT_DBG_CAT_STAT` | Stats | Boosts paliers, détail `get_final_stat_detail` |
| `COMBAT_DBG_CAT_INFO` | Info | Aide, pause, séparateurs |

## API pour développeurs

```gml
if (combat_debug_active()) combat_debug_log("message", COMBAT_DBG_CAT_ACTION);
combat_debug_sep("Titre section");
combat_debug_log_turn_order(all_actions);
combat_debug_log_action(current_action);
combat_debug_compute_damage(attacker, defender, move); // preview formule
```

`combat_debug_freeze_resolution(etat_combat)` : retourne true si pause bloque la machine à états.

## Interface (rendu)

- Panneau droit style console : fond sombre, bordure accent, **légende** des couleurs
- En-tête : numéro de tour, état PAUSE/LECTURE
- **Scrollbar** si log long
- **Badge** bas-gauche quand debug ON mais panneau masqué (F4)

## Limites

- Debug centré **combat TB** ; pas de menu debug overworld unifié (messages `show_debug_message` dans Output GM)
- Sons de frappe dialogue non liés à ce menu

## Étendre le debug

1. Ajouter une catégorie : macro + `combat_debug_cat_color` + `combat_debug_cat_label`
2. Logger au point précis du pipeline (après calcul, pas avant)
3. Documenter le nouveau signal dans cette page
