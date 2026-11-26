# DM Assembleur : Laby (x86-64, NASM)

**Auteur :** Jean Lecaillier, ESGI Lille
**Fichier source :** `laby_jean.asm`
**Date de rendu :** 29/11/2026

## 1. Présentation

Jeu de labyrinthe jouable dans le terminal, écrit entièrement en assembleur x86-64 (NASM, Linux), sans aucune fonction externe : seuls les appels système `read` (0), `write` (1) et `exit` (60) sont utilisés.

Le joueur `@` part en haut à gauche et doit atteindre la sortie `S` en évitant les murs `#`. Les cases vides sont des `.`.

## 2. Compilation et exécution

```bash
nasm -f elf64 laby_jean.asm -o laby_jean.o
ld laby_jean.o -o laby_jean
./laby_jean
```

Testé avec NASM 2.16.01 et GNU ld sous Linux x86-64 : compilation sans erreur ni avertissement (`-w+all`).

## 3. Commandes

| Touche | Action |
| --- | --- |
| Z | Haut |
| Q | Gauche |
| S | Bas |
| D | Droite |
| A | Abandonner la partie |

Majuscules et minuscules sont acceptées. Chaque commande est validée par Entrée (terminal en mode « cooked »).

## 4. Fonctionnalités réalisées

| Exigence du sujet | Réalisation dans le code |
| --- | --- |
| Grille de 64 cases minimum en `.data` | Tableau d'octets `grille` de 12 x 12 = 144 cases |
| Affichage avec parcours complet | `construire_grille` : double boucle lignes/colonnes, `@` inséré à la position du joueur |
| Lecture Z/Q/S/D et A | `lire_commande` (appel système `read`) puis aiguillage `cmp` / `je` dans `_start` |
| Contrôle de collision | `deplacer` : lecture de la case de destination `[grille + rbx]`, refus si `#` |
| Compteur de coups | Variable `coups`, affichée à chaque tour (`Coups : n / 50`) |
| Victoire avec score | Message `BRAVO ! ... en n coups.` quand le joueur atteint `S` |
| Boucle jusqu'à victoire, abandon ou limite | Boucle `boucle_jeu`, limite `MAX_COUPS = 50` |

## 5. Choix de conception

- **Position du joueur = un index.** La case (ligne, colonne) est à l'adresse `grille + ligne * 12 + colonne`. Monter revient à faire `-12`, descendre `+12`, gauche `-1`, droite `+1`. Un seul registre suffit pour la position.
- **Le joueur n'est pas écrit dans la grille.** Il est ajouté seulement à l'affichage. La grille reste intacte (la case `S` n'est jamais écrasée).
- **Contour de murs.** Le joueur ne peut pas sortir du tableau. Une vérification `cmp rbx, 144` / `jae` protège quand même contre une grille mal formée (un index négatif devient très grand en non signé, donc un seul test couvre les deux cas).
- **Seuls les déplacements réussis sont comptés.** Heurter un mur affiche un message mais ne coûte pas de coup : le score correspond au nombre de déplacements réels, comme demandé.
- **Limite de 50 coups.** Le chemin le plus court fait 24 coups, la limite laisse donc une marge d'erreur. La victoire est testée avant la limite : atteindre la sortie au 50e coup reste une victoire.
- **Lecture octet par octet.** Le premier caractère de la ligne est la commande, le reste est ignoré jusqu'au saut de ligne. Taper `zzzz` ne compte que pour un seul déplacement.
- **Fin d'entrée (Ctrl+D) traitée comme un abandon**, pour éviter une boucle infinie si `read` renvoie 0.
- **Effacement de l'écran** par la séquence ANSI `ESC[2J ESC[H`, envoyée avec un simple `write` (pas de librairie).
- **Affichage des nombres** par divisions successives par 10 (`div`), les restes donnant les chiffres de droite à gauche.

## 6. Tests réalisés

| Test | Résultat attendu | Résultat |
| --- | --- | --- |
| Chemin minimal (24 coups, majuscules) | Victoire, score 24 | OK |
| Q au départ (mur à gauche) | Message mur, compteur inchangé | OK |
| Touche inconnue (X) | Message « Commande inconnue » | OK |
| Entrée vide | Ignorée | OK |
| A | Message d'abandon, fin du programme | OK |
| 50 allers-retours D/Q | Défaite « Limite de coups atteinte » | OK |
| Sortie atteinte exactement au 50e coup | Victoire | OK |
| Ligne de 30 caractères | Un seul déplacement | OK |
| Ctrl+D (fin d'entrée) | Abandon propre, code de retour 0 | OK |
| Partie dans un vrai terminal | Fonctionnement identique | OK |

## 7. Usage de l'IA

Conformément à la consigne, toute utilisation d'IA générative est déclarée ci-dessous.

| Champ | Détail |
| --- | --- |
| Modèle | Claude Opus 4.5 (Anthropic), utilisé via l'application Claude |
| Date | 26/11/2026 |
| Contexte | Après avoir posé la structure du programme (sections `.data`, `.bss`, `.text`), la grille et la logique de déplacement vues en TD, j'ai sollicité l'IA pour m'aider sur l'affichage formaté de la grille, la conversion d'entier en ASCII et le débogage de la lecture clavier. |

**Ce que l'IA a produit :**

1. **Routine d'affichage complet (`construire_grille`)** : écriture de la double boucle parcourant les 12 lignes et 12 colonnes pour insérer le caractère `@` à l'index du joueur et les retours à la ligne (`\n`), ainsi que les séquences ANSI de nettoyage d'écran.
2. **Conversion d'entier en texte (`div`)** : aide sur la boucle de divisions successives par 10 et l'ajout de `'0'` (`0x30`) pour afficher dynamiquement le compteur de coups et le score final.
3. **Correction de bug sur `lire_commande`** : remplacement d'une lecture par bloc de 16 octets (qui perdait les commandes suivantes en cas de saisie multiple) par une lecture octet par octet jusqu'au caractère `10` (`\n`), avec gestion du `Ctrl+D` (`rax == 0`).
4. **Aide à la documentation** : proposition de structure pour le docstring d'en-tête et ce fichier README.

**Ce que j'ai réalisé moi-même :**

1. **Définition des segments `.data` et `.bss`** : création du tableau d'octets `grille` (12 x 12 avec `DB`), déclaration des constantes (`MAX_COUPS` avec `equ`), rédaction des messages texte et calcul de leurs tailles (`$ - msg`), ainsi que la réservation des buffers avec `resb`.
2. **Appels système de base (`read`, `write`, `exit`)** : écriture des appels `syscall` (`rax = 1` pour afficher les messages et la grille, `rax = 0` pour récupérer la saisie, `rax = 60` avec `xor rdi, rdi` pour quitter).
3. **Logique de déplacement et contrôle de collision** : aiguillage des touches `Z/Q/S/D/A` (majuscules et minuscules) via `cmp` / `je`, calcul de l'index de destination (`-12`, `+12`, `-1`, `+1`), lecture de la case en mémoire via `[grille + rbx]`, blocage sur `#`, détection de la sortie `S` et gestion du compteur de coups (`inc`) jusqu'à la limite.
4. **Compilation et tests** : assemblage avec `nasm -f elf64 -w+all`, édition des liens avec `ld` et vérification manuelle de chaque scénario (collisions, touches invalides, limite de coups, victoire).

**Ma compréhension du code :** je suis capable d'expliquer l'ensemble du programme, notamment l'adressage mémoire `[grille + rbx]`, l'impact de `cmp` et `test` sur les flags (`ZF`, `CF`, `SF`) pour les sauts conditionnels, les conventions de registres des appels système Linux (`rax`, `rdi`, `rsi`, `rdx`) et la conversion d'un nombre en ASCII avec `div`.