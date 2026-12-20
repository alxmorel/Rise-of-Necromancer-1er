# Game Jam TCG 2

Deckbuilder au tour par tour mêlé à de l'exploration façon RPG, réalisé avec Godot 4.5.
Le joueur incarne un nécromancien qui explore une école de magie. Des combats de cartes
se déclenchent dans les hautes herbes.

## Lancer le projet

1. Installer [Godot 4.5](https://godotengine.org/download) (version standard, pas .NET).
2. Ouvrir Godot, cliquer sur **Importer** et choisir `project.godot`.
3. Lancer avec **F5**. La scène principale est `scenes/ui/main_menu.tscn`.

## Contrôles

| Action | Touche |
| --- | --- |
| Se déplacer | ZQSD (WASD en QWERTY) ou flèches |
| Parler à un PNJ | Espace |
| Jouer une carte | Glisser la carte vers le centre de l'écran, puis viser un ennemi si la carte a une cible |
| Lire une carte | Survoler la carte dans la main (elle s'agrandit) ; clic sur une carte dans les vues de deck |
| Annuler une carte | Clic droit, ou ramener la souris sur la main |
| Plein écran / fenêtré | F11 ou Alt+Entrée (ou bouton du menu principal) |

## Règles en bref

- Les zones hostiles (couvertes de brouillard) déclenchent des combats aléatoires quand on s'y déplace.
- Points d'action (PA) : 3 au premier tour, +1 par tour, jusqu'à 6. Réglable dans
  `characters/warrior/warrior.tres` (`starting_mana`, `mana_gain_per_turn`, `max_mana`).
- Musiques : une playlist pour l'exploration (`EXPLORATION_MUSIC` dans `scenes/run/run.gd`) et une
  pour les combats (`music_playlist` dans `scenes/battle/battle.gd`). Changer de salle ne relance pas la musique.

## Structure

| Dossier | Contenu |
| --- | --- |
| `global/` | Autoloads : bus d'événements (`Events`), musique, SFX, shaker, transitions |
| `custom_resources/` | Ressources de données : `Card`, `Effect`, `Stats`, `RunStats`, sauvegarde… |
| `cards/`, `characters/warrior/cards/` | Une carte = un `.tres` (données) + un `.gd` (`apply_effects`) |
| `effects/` | Effets réutilisables (dégâts, blocage, soin, buff, débuff) et particules |
| `enemies/` | Stats, sprites et IA (actions) de chaque ennemi |
| `battles/` | Rencontres : composition des ennemis, poids d'apparition, or gagné |
| `scenes/run/` | Boucle principale : navigation entre carte, combat et récompenses |
| `scenes/battle/` | Scène de combat |
| `scenes/card_ui/` | Carte en main et sa machine à états (survol, drag, visée, jeu) |
| `scenes/ui/` | Menus, HUD, vues de deck, salles de l'école (`map/school/`) |
| `script_templates/` | Modèles de scripts de l'éditeur (nouvelle carte, effet, action ennemie) |
| `art/` | Sprites, fonds, polices, sons et musiques |

Note : le dossier `characters/warrior/` contient en fait le nécromancien. Le nom vient
du modèle de départ du projet.

## Contenu présent mais pas encore branché

- Ennemi araignée (`enemies/spider/`, `battles/tier_0_spider.tscn`) : complet, mais absent des rencontres
- Action « piège à ressort » du gobelin (`enemies/gobelin/gobelin_spring_trap_action.gd`) : son manquant, pas assignée à une IA
- Fonds bibliothèque, salle commune et ruines (`art/map/school_room/`)
- Plugin PixelPen (`addons/net.yarvis.pixel_pen`), désactivé dans les paramètres du projet
