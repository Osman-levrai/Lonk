# Menus debug (hub & combat libre)

## Où c’est dans le jeu

- **Room de démarrage** : `Home` → instance `obj_menu_Home`
- **Image** : composition 1366×768, agrandie sur toute la taille de l'écran. Fenêtre sans bord, non redimensionnable. Le HUD ne change pas de grille.
- **Hub debug** : menu plein écran Draw GUI (plus de boutons `bouton_parent` instanciés)
- **Combat sur mesure** : `obj_menu_tb_libre` (wizard 3 étapes)
- **Console combat en cours** : `scr_combat_debug` (F8 pendant un combat TB)

## Hub principal (`obj_menu_Home`)

Au **lancement** (`screen = "fin_apercu"`), l’écran de fin s’affiche tout de suite — le même dessin qu’en combat (`combat_fin_draw`). Les PV viennent des premiers dresseurs / créatures de `data_init`. Ce n’est pas une victoire enregistrée.

| Contrôle (aperçu) | Effet |
|-------------------|--------|
| ← → ou clic sur une pastille | Victoire / Défaite / Capturé |
| **Vers le hub**, Entrée ou Échap | Liste du hub |

Un scénario lancé par `datafiles/_launch.json` (bouton Tester de l’engine) part quand même : `scenario_consommer_launch_file` / `scenario_poll_launch` passent avant l’aperçu.

| # | Action |
|---|--------|
| 1 | **Explorer l'overworld** → room `test_tiled` (zone `zones.json` → `test_tiled`) |
| 2 | **Combat sur mesure** → `obj_menu_tb_libre` |
| 3 | Combat rapide vs IA (`combats.json` → `test_dresseur`) |
| 4 | **Affronter l'IA optimale** — même preset, `ia_type` `optimal` — [03-combat.md](03-combat.md) |
| 5 | Combat P1 vs P2 (même preset, `global.combat_pvp`) |
| 6 | Combat sauvage (`test_sauvage`) |
| 7 | Config touches → `obj_remap_menu` |
| 8 | **Scénarios de test** → écran liste (`screen = "scenarios"`), `scenario_lancer(id)` — [14-effets.md](14-effets.md) §7 |
| 9 | **Écran de fin (aperçu)** → revient à `screen = "fin_apercu"` |
| 10 | **Test aventure** → deux emplacements, puis la room nommée par `aventure.json → carte.room` (`test`) — [18-aventure.md](18-aventure.md) |

**F5** recharge les données au hub. Le hub lit aussi `datafiles/_launch.json` (bouton Tester de l'engine) à sa création puis toutes les ~0,5 s.

**Contrôles** : ↑↓, Entrée, clic sur une ligne, ou bouton **Continuer** en bas à droite.  
**En combat** : **F9** abandonne la rencontre et revient ici (hub), sans attendre la fin du tour.  
**Overworld** : après le choix 1, le jeu n’est plus en pause ; déplacement avec les verbes Input habituels (flèches / ZQSD selon binding).

Fonctions : `debug_menu_start_overworld()`, `debug_menu_start_combat_preset()` dans `scr_debug_menu.gml`.

## Combat sur mesure (`obj_menu_tb_libre`)

### Étape 1 — Équipe joueur

- Colonne **Slots** : dresseur + 3 créatures
- Colonne **Catalogue** : liste `dresseurs.json` ou `creatures.json`
- ←→ change de colonne · clic sur un slot ou sur le catalogue, dans les deux sens · Entrée ouvre / assigne · **V** vide le slot · **Suivant** pour l'étape suivante · **Précédent** pour revenir

### Étape 2 — Équipe ennemi

Même interface pour le camp adverse.

### Étapes 1–2 — Équipes

Trois colonnes : **Équipe**, **Catalogue**, **Fiche** (`scr_data_fiche` : sprite, retours à la ligne, clic pour déplier le texte long). Pastilles d’étapes centrées en haut.

Barre bas : **Précédent** / **Suivant** (ou **Tab** / **N**).

**Formulaire hiérarchique** (`debug_menu_form_*`, étapes Mode & Gameplay) : la souris **survole** la ligne ou la pastille (le curseur immobile laisse ↑↓). **Clic** sur une pastille ou une case l'applique tout de suite, même si un autre sous-menu est ouvert — le curseur passe sur l'autre bloc au lieu de fermer. **Sortir le curseur** de tous les blocs quitte le sous-menu, comme **Échap**. Dans la liste, le survol suit la souris et le clic valide. Texte des listes/pastilles coupé à la largeur du panneau.

### Étape 3 — Mode & difficulté

Pastilles : **Joueur** / **Ennemi** / **Mode** / **Test**.

| Zone | Effet |
|------|--------|
| Vous vs bot | P1 humain, camp adverse IA |
| 2 joueurs | Pas de bot |
| Pastilles difficulté (si bot) | Facile / Normal / Difficile → preset IA + `combat_libre_appliquer_difficulte` |
| Pastilles style IA (si bot) | Aléatoire / Agressive / Défensive (override) |
### Étape 4 — Mécaniques & preset

| Option | Effet |
|--------|--------|
| Preset **Pokémon** | Équipes par défaut (`combat_libre_defaults`) |
| Cases mécaniques | `global.combat_test_flags` (talents, statuts, terrain…) |
| Console debug F8 | `global.combat_debug.enabled` au lancement |
| Pastille **Ordre dynamique** (étape Gameplay) | `global.combat_ordre_dynamique` — tri vitesse à la résolution ; détail [09-combat-ordre-dynamique.md](09-combat-ordre-dynamique.md) |
| **Lancer le combat** | Bouton bas droite → `combat_libre_appliquer_test_options` + `room_goto(rm_test_tbRPG)` |

Données : `global.combat_libre` (voir `combat_libre_defaults()` dans `scr_combat_libre.gml`).

Champs importants :

```json
{
  "joueur": { "dresseur": "id", "equipe": ["c1", "c2", "c3"] },
  "ennemi": { "dresseur": "id", "equipe": ["c1", "", ""] },
  "mode": "p1_ia" | "ia_p1" | "p1_p2",
  "difficulte": "facile" | "normal" | "difficile",
  "ia_type": "aleatoire" | "agressive" | "defensive" | "optimal",
  "camp_humain": "joueur"
}
```

Construction runtime : `combat_construire_libre()` → `obj_turnBasedController` Create.

## UI partagée (`scr_debug_menu.gml`)

- `debug_menu_draw_backdrop`, `debug_menu_draw_header`, `debug_menu_panel`
- `debug_menu_draw_list` / `debug_menu_list_step` / `debug_menu_list_mouse`
- Couleurs : macros `DBG_MENU_COL_*`

## Pourquoi l’ancien menu buguait

- Trop de `bouton_parent` recréés à chaque frame logique avec `nav_axes = "spatial"` → focus perdu, clics incohérents
- « Continuer » faisait `room_goto_next()` vers `tactical_2` au lieu de l’overworld
- Combat libre et hub dupliquaient des entrées confuses

## Étendre le hub

1. Ajouter une ligne dans `hub_items` + un `case` dans `obj_menu_Home/Step_0.gml`
2. Si nouvelle action globale, ajouter une fonction dans `scr_debug_menu.gml`
3. Mettre à jour ce fichier et `AGENTS.md`
