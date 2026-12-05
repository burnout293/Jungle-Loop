# Jungle Loop — Plan : objets combinables et Courses du jour

Proposition du 05/12, **validée le 05/12** (les 6 objets et les 5 courses ; les idées 7 à 13 restent à choisir). Icônes générées par PixelLab et choisies le 05/12 (`assets/img/ico-purse`, `ico-speedo`, `ico-turbine`, `ico-battery`, `ico-reprieve`, `ico-lavafloor` ; les essais dans `assets/src/objets-084`). **Tous codés en 0.84.0 (05/12)** : les 6 objets, les niveaux de course, les 5 courses (voir le README).

## Le principe

- Une Course du jour = **une combinaison d'objets** qui change les règles (ligne `objets` de
  `reglages/courses-du-jour.txt`, comme aujourd'hui).
- Nouveaux **objets de règle** : ils remplacent une règle de base (la vie, le sol, la vitesse...).
  Ils n'existent que dans les Courses du jour (cadre doré « RÈGLE » sur l'icône), jamais en boutique.
- Les objets existants gardent leur effet, mais certains gagnent un **niveau spécial de course**
  (ex. Idole dorée ×2, Sprint ×2) que seule une course peut imposer.
- Les combinaisons se lisent dans la fenêtre du jour : les icônes alignées avec des « + ».

## Les objets à créer (icônes 52 px, style des icônes actuelles : contour noir épais, couleurs franches, une ombre en bas à droite)

| # | Nom | Effet | Apparence de l'icône |
|---|-----|-------|----------------------|
| 1 | **Bourse de vie** | Plus de cœurs : chaque coup coûte 500 pièces. Moins de 500 pièces au moment du coup : KO. Compteur de pièces en rouge sous 500. | Une bourse en cuir rouge en forme de cœur, cordon doré noué, trois pièces d'or qui débordent par le haut. |
| 2 | **Compteur** | Plus de cœurs : chaque coup fait perdre de la vitesse (−4 m/s). Sous 5 m/s : KO. Compteur en km/h affiché en haut, aiguille qui tremble près de la zone rouge. | Un compteur de vitesse rond, cadran crème, zone rouge à droite, aiguille rouge penchée vers la zone rouge, petit éclair au-dessus. |
| 3 | **Turbine à pièces** | Chaque tranche de 100 pièces portées dans la course ajoute +1 m/s (s'arrête à +8). Avec le Compteur : ramasser = se soigner. | Une petite turbine de cuivre avec une fente à pièce sur le dessus, une pièce d'or à moitié enfoncée, flammes bleues à la sortie. |
| 4 | **Pile survoltée** | Deux fois plus d'obstacles, saut et chute plus nerveux (saut plus court et plus rapide, chute ×1,4), vitesse +20 %. | Une grosse pile jaune et noire, gonflée, des éclairs cyan qui en sortent par les deux pôles, une fissure lumineuse au milieu. |
| 5 | **Sursis** | KO : au lieu de tomber, Pépito fonce encore très vite (×1,6) pendant 3 s, 6 s ou 10 s (niveaux 1-3), invulnérable, puis tombe pour de bon. Ce qu'il ramasse pendant ce temps compte. | Un sablier fêlé en bois sombre, le sable rouge qui s'écoule en filet, un petit cœur rouge pris dans le verre du haut. |
| 6 | **Sol de lave** | Le sol devient de la lave (dessin rouge-orange animé, bulles) : le toucher = un coup. Seuls les plateformes, troncs et montures portent. | Un morceau de basalte noir fendu, des veines de lave orange qui brillent, une petite flamme qui sort de la fente. |

## Les objets existants qui changent

| Objet | Changement |
|-------|------------|
| **Sprint** | Trois niveaux au lieu d'un : vitesse ×1,2, ×1,5, ×2 (le niveau 1 reste celui d'aujourd'hui, à peu près). Les niveaux 2 et 3 seulement en course du jour au début. |
| **Idole dorée** | Niveau spécial de course « ×2 » : chaque pièce compte double. |
| **Dernier élan** | Avec Sursis : le rebond part à la fin du sursis, à sa vitesse (donc beaucoup plus loin). |
| **Couteau suisse** | Avec Sursis : capturé pendant le sursis, l'évasion est automatique. |

L'apparence des objets existants ne change pas (pas de nouvelle image).

## Les combinaisons (les nouvelles Courses du jour)

| Course | Objets imposés | Ce que ça donne |
|--------|----------------|-----------------|
| **L'argent c'est la vie** | Bourse de vie + Idole dorée ×2 + Gemmes dispersées 3 + Aimant 2 | La vie = les pièces. Avec l'Idole et les gemmes, un bon joueur accumule assez pour être presque invulnérable. |
| **Pied au plancher** | Compteur + Turbine à pièces + Sprint ×1,5 | La vie = la vitesse, affichée en km/h. Les pièces font remonter la vitesse. |
| **Survolté** | Pile survoltée + RedMonster 2 + Esquive 1 | Tout va plus vite, deux fois plus d'obstacles, il faut détruire pour passer. |
| **Increvable** | Sursis 3 + Couteau suisse 3 + Dernier élan 3 | Très dur à arrêter : chaque fin de course devient un sprint final de 10 s. |
| **Le sol est de la lave** | Sol de lave + Vol 2 + Gravité augmentée | On ne touche plus le sol : on vole, et la gravité tire fort. |

## D'autres idées du même genre (à choisir)

| # | Nom | Objet à créer | Règle | Apparence |
|---|-----|---------------|-------|-----------|
| 7 | **Contre la montre** | Horloge à pièces | Un chrono de 20 s ; chaque pièce ajoute 0,5 s, chaque gemme 3 s. À zéro : KO. Les coups n'enlèvent que du temps (−5 s). | Une montre à gousset dorée, une pièce à la place du cadran, la chaînette qui pend. |
| 8 | **Nuit noire** | Lanterne | Tout est noir sauf un cercle de lumière autour de Pépito ; les pièces et les dangers brillent faiblement. Avec Trèfle et Aimant. | Une lanterne de jungle en bambou, flamme jaune, halo autour. |
| 9 | **Rebond perpétuel** | Pogo | Pépito saute tout seul sans arrêt ; on ne choisit que la hauteur (appui court ou long). Avec Ressort 2. | Un bâton sauteur rouge, ressort argenté, petites lignes de mouvement dessous. |
| 10 | **Démolition** | Masse | Tout se casse (obstacles compris) en fonçant dedans, mais chaque obstacle cassé ralentit un peu. Avec Brise-tout, Bottes de métal, Fana de TNT. | Une grosse masse de chantier, manche bois, tête d'acier cabossée, étincelles. |
| 11 | **Pièces fuyantes** | Pièces ailées | Les pièces s'envolent quand Pépito approche ; seul l'Aimant les rattrape. Gains ×3. | Une pièce d'or avec deux petites ailes blanches qui battent. |
| 12 | **Tout petit** | Champignon minus | Pépito rétrécit : il passe sous les volants, mais saute moins haut et les pièces sont plus hautes. | Un champignon bleu à pois blancs, minuscule, avec une flèche vers le bas. |
| 13 | **Glissade** | Patins de glace | Le sol glisse : Pépito accélère et freine lentement (inertie), les sauts partent plus loin. | Une paire de patins à lame argentée, lacets bleus, éclats de givre. |

## Coût estimé des images (PixelLab)

- Icônes : environ 1 génération chacune (petit format), en 2 propositions au plus par objet.
- Les 6 objets du plan : environ 12 générations ; avec les 7 idées en plus : environ 26.
- Le sol de lave (décor animé) : à part, environ 10 à 20 générations si on le fait par PixelLab, ou dessiné
  par script (gratuit) comme la brume.
