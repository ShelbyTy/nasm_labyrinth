# nasm_labyrinth

Jeu de labyrinthe jouable dans le terminal, écrit en assembleur x86-64 (NASM, Linux), sans fonction externe : seuls les appels système `read`, `write` et `exit` sont utilisés.

DM Assembleur, ESGI Lille, par Jean Lecaillier.

## Lancer le jeu

```bash
nasm -f elf64 laby_jean.asm -o laby_jean.o
ld laby_jean.o -o laby_jean
./laby_jean
```

Commandes (validées par Entrée) : `Z` haut, `Q` gauche, `S` bas, `D` droite, `A` abandonner.
Atteignez la sortie `S` en moins de 50 coups.

## Documentation

Le rapport complet du DM (fonctionnalités, choix de conception, tests, déclaration d'usage de l'IA) est dans [README_laby_jean.md](README_laby_jean.md).
