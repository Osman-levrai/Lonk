# Comment étendre le jeu (modularité)

Ce guide suit la philosophie du projet : **déclarer dans JSON**, **brancher dans un script dédié**, **émettre des hooks**, **logger en debug**.

## Nouvelle créature

1. Entrée dans `creatures.json` (stats, moves, talent, sprites).
2. Vérifier sprites référencés existent sous `sprites/`.
3. Si nouveau talent : entrée `talents.json` (ou réutiliser id).
4. Tester combat via `combats.json` ou combat libre.

## Nouvelle attaque

1. `moves.json` : type, catégorie, puissance, `range`, `priorite`.
2. Effet simple statut : `effets_statuts`.
3. Effet custom : ajouter `effect_id` + branche dans `scr_move_effects.gml`.
4. Si mécanique « marque » : `effets_triggers` + fonctions dans `scr_combat_triggers.gml`.
5. Documenter l’`effect_id` dans ce fichier ou `03-combat.md`.
6. Ajouter l’id dans `tools/lonk_manifest.json` → `move_effect_ids` si utilisé par l’engine.

## Nouveau talent

1. `talents.json` — liste `effets` avec `hook` string valide (`talent_hook_from_string`).
2. Actions supportées : `boost_stat`, `multiplicateur_stat`, `reduction_degats`, etc. (voir `__talent_on_hook`).
3. Conditions : `terrain_id`, `statut_id` sur l’effet.
4. Si nouveau moment de jeu : ajouter valeur `COMBAT_HOOK` + appel `emit_combat_hook` au bon endroit dans `scr_combat_resolution` (dernier recours).

## Nouveau statut

1. `status.json`
2. Application : `scr_combat_status`
3. Effets déplacement/combat : `scr_move_effects` ou résolution si passif global

## Nouveau dialogue

1. `dialogues.json` — casting + lignes + `fin` si besoin
2. Optionnel : entrée `acteurs.json` + `acteur_id` dans casting
3. Référencer depuis `zones.json` ou cinématique

## Nouvelle zone / room

1. Créer room dans GameMaker
2. Entrée `zones.json` + room listée dans `lonk_manifest.json`
3. Édition visuelle : Lonk Engine Room Studio (optionnel)

## Pattern `effect_id` (recommandé)

```gml
// scr_move_effects.gml
switch (_effect_id) {
  case "mon_effet":
    // lire _move, _source, _cibles
    break;
}
```

Éviter d’ajouter des `if (move_id == ...)` dans `obj_turnBasedController` sauf orchestration UI.

## Pattern hook talent (recommandé)

Déclarer dans JSON → le runtime appelle déjà aux points standards. Pour un effet « quand la stat X est lue », utiliser `ON_STAT_QUERY` + `multiplicateur_stat`.

## Tests manuels combat

1. Lancer combat avec la créature/move ciblée
2. Activer debug F8 → vérifier ordre, dégâts, hooks
3. Cas limites : switch, mort, terrain, statut entrave, égalité vitesse

## Anti-patterns

- Dupliquer formules de dégâts hors `scr_combat_resolution`
- Strings sprite non résolues (oublier `__dialogue_resoudre_sprites`)
- Supprimer champs JSON utilisés par l’engine ou le runtime
- Modifier uniquement l’engine sans refléter le contrat dans GML
