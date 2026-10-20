# Points d'action (Lien) & Read du dresseur

Scripts : `scripts/scr_combat_lien/scr_combat_lien.gml` (points, Read) et `scripts/scr_combat_menu/scr_combat_menu.gml` (menu dessiné). Chiffres : `datafiles/data/regles.json` (`lien.*`, `lecture.*`).

## Flags (menu Combat libre → Mécaniques, scénarios)

| Clé | Défaut | Effet |
|-----|--------|-------|
| `points_action` | `true` | Chaque action coûte des points ; jauge affichée. OFF = tout gratuit, pas de jauge, pas de bouton Passer. |
| `read` | `true` | Bouton **Read** sur le dresseur. |
| `points_action_partages` | `false` | ON = une réserve par camp (`obj_combat.pa_camp`), jauge sur le dresseur (ou la 1re créature en sauvage). OFF = chaque entité a sa réserve (`acteur.combat_pa`). |

Lus via `combat_test_mecanique_active(key, défaut)` ; aussi disponibles dans l'éditeur de scénarios (`effect-builder.js → MECANIQUES`).

## Règles (`regles.json`)

```json
"lien": { "depart": 1, "max": 3, "regen_par_tour": 1,
          "cout_attaque": 1, "cout_deplacement": 1, "cout_read": 1,
          "cout_switch": 1, "switch_gratuit_apres_ko": true, "cout_capture": 3 },
"lecture": { "points_potentiels": 2 }
```

- Réserve de départ `depart`, plafonnée à `max` (3 slots dessinés).
- `+regen_par_tour` au début de chaque nouveau tour (pas au tour 1) — `combat_pa_debut_tour()` dans le bloc fin de tour du controller.
- Coûts : capacité (ordres du dresseur compris) = `cout_attaque`, déplacement = `cout_deplacement`, switch = `cout_switch` (gratuit si la créature est KO), capture = `cout_capture`, read = `cout_read`, passer = 0.
- `gains.lecture_reussie` / `pertes.lecture_ratee` **ne sont pas utilisés** : une read réussie ne rapporte rien, une read ratée ne coûte que les 2 actions perdues.

## Paiement

- Payé **à la planification** (`combat_action_payer`) ; l'action stocke `cout_pa` et `pa_source` (`"reel"` ou `"potentiel"`).
- Tant qu'il reste des points après une action payée, **le même acteur rejoue** (`combat_pa_reprendre`). **Passer** (coût 0) termine sa planification même s'il reste des points. Une action gratuite (switch après K.O.) ne boucle pas.
- Un acteur à 0 point est sauté. La ligne dorée au-dessus du menu liste les actions déjà posées (`1 Charge   2 Déplacement`) et les points restants.
- Joueur : le bouton racine vérifie le coût (`combat_menu_activer_id`) ; si insuffisant, popup « Pas assez de points d'action » et on reste sur le menu. Re-vérifié dans `confirmer_action`.
- IA (statique `ai_jouer_tour_camp`, dynamique `combat_planning_commit_action`) : elle enchaîne tant qu'il reste des points ; si insuffisant, l'acteur **passe**. L'IA ne read pas.
- Annuler (Échap sur la racine) : dépile **la dernière** action et rend ses points. Si c'était l'acteur précédent, on revient sur lui. En file globale, pareil (on recale l'index de la file).
- Bouton **Passer** (si `points_action`) : pousse `type_action: "passer"`, retiré de la file à la résolution, et clôt les actions de cet acteur.

## Menu de planification

Une seule UI, dessinée par `combat_menu_draw` / lue par `combat_menu_step`. `obj_combat` n'hérite plus du Step de `menu_parent` : les anciens objets `obj_menu_capacites`, `obj_menu_deplacement`, `obj_menu_creatures`, `obj_menu_actions_creature`, `obj_menu_resume`, `obj_menu_avertissement` restent dans le projet mais sont forcés inactifs (`combat_menu_geler_anciens`). Le ciblage (`obj_menu_ciblage`) reste l'écran de visée sur la grille.

**Position.** Les colonnes ne sont plus collées au bord gauche. `combat_menu_ancrer` les pose à côté de la créature du tour, **après** la caméra (`combat_menu_acteur_ecran`) : camp joueur → menu à gauche du sprite, camp ennemi → à droite. Le clic et le dessin utilisent les mêmes rectangles. La fiche d'un coup survolé se met dans l'espace libre à côté des colonnes. La page **Résumé** est un autre écran : elle couvre tout le GUI (`resume_plein_ecran_dessiner`). L'avertissement Oui/Non reste centré. Pendant la visée, la colonne racine suit la même ancre (elle n'est plus au milieu de l'écran). Sur la page **Déplacement**, les colonnes disparaissent : seules les cases accessibles sont cerclées, et **Annuler** est en bas de l'écran pour ne pas les masquer.

Géométrie : `combat_menu_modele()` puis `combat_menu_layout()`. Les mêmes rectangles servent au dessin et au clic.

| Zone | Place | Rôle |
|------|--------|------|
| Colonne gauche | x=16, y=64, boutons 220×40, écart 6 | Actions racine, **toujours là** |
| Colonne droite | x=252 (16 px de trou, pas de chevauchement) | Page ouverte |
| Fiche | à droite de la page Capacités | Détail du move survolé |
| Bandeau | haut gauche | Raccourcis. **F9** aussi en haut à droite |

| Contexte | Colonne gauche |
|----------|----------------|
| Créature | Capacités, Déplacement, Changer, [Capturer], [Passer] |
| Dresseur | Capacités, Déplacement, [Capturer], [Read], [Passer] |
| Read — `cible` | « Read : <nom> » par créature adverse active |
| Read — `prediction` | Capacités, Déplacement, Changer, Passer — **valide la prédiction**, n'ouvre pas la page. Cible surlignée orange |
| Read — `bonus` | Capacités, Déplacement, Passer, Terminer |

| Page | Contenu | Validation |
|------|---------|------------|
| `capacites` | **sans** la colonne d'avant : un bouton par move + **Retour** | ouvre `obj_menu_ciblage` ; Échap ou Retour revient à la racine. Pendant la visée, les actions racine restent **à côté de la créature** et cliquables. Pas pendant un placement de terrain ni un retarget |
| `deplacement` | **pas de boutons** sur les cases. Cercles sur les cases adjacentes, **Annuler** seul, en bas de l'écran (la colonne racine est masquée le temps du choix) | clic sur un cercle, ou ↑↓ puis Entrée → `confirmer_action("deplacement", case)`. Annuler / Échap → racine |
| `creatures` | équipe du camp qui joue (terrain / banc / prévu / KO) | ouvre `actions` |
| `actions` | Switch si pas dresseur, pas sur le terrain, pas déjà prévu ; Résumé ; Retour | le slot sortant est celui de l'acteur en train de planifier (séquence **et** file globale) |
| `resume` | page plein écran de la créature choisie (camp courant) | Retour, Entrée ou Échap → actions |
| `avertissement` | message + Non / Oui, **sans** colonne gauche | Oui rappelle `confirmer_action(..., true)` ; Non revient à la page d'avant |
| `switch_ko` | réservistes vivantes seulement, **sans** colonne gauche, Échap ignoré | `combat_switch_ko_immediat` |

Le coût (si `points_action`) est écrit sur le bouton racine (`Capacités  · 1`). Le titre de la colonne gauche affiche le nom et `points/max`.

### Souris et clavier

- Le bouton **sous le curseur** pulse (`spr_rpg_proto_menu_hover`) tant que la souris est autorisée.
- Après une **touche** ou la **manette**, la souris (survol, clic, visée) se tait **30 s** si elle ne bouge pas. Dès qu'elle bouge, l'attente passe à **2 s**, puis elle reprend. Une nouvelle touche sans bouger la souris relance les 30 s. Le clavier et la manette ne sont pas coupés.
- La sélection clavier ne suit la souris que quand le curseur **entre** sur un autre bouton. Un curseur immobile laisse ↑↓ fonctionner.
- Clic gauche = le bouton sous le curseur. Entrée = la sélection clavier.
- ← → passe d'une colonne à l'autre, sauf sur une page modale (Capacités, Oui/Non, switch KO) où ↑↓ suffit. Échap ou **Retour** quitte Capacités.
- Échap recule d'un cran : résumé → action → équipe → racine → annule la dernière intention. Fenêtre Oui/Non : Échap = Non. Switch après KO : Échap ne saute pas le choix.
- Sur la page **Résumé**, la molette et ↑↓ font défiler. Le clavier ne change pas de colonne : la page est seule à l'écran.
- Oui/Non se parcourt avec ← →. Le switch KO se parcourt avec ↑↓.
- Une barre dorée marque la sélection clavier. Une barre bleue marque la page ouverte dans la colonne gauche.

`menu_parent` sert encore aux autres écrans (hub, équipe, choix). Il n'est plus le menu de combat.

### Page Résumé

Changer → une créature → **Résumé** ouvre `resume_plein_ecran_dessiner`. Le voile couvre le terrain et les colonnes. À gauche : description, évolution, stats (avec PT et PE quand ils existent), nom du talent et sa description. À droite : une carte par capacité de `move_pool_act` (nom, type, catégorie, puissance, PP, description). **Retour**, Entrée ou Échap revient aux actions de cette créature. Le défilement est `menu_resume_scroll`, remis à 0 à l'ouverture.

## Quitter le combat vers le hub

**F9** à n'importe quel moment (planification, résolution, écran de victoire) : `combat_quitter_vers_hub()` remet `global.game_paused` à faux et fait `room_goto(Home)`. Rappel en haut à droite : « F9 : menu debug ».

## Read

État sur `obj_combat` : `read_etat` (`""`, `"cible"`, `"prediction"`, `"bonus"`), `read_cible`, `read_data`, `read_dresseur`, `read_potentiel_restant`.

1. Dresseur → **Read** (il faut `cout_read` points) → choisir la créature adverse.
2. L'interface de la créature lue apparaît : cliquer **Capacités / Déplacement / Changer** valide la prédiction (`"capacite"`, `"deplacement"`, `"switch"`), paie `cout_read` et pousse `{ type_action: "read", data: { cible, prediction, reussie } }`.
3. Le dresseur reçoit `lecture.points_potentiels` (2) points **potentiels** (`spr_point_action_potentielle`, animés) : chaque action bonus est poussée avec `pa_source: "potentiel"` et `read_ref` → `read_data`. **Terminer** garde le dresseur s'il lui reste des points réels. **Passer** clôt son tour. Les deux mémorisent le potentiel non dépensé.
4. Résolution (`combat_read_resoudre`, au début de `resolve_turn`) : la read réussit si la 1re action planifiée de la cible a le même `type_action` que la prédiction. **Passer compte** : on peut lire un skip. Aucune action = ratée.
   - Réussie : `spr_read` au-dessus de la cible, les actions bonus s'exécutent, et le potentiel non dépensé **s'ajoute** aux points réels (`combat_read_points_a_stacker`, plafonné à `lien.max`).
   - Ratée : `spr_rate_read` au-dessus de la cible, les actions bonus sont retirées, rien n'est ajouté.
   - Les actions `read` et `passer` sont toujours retirées de la file.
5. Le feedback reste affiché jusqu'au début du tour suivant (`combat_pa_debut_tour`).

## Affichage

- Jauge (`combat_pa_draw_jauge`) sous le talent de l'acteur : `spr_point_action` (pleins), `spr_point_action_potentielle` (potentiels, grisés une fois utilisés), `spr_point_action_vide` (vides). Les statuts sont décalés de 20 px.
- Consigne en haut d'écran pendant la read (`combat_read_draw_hint`).
- Sprites à origine 0,0 → dessin centré par décalage (−w/2).

## Checklist test

- Combat libre, flags par défaut : 1 point au tour 1, une action par entité, +1 au tour suivant (max 3). Avec 2 points ou plus, la même créature enchaîne (ligne « Ce tour ») jusqu'à 0, ou **Passer**.
- Capture avec < 3 points → popup, reste sur le menu.
- Dresseur : Read → cible → Déplacement ; 2 actions bonus ; si l'ennemi se déplace → `spr_read` + actions bonus jouées ; sinon `spr_rate_read` + rien.
- Retour pendant le bonus : dépile la dernière action bonus puis la read (points rendus).
- `points_action_partages` ON : une seule jauge par camp, sur le dresseur.
- Souris : après une touche ou la manette, survol et clic se taisent 30 s si le curseur ne bouge pas, 2 s dès qu'il bouge. ↑↓ change la sélection même si le curseur reste posé.
- Depuis la racine, **Retour** ou Échap quitte Capacités (la colonne d'actions n'est plus affichée à côté de la liste). Échap du ciblage revient aux capacités, puis à la racine.
- Switch en file globale : la créature qui sort est bien celle qui planifie, pas l'index lu dans `sequence`.
- Résumé d'une créature ennemie (combat libre, camp humain ennemi) affiche cette créature, en plein écran, avec le talent et chaque capacité.
- **F9** ramène au menu Home au milieu du combat, y compris pendant le ciblage ou un switch KO.

Tests automatiques : `python3 tools/test_menu_combat.py` (colonnes, survol, Échap, read, `regles.json`). Au lancement d'un combat, `combat_menu_run_self_tests()` écrit `[menu] All self-tests passed.` dans la sortie GameMaker. GameMaker lui-même n'est pas lancé par ce test.
