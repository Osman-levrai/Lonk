# Test aventure

Carte de test en **vue de haut**, séparée de l'overworld `test_tiled`. Le personnage est l'aventurier `spr_c_adv`. Les créatures rencontrées gardent leurs sprites overworld (`sprites_ow`).

Hub : **Test aventure**. Doc menu : [08-debug-menus.md](08-debug-menus.md). Pokédex de départ : [07-engine.md](07-engine.md).

## Carte

- Room `rm_aventure`, contrôleur `obj_aventure`. La carte fait 2560×1920. La vue fait 1366×768.
- Murs, départ et PNJ : `datafiles/data/aventure.json` (`carte`, `joueur`, `pnj`), sauf si une carte Tiled est posée (section suivante).
- Tu déplaces l'aventurier, pas une créature. L'équipe sert au combat.
- Le guide parle avec `dialogue_lancer` (dialogue `aventure.dialogue`, par défaut `aventure_guide`). **Espace**, **Entrée** ou **E** à moins de 72 px.

| Touche | Effet |
|--------|--------|
| ZQSD, flèches, stick | Déplacement (diagonales à la même vitesse) |
| Espace / Entrée / E | Parler au guide |
| C | Équipe et boîte |
| R | Registre (Pokédex) |
| Tab | Barre admin |
| F3 | Boîtes de collision |
| F9 | Retour au hub (la position est écrite) |
| F5 | Recharge les JSON. La carte déjà ouverte garde son sol et ses murs |

### Sprites de l'aventurier

`aventure_hero_animer` pose les sprites `spr_c_adv` :

| Mouvement | Sprite |
|-----------|--------|
| Arrêt | `spr_c_adv_iddle_d`, `_u`, `_ds`, `_us` |
| Marche | `spr_c_adv_walk_d`, `_u`, `_ds`, `_us` |
| Contact d'une rencontre | `spr_c_adv_attack1_d` |

La gauche est le sprite de côté retourné (`image_xscale` négatif). Échelle `AVENTURE_HERO_SCALE` (2). Les pieds dessinés (bas de la bbox) sont posés sur le point de collision, pas le bas du canvas.

Les animations jouent à **15 images par seconde**. `image_speed` du Play vaut 1 : GameMaker joue alors le sprite à la cadence écrite dessus (joueur, mobs, instances de room). `aventure_vitesse_sprite` part de cette cadence. Si elle est déjà 15, `image_speed` reste 1. Sinon le multiplicateur est `15 / playbackSpeed`, pour retomber sur 15. On ne divise plus la cadence du sprite par les 60 images/s du jeu.

Les autres corps (guide, rencontres) passent par `creature_ow_appliquer` : idle, run, attack, surprise.

## Caméra

Vue 0, 1366×768. La room du hub a les vues coupées, et changer `room_width` au chargement remet la vue à zéro : la caméra est donc recréée **après** ce changement, puis rebranchée à chaque fin de step et encore juste avant de dessiner le sol (`aventure_camera_poser`). La taille de marche n'est fixée qu'une fois, à `camera_create_view`. Ensuite seule la position bouge : rappeler `camera_set_view_size` à chaque image fige le défilement. En combat, le plan zoom 1 est cette même vue, centrée sur le terrain (`aventure_cadre_1v1`), pas un cadrage serré du groupe. Les zooms la resserrent via `combat_cam_vue_monde`. La marche reprend ensuite sa taille.

1. La cible est les pieds du joueur, plus un regard de **56 px** dans la direction du déplacement. Ce regard est lissé (lerp 0,22) pour ne pas sauter quand on tourne.
2. La cible est bornée pour que la vue ne sorte pas de la carte. Si la carte était plus petite que la vue, la caméra resterait au centre.
3. Le suivi est `1 - exp(-10 × dt)` (dt en secondes, plafonné à 50 ms). À 60 images/s, la caméra rattrape la cible en une fraction de seconde, sans dépendre du framerate.
4. Le coin de la vue est arrondi au pixel, pour éviter le tremblement des sprites.
5. À l'ouverture de la room, la position logique est posée tout de suite sur la cible. La caméra GameMaker est créée à la fin du premier step, déjà sur cette position.

Le HUD est en Draw GUI : il ne bouge pas avec la carte.

## Fond

Le sol du test aventure reprend `spr_proto_room_floor`, le fond déjà posé dans la room `tactical`. `carte.fond` dans `aventure.json` peut nommer un autre sprite. `aventure_draw_fond` ne dessine que les tuiles qui croisent la vue : le dessin suit la caméra. Une lumière légère suit l'aventurier.

S'il manque le sprite, le sol retombe sur le rectangle vert. Les combats de test et les autres rooms ne changent pas : leur fond reste celui de la room, et le combat tactique garde le rectangle fixe `combat_hud_fond_terrain`. Le combat lancé depuis cette carte ne l'utilise pas : il reste sur ce sol.

Dès qu'une carte Tiled est lue, ce sprite n'est plus dessiné : le sol vient du TMX, et la lumière suit toujours l'aventurier.

## Terrains Tiled

Les cartes se font dans [Tiled](https://www.mapeditor.org/). Le test aventure prend le fichier nommé par `aventure.json → carte.tmx` (en ce moment `maps/test.yy`, l'export room GameMaker). Si ce champ est vide, il prend le premier `*.tmx` de `datafiles/maps/`, sinon le premier `*.tmj`. S'il est introuvable, le jeu le signale et **garde** le sol JSON.

Depuis l'IDE, déposer le fichier suffit (le jeu lit `datafiles/` du projet). Pour un build exporté, le TMX et l'image du jeu de tuiles doivent être des fichiers inclus. Rouvrir la room (F9, puis Test aventure) recharge la carte. F5 relit le JSON, pas le TMX déjà ouvert. Un changement de `scr_tiled` ne s'applique qu'après avoir arrêté le jeu et relancé avec Play.

Lecture : CSV, base64, et le **zlib** par défaut de Tiled. Le JSON Tiled (`.tmj`) aussi. gzip et zstd sont refusés. Une carte infinie aussi.

Un jeu de tuiles est **une feuille**, mais le jeu dessine **une image par tuile** avec `draw_sprite_ext` sur un sprite du projet. Les feuilles Aseprite sont intégrées ainsi :

| Fichier source | Sprite feuille (room) | Sprite une image par tuile | Tileset |
|----------------|----------------------|----------------------------|---------|
| `futaie arterielle` 160×160, 32×32 | `spr_futaie_arterielle` | `spr_tuile_futaie` (25 images) | `futaie_arterielle` |
| `tree zone 1-Sheet` 300×140, 100×140 | `tree_zone_1_Sheet` | `spr_tuile_arbre` (3 images) | |
| `racine-sol-Sheet` 360×110, 120×110 | `racine_sol_Sheet` | `spr_tuile_racine` (3 images) | |

L'export room `datafiles/maps/test.yy` est aussi la room `test` du projet. Le test aventure relit ce `.yy` : case vide = `2147483648`, sinon l'indice de l'image. Les arbres et les racines utilisent le rectangle `u0` pour choisir l'image. L'origine est en bas à gauche, donc une tuile plus grande que la grille dépasse vers le haut. Un calque `solide` est dessiné et bloque au pied de chaque image. `carte.tiled` peut nommer un autre dossier ; vide, les images d'un TMX sont cherchées à côté de la carte.

| Dans Tiled | En jeu |
|------------|--------|
| Calque de tuiles | Dessiné dans l'ordre. Un calque masqué est ignoré |
| Calque nommé `collision`, `collisions`, `murs`, `mur`, `solid` ou `solide` | Chaque tuile non vide est un mur. Le calque est dessiné s'il est visible dans Tiled. Masqué, il bloque sans être dessiné |
| Objet ou calque `joueur`, `player`, `spawn` ou `depart` | Pieds de l'aventurier. Un point : ses coordonnées. Un rectangle ou une tuile : le bas, au milieu |
| Objet `pnj`, `guide` ou `npc` | Le guide. Propriété `creature` ou `id` : l'espèce. Sinon celle du JSON |
| Calque d'objets du même nom que les murs | Chaque rectangle est un mur |

S'il **n'y a pas** de calque de collision, les rectangles `carte.murs` du JSON restent (les bords). S'il y en a un, même vide, seuls les murs Tiled comptent.

Le point `joueur` ne s'applique **qu'une fois** par fichier : la sauvegarde retient `carte_tmx`. Revenir sur la même carte garde la position. Un autre fichier (ou un emplacement effacé) reprend le point. Sans objet `joueur`, le départ reste celui de la sauvegarde, puis du JSON.

Le script est `scr_tiled` (`tiled_carte_aventure`, `tiled_dessiner`). L'import LDtk du projet n'est pas utilisé ici.

## Équipe sur la carte

Seules les **deux** premières créatures vivantes de l'équipe marchent derrière l'aventurier. Le banc reste dans le menu. Elles n'ont **pas de collision** : on les traverse (`av_kind` `"equipe"`, absentes de `aventure_boites_obstacles`). Le guide, les murs et les rencontres bloquent toujours.

`aventure_suite_placer` choisit les places. Derrière le regard, un éventail (centre, gauche, droite, puis une seconde rangée). Chaque place est refusée si la boîte des pieds, élargie de `AVENTURE_SUITE_MARGE` (12 px), touche un mur ou un autre corps, ou si elle est à moins de `AVENTURE_SUITE_ECART` (56 px) du joueur ou d'une autre de l'équipe. Il faut aussi de la place pour marcher : au moins deux des quatre pas de 48 px (gauche, droite, haut, bas) sont libres. Sinon on cherche en spirale, par pas de 16 px, jusqu'à 240 px, d'abord un point qui a cette place, sinon le moins mauvais.

Chaque fin de step, elles marchent vers leur place (`AVENTURE_SUITE_VIT`, 4,5 px). Un mur les arrête. Elles ont leur taille normale et regardent dans le même sens que l'aventurier. Pas de fondu.

Une créature à 0 PV ne sort pas. Changer l'équipe met à jour la suite : si une des deux premières quitte le terrain, une du banc prend sa place derrière l'aventurier.

## Collisions

Boîte des **pieds**, pas le bbox du sprite (il change avec la frame). L'aventurier à l'échelle 2 utilise la même boîte.

- Demi-largeur `14`, hauteur `18` vers le haut (`AVENTURE_BOX_HW`, `AVENTURE_BOX_H`).
- X puis Y. Chaque axe avance par pas de 1 px et s'arrête au contact (les bords qui se touchent ne comptent pas comme un chevauchement).
- Un mur bloque. Une autre créature bloque, sauf l'équipe qui suit (elle se traverse). Entrer dans une rencontre (`id` qui commence par `enc_`) lance le combat.
- Rester déjà dans un mur ne téléporte pas : le pas est refusé. Les départs sont cherchés sur une place libre.

`aventure_collision_tests()` tourne à l'ouverture de la room. Le HUD affiche `Tests 14/14`. **F3** ou le bouton **Collisions** dessine la boîte (vert) et les murs (rouge). Les mêmes chiffres sont dans `tools/test_menu_combat.py`.

## Registre (Pokédex)

`aventure.json → registre` est le Pokédex **de départ** : ids de `creatures.json`, sans doublon, dans l'ordre d'affichage.

L'engine : **Aventure → Registre**. On ajoute une créature, on la monte, on la descend, on la retire. Ctrl+S / l'auto-save écrit le JSON. F5 en jeu le relit.

En jeu, **R** ou le bouton **Registre** ouvre la liste des espèces connues. Une ligne dit **vue** ou **capturée**. Le panneau de droite montre le type, les stats, le talent, les coups et le taux de capture. Une espèce capturée (ou du registre de départ) montre ses chiffres. Une espèce seulement vue montre `??` à la place d'une stat ou d'un coup tant qu'un combat ne les a pas révélés (`savoir` dans la sauvegarde).

- Une sauvegarde neuve connaît déjà toute la liste du JSON, et ces espèces sont capturées.
- Rencontrer une créature sauvage l'ajoute au registre comme **vue**, même si le combat est abandonné.
- La capture la marque **capturée** et l'ajoute à la collection.

## Équipe et boîte

L'équipe de combat tient au plus `regles.json → equipe.max` (6). Le reste de la collection est dans la **boîte**.

**Échap** ouvre le menu : Équipe, Registre, Dresseur. Un second Échap le ferme. Depuis une page, Échap revient au menu.

**C** ou le bouton **Équipe** ouvre les deux colonnes. Flèches pour choisir, **Entrée** ou un clic envoie la créature dans l'autre colonne. L'équipe pleine refuse un nouvel arrivant. Les deux premières de l'équipe sont sur le terrain. Les suivantes sont le banc. Le dresseur n'est pas une de ces lignes.

**Dresseur**, dans le menu, choisit qui occupe la place du milieu (`dresseurs.json`). L'emplacement garde `dresseur`. Le défaut est `aventure.json → dresseur`, sinon `dresseur_test`.

Une sauvegarde neuve met les six premières du registre en équipe, et les suivantes dans la boîte. Un emplacement déjà rempli garde sa collection : on l'efface au hub pour repartir du registre actuel.

Le HUD de droite montre le dresseur, puis l'équipe (PV et stats), pas le Pokédex. Les deux lignes dorées sont celles du terrain.

## Deux sauvegardes

Fichier local `working_directory/aventure_saves.json` (pas dans `datafiles/`). Deux emplacements.

Chaque emplacement garde la position, le registre, les espèces capturées, l'équipe, la boîte, le dresseur, les PV, les créatures posées sur la carte, et `savoir` : par espèce, les coups vus et les stats découvertes au combat.

- **Jouer** sur un emplacement vide copie le registre du JSON.
- **Continuer** reprend l'emplacement.
- **Supprimer** (bouton ou Suppr / retour arrière) le remet à vide.

Un ancien emplacement qui n'a que `registre` (l'ancienne équipe ordonnée) est relu ainsi : cette liste devient le Pokédex et la collection, les six premières en équipe, le reste dans la boîte.

## Admin, combat et capture

**Tab** ou **Admin** ouvre la liste des créatures. Flèches pour choisir, **Entrée** ou un clic pour en poser une devant toi. Le déplacement est coupé tant que la barre ou un menu est ouvert. **Échap** ferme l'admin, ou ouvre le menu s'il n'y en a pas.

Au combat, le camp du joueur est deux créatures et le dresseur choisi (la troisième place, au milieu). Le dresseur se change dans le menu, pas en déplaçant une créature.

Marcher dans cette créature lance la **mise en place**, sur la carte, sans fond noir et sans changer de room.

Sur le côté joueur, seules les deux créatures du terrain se placent, avec le dresseur au milieu. Le banc ne vient pas sur la carte. Haut, dresseur et bas restent l'un au-dessus de l'autre, sur la colonne du milieu (`[1, 1, 1]`). Le sauvage est en face (`[4, 4, 4]`). `aventure_grille_chercher` pose ce groupe dans une zone libre. Si le milieu est bouché, la grille glisse par pas de 16 px.

On les voit marcher jusqu'à ces cases (`AVENTURE_MISE_VIT`). Le terrain est toujours orienté comme un 1vs1 : joueur à gauche, ennemi à droite, même si l'approche vient d'un autre côté. Les cases tombent sur les mêmes fractions d'écran que les combats de test (8 % … 92 % en largeur, 25 % / 50 % / 75 % en hauteur) quand la vue 1366×768 est centrée dessus. Les zooms (décision, analyse, coup, repos) cadrent donc le même point d'écran. Le sol et les sprites suivent ce zoom. Les noms, les PV et le menu restent en HUD. Hors combat, le défilement suit de nouveau l'aventurier, à la taille de marche. Le rectangle fixe `combat_hud_fond_terrain` ne sert qu'aux combats de test, dans `rm_test_tbRPG`.

L'équipe envoyée au combat reste celle de l'emplacement, banc compris pour un changement en cours de tour (`global.ow_equipe`, puis l'équipe d'avant est rendue). Sur la carte, on ne voit que les deux du terrain. **Continuer** retire le combat et rend la carte, sans écran d'attente. Au retour, ces deux-là remarchent derrière l'aventurier.

**Capturer** est l'action déjà prévue pour un combat `sauvage` (priorité 4, coût `lien.cout_capture`). La chance est `capture_chance` : le taux de l'espèce, plus un bonus quand il lui manque des PV. Ce n'est pas la capture puzzle.

- Succès : la créature rejoint l'équipe s'il reste une place, sinon la boîte. Elle est marquée capturée dans le registre. La rencontre quitte la carte.
- Déjà dans la collection : le combat se termine quand même, sans doublon.
- **Victoire** : la rencontre quitte la carte, sans rejoindre la collection.
- **Défaite** ou **F9** pendant le combat : elle reste. F9 n'enregistre pas la capture.

Le combat est celui du jeu (`combat_construire`, `combat_tenter_capture`), pas une copie des règles. Hors aventure, une capture réussie va toujours dans `ow_capturer_creature` (équipe overworld, puis PC).
