# Jungle Loop — plan pour unifier l'interface (0.76)

**Décisions du 29/11/2026** : méthode **B** (découpe en 9 et décors posés) ; **une seule matière partout**, avec
une légère distinction entre bouton et panneau ; les skins de boutons attendront ; **une seule police pixel**,
l'option « police lisible » gardée.

Ce plan répond à « Il faut que la totalité de l'interface soit prise en charge par les assets UI ».
Il ne génère encore aucune image. Il dit comment construire l'interface, avec quelles pièces et dans quel
ordre. Rien ne sera fabriqué avant ton accord sur les décisions de la fin.

## 1. Ce qu'on a aujourd'hui

Planche des écrans actuels : accueil, Améliorations, Skins, Réglages, Amis, Trésor, Pause, fin de course,
Affrontement, Options, urnes.

Quatre familles de surfaces se mélangent :

| Famille | Où | Problème |
|---|---|---|
| Cadres en pierre (lianes, gemme) | Réglages, Améliorations, Amis, Trésor, Pause, fenêtres | 7 images à taille fixe : un écran qui a besoin d'une autre taille doit l'étirer (déformation) ou s'en passer |
| Boutons en bois moussu | presque tous les boutons | homogènes et beaux ; à garder |
| Plaques de pierre « ligne de boutique » (236 × 30) | onglets d'Amis, mises 150/600, Toi/Léo, familles des Skins | image fixe **étirée ou écrasée** à chaque usage |
| Rectangles plats bleu nuit à bordure fine | cartes de défis, places et panneaux de l'Affrontement, cases des Skins, champs de saisie, pièces, niveau, touches | 45 endroits dans le code : l'aspect « page web » |

À ça s'ajoutent :
- **deux polices** : la police pixel, et une police lisse pour les noms, les champs et « PLACE LIBRE » ;
- **des pixels irréguliers** : l'interface agrandit ses images 2,25 fois, si bien qu'un pixel d'art fait
  tantôt 2, tantôt 3 pixels d'écran.

## 2. Les règles, vues du joueur

1. **Une seule matière, partout** (décidé). Boutons et panneaux sont faits de la même matière. Seule une
   légère distinction les sépare : le bouton est **en relief** (un bord haut plus clair, un bord bas plus épais
   qui fait l'épaisseur, et il s'enfonce quand on appuie) ; le panneau est **plat**, simplement encadré. Le
   joueur sait d'un coup d'œil ce qui se touche, sans que l'écran change de matière.
2. **Trois niveaux de surface**, pas plus :
   - **Cadre** : la fenêtre ou le grand panneau, avec ses poteaux d'écorce, sa mousse et sa gemme. Un par zone
     de l'écran.
   - **Carte** : une tablette plus claire, sans ornement, posée dans un cadre ou sur le décor (un défi, un
     joueur, une ligne de boutique, une urne).
   - **Encart** : un creux sombre, pour une valeur ou une saisie (montant, pseudo, code ami, pièces, niveau).

   (Les mêmes trois surfaces existent dans les deux matières : en bois, par défaut ; en pierre, le skin.)
3. **Une seule action principale par écran** : le bouton doré (Jouer, Lancer, Reprendre, Super !). Les autres
   sont en bois simple, et ce qui est dangereux est en rouge (Abandonner, Expulser).
4. **Les couleurs ont un sens, partout pareil** :
   - or : ce qu'on gagne ou ce qu'on peut faire maintenant ;
   - turquoise : les titres de section ;
   - vert : prêt, réussi ;
   - rouge : danger ou perte ;
   - gris : inactif ou secondaire.
5. **Trois tailles de texte** : titre d'écran, titre de section, texte. Une seule police, la police pixel.
   L'option « police lisible » des Réglages reste, pour qui en a besoin.
6. **Aérer** : une marge fixe à l'intérieur de chaque cadre, un écart fixe entre cartes. Un texte ne touche
   jamais un bord.

## 3. Comment construire les pièces : quatre options

| Option | Principe | Pour | Contre |
|---|---|---|---|
| **A. Découpe en 9** | Une petite image par pièce, découpée en 9 : les 4 coins gardés tels quels, les bords **répétés** (pas étirés), le centre répété. Godot sait le faire nativement (`StyleBoxTexture`, marges et mode « tile »). | Toute taille possible, pixels nets, peu d'images | Les bords doivent être dessinés pour se répéter sans couture ; un ornement unique (gemme, liane) se répéterait |
| **B. Découpe en 9 + décors posés** | A, plus des ornements séparés posés par le code : gemme en haut au centre, lianes dans 2 coins au hasard, mousse sur le bord haut | Toute taille, riche, et chaque cadre un peu différent | Un peu plus de code (une fonction qui pose les décors) |
| **C. Une image par taille** | Ce qu'on fait pour les cadres aujourd'hui | Rendu parfait pour la taille prévue | Chaque nouvel écran demande une nouvelle image : c'est ce qui a mené aux étirements et aux rectangles plats |
| **D. Dessin par le code** | Les bordures pixel tracées par programme | Flexible à l'infini | Aspect « programmeur », loin des boutons en bois actuels |

**Je recommande B.** C'est la seule option qui permet de construire n'importe quel écran sans nouvelle image
tout en gardant la richesse des cadres actuels. Les boutons en bois, déjà découpés en 3 (bouts gardés,
milieu répété), entrent tels quels dans ce système.

Côté code, toutes les pièces vont dans **un seul thème Godot**, avec des « variantes » nommées : Cadre,
Carte, Encart, BoutonPrincipal, Bouton, BoutonDanger, Onglet, Étiquette… Chaque élément de l'interface
prend son aspect du thème par défaut. Fini les styles posés à la main écran par écran. Les rectangles plats
disparaissent, et un écran nouveau est cohérent sans effort.

**Pixels réguliers** : les pièces seront agrandies d'un facteur entier (×2 ou ×3 selon l'écran), plutôt que
2,25, pour que chaque pixel d'art ait la même taille.

## 4. Le kit : la liste des pièces

| Pièce | Taille source (pixels d'art) | États |
|---|---|---|
| Cadre (découpe en 9) | 48 × 48, coins 16 | — |
| Décors du cadre : gemme, 3 lianes de coin, mousse | petits, posés | — |
| Carte (claire, découpe en 9) | 24 × 24, coins 6 | normal, choisie (liseré or) |
| Encart (creusé, découpe en 9) | 24 × 16, coins 5 | normal, actif (on écrit) |
| Bouton (découpe en 3) | existant en bois : 30, 38, 50 | normal, survol, appuyé, inactif |
| Bouton doré (principal) | existant : 58 | les 4 |
| Bouton rouge (danger) | existant : 38 | les 4 |
| Onglet (découpe en 9) | 32 × 20 | normal, choisi, survol |
| Bouton carré à icône | existant : 28, 36 | les 4 |
| Interrupteur Oui / Non | 40 × 18 | oui, non |
| Étiquette (Passer, Rare, Nouveau, !) | 16 × 12, découpe en 9 | or, bleu, rouge |
| Barre (progression, volume) | existante : 8, 12 | — |
| Ascenseur (listes qui défilent) | 8 de large | — |
| Séparateur de section | 1 ligne répétable | — |

Les cadres à taille fixe actuels (Réglages, Pause…) sont remplacés par le cadre découpé, avec ses décors
posés au même endroit : le rendu reste le même, mais à toutes les tailles.

**Le kit est fait deux fois** : en bois (par défaut) et en pierre (le skin à acheter), avec les mêmes pièces et les
mêmes tailles, pour qu'un écran ne change que d'images quand on change de skin.

**Les autres skins de boutons** (Cyber, Divin, Enfer, Squelette) : **remis à plus tard** (décidé). Ils gardent leurs images
actuelles en attendant ; quand on y reviendra, il faudra décider s'ils changent seulement les boutons ou tout le kit.

## 5. Les étapes

1. **Tes décisions** (section 6).
2. **Planche du kit** : les pièces en bois, générées avec PixelLab en prenant le panneau en bois de l'accueil et
   les boutons en bois comme références, puis assemblées dans un écran d'essai du jeu (un cadre, des cartes,
   un encart, les boutons, un onglet, une étiquette, à plusieurs tailles). Je te le montre ; **rien n'est
   intégré aux vrais écrans** avant ton accord.
   - Coût estimé : 30 à 60 générations, dont des essais.
   - **Fait le 29/11/2026 en bois** (20 générations) : le cadre (PixelLab, 4 propositions, la plus régulière
     gardée) et la carte (25 propositions) ; l'encart, l'onglet, les étiquettes et les états en sont tirés par
     `tools/make_ui_kit.py`, sans nouvelle génération ; la gemme vient des boutons. Écran d'essai :
     `bench.gd --tour77=kit` (`_kit_demo`), module `scripts/ui_kit.gd`.
   - **Pierre faite le 29/11/2026** (20 générations) : cadre en vieille pierre moussue et carte, mêmes pièces dérivées.
   - **Étapes 4 et 5 faites le 29/11/2026 (0.77)**, autrement que prévu : pas de thème Godot à part, les fonctions
     communes (`_kit_panel`, `_kit_tall`, `styles["box"]`, `_shop_skin`) donnent les pièces du kit, et les rectangles
     plats restants ont été remplacés un par un. Tous les écrans revus (`--tour73=ui`, `--tour77=stone`).
3. **Découpe** : les pièces validées sont découpées et retouchées pour que les bords se répètent sans couture.
   Ça ne coûte aucune génération.
4. **Thème Godot** : un fichier `scripts/ui_theme.gd` construit le thème. Un écran d'essai montre toutes les
   pièces à plusieurs tailles.
5. **Écran par écran** : accueil, Affrontement, Amis, boutique, Skins, Trésor, Réglages, Pause, fin, fenêtres.
   Chacun passe la grille de relecture (section 7) avant le suivant.
6. **Fin du chantier** : un test qui refuse tout `StyleBoxFlat` ou rectangle plat restant dans l'interface,
   pour que la règle tienne dans le temps.

## 6. Décisions

1. Méthode : **B** (découpe en 9 et décors posés). Décidé.
2. Matière : **uniforme**, bouton en relief et panneau plat. **Le bois par défaut** ; **la pierre devient un
   skin à acheter** (le kit entier, pas seulement les boutons : il remplace le skin actuel « Pierre du temple »
   des boutons). Décidé le 29/11/2026, sur les deux planches de matière.
3. Skins de boutons : **plus tard**. Décidé.
4. Police : **une seule police pixel**, l'option « police lisible » gardée. Décidé.

## 7. Grille de relecture, à chaque écran rendu

Je la passe, capture à l'appui, avant de te montrer un écran :

- **Beau** : une seule matière par rôle ; rien d'étiré, écrasé ou flou ; les pixels ont tous la même taille.
- **Où regarder** : l'information principale se voit en premier (taille, couleur) ; l'action principale est
  la seule en or ; un titre par zone.
- **Intuitif** : ce qui se touche a l'air touchable ; ce qui est inactif l'a l'air et dit pourquoi ; un
  bouton dit ce qu'il fait.
- **Aéré** : aucun texte ne touche un bord ; les marges et les écarts sont réguliers.
- **Téléphone** : les cibles font au moins 30 pixels d'art ; le texte se lit à bout de bras.
