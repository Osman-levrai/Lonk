# Overworld & dialogues

## Zones

1. Room GameMaker = clé dans `zones.json` (liste aussi dans `tools/lonk_manifest.json` → `rooms`).
2. Au chargement room : `scr_overworld_data` spawn mobs/dresseurs/PNJ depuis la zone.
3. `obj_zone` (persistant) : OST (`zone_play_ost`), popups (`zone_popup`).

Profondeur : `zone_apply_depth` sur instances sprite.

## Lancer un dialogue

```gml
dialogue_lancer("intro_hades", pnj_instance);
```

- `dialogue_from_json` : copie profonde + `__dialogue_resoudre_sprites`
- Crée / utilise `obj_dialogue_manager`

## obj_dialogue_manager

| État | Description |
|------|-------------|
| `casting` → `actors_on_screen` | Sprites, position, vitesses anim, refs acteur |
| `charger_ligne` | Texte, orateur, overrides ligne/box/acteurs |
| Typewriter | `char_index`, `char_delay` (`vitesse_texte`) |
| Fin | `fin.choix` ou `fin.action` via `ow_dialogue_appliquer_fin` |

Dessin : `Draw_64` — acteurs (idle/speak + refs étiquette), box, `draw_text_rich`.

Sons : `sound_typing` depuis acteur (`sons[]` / `son_parole` / PNJ fallback).

## Texte riche

`scr_text_engine.gml` — `draw_text_rich(texte, max_w, char_index)`.

Tags courants : `[c_red]`, `[c_blue]`, `[rainbow]`, `[shake]`, `[wave]`, `[font=...]`, `[/]`.

Le typewriter saute les segments `[...]` d’un bloc.

## Acteurs (`acteurs.json`)

Découple identité narrative du casting :

- Sons nommés (`id` → `snd_*`)
- Sprites étiquetés pour variations d’émotion
- `sprite_dialogue` / `sprite_idle` par défaut

Dans un dialogue, `casting[].acteur_id` fusionne ces défauts.

Par ligne, `lignes[].acteurs["<index_casting>"]` peut overrider :

- position `x`, `y`
- `parole` / `attente` (sprite ou étiquette)
- vitesses anim et `son`

Helpers GML : `dialogue_resoudre_sprite_ref`, `dialogue_son_id_vers_asset`, `__dialogue_acteur_def`.

## Cinématiques

`cinematique_lancer(id)` → `obj_cinematique` exécute `etapes[]`.

Types d’étapes : voir `02-data-json.md`.

Lettrage / barres : draw dédié sur `obj_cinematique` (distinct du flag `is_cinematic` sur dialogue — usage limité côté dialogue manager).

## PNJ & combats overworld

| Entité | Champs typiques |
|--------|-----------------|
| PNJ ennemi | `dialogue_avant`, `dialogue_victoire`, `comportement` demander/forcer |
| Dresseur | `cinematique`, combat lié |
| Mob | `creature` depuis JSON, aggro OW |

Actions fin dialogue : `ow_dialogue_action` — enchaîne combat ou autre dialogue.

## Legacy

Certains PNJ embarquent encore des dialogues en GML (`obj_pnj_test`) avec la même forme `casting` / `lignes`. Préférer JSON pour le nouveau contenu.

## Test aventure

La room d'aventure (`carte.room`, sinon `rm_aventure`) n'est pas une entrée de `zones.json`. Elle réutilise `dialogue_lancer` (dialogue `aventure_guide`). Le joueur est Brys (`spr_brys_*`) ; les rencontres gardent `sprites_ow`. L'herbe sauvage vient du tileset Tiled, pas d'un mob de zone. Caméra, Pokédex, équipe, boîte et herbe : [18-aventure.md](18-aventure.md).
