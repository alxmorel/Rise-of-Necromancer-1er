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
| Parler à un PNJ / utiliser le chaudron d'alchimie | E (ou Espace) |
| Jouer une carte | Clic sur la carte (n'importe où sur la carte agrandie), puis clic sur l'ennemi visé ou vers le haut de l'écran. Le glisser-déposer marche aussi |
| Lire une carte | Survoler la carte dans la main (elle s'agrandit) ; clic sur une carte dans les vues de deck |
| Annuler une carte | Clic droit, ou ramener la souris sur la main pendant la visée |
| Plein écran / fenêtré | F11 ou Alt+Entrée (ou bouton du menu principal) |

## Règles en bref

- Les zones hostiles (couvertes de brouillard) déclenchent des combats aléatoires quand on s'y déplace.
- Points d'action (PA) : 3 au premier tour, +1 par tour, jusqu'à 6. Réglable dans
  `characters/warrior/warrior.tres` (`starting_mana`, `mana_gain_per_turn`, `max_mana`).
- Musiques : une playlist pour l'exploration (`EXPLORATION_MUSIC` dans `scenes/run/run.gd`) et une
  pour les combats (`music_playlist` dans `scenes/battle/battle.gd`). Changer de salle ne relance pas la musique.

## Progression (RPG persistant)

La partie est continue : tout est sauvegardé automatiquement après chaque combat et chaque action d'atelier.

- **Niveau du joueur.** Chaque combat rapporte de l'XP : `xp_reward` de la rencontre, sinon 20 + 15 × tier.
  Il faut `100 × 1,25^(niveau-1)` XP par niveau. Chaque niveau donne :
  - +3 PV max et 1 point de talent ;
  - une place de deck en plus tous les 3 niveaux (10 au départ) ;
  - +1 PA max tous les 5 niveaux.
- **Talents** (bouton « Talents » en haut de l'écran). Trois branches de 5 rangs :
  - Os : bloc au premier tour ;
  - Sang : PV max ;
  - Ombre : dégâts infligés.
- **Raretés.** Commune, peu commune, rare, épique, légendaire. Les épiques et légendaires brillent.
  Une carte rare est garantie après 8 combats sans rare.
- **Atelier de fusion.** Il se trouve au chaudron de la salle d'alchimie.
  - Fusion : 3 exemplaires identiques (même carte, même niveau) donnent 1 exemplaire de niveau +1, jusqu'au niveau 5. Chaque niveau donne +20 % d'effets.
  - Recyclage : une carte hors du deck rapporte de l'essence.
  - Fabrication : l'essence sert à fabriquer une carte déjà découverte. Le codex montre en silhouette les cartes pas encore obtenues.
- **Boutique** (parler au marchand, puis « Voir la boutique »). Les prix montent de 8 % par niveau du joueur.
  - Cartes : 5 cartes à l'unité. Nouvel arrivage tous les 3 combats gagnés, ou tout de suite contre de l'or.
  - Boosters : 5 cartes avec animation d'ouverture. Le standard contient au moins une peu commune. Le premium, à partir du niveau 5, contient au moins une rare.
  - Consommables, à utiliser pendant son tour de combat avec les boutons à gauche : potion de soin, parchemin d'énergie (+2 PA), élixir de garde (+10 bloc). 5 maximum de chaque.
  - Fiole d'essence, et vente des cartes hors du deck.
- Les réglages sont dans `global/progression.gd` (talents, coûts, valeurs d'essence, prix de la boutique) et `custom_resources/player_progress.gd` (courbe d'XP, bonus de niveau).

## Structure

| Dossier | Contenu |
| --- | --- |
| `global/` | Autoloads : bus d'événements (`Events`), progression (`Progression`), musique, SFX, shaker, transitions |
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
