# Lonk Engine (outil web)

**Hors runtime GameMaker.** Édite les JSON et les zones sans recompiler pour le contenu data-driven.

## Lancement

```bash
cd tools
./start_engine.sh
# → http://localhost:8765/tools/lonk_engine/index.html
```

Ouvrir dans **Chrome/Edge** (pas `file://`, pas l’aperçu IDE) pour le sélecteur de dossier.

- **Moderne** : File System Access API (`Ouvrir projet`)
- **Classique** : label « méthode classique » (`webkitdirectory`)

## Fichiers principaux

| Fichier | Rôle |
|---------|------|
| `core.js` | DATA_FILES, NAV, schemas, save |
| `inspector.js` | Formulaires + studios |
| `dialogue-editor.js` | Dialogue Studio + aperçu live |
| `acteur-editor.js` | Acteur Studio |
| `room-editor.js` | Room Studio |
| `assets.js` | Sprites/sons, picker, `loadSpriteSheet` |
| `sprite-editors.js` | OW / combat sprites sur créatures |
| `effect-builder.js` | Constructeur d'effets (talents + moves), piloté par `effects_registry.json` |
| `validator.js` | Validateur de références (Labo → Validateur) |
| `lonk_manifest.json` | Index projet |

## Données éditées

Alignées sur `Core.DATA_FILES` : creatures, moves, talents, status, terrain, types, combats, **acteurs**, dialogues, cinématiques, zones, **regles, effects_registry, scenarios** (+ rooms via manifest).

Groupe **Labo** : Scénarios de test (bouton **▶ Tester dans le jeu** → `datafiles/_launch.json`), Validateur, Règles, Registre d'effets. Un fichier sans schéma dédié s'édite en JSON direct. Détail : [14-effets.md](14-effets.md).

## Évolution prévue

Plan complet (moteur d'effets, Sprite Studio, IA Studio, scénarios, labo, batch) : [13-lonk-studio-plan.md](13-lonk-studio-plan.md).

## Règle projet

Ne **pas supprimer** de fonctionnalités engine existantes ; étendre (studios, pickers, schemas).

## Relation avec GML

L’engine écrit dans `datafiles/data/`. Au run, `data_init()` recharge les JSON ; en Run depuis l'IDE le jeu lit directement ce dossier, donc **sauvegarde engine + F5** suffit (pas de recompilation). Pas de génération GML automatique pour le gameplay dialogue/combat (sauf export manuel).

## Debug contenu

Si le jeu et l’engine divergent, la source de vérité pour le **runtime** reste les JSON sur disque après sauvegarde engine + relance du jeu.
