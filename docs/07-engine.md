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
| `core.js` | DATA_FILES, NAV, schemas, save, coquille (palette, filtre, fil d'Ariane) |
| `history.js` | Annuler / rétablir par fichier JSON |
| `inspector.js` | Formulaires + studios |
| `dialogue-editor.js` | Dialogue Studio + aperçu live |
| `acteur-editor.js` | Acteur Studio |
| `room-editor.js` | Room Studio |
| `assets.js` | Sprites/sons, picker, `loadSpriteSheet` |
| `sprite-editors.js` | OW / combat sprites sur créatures |
| `effect-builder.js` | Constructeur d'effets (talents + moves), piloté par `effects_registry.json` |
| `formule-studio.js` | Catégorie Formule : expressions physique / spécial — [16-formule.md](16-formule.md) |
| `registre-studio.js` | Aventure → Registre : Pokédex de départ dans `aventure.json` — [18-aventure.md](18-aventure.md) |
| `evolution-studio.js` | Combat → Évolution : manière d'évoluer, courbe d'XP, XP de base, coups par niveau ou objet — [19-progression.md](19-progression.md) |
| `validator.js` | Validateur de références (Labo → Validateur) |
| `lonk_manifest.json` | Index projet |

## Données éditées

Alignées sur `Core.DATA_FILES` : creatures, moves, talents, status, terrain, types, combats, **acteurs**, dialogues, cinématiques, zones, **regles, effects_registry, scenarios, aventure** (+ rooms via manifest).

Groupe **Combat** : après Créatures, **Évolution** (`evolution-studio.js`) règle la manière d'évoluer, la courbe d'XP et les coups appris par niveau ou par objet. Après Attaques, **Formule** (`formule-studio.js`) édite l'expression des dégâts (stats du lanceur et du receveur). **Terrain** a un formulaire (nom, effet historique, règles, couleurs) : les `regles[]` se règlent sans passer par le JSON brut. Détail : [19-progression.md](19-progression.md), [16-formule.md](16-formule.md), [02-data-json.md](02-data-json.md).

Groupe **Labo** : Scénarios de test (bouton **▶ Tester dans le jeu** → `datafiles/_launch.json`), Validateur, Règles, Registre d'effets. Un fichier sans schéma dédié s'édite en JSON direct. Détail : [14-effets.md](14-effets.md).

Groupe **Aventure** : **Registre** (`registre-studio.js`) choisit des créatures de `creatures.json` et leur ordre dans `aventure.json → registre`. C'est le Pokédex de départ du test aventure, pas le registre d'effets, et pas l'équipe de six (celle-là se règle en jeu). Détail : [18-aventure.md](18-aventure.md).

## Ergonomie

La coquille (en-tête, volet, barre du bas, palette) est dans `index.html` + `styles.css` + `UI` dans `core.js`. Les studios ne changent pas de contrat : mêmes id DOM (`view-rooms`, `view-data`, `view-formule`, `entry-list`, `form-panel`).

| Geste | Effet |
|-------|--------|
| **Ctrl+K** ou **Aller à…** | Palette. Sans texte : les pages. Avec du texte : pages et entrées (id, nom fr/eng, nom d'acteur). **Entrée** ouvre. **Échap** ferme. Marche aussi depuis un champ. |
| **Ctrl+S** | Écrit tout de suite les JSON encore marqués modifiés (l'auto-save part déjà ~0,8 s après une édition). |
| **Ctrl+Z** / **Ctrl+Shift+Z** | Annule / rétablit le fichier en cours (`history.js`). Dans un champ, le navigateur garde son propre annuler. |
| **Ctrl+B** | Masque ou montre le volet des pages. |
| **?** ou **Raccourcis** | Liste des gestes. |
| Filtre du volet | Réduit les pages. **Entrée** ouvre la première restante. **Échap** vide le filtre. |
| Liste d'entrées | Le filtre reste collé en haut, avec le compte `affichées/total`. **↑↓** depuis ce champ change d'entrée. Pastilles **Type**, **Genre** ou **A–Z** selon la page (créatures et dresseurs par type, attaques par genre ou par type, talents par déclencheur). Un titre de groupe se replie. Le choix est gardé dans le navigateur. **Ctrl+K** cherche aussi le type, le genre et le déclencheur. |

Le fil d'Ariane (`#crumb`) est `groupe / page / entrée`. Le compte à droite d'une page du volet est le nombre de clés du JSON (pas pour la formule, la table des types, les règles, le registre).

La barre du bas reprend `#statut` (chargement, sauvegarde, erreur).

## Évolution prévue

Plan complet (moteur d'effets, Sprite Studio, IA Studio, scénarios, labo, batch) : [13-lonk-studio-plan.md](13-lonk-studio-plan.md).

## Règle projet

Ne **pas supprimer** de fonctionnalités engine existantes ; étendre (studios, pickers, schemas).

## Relation avec GML

L’engine écrit dans `datafiles/data/`. Au run, `data_init()` recharge les JSON ; en Run depuis l'IDE le jeu lit directement ce dossier, donc **sauvegarde engine + F5** suffit (pas de recompilation). Pas de génération GML automatique pour le gameplay dialogue/combat (sauf export manuel).

## Debug contenu

Si le jeu et l’engine divergent, la source de vérité pour le **runtime** reste les JSON sur disque après sauvegarde engine + relance du jeu.
