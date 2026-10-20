# Niveau, nature, PT, PE et évolution

Script : `scripts/scr_progression/scr_progression.gml`. Chiffres : `regles.json → progression`. Édition : Lonk Engine, page **Évolution**.

Les stats de `creatures.json` restent les **bases** de l'espèce, les mêmes pour tout le monde. Chaque créature est générée au **niveau 1**. Sa nature et ses PT sont tirés à ce moment-là. Ses PE partent de 0 : ils ne sont pas tirés. Au niveau 1, une base 50 d'attaque devient 6 et une base 100 de PV devient 13 (PT et PE à 0, nature neutre). Le combat applique ensuite la formule.

## Formule

Tout est arrondi à l'entier inférieur à chaque étape. `Niveau` va de 1 à 100. `PT` et `PE` vont de 0 à 15.

```
PV   = floor((2 × Base + PT + floor(PE / 4)) × Niveau / 100) + Niveau + 10
Stat = floor((floor((2 × Base + PT + floor(PE / 4)) × Niveau / 100) + 5) × Nature)
```

La nature ne touche pas les PV. `nature_bonus` vaut 1,1 et `nature_malus` 0,9 (`fonceuse` : attaque ×1,1, vitesse ×0,9, etc.). `neutre` ne change rien.

Les dégâts continuent de lire `attaque`, `defense`, etc. — ce sont déjà les valeurs calculées. Voir [16-formule.md](16-formule.md).

## Individu

L'espèce ne porte pas le niveau, la nature, les PT ni les PE. Elle porte une **courbe d'XP**, une **XP de base**, et les coups qu'on apprend par niveau ou par objet.

## Courbes

XP totale pour atteindre le niveau n, 0 au niveau 1. Les six courbes de Pokémon :

| Id | Nom | Formule | Niveau 100 |
|----|-----|---------|------------|
| `rapide` | Rapide | floor(0,8 × n³) | 800 000 |
| `moyenne_rapide` | Moyenne rapide | n³ | 1 000 000 |
| `moyenne_lente` | Moyenne lente | floor(1,2 × n³ − 15 × n² + 100 × n − 140) | 1 059 860 |
| `lente` | Lente | floor(1,25 × n³) | 1 250 000 |
| `erratique` | Erratique | par morceaux | 600 000 |
| `fluctuante` | Fluctuante | par morceaux | 1 640 000 |

`moyenne` reste un alias de `moyenne_rapide`. Erratique et Fluctuante suivent les paliers habituels (50 / 68 / 98, et 15 / 36).

## Gain d'un K.O.

Pour chaque entité vivante du côté du vainqueur sur le terrain (les créatures en jeu, et le dresseur s'il est là), on calcule :

```
part = floor( (b × L × t) / 7 × écart )
écart = ((2 × L + 10) / (L + Lp + 10)) ^ 2,5
```

`b` est `xp_base` de l'espèce vaincue (défaut 64). `L` est son niveau. `Lp` est le niveau de cette entité-là. `t` vaut 1,5 si la cible a un dresseur, sinon 1. L'écart monte quand l'ennemi est au-dessus, et descend dans l'autre sens. Les chiffres sont dans `regles.json → progression.xp_gain`.

Le dresseur reçoit la **moyenne** de ces parts : la somme, divisée par le nombre d'entités vivantes de son côté du terrain. Le banc ne compte pas. Quand tout le monde est au même niveau, la moyenne vaut la part d'une seule entité. Le nombre de créatures ne multiplie pas le gain, et la formule n'est pas divisée une seconde fois.

Un K.O. porté par le dresseur est compté lui aussi. Le popup (`+N XP` ou `Niveau N`) s'affiche sur le dresseur qui encaisse.

Toutes les créatures de son équipe, banc compris, prennent alors son niveau. Leurs PT, PE et nature ne bougent pas. Une créature sans dresseur (sauvage) garde sa propre courbe et sa propre XP.

En aventure, le niveau et l'XP du dresseur sont sur l'emplacement (`niveau`, `xp`). La courbe qui les dépense est celle du dresseur choisi. La courbe affichée sur la fiche est celle de l'espèce.

À la génération (`progression_generer`) :

| Champ | Rôle |
|-------|------|
| `niveau` | 1 à la génération. Au combat, il est remplacé par le niveau du dresseur. |
| `nature` | Une nature tirée dans `progression.natures`. |
| `pt` | Points talent, 0 à 15, un tirage par stat. |
| `pe` | Points entraînement, 0 à la génération. Le plafond reste 15. Ils entrent dans la formule. Aucun combat n'en ajoute encore. Une sauvegarde qui avait tiré des PE est remise à 0 une fois. |
| `xp` | 0 au départ. L'XP qui fait monter le niveau est celle du dresseur, pas celle de la génération. |

En test aventure, chaque créature possédée est un individu (`slot.individus`, clé `idn…`) : espèce, nature, PT, PE. L'équipe et la boîte sont des listes de ces clés. La même espèce peut y être plusieurs fois, et chaque capture ou ajout en crée un nouveau. Le combat rejoue ces tirages, dans l'ordre de l'équipe. Une créature de test (combat libre, scénario) est tirée au moment où l'instance est créée.

Un K.O. ajoute l'XP au dresseur du camp qui l'a mis. S'il monte, toutes ses créatures passent à ce niveau, gardent leur ratio de PV, et une évolution part si le nouveau niveau franchit le seuil de l'espèce. L'aventure réécrit le niveau et l'XP du dresseur dans l'emplacement à la fin du combat.

## Évolution

Sur l'espèce :

```json
"evolution": { "methode": "niveau", "niveau": 16, "vers": "autre_id" }
```

`methode` vaut `niveau` pour l'instant. L'évolution part quand un gain de niveau **franchit** le seuil (`avant < seuil` et `après >= seuil`). Une créature déjà au-dessus du seuil ne se transforme pas toute seule.

L'animation est générique (`progression_evo_dessiner`) : le sprite grossit, un flash blanc passe, et à la moitié du temps l'espèce, le sprite, le talent et les coups sont ceux de la forme suivante. Niveau, nature, PT, PE et le ratio de PV restent. Les coups déjà appris sont remis dans le sac, puis ceux de la nouvelle espèce dont le niveau est déjà atteint. En test aventure, seul cet individu change d'espèce. Les autres exemplaires restent. Le registre ajoute la nouvelle espèce.

## Coups appris

Sur l'espèce, à côté de l'évolution :

```json
"apprentissage": [
  { "methode": "niveau", "niveau": 12, "move": "charge" },
  { "methode": "objet", "objet": "pierre_eau", "move": "surf" }
]
```

`methode` vaut `niveau` ou `objet`. Un coup de niveau s'ajoute quand le niveau franchit le seuil (`avant < seuil` et `après >= seuil`). Au début d'un combat, une créature reçoit aussi les coups de niveau déjà atteints, sans popup. Un coup d'objet s'ajoute par `progression_apprendre_objet(créature, id_objet)` au moment où cet objet est utilisé. Il n'y a pas encore d'inventaire : la ligne est gardée dans l'espèce, prête pour cet appel.

Le coup rejoint `move_pool_act` et la liste `coups` de l'individu. La fiche Équipe l'affiche avec les coups de base. Le registre, lui, ne montre que les coups de l'espèce.

## Où ça se voit

- Sous le nom, en combat : `Nv.1` au départ.
- Analyse (A / E) : sur une créature, évolution, PT, PE, nature et niveau. L'XP n'y est pas. Sur le dresseur, la fiche montre sa courbe et sa jauge d'XP.
- Test aventure, menu **Équipe** : la sélection ouvre la fiche de cet individu (portrait, niveau, nature, PV, évolution, talent, stats, PT, PE, coups). **Résumé** ouvre la page plein écran : le talent et sa description, chaque coup (espèce et coups appris) et sa description. Le registre décrit l'espèce, sans nature, PT, PE ni XP. L'XP du dresseur est sur sa page et sous son nom dans le HUD.
- Combat, Changer → **Résumé** : la même page, à partir de la créature en jeu (`move_pool_act`).

## Engine

Combat → **Évolution**. On choisit la manière d'évoluer, le niveau requis, la forme d'arrivée, la courbe d'XP de l'espèce et son XP de base. La section **Capacités apprises** ajoute un coup par niveau ou par objet. L'aperçu montre les bases au niveau 1, sans génération. **Tirer un exemple** affiche une nature et des PT au hasard, avec des PE à 0, sans les écrire dans `creatures.json`.

La courbe et le niveau de départ du **dresseur** se règlent sur sa fiche (Dresseurs). En aventure, le niveau vécu est celui de l'emplacement, pas celui du JSON.
