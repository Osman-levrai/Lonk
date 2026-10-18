# Analyse d'un combattant

Inspection en combat. **A** ou **E** ouvre la zone et la fiche tout de suite : on défile d'une personne à l'autre sans valider. Entrée (ou un second clic sur la même personne) entre dans les spécifications, ligne par ligne. Le menu de planification se tait pendant ce temps. Le tour ne change pas, aucun point d'action n'est dépensé.

Script : `scr_combat_analyse`. Dessin en Draw GUI End de `obj_combat`. Entrée dans le Step de `obj_turnBasedController`, **avant** `combat_cam_update`, pour que le zoom parte la même frame.

## Ouvrir et fermer

| Geste | Effet |
|-------|--------|
| **A** (lettre du clavier) ou **LT** (gâchette gauche, `gp_shoulderlb`) | Analyse fermée : ouvre la zone gauche, fiche du premier vivant. Déjà ouverte : un pas vers la **gauche**. |
| **E** ou **RT** (gâchette droite, `gp_shoulderrb`) | Analyse fermée : ouvre la zone droite. Déjà ouverte : un pas vers la **droite**. |
| ← → (flèches, Q, D, stick) | Même pas que A et E. |
| **Entrée** ou **A manette** (`ACCEPT`) | Entre dans les spécifications. Une fois dedans, déplie la ligne en surbrillance. |
| Clic sur un vivant | Affiche sa fiche. Un second clic sur **la même** personne entre dans les spécifications. **Inactif** pendant un sous-menu ou une visée. |
| Survol d'un vivant pendant **2 s** | Même chose que le sélectionner : la fiche s'ouvre, sans entrer dans les spécifications. `combat_analyse_hover_seuil` = `room_speed * 2`. **Inactif** pendant un sous-menu ou une visée. |
| **Échap** depuis les spécifications | Revient à la fiche. |
| **Échap** depuis la fiche, ou la ligne **Fermer** | Ferme. |

La fiche d'une créature commence par son évolution, ses PT et ses PE. Le niveau et la nature sont sur la ligne du nom, avec le talent. L'XP est celle du dresseur : elle apparaît quand on consulte le dresseur, pas la créature. Voir [19-progression.md](19-progression.md).

L'ordre est celui du terrain : dans un camp, de la gauche vers la droite, et sur une même colonne de haut en bas. **Droite** (E, RT, flèche droite) avance. **Gauche** (A, LT, flèche gauche) recule. Au dernier vivant du camp dans ce sens, le pas suivant entre dans l'autre camp par le bord le plus proche : après le bas du camp ennemi, la droite arrive en haut du camp joueur ; après le haut du camp ennemi, la gauche arrive en bas du camp joueur. L'inverse depuis le camp joueur. S'il n'y a personne en face, on boucle dans le camp.

La touche **A** est aussi un alias de Gauche (`INPUT_VERB.LEFT` = flèche, A, Q). La frame où elle ouvre l'analyse, elle ne fait pas un pas de plus. Une fois la fiche ouverte, A et E ne ferment plus : Échap ferme. Le bouton **A de la manette** reste Valider : fiche d'abord, puis une ligne.

Ça ne s'ouvre pas pendant le choix d'ordre (`ORDRE_EGALITE`) ni sur l'écran de fin. **A** ou **E** annulent une visée en cours sans valider le coup. Un clic ou un survol, eux, ne le font pas : pendant un sous-menu (`menu_page` non vide) ou pendant la visée (`menu_ciblage` actif), `combat_analyse_souris_au_menu` laisse le clic à la souris de visée. La fiche ne s'ouvre pas, et le clic n'est pas mangé. Le clic qui confirme la cible pose `global.combat_clic_vise` : la même frame, une fois la visée fermée, l'analyse ignore ce clic et n'ouvre pas la fiche de l'ennemi visé.

La frame où l'analyse mange une touche ou un clic, le menu ne la reprend pas (`combat_analyse_a_mange`). Échap ne recule pas non plus d'une page et n'annule pas l'action en cours.

## Caméra

`combat_analyse_cadrer`, appelé par `combat_cam_update` tant que l'analyse est ouverte et qu'aucune animation de coup ne tient déjà la caméra.

| Moment | Zoom | Où |
|--------|------|-----|
| Fiche (A / E, flèches, survol 2 s, premier clic) | **1,32** | Toute la zone, poussée à côté du panneau. Joueur vers la droite de l'écran (`combat_analyse_zone_cam_x` → environ `0,72`). Ennemi vers la gauche (environ `0,28`). |
| Spécifications (Entrée, ou second clic sur la même personne) | **2,15** | Cette personne, décalée pour le panneau. `combat_analyse_zoom` |

| Réglage du gros plan | Valeur | Où |
|----------------------|--------|-----|
| Décalage | **13 %** de la largeur d'écran | `combat_analyse_cam_part` |
| Place du combattant | **63 %** si camp joueur, **37 %** si ennemi | `combat_analyse_ecran_acteur` |

Deux drapeaux. `analyse_detail` faux : la fiche est lisible, les lignes ne se déplient pas, la caméra reste sur la zone. Vrai : gros plan, ↑↓ et Entrée ouvrent chaque spécification. Le camp joueur, au gros plan, est poussé vers la droite : le panneau occupe la gauche. Le camp ennemi est poussé vers la gauche : le panneau occupe la droite.

Le suivi est un peu plus vif que le zoom du tour (lerp 0,12 / 0,09). Les trois plans de repos ne partent pas. Le flag graphique `camera_zoom` off laisse la vue à 1 ; le panneau s'affiche quand même.

Une animation de coup (`combat_cam_en_action`) reprend la caméra. Le panneau peut rester ouvert. Le zoom d'analyse revient dès que l'animation lâche.

## Panneau

`combat_analyse_panneau` : **44 %** de la largeur, marge 16. Sous 360 px de large, le panneau prend 360 px s'il tient. Joueur : collé à gauche. Ennemi : collé à droite. Le bord doré est celui qui regarde le combattant.

Le panneau est en coordonnées écran, pas transformé par la caméra. Il ne bouge pas quand le zoom arrive.

En-tête : nom, dresseur ou créature, talent, case, barre de PV (`hp` / `hp_max`). Les pastilles en dessous sont les vivants de la zone (`get_tous_acteurs` — pas le banc). Clic sur une pastille affiche sa fiche. Un second clic entre dans ses spécifications.

Puis la liste. Tant que `analyse_detail` est faux, c'est une lecture : stats, statuts (nom, stacks, tours), dernier coup, et les capacités ennemies. Rien ne se déplie. Entrée passe en spécifications : ↑↓ choisit une ligne, Entrée ou clic en déplie **une** à la fois. ← → ne défilent pas la liste : ils changent de personne, et passent dans l'autre camp au bout (`combat_analyse_deplacer`). La molette défile dans les deux modes.

Pied : rappel des touches.

L'anneau blanc suit le survol (position **déjà transformée** par `combat_cam_transform_pos`, pas la case brute). L'anneau doré est la personne affichée. Le survol d'une ligne ne vole le clavier que si la souris vient de bouger.

## Ce qu'on lit

### Nous (camp joueur)

Stats, statuts, dernier coup. **Pas les capacités.** C'est voulu : le joueur les choisit déjà dans le menu. Les afficher ici doublerait l'écran.

### Eux (camp ennemi)

La même fiche, **plus les capacités** (`move_pool_act`).

`combat_analyse_montre_capacites` est le seul interrupteur. Pour montrer les coups des alliés plus tard, c'est cette fonction — pas un second panneau.

### Stats

Une ligne par id : `hp`, `attaque`, `defense`, `attaque_spe`, `defense_spe`, `vitesse`.

Les PV sont toujours lisibles. Les cinq autres stats d'un **adversaire** restent `??` tant que cette stat n'a pas été concernée par une action, et ce savoir est relu dans la sauvegarde aventure (`slot.savoir`, par `data_id`). Le camp joueur montre ses stats. En spécifications, une stat encore inconnue dit « Pas encore découverte. » et n'appelle pas `get_final_stat_detail`.

Une stat entre dans le savoir au moment où le bandeau de l'action l'affiche (`combat_savoir_noter_coup`) :

| Action | Stats découvertes chez l'adversaire |
|--------|--------------------------------------|
| Il joue un coup physique | son attaque, sa vitesse, et le coup |
| Il joue un coup spécial | son attaque spéciale, sa vitesse, et le coup |
| Il joue un coup qui ne frappe pas, ou il se déplace | sa vitesse (et le coup, s'il y en a un) |
| Il encaisse un coup physique | sa défense et sa vitesse |
| Il encaisse un coup spécial | sa défense spéciale et sa vitesse |

Le combat venu du test aventure écrit ça dans l'emplacement (`aventure_ecrire_saves`). Un autre combat le garde pour la durée du combat. Au chargement du combat, `combat_savoir_charger` relit la sauvegarde.

Avant Entrée, une stat connue montre la variable sur l'instance (pour les PV : actuels / max). Si la variable n'est pas un nombre, `combat_stat_brute` relit `stats` dans le JSON de la créature ou du dresseur. En spécifications, la déplier appelle **une fois** `get_final_stat_detail` et affiche chaque ligne déjà produite par le calcul (base, palier de boost, talent, statuts, `ON_STAT_QUERY`, `IN_TERRAIN`, `HAS_STATUT`). Refermer et rouvrir relit. Tant que la ligne reste ouverte, le texte ne bouge pas : les hooks ne tournent pas à chaque frame.

Les PV du bandeau restent `hp` / `hp_max`. Le détail de la ligne PV est ce que **la formule** lit (`get_final_stat("hp")`), qui peut avoir des modificateurs en plus du simple compteur.

Ajouter une stat affichée = l'ajouter à `combat_analyse_stats_ids` et à `combat_analyse_stat_label`. Le détail suit tout seul si `get_final_stat_detail` la connaît.

### Statuts

Chaque entrée de `combat_statuts` : nom (`combat_statut_nom`), stacks, tours restants. `tours < 0` → « sans limite de tours ». Dépliée : `description` de `status.json` dans la langue du jeu.

Le libellé des tours est `combat_analyse_tours_texte`. L'icône sous le sprite, elle, reste `combat_statut_tours_label` (« 2t », « ∞ »).

### Dernier coup reçu

Uniquement un coup **offensif** qui passe par l'expression de dégâts. Au moment où les PV sont retirés, `apply_action_logic` appelle `combat_analyse_noter_coup`. La cible garde les **4** derniers, le plus récent en premier, dans `analyse_coups`.

La fiche :

| Champ | Contenu |
|-------|---------|
| `attaquant`, `move` | Noms déjà traduits (`combat_move_nom` : texte du coup, sinon `moves.json` via `move_id`) |
| `stats_ligne` | Au moment du coup : attaque ou attaque spéciale du lanceur, sa vitesse, puis la défense correspondante et la vitesse de la cible. Les nombres sont ceux du contexte de la formule. |
| `expression` | Le texte évalué (`formule_expr_pour`) |
| `ok`, `err`, `brut` | Résultat de `formule_eval` avant le plafond |
| `termes[]` | `{ nom, valeur }` pour chaque nom de `formule_noms` **présent** dans l'expression (`formule_nom_present`, donc `lanceur.attaque` ne vole pas `lanceur.attaque_spe`) |
| `etapes[]` | Une phrase par palier **qui change le nombre**, dans l'ordre du coup |
| `final`, `hp_avant`, `hp_apres` | Dégâts retenus et PV |

Ordre des étapes, chacune seulement si le nombre bouge :

1. Plafond (`ceil`, borné à 0). Expression illisible → 0, avec l'erreur.
2. Maîtrise du type (STAB)
3. Combo héroïque
4. Multi-attaques (`multi_decay`)
5. Talent `recevoir_degats`
6. Pion sacrificiel
7. Hooks à l'impact (`ON_DAMAGE_DEALT`)
8. Hooks à la réception (`ON_DAMAGE_TAKEN`)
9. Terrain océan

Le panneau montre d'abord `stats_ligne` (Attaque ou Attaque spéciale, Vitesse, puis la défense qui répond et la vitesse de la cible). Ensuite l'expression, chaque terme avec un libellé (`Lanceur · Attaque`, `Cible · Défense spéciale`, `Puissance`…), puis ces étapes, puis « Dégâts retenus » et les PV. S'il y a plusieurs coups, Entrée sur « Coup n / N » passe au précédent.

Le même résumé est sur le bandeau de résolution, dès que l'action part (`current_stats`, `combat_action_stats_texte`). Un coup physique affiche l'attaque du lanceur et la défense de chaque cible. Un coup spécial affiche l'attaque spéciale et la défense spéciale. La vitesse est sur les deux. Un déplacement n'affiche que la vitesse du lanceur. Les valeurs du bandeau passent par `get_final_stat` une fois, au départ de l'action.

**Pas encore dans cette fiche** (à brancher plus tard, sans mélanger avec la formule) : poison et autres dégâts de fin de tour, recul, dégâts d'un effet qui ne passe pas par `formule_eval`. Pour un nouveau palier qui modifie `degats` dans `apply_action_logic`, pousser une ligne dans `_etapes_an` **au même endroit** que le changement. Ne pas recalculer la formule dans le panneau.

### Capacités (ennemis)

Chaque coup de l'adversaire est `??` tant qu'il ne l'a pas joué. Déplié : « Pas encore utilisée. » Une fois le coup dans `savoir` (même espèce, sauvegarde de l'emplacement), la ligne montre le nom (`combat_move_nom`), le type, la catégorie et la puissance (`moves.json → attaque`). Sous le nom : la stat offensive de cette créature (attaque, ou attaque spéciale si le coup est spécial), sa vitesse, et le nom de la défense que le coup interroge. Un chiffre encore inconnu reste `??`. Dépliée : description, priorité, portée, PP, et une mention courte si le coup peut poser un statut ou modifier une stat. Le détail des effets reste dans les JSON ; le panneau ne les réinterprète pas.

Le bandeau de résolution, lui, nomme le coup au moment où il part : c'est là qu'il est découvert.

## Souris

Le clic **sur un combattant** ouvre sa fiche même pendant le verrou souris (30 s / 2 s), **sauf** pendant un sous-menu ou une visée (`combat_analyse_souris_au_menu`). Dans ce cas le clic n'est pas mangé : la visée le reçoit. Un second clic sur la même personne entre dans les spécifications. Les boutons du menu, eux, attendent toujours la fin du verrou. Une fois le panneau ouvert, la fin du step appelle `jeu_souris_relacher`.

Rester **2 secondes** sur un vivant (`combat_analyse_suivre_hover`) ouvre la même fiche, sans passer en spécifications. Ce survol est coupé pendant un sous-menu ou une visée, et son compteur repart à zéro. Le compteur repart aussi si le curseur change de personne. S'il est déjà sur la personne affichée, le survol ne la quitte pas.

Le survol utilise la position écran après zoom. Ne pas reprendre le test de `obj_menu_ciblage` sur les coordonnées brutes de la case : le sprite, lui, est déjà transformé.

La molette au-dessus du panneau fait défiler l'analyse, pas la console F4.

## Où étendre

| Envie | Endroit |
|-------|---------|
| Autre touche ou une gâchette en accord (LT maintenu + A) | `combat_analyse_touche_gauche` / `combat_analyse_touche_droite` |
| Autre zoom ou un panneau plus large | `combat_analyse_zoom`, `combat_analyse_cam_part`, `combat_analyse_largeur` |
| Une section de fiche | `combat_analyse_rows`, un `kind` (`section`, `choix`, `detail`) et un `role` si la ligne se déplie |
| Une stat de plus | `combat_analyse_stats_ids` + `combat_analyse_stat_label` |
| Un palier de dégâts visible | `_etapes_an` dans `apply_action_logic`, pas un second calcul |
| Montrer les coups des alliés | `combat_analyse_montre_capacites` |
| Dégâts qui ne viennent pas d'une formule | une autre fiche, à côté de `analyse_coups`, pour ne pas faire croire que le poison est une expression |

Le menu (`combat_menu_step` / `combat_menu_draw`) sort tout de suite si l'analyse est ouverte. Un nouveau geste du menu ne doit pas être lu en double ici.
