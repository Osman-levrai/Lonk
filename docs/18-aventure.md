# Test aventure

Carte de test en **vue de haut**, séparée de l'overworld `test_tiled`. Le personnage est Brys adolescent (`spr_brys_*`, dossier `personnage/brys/adoslencent`), à sa taille d'image. Les créatures rencontrées gardent leurs sprites overworld (`sprites_ow`).

Hub : **Test aventure**. Doc menu : [08-debug-menus.md](08-debug-menus.md). Pokédex de départ : [07-engine.md](07-engine.md).

## Carte

- La room est celle de `aventure.json → carte.room` (en ce moment `test`). Le contrôleur est `obj_aventure`. La vue fait 1366×768. La taille est celle de la room.
- L'image interne reste 1366×768 (`jeu_rendu_verrouiller`). La fenêtre, sans bord, prend toute la taille de l'écran (QHD, 1080p ou autre) et cette image est agrandie pour la remplir. Elle ne se tire pas à la souris. Le HUD reste sur la grille 1366×768.
- Le guide et le départ de secours restent dans `aventure.json` (`pnj`, `joueur`) tant que la room ne les pose pas (section suivante).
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
| F2 | Soleil : tour sur 360°, cycle jour / nuit |
| F9 | Retour au hub (la position est écrite) |
| F5 | Recharge les JSON. La carte déjà ouverte garde son sol et ses murs |

### Sprites de l'aventurier

`aventure_hero_animer` pose Brys adolescent, échelle `AVENTURE_HERO_SCALE` (1) : la taille du fichier, sans agrandissement. Les pieds dessinés (bas de la bbox) sont posés sur le point de collision.

| Regard | Arrêt | Marche |
|--------|--------|--------|
| Face | `spr_brys_iddle` | `spr_brys_walk` |
| Dos | `spr_brys_iddle_up` | `spr_brys_run_up` |
| Gauche | `spr_brys_iddle_left` | `spr_brys_run_left` |
| Droite | le gauche retourné | le gauche retourné |
| Diagonale bas | `spr_brys_left_down`, `spr_brys_right_down` | `spr_brys_run_left_down`, `spr_brys_run_right_down` |
| Diagonale haut | `spr_brys_iddle_left_up`, `spr_brys_iddle_right_up` | `spr_brys_run_left_up`, `spr_brys_run_right_up` |

Le dossier n'a pas de marche de côté ni de dos : ces directions prennent les sprites `run`. La face prend `spr_brys_walk`.

Les animations jouent à **15 images par seconde**. `image_speed` du Play vaut 1 : GameMaker joue alors le sprite à la cadence écrite dessus (joueur, mobs, instances de room). `aventure_vitesse_sprite` part de cette cadence. Si elle est déjà 15, `image_speed` reste 1. Sinon le multiplicateur est `15 / playbackSpeed`, pour retomber sur 15. On ne divise plus la cadence du sprite par les 60 images/s du jeu.

Les autres corps (guide, rencontres) passent par `creature_ow_appliquer` : idle, run, attack, surprise.

## Caméra

Vue 0, image 1366×768. La room du hub a les vues coupées, et changer `room_width` au chargement remet la vue à zéro : la caméra est donc recréée **après** ce changement, puis rebranchée à chaque fin de step et encore juste avant de dessiner le sol (`aventure_camera_poser`). La taille n'est reposée que lorsqu'elle change : rappeler `camera_set_view_size` à chaque image fige le défilement. La vue de marche (`aventure_vue_suivi`) reste dans la room. Elle laisse environ 200 px de course pour suivre le joueur, et montre le reste : c'est le dézoom. Même proportion, jamais au-delà de 1366×768. Le suivi se cale sur les pieds. L'image est agrandie pour remplir l'écran. On ne laisse pas de bande hors de la room : ce bandeau gardait l'image précédente. En combat, le plan zoom 1 est le plus grand rectangle de même proportion qui tient dans la room (`aventure_cadre_taille_pour`), centré sur le terrain (`aventure_cadre_1v1`), pas un cadrage serré du groupe. Les zooms le resserrent via `combat_cam_vue_monde`. Tant que le livre est fermé, la vue est ramenée dans la room (`aventure_cam_gui_bornes`). Livre ouvert, le regard du défilement, du gros plan et du coup n'est pas ramené au centre : la perspective montre déjà au-delà du cadre. La marche reprend ensuite sa taille, et elle reste bornée.

1. La cible est les pieds du joueur, plus un regard de **20 px** dans la direction du déplacement. Ce regard est lissé (lerp 0,22) pour ne pas sauter quand on tourne.
2. La cible est bornée pour que la vue ne sorte pas de la carte. Si la carte était plus petite que la vue, la caméra resterait au centre.
3. Le suivi est `1 - exp(-18 × dt)` (dt en secondes, plafonné à 50 ms). À 60 images/s, la caméra rattrape la cible en une fraction de seconde, sans dépendre du framerate.
4. Le coin de la vue est arrondi au pixel, pour éviter le tremblement des sprites.
5. À l'ouverture de la room, la position logique est posée tout de suite sur la cible. La caméra GameMaker est créée à la fin du premier step, déjà sur cette position.

Le HUD est en Draw GUI : il ne bouge pas avec la carte.

## Fond

Tant que `carte.room` est rempli, GameMaker dessine l'intérieur de la room. Le sol peint dans Tiled prolonge cette pièce, et la marche s'arrête sur ces tuiles.

Si `carte.room` est vide, le sol reprend `spr_proto_room_floor` (`carte.fond`), ou le TMX de `carte.tmx`. Une lumière légère suit alors l'aventurier. Les combats de test et les autres rooms ne changent pas.

## Room de l'éditeur

Tu construis le terrain dans l'éditeur de room. `carte.room` vaut `test` : **Test aventure** ouvre cette room. Les tuiles et les sprites du projet (`futaie_arterielle`, `spr_futaie_arterielle`, `tree_zone_1_Sheet`, `racine_sol_Sheet`, `spr_tuile_*`) se posent comme dans n'importe quelle room. La room `test` crée `obj_aventure` toute seule. Une autre room doit contenir une instance de `obj_aventure`.

Stop, puis Play, après un changement de room ou de script. F5 relit le JSON, pas la room.

### Lien Tiled

La carte éditée est `map/futaie arterielle/a.tmx`. Elle peut être infinie : les chunks, y compris en coordonnées négatives, sont recousus. La zone marchable est le sol peint, pas les chunks vides. La caméra part de cette origine.

Le sol déjà peint dans la room n'est pas réécrit. L'export `rooms/test/test.tmj` ne pose des tuiles que là où cette room ne couvre pas, avec le même tileset. La marche s'arrête sur le sol peint : un chunk vide ne se traverse pas. Les herbes, les feuilles et les murs animés viennent de la feuille du projet (`herbes_zone_a`, pas une bande d'images séparées). La marche est à plat. Au combat, ce calque de tuiles est redessiné vers l'horizon. Un enregistrement du `.tmx` seul est repris si le `.tmj` n'a pas changé. L'export `.yy` met à jour la room de l'éditeur.

Rien n'est fabriqué pour toute la carte au lancement. Le sol hors de la vue n'est pas redessiné à la main. Les feuilles, l'herbe et les murs deviennent des instances autour du joueur, quatre par image, et disparaissent dès qu'ils sortent de la vue. F5 ne relit pas ces fichiers : la room ouverte le fait toute seule.

| Dans la room | En jeu |
|--------------|--------|
| Tuiles et sprites | Dessinés par GameMaker |
| `obj_colision` | Bloque. La boîte suit le sprite et son échelle |
| Calque nommé `collision`, `collisions`, `murs`, `mur`, `solid` ou `solide`, ainsi que ses sous-calques (`solide_Assets`, `solide_tm_…`) | Chaque tuile est un objet. Sa profondeur est le pixel visible le plus bas. Le masque Tiled ne sert qu'à bloquer : l'export `.yy` ne l'emporte pas, il est lu dans le `.tsx` |
| Calque `herbu` / `herbe` | Herbe sauvage, et seule source des rencontres. Le détail est plus bas |
| `obj_av_spawn` | Départ, à l'origine de l'instance. S'il y en a plusieurs, le dernier gagne. Le déplacer puis relancer déplace l'aventurier |
| Instance sur un calque `joueur`, `player`, `spawn` ou `depart` | Même rôle, s'il n'y a pas de `obj_av_spawn` |
| Instance sur un calque `pnj`, `guide` ou `npc` | Place le guide |

Sans spawn, le départ reste celui de la sauvegarde, puis `joueur` dans le JSON. **F3** dessine les masques en rouge.

**F2** ou **Soleil** ouvre le cadran. Le soleil fait le tour : 90° en haut est le midi, 270° en bas est la nuit. L'ombre est la silhouette des pixels visibles, à la taille de ce dessin. Le personnage tient dans un coin de son image : l'ombre ne prend pas le cadre vide autour. Elle part du bas de ces pixels et le haut se penche à l'opposé du soleil. **← →** ou le clic sur le cercle règlent l'angle. **Lancer le cycle** le fait tourner tout seul. Le voile du ciel suit la même hauteur : orange à l'horizon, bleu la nuit.

Les masques dessinés dans l'éditeur de collision de Tiled ne sont pas dans `test.yy`, ni dans le calque du `test.tmj`. Le `test.tmj` montre les calques (`solide`, `player`, le sol) et pointe vers le tileset. Les formes sont dans ce tileset, `tm_trees_zone_a.tsx`. Le jeu suit ce lien. Un rectangle est repris tel quel. Un polygone bloque par sa boîte. Une tuile listée dans le tileset sans forme ne bloque pas. Une tuile absente de ce fichier reprend le cadre du sprite. La profondeur, elle, ne suit pas ce masque : c'est le pixel opaque le plus bas du dessin, image par image. Le cadre vide en dessous ne compte pas. L'aventurier est trié de la même façon, sur le pixel le plus bas de l'image en cours. Tant que ce pixel est au-dessus de celui de l'objet, l'objet le couvre entièrement, jambe comprise. Dès qu'il passe en dessous, le personnage passe devant. Une feuille inclinée prend le pixel le plus bas après l'inclinaison. Un groupe `solide` de l'éditeur (sous-calques `solide_Assets`, `solide_tm_…`) compte comme le calque `solide` : ombre et collision.

Une tuile volante reprend les feuilles du premier prototype. Elle l'est si son nom, son calque, son sprite ou sa classe contient `volant`, ou si la tuile Tiled a une propriété `volant` (un nombre). Ce nombre est le poids. Le vent est irrégulier : une houle lente, plus un frisson. Une tuile légère (`0.2`) suit avec du retard et dépasse un peu. Une tuile lourde (`1`) bouge peu et revient vite. Seul le personnage joué la plie : tant qu'il marche dedans, elle s'incline dans son sens et froisse. L'équipe qui suit ne la touche pas. Le calque d'où elle vient est masqué, pour ne pas laisser le dessin figé en dessous. Le pivot est le bas, au centre. Sa profondeur est le pixel visible le plus bas, après l'inclinaison, comme les autres objets. Sur un calque solide elle bloque encore. Ailleurs on la traverse.

### Livre pop-up

Au début d'un combat sur la carte, la caméra descend jusqu'à 20° au-dessus de l'horizon. C'est une vraie perspective GameMaker (`matrix_build_lookat`, `matrix_build_projection_perspective_fov`, 50° de champ vertical). Le ciel occupe le haut de l'écran, le sol proche est grand, les tuiles du fond rapetissent jusqu'à la ligne d'horizon. Les deux camps restent à gauche et à droite : la profondeur va du premier plan vers le haut de la carte. Le calque de tuiles est redessiné case par case sur le plan du sol, avec l'image d'animation en cours, et il couvre la vue jusqu'à l'horizon. L'herbe reste à plat. Les arbres et les murs proches se dressent autour de leur pied, à l'angle écrit sur la tuile. Les créatures, les dresseurs et le personnage sont les mêmes sprites qu'en 2D (animation, sens, taille en pixels du monde), debout sur leur case. Le zoom déplace la caméra : ils restent collés au sol, et celui du fond rapetisse avec les tuiles. Les menus restent en 2D d'écran : une caméra orthographique de la taille du GUI, sinon l'interface tourne. La visée clique le rectangle du sprite debout. Les boutons de l'ancien menu de config (spr_hud_config_test) ne sont pas dessinés sur le sol. Les zooms du combat — défilement, gros plan, coup, analyse — déplacent cette caméra, y compris à zoom 1. Une zone de terrain posée est un carré au sol autour de ses cases (`combat_terrain_draw_patch`), avec son nom en HUD. Les tests plat gardent le rectangle rempli. La visée lit les mêmes points à l'écran. La lumière suit le soleil (F2) après cette inclinaison : le midi éclaire, la nuit assombrit, le sol et les faces tournées ne prennent pas la même teinte. Les barres, les cercles de déplacement, le ciblage et les menus lisent la même projection, et leur taille suit la profondeur. Les combats du hub, du test rapide et du test libre restent en 2D plate. La marche reste à plat. À la fin, le sol de la room revient. Les collisions ne changent pas.

Les propriétés se posent sur la tuile du tileset. Chaque instance en hérite. Un objet Tiled au même endroit (à 12 px près) peut en surcharger une partie, et une propriété sur le graphisme de la room aussi.

| Propriété | Rôle |
|-----------|------|
| `tilt_mode` | `flat` reste au sol. `billboard` se dresse face à la vue (arbre, buisson). `wall` est un plan rigide (mur, falaise). Sans mode, l'objet ne se dresse pas. |
| `pivot` | Ancre `x,y`. Une valeur entre 0 et 1 est une fraction du sprite. Sinon ce sont des pixels de la tuile. Sans pivot, l'ancre est le pixel opaque le plus bas, au milieu. |
| `tilt_angle` | Angle final, en degrés. Sans angle, un `billboard` ou un `wall` prend 28°. Un dessin 3/4 tient autour de 20 à 35°. |
| `height` | Hauteur logique. Sans valeur, c'est la hauteur du sprite. |
| `arena_rule` | Dans la zone de combat : `keep` reste, `fade` s'estompe, `hide` disparaît. Sans valeur, c'est `hide`. |
| `delay` | Retard en secondes, ajouté au retard de la vague. |

L'arène est le rectangle des colonnes de combat, élargi de 64 px. Dedans, la règle s'applique et rien ne se dresse. Dehors, dans une marge de 220 px, les `billboard` et les `wall` montent de 0° à `tilt_angle`. Le retard suit la distance au centre, donc l'arène se construit en vagues. À la fin du combat, la vague repart à l'envers. Plus loin, tout reste immobile.

Les arbres de `tm_trees_zone_a.tsx` sont en `billboard` (32° et 28°) et `hide` : près de l'arène ils se dressent, dedans ils disparaissent. L'herbe de `herbes_zone_a.tsx` (tuiles 0 à 5) est `flat` et `keep` : elle suit le sol en perspective. Sans `height`, la hauteur est celle du sprite. F5 ne relit pas le `.tsx` : il faut ressortir de la room.

Une tuile qui a une animation dans le tileset (`<animation>`, durée de chaque image) joue cette suite. Le dessin change de case dans la feuille, à la cadence indiquée. Au combat, cette case est le rectangle de texture du quad 3D : l'image ne quitte pas sa tuile.

### Coût

Le dessin ne change pas. Ce qui change, c'est ce qu'on recalcule.

La silhouette (ombre et bas des pixels) est lue **une fois par case** de la feuille, pas à chaque image. Le sprite d'ombre est déjà teinté `(8, 12, 22)` : plus de brouillard GPU par tuile. Le soleil, le joueur et le rectangle de la vue sont lus une fois par image (`obj_aventure`, début de step). Les quatre coins de l'ombre sont un tableau réutilisé.

Une tuile dont le rectangle, ombre comprise (140 px sur les côtés, 200 px en bas), est hors de la vue ne se dessine pas, ne s'anime pas et ne refait pas sa profondeur. Une tuile trop loin est détruite. Une tuile immobile fige sa profondeur après la première lecture, et seulement une fois qu'elle est entrée dans la vue. L'herbe la refait seulement quand le joueur entre ou sort de la touffe. Une tuile volante la refait à chaque image, par les quatre coins après l'inclinaison, sans relire les pixels.

Les murs sont rangés dans une grille de 64 px (`murs_idx`). Le pas du joueur et le placement de l'équipe n'interrogent que les cases sous les pieds. Les tests de collision sans cette grille gardent le parcours complet. L'équipe ne recopie plus la liste des murs.

Les premières images d'une animation sont préparées à raison de quatre cases par image, pour ne pas figer le jeu quand l'herbe démarre. Les tuiles qui partagent la même case réutilisent le même sprite.

## Herbe sauvage

L'herbe est lue dans le tileset Tiled, pas dans `aventure.json`. La room ne garde que le dessin. Les propriétés et les animations sont dans le `.tsx`.

La carte `rooms/test/test.tmj` cite `herbes-zone-a.tsx`. Le fichier s'appelle `herbes_zone_a.tsx` (souligné), dans `map/futaie arterielle/` à la racine du projet. Le lien du `.tmj` remonte encore de quatre dossiers, vers l'ancien `C:\Users\Osman\map\`. Le jeu accepte le tiret et le souligné. Depuis l'IDE, il ouvre d'abord `map/futaie arterielle/`. Sans ce fichier, la touffe reste figée et aucun combat ne part.

Mettre `map/` dans le projet ne l'embarque pas dans l'exécutable. GameMaker n'envoie que les ressources et les fichiers inclus (`datafiles/`). Un balayage de dossier ne voit pas ces fichiers inclus : le jeu ouvre chaque `.tsx` par son nom, listé dans `datafiles/data/tilesets_inclus.json`. Les animations, le vent, les masques et la liste des touffes viennent de `datafiles/maps/*.tsx` et de `datafiles/rooms/test/test.yy`. Après un changement du tileset ou de la room, ces copies sont à rafraîchir avant de recréer l'exécutable. Si GameMaker est ouvert, recharger le projet depuis le disque avant ce build.

La rencontre ne part que d'un calque `herbu`, `herbe` ou `herbu_…`. `agite` ne boucle que sur ce calque, et seulement si la touffe a une `creature`. La même tuile sur `volant` ou `solide` garde son idle et ne lance pas de combat. Marcher dedans ne démarre pas `agite`. `pousser`, s'il existe, se joue une fois à l'entrée, puis on revient à `agite` ou à l'idle. Le vent reprend le sprite pivoté en bas au centre, et l'ombre est cette même silhouette. Le calque source est masqué, pour ne pas dessiner la touffe deux fois. L'herbe ne bloque pas. Sa profondeur est le pixel visible le plus bas. Si le joueur a les pieds dans la touffe, l'herbe passe devant lui.

Chaque type est **une** tuile peinte. Son `<animation>` est l'idle, en boucle. Les autres gestes sont d'autres tuiles du même tileset, citées par leur id (celui de Tiled, à partir de 0).

| Propriété | Rôle |
|-----------|------|
| `creature` | Un id de `creatures.json`. Sans ça, pas de combat |
| `creatures` | Plusieurs, au hasard. `zouglou:2, basilic:1` donne deux fois plus de zouglou |
| `chance` | De 0 à 1, à chaque touffe où les pieds entrent. Défaut `0.2`. `1` lance un combat à chaque entrée |
| `pousser` | Id de la tuile jouée **une fois** à l'entrée, puis retour à `agite` s'il y a une créature, sinon à l'idle |
| `agite` | Id de l'herbe agitée. Elle boucle sur le calque `herbu` tant que `creature` y habite. Ailleurs, elle ne se joue pas |
| `volant` | Poids du vent, comme les feuilles. `0.05` est très léger. La touffe se balance et garde son animation |

Seul le personnage joué déclenche l'herbe. Les pieds (la boîte 28×18) doivent toucher le rectangle de la touffe. L'équipe qui suit ne compte pas.

S'il y a un `pousser`, le personnage s'arrête le temps de ce geste, puis le combat part. Sans `pousser`, le combat part au contact : `agite` tournait déjà. Le combat est une rencontre sauvage sur la carte, capture comprise. Cette créature n'est pas écrite dans la sauvegarde. Fuite, défaite ou victoire, elle quitte la carte. La même touffe ne relance pas tant qu'on ne l'a pas quittée. Au retour du combat, la touffe sous les pieds ne relance pas non plus.

### Ce qui est dans `herbes_zone_a.tsx` aujourd'hui

Feuille 60×72, 9 colonnes. Les tuiles peintes sont la première rangée. Chacune a son idle plus loin dans la feuille.

| Id peint | Idle | Combat |
|----------|------|--------|
| 0 | images 9 à 17, puis 19 | `creature` `basilic`, `chance` `1`, `agite` `67` (images 67 à 77) en boucle **seulement sur `herbu`**. `volant` `0.05` |
| 1 | images 21 à 28 | aucun. `volant` `0.05` seulement |
| 2 | images 29 à 37 | aucun |
| 3 | images 38 à 47 | aucun |
| 4 | images 48 à 57 | aucun |
| 5 | images 58 à 66 | aucun |

La room `test` a un calque `herbu` avec une seule touffe : tuile 0, à (672, 152), 60×72. C'est la seule qui agite et qui lance `basilic`. Les copies sur `volant` restent en idle. Les tuiles 1 à 5 n'ont pas de `creature`.

Les cases 1 à 5 se balancent et jouent leur idle. Elles n'ont pas de `creature`, même posées sur `herbu`. Pour qu'un autre type se batte, on lui pose `creature` (et `chance`, `agite`). `agite` boucle seulement si cette touffe est sur `herbu`. Il n'y a pas encore de propriété `pousser` : entrer dans la case 0 sur `herbu` lance le combat, l'herbe agitée tournait déjà.

Exemple, la tuile 0 :

```xml
<tile id="0">
 <properties>
  <property name="agite" type="int" value="67"/>
  <property name="chance" type="float" value="1"/>
  <property name="creature" value="zouglou"/>
  <property name="volant" type="float" value="0.05"/>
 </properties>
 <animation>
  <frame tileid="9" duration="120"/>
  <!-- … jusqu'à 17, puis 19 -->
 </animation>
</tile>
```

Stop, puis Play, après un changement du `.tsx` ou du script. F5 ne relit pas le tileset.

## Équipe sur la carte

Seules les **deux** premières créatures vivantes de l'équipe marchent derrière l'aventurier. Le banc reste dans le menu. Elles n'ont **pas de collision** : on les traverse (`av_kind` `"equipe"`, absentes de `aventure_boites_obstacles`). Le guide, les murs et les rencontres bloquent toujours.

`aventure_suite_placer` choisit les places. Derrière le regard, un éventail (centre, gauche, droite, puis une seconde rangée). Chaque place est refusée si la boîte des pieds, élargie de `AVENTURE_SUITE_MARGE` (12 px), touche un mur ou un autre corps, ou si elle est à moins de `AVENTURE_SUITE_ECART` (56 px) du joueur ou d'une autre de l'équipe. Il faut aussi de la place pour marcher : au moins deux des quatre pas de 48 px (gauche, droite, haut, bas) sont libres. Sinon on cherche en spirale, par pas de 16 px, jusqu'à 240 px, d'abord un point qui a cette place, sinon le moins mauvais.

Chaque fin de step, elles marchent vers leur place (`AVENTURE_SUITE_VIT`, 4,5 px). Un mur les arrête. Elles ont leur taille normale et regardent dans le même sens que l'aventurier. Pas de fondu.

Une créature à 0 PV ne sort pas. Changer l'équipe met à jour la suite : si une des deux premières quitte le terrain, une du banc prend sa place derrière l'aventurier.

## Collisions

Boîte des **pieds**, pas le bbox du sprite (il change avec la frame). Elle ne suit pas la taille du dessin.

- Demi-largeur `14`, hauteur `18` vers le haut (`AVENTURE_BOX_HW`, `AVENTURE_BOX_H`).
- X puis Y. Chaque axe avance par pas de 1 px et s'arrête au contact (les bords qui se touchent ne comptent pas comme un chevauchement).
- Un mur bloque. Une autre créature bloque, sauf l'équipe qui suit (elle se traverse). Entrer dans une rencontre (`id` qui commence par `enc_`) lance le combat.
- Rester déjà dans un mur ne téléporte pas : le pas est refusé. Les départs sont cherchés sur une place libre.

`aventure_collision_tests()` tourne à l'ouverture de la room. Le HUD affiche `Tests 14/14`. **F3** ou le bouton **Collisions** dessine la boîte (vert) et les murs (rouge). Les mêmes chiffres sont dans `tools/test_menu_combat.py`.

## Registre (Pokédex)

`aventure.json → registre` est le Pokédex **de départ** : ids de `creatures.json`, sans doublon, dans l'ordre d'affichage.

L'engine : **Aventure → Registre**. On ajoute une créature, on la monte, on la descend, on la retire. Ctrl+S / l'auto-save écrit le JSON. F5 en jeu le relit.

En jeu, **Échap** puis **Équipe** ouvre l'équipe et la boîte. La même espèce peut y figurer plusieurs fois : chaque ligne est un individu (nature, PT, PE). La fiche à droite montre le portrait, le niveau du dresseur, la nature, la courbe de l'espèce, les PV, l'évolution, le talent, les stats, les PT, les PE et les coups. L'XP n'est pas sur cette fiche. Le bouton doré **Résumé**, au-dessus de « Vers l'équipe / Vers la boîte », ouvre la même page plein écran que le combat (`resume_plein_ecran_dessiner`) : talent et description, chaque capacité et sa description, molette ou ↑↓ pour défiler. Échap, Retour ou Entrée revient à l'équipe. Entrée sur la liste, ou le bouton du bas, déplace toujours cet individu vers l'autre liste. Les deux premières de l'équipe restent sur le terrain.

**R** ou le bouton **Registre** ouvre les espèces connues, pas les individus. Une ligne dit **vue** ou **capturée**. Le panneau montre le type, la courbe, l'évolution, les stats de l'espèce, le talent, les coups et le taux de capture. Pas de nature, pas de PT, pas de PE, pas d'XP : ça décrit l'espèce. Si elle est capturée, les stats sont les bases au niveau du dresseur, sans le tirage. Une espèce seulement vue montre `??` tant qu'un combat n'a pas révélé le coup ou la stat (`savoir`). Voir [19-progression.md](19-progression.md).

- Une sauvegarde neuve connaît déjà toute la liste du JSON, et ces espèces sont capturées.
- Rencontrer une créature sauvage l'ajoute au registre comme **vue**, même si le combat est abandonné.
- La capture la marque **capturée** et l'ajoute à la collection.

## Équipe et boîte

L'équipe de combat tient au plus `regles.json → equipe.max` (6). Le reste de la collection est dans la **boîte**.

**Échap** ouvre le menu : Équipe, Registre, Dresseur. Un second Échap le ferme. Depuis une page, Échap revient au menu.

**C** ou le bouton **Équipe** ouvre les deux colonnes. Flèches pour choisir, **Entrée** ou un clic envoie la créature dans l'autre colonne. Le bouton **Résumé** de la fiche ouvre la page plein écran ; depuis cette page, C, R et les boutons du HUD ne changent pas de menu. L'équipe pleine refuse un nouvel arrivant. Les deux premières de l'équipe sont sur le terrain. Les suivantes sont le banc. Le dresseur n'est pas une de ces lignes.

**Dresseur**, dans le menu, choisit qui occupe la place du milieu (`dresseurs.json`). L'emplacement garde `dresseur`. Le défaut est `aventure.json → dresseur`, sinon `dresseur_test`. La fiche à droite de la liste est la sienne : niveau, courbe, et la jauge d'XP. Le HUD de la carte reprend la même ligne sous son nom. C'est là qu'on consulte l'expérience, pas sur une créature.

Une sauvegarde neuve met les six premières du registre en équipe, et les suivantes dans la boîte. Un emplacement déjà rempli garde sa collection : on l'efface au hub pour repartir du registre actuel.

Le HUD de droite montre le dresseur, puis l'équipe (PV et stats), pas le Pokédex. Les deux lignes dorées sont celles du terrain.

## Deux sauvegardes

Fichier local `working_directory/aventure_saves.json` (pas dans `datafiles/`). Deux emplacements.

Chaque emplacement garde la position, le registre, les espèces capturées, l'équipe, la boîte, le dresseur, son niveau et son XP, les PV, les créatures posées sur la carte, et `savoir` : par espèce, les coups vus et les stats découvertes au combat.

L'équipe et la boîte sont des listes d'individus (`idn1`, `idn2`…). `individus` associe chaque id à une espèce, une nature, des PT, des PE et les coups appris. Les PE partent de 0. Deux lignes peuvent partager la même espèce. Une sauvegarde plus ancienne, qui rangeait des ids d'espèce, est relue une fois : chaque id devient un individu, avec le tirage déjà gardé s'il existait. Des PE déjà tirés sont remis à 0 une fois.

- **Jouer** sur un emplacement vide copie le registre du JSON.
- **Continuer** reprend l'emplacement.
- **Supprimer** (bouton ou Suppr / retour arrière) le remet à vide.

Un ancien emplacement qui n'a que `registre` (l'ancienne équipe ordonnée) est relu ainsi : cette liste devient le Pokédex et la collection, les six premières en équipe, le reste dans la boîte.

## Admin, combat et capture

**Tab** ou **Admin** ouvre la liste des créatures. Flèches haut et bas pour choisir. **←** et **→**, ou **−** et **+**, règlent le niveau de celle qu'on va poser en face (1 à 100). **Entrée** ou un clic sur la ligne la pose devant toi, à ce niveau, avec son propre tirage. **Équipe** l'ajoute à l'équipe (ou à la boîte si l'équipe est pleine), au niveau du dresseur, avec un autre tirage. Le déplacement est coupé tant que la barre ou un menu est ouvert. **Échap** ferme l'admin, ou ouvre le menu s'il n'y en a pas.

Au combat, le camp du joueur est deux créatures et le dresseur choisi (la troisième place, au milieu). Le dresseur se change dans le menu, pas en déplaçant une créature.

Marcher dans cette créature lance la **mise en place**, sur la carte, sans fond noir et sans changer de room.

Sur le côté joueur, seules les deux créatures du terrain se placent, avec le dresseur au milieu. Le banc ne vient pas sur la carte. Haut, dresseur et bas restent l'un au-dessus de l'autre, sur la colonne du milieu (`[1, 1, 1]`). Le sauvage est en face (`[4, 4, 4]`). `aventure_grille_chercher` pose ce groupe dans une zone libre. Si le milieu est bouché, la grille glisse par pas de 16 px.

On les voit courir jusqu'à ces cases (`AVENTURE_MISE_VIT`, en `AVENTURE_MISE_FRAMES` images, environ une demi-seconde). La caméra part du groupe et rejoint le terrain pendant cette course. Dès que l'horizon est ouvert, ces corps sont des sprites debout sur leur pied (`aventure_mise_dessiner`), pas le dessin à plat. Le terrain est toujours orienté comme un 1vs1 : joueur à gauche, ennemi à droite, même si l'approche vient d'un autre côté. Les cases tombent sur les mêmes fractions d'écran que les combats de test (8 % … 92 % en largeur, 25 % / 50 % / 75 % en hauteur) quand la vue 1366×768 est centrée dessus. Les zooms (décision, analyse, coup, repos) cadrent donc le même point d'écran. Le sol et les sprites suivent ce zoom. Les noms, les PV et le menu restent en HUD. Hors combat, le défilement suit de nouveau l'aventurier, à la taille de marche. Le rectangle fixe `combat_hud_fond_terrain` ne sert qu'aux combats de test, dans `rm_test_tbRPG`.

L'équipe envoyée au combat reste celle de l'emplacement, banc compris pour un changement en cours de tour (`global.ow_equipe`, puis l'équipe d'avant est rendue). Sur la carte, on ne voit que les deux du terrain. **Continuer** retire le combat et rend la carte, sans écran d'attente. Au retour, ces deux-là remarchent derrière l'aventurier.

**Capturer** est l'action déjà prévue pour un combat `sauvage` (priorité 4, coût `lien.cout_capture`). La chance est `capture_chance` : le taux de l'espèce, plus un bonus quand il lui manque des PV. Ce n'est pas la capture puzzle.

- Succès : la créature rejoint l'équipe s'il reste une place, sinon la boîte. C'est un nouvel individu, même si l'espèce est déjà possédée : nature et PT sont ceux du sauvage affronté, les PE partent de 0. L'espèce est marquée capturée dans le registre. La rencontre quitte la carte.
- **Victoire** : la rencontre quitte la carte, sans rejoindre la collection.
- **Défaite** ou **F9** pendant le combat : elle reste. F9 n'enregistre pas la capture.

Le combat est celui du jeu (`combat_construire`, `combat_tenter_capture`), pas une copie des règles. Hors aventure, une capture réussie va toujours dans `ow_capturer_creature` (équipe overworld, puis PC).
