# Formule des dégâts

Le calcul est **une expression** dans `regles.json`, pas une équation figée dans le code. L'éditeur **Formule** (Lonk Engine → Combat → Formule) et le jeu lisent le même texte. Le combat l'évalue avec `formule_eval` (`scr_combat_resolution`). L'aperçu de l'éditeur utilise la même grammaire.

`lanceur.attaque` et les autres stats sont déjà le résultat du niveau, de la nature, des PT et des PE. Voir [19-progression.md](19-progression.md).

## Défauts

Physique :

```
(lanceur.attaque * puissance * lanceur.zone.attaque * affinite) / (diviseur * receveur.defense * receveur.zone.defense)
```

Spécial :

```
(lanceur.attaque_spe * puissance * lanceur.zone.attaque_spe * affinite) / (diviseur * receveur.defense_spe * receveur.zone.defense_spe)
```

Le jeu fait ensuite `ceil`, borne à 0, puis, s'ils s'appliquent :

1. **STAB** — talent `maitrise_type` : `× formule.stab`
2. **Combo héroïque** — `effect_id` `combo_heroique` : +10 % par frappe précédente (logique du move)
3. **Multi-attaques** — `× formule.multi_decay ^ frappes_déjà_subies_ce_tour`

`STATS`, `NON_OFFENSIF` et `TERRAIN` ne passent pas par l'expression. Si `formule.diviseur` est absent ou ≤ 0, le jeu reprend **3**. Une expression illisible ou une division par zéro inflige **0** et s'écrit dans le debug F8.

Avec les défauts, 50 d'attaque contre 50 de défense, puissance 40, zones et affinité à 1 : `2000 / 150` → plafond **14**.

## Noms utilisables

| Nom | Sens |
|-----|------|
| `lanceur.hp` `lanceur.attaque` `lanceur.defense` `lanceur.attaque_spe` `lanceur.defense_spe` `lanceur.vitesse` | Stats finales de celui qui frappe. `hp` = PV actuels |
| `receveur.` + les mêmes | Stats finales de la cible touchée |
| `lanceur.zone.attaque` `lanceur.zone.defense` `lanceur.zone.attaque_spe` `lanceur.zone.defense_spe` | Bonus de case du lanceur (×1 si la stat n'a pas de zone) |
| `receveur.zone.` + les mêmes | Bonus de case du receveur |
| `puissance` | Puissance effective du coup |
| `affinite` | Multiplicateur de type |
| `diviseur` | `formule.diviseur` |

Grammaire : nombres, ces noms, `+ - * /`, parenthèses, moins unaire. Rien d'autre (pas d'appel de fonction, pas de code).

## Où c'est écrit

| Quoi | Fichier | Champ |
|------|---------|--------|
| Expressions | `regles.json` | `formule.expr.PHYSIQUE`, `formule.expr.SPECIAL` |
| Diviseur, STAB, décroissance | `regles.json` | `formule.diviseur`, `formule.stab`, `formule.multi_decay` |
| Puissance du coup | `moves.json` | `attaque` |

Les coefficients se règlent dans l'inspecteur **Règles**. La page Formule n'écrit que les deux expressions. **F5** recharge ; l'expression est relue à chaque coup.

L'aperçu de l'éditeur (nombres d'essai) n'est pas enregistré. Il sert à voir le plafond bouger.

## Étendre plus tard

Ajouter un nom = une clé dans `formule_contexte_degats`, une entrée dans `formule_noms`, et un bouton dans `formule-studio.js`. Le même nom doit exister des deux côtés. Ne pas réécrire le calcul des dégâts à côté de `formule_eval`.

Le panneau d'analyse relit cette même expression au moment du coup : qui a frappé, chaque nom présent, puis chaque palier (plafond, STAB, combo, multi, talents, hooks, océan). Voir [17-analyse.md](17-analyse.md).
