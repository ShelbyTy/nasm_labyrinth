# DM Assembleur : Laby (x86-64, NASM)

**Auteur :** Jean Lecaillier, ESGI Lille
**Fichier source :** `laby_jean.asm`
**Date de rendu :** 29/11/2026

## 1. Présentation

Jeu de labyrinthe jouable dans le terminal, écrit entièrement en assembleur x86-64 (NASM, Linux), sans aucune fonction externe : seuls les appels système `read` (0), `write` (1) et `exit` (60) sont utilisés.

Le joueur `@` part en haut à gauche et doit atteindre la sortie `S` en évitant les murs `#`. Les cases vides sont des `.`.

## 2. Compilation et exécution

```bash
nasm -f elf64 -g laby_jean.asm -o laby_jean.o
ld laby_jean.o -o laby_jean
./laby_jean
```

Testé sous WSL (Ubuntu) avec NASM et GNU ld : compilation et exécution sans erreur. L'option `-g` est facultative (informations de débogage pour GDB).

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
| Pas de fonction externe | Aucune librairie, uniquement des appels système |
| Code commenté | Docstring d'en-tête, commentaire par section et par procédure |

Aucun bonus n'a été implémenté.

## 5. Choix de conception

- **Position du joueur = un index.** La case (ligne, colonne) est à l'adresse `grille + ligne * 12 + colonne`. Monter revient à faire `-12`, descendre `+12`, gauche `-1`, droite `+1`.
- **Le joueur n'est pas écrit dans la grille.** Il est ajouté seulement à l'affichage, donc la case `S` n'est jamais écrasée.
- **Contour de murs.** Le joueur ne peut pas sortir du tableau. Une vérification `cmp rbx, 144` / `jae` protège aussi contre un index négatif (très grand en non signé).
- **Seuls les déplacements réussis sont comptés.** Heurter un mur n'ajoute pas de coup.
- **Limite de 50 coups.** Le chemin le plus court fait 24 coups. La victoire est testée avant la limite : atteindre la sortie au 50e coup reste une victoire.
- **Lecture octet par octet.** Le premier caractère de la ligne est la commande, le reste est ignoré jusqu'au saut de ligne.
- **Ctrl+D traité comme un abandon**, pour éviter une boucle infinie quand `read` renvoie 0.
- **Effacement de l'écran** par la séquence ANSI `ESC[2J ESC[H` envoyée avec `write`.
- **Affichage des nombres** par divisions successives par 10 (`div`).
- **Adressage relatif à RIP** (`default rel` et `lea`) pour accéder aux données.

## 6. Tests réalisés

Des scénarios ont été exécutés de façon automatisée par l'IA (voir section 7), puis j'ai lancé et joué le programme moi-même dans mon terminal.

| Test | Résultat attendu | Résultat |
| --- | --- | --- |
| Chemin minimal (24 coups) | Victoire, score 24 | OK |
| Q au départ (mur à gauche) | Message mur, compteur inchangé | OK |
| Touche inconnue (X) | Message « Commande inconnue » | OK |
| Entrée vide | Ignorée | OK |
| A | Message d'abandon, fin du programme | OK |
| 50 allers-retours D/Q | Défaite « Limite de coups atteinte » | OK |
| Sortie atteinte exactement au 50e coup | Victoire | OK |
| Ligne de 30 caractères | Un seul déplacement | OK |
| Ctrl+D (fin d'entrée) | Abandon propre, code de retour 0 | OK |

## 7. Usage de l'IA

Conformément à la consigne, toute utilisation d'IA générative est déclarée ci-dessous.

**Modèles utilisés (Anthropic, via l'application Claude) :**

| Modèle | Date | Contexte |
| --- | --- | --- |
| Claude Opus 5.5 | 26/11/2026 | Je lui ai donné l'énoncé du DM et les annexes du cours. Il a généré le programme complet, le docstring, les commentaires et la première version de ce README. |
| Claude Sonnet 5.5 | 26/11/2026 | Reformulation et raccourcissement des commentaires du fichier `.asm`, sans modifier le code (code machine vérifié identique). |
| Claude Sonnet 5.5 | 26 au 29/11/2026 | Aide à l'installation de l'environnement (WSL, NASM, VS Code), explication du code procédure par procédure, version algorithmique, quiz et simulation d'oral, vérification de la compilation et de la conformité au sujet avant le rendu. |
| Claude Sonnet 5.5 | 27/11/2026 | Rédaction du `README.md` court de présentation du dépôt GitHub (description, compilation, commandes, lien vers ce rapport). |
| Claude Sonnet 5.5 | 26 au 29/11/2026 | Correction des avertissements de NASM 3.01 par passage à l'adressage relatif (`default rel` et `lea`) dans le code, et commits git. |
| Claude Opus 5.5 | 29/11/2026 | Relecture finale de la conformité au sujet et ajout dans cette section des lignes sur le `README.md` court et sur la correction des avertissements NASM 3.01, renommage de ce rapport en `laby_jean.md` et mise à jour des liens qui y renvoient (commentaire d'en-tête du `.asm`, `README.md`). |

**Ce que l'IA a produit :**

1. **Génération du code** : l'intégralité de `laby_jean.asm` (grille, variables, textes, procédures `deplacer`, `lire_commande`, `construire_grille`, `afficher_plateau`, `afficher_nombre`, `ecrire`, `quitter`).
2. **Rédaction des commentaires et du docstring** d'en-tête, puis leur reformulation.
3. **Correction d'un bug** de sa propre première version : la lecture par blocs de 16 octets perdait des commandes en cas de saisie multiple, elle a été remplacée par une lecture octet par octet.
4. **Adaptation à NASM 3.01** : passage à l'adressage relatif (`default rel`, `lea`) pour supprimer les avertissements de compilation.
5. **Tests** : écriture et exécution de scénarios automatisés, calcul du chemin le plus court (24 coups).
6. **Rédaction des README** : ce rapport et le `README.md` court de présentation du dépôt.
7. **Explications** des notions (flags, sauts conditionnels, adressage, boucles, appels système) pour que je comprenne le code.

**Ce que j'ai fait moi-même :**

1. Choix du périmètre : fonctionnalités essentielles uniquement, sans bonus.
2. Installation et configuration de l'environnement (WSL Ubuntu, NASM, VS Code).
3. Compilation et exécution du programme, et test manuel du jeu.
4. Étude du code et préparation à l'oral à l'aide d'explications et de quiz.

Je n'ai pas écrit le code moi-même : j'en suis conscient, c'est pourquoi je l'ai étudié ligne par ligne afin de pouvoir l'expliquer.

**Ma compréhension du code :** je suis capable d'expliquer l'adressage mémoire `[grille + rbx]`, l'effet de `cmp` et `test` sur les flags (`ZF`, `CF`, `SF`, `OF`) pour les sauts conditionnels, les conventions de registres des appels système Linux (`rax`, `rdi`, `rsi`, `rdx`) et la conversion d'un nombre en ASCII avec `div`.
