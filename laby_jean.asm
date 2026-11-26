; =============================================================================
;  laby_jean.asm - DM Assembleur "Laby" (x86-64, Linux, NASM)
;  Auteur : Jean Lecaillier (ESGI Lille)
;
;  Jeu de labyrinthe dans le terminal : le joueur (@) doit atteindre la sortie
;  (S) sans traverser les murs (#). Les cases vides sont des points (.).
;  Commandes (valider avec Entrée) : Z haut, Q gauche, S bas, D droite, A quitter.
;  Fin de partie : victoire (score = nombre de déplacements), défaite si on
;  atteint MAX_COUPS, ou abandon (A / Ctrl+D).
;
;  Compiler : nasm -f elf64 laby_jean.asm -o laby_jean.o
;             ld laby_jean.o -o laby_jean
;             ./laby_jean
;
;  Grille : 12 x 12 octets rangés ligne par ligne. La case (ligne, colonne) est
;  à grille + ligne * 12 + colonne, donc la position du joueur est un index :
;  haut = -12, bas = +12, gauche = -1, droite = +1.
;  Le @ n'est dessiné qu'à l'affichage, la grille n'est jamais modifiée.
;
;  Appels système : 0 = read, 1 = write, 60 = exit (aucune fonction externe).
;  Usage de l'IA : voir README_laby_jean.md
; =============================================================================

; --- Constantes --------------------------------------------------------------
SYS_READ        equ 0
SYS_WRITE       equ 1
SYS_EXIT        equ 60
STDIN           equ 0
STDOUT          equ 1

LARGEUR         equ 12
HAUTEUR         equ 12
TAILLE_GRILLE   equ LARGEUR * HAUTEUR           ; 144 cases
TAILLE_ECRAN    equ HAUTEUR * (LARGEUR + 1)     ; grille + un \n par ligne
POS_DEPART      equ 1 * LARGEUR + 1             ; ligne 1, colonne 1
MAX_COUPS       equ 50                          ; le chemin le plus court : 24

MUR             equ '#'
SORTIE          equ 'S'
JOUEUR          equ '@'
LF              equ 10

DEP_MUR         equ 0                           ; codes renvoyés par "deplacer"
DEP_OK          equ 1
DEP_SORTIE      equ 2


; =============================================================================
;  .data : grille, variables et textes
; =============================================================================
section .data

; # = mur, . = vide, S = sortie. Le contour est en murs : on ne sort pas du tableau.
grille:
    db "############"
    db "#...#.....##"
    db "#.#.#.###.##"
    db "#.#.#.#...##"
    db "#.#...#.#..#"
    db "#.#######.##"
    db "#.......#.##"
    db "##.#####...#"
    db "##......#.##"
    db "##.####.#.##"
    db "##....#.#.S#"
    db "############"

position    dq POS_DEPART   ; index du joueur
coups       dq 0            ; déplacements effectués
msg_ptr     dq 0            ; message à afficher au prochain tour
msg_len     dq 0            ; sa longueur (0 = aucun)

; Textes ("_len equ $ - xxx" = longueur calculée à l'assemblage)
efface          db 27, "[2J", 27, "[H"          ; séquence ANSI : efface l'écran
efface_len      equ $ - efface

titre           db "===== LABYRINTHE =====", LF
                db "Amene @ jusqu'a la sortie S.", LF, LF
titre_len       equ $ - titre

txt_coups       db "Coups : "
txt_coups_len   equ $ - txt_coups

txt_sur         db " / "
txt_sur_len     equ $ - txt_sur

saut_ligne      db LF

invite          db LF, "Commande (Z haut, Q gauche, S bas, D droite, A quitter)"
                db " puis Entree : "
invite_len      equ $ - invite

msg_mur         db ">> Aie ! Un mur bloque le passage.", LF
msg_mur_len     equ $ - msg_mur

msg_inconnu     db ">> Commande inconnue. Utilise Z, Q, S, D ou A.", LF
msg_inconnu_len equ $ - msg_inconnu

msg_victoire    db LF, "BRAVO ! Tu as trouve la sortie en "
msg_victoire_len equ $ - msg_victoire

msg_coups_fin   db " coups.", LF
msg_coups_fin_len equ $ - msg_coups_fin

msg_defaite     db LF, "PERDU ! Limite de coups atteinte : "
msg_defaite_len equ $ - msg_defaite

msg_abandon     db LF, "Partie abandonnee. A bientot !", LF
msg_abandon_len equ $ - msg_abandon


; =============================================================================
;  .bss : espace réservé
; =============================================================================
section .bss
tampon_ecran    resb TAILLE_ECRAN   ; grille prête à afficher
tampon_entree   resb 1              ; octet lu au clavier
tampon_nombre   resb 20             ; chiffres d'un nombre


; =============================================================================
;  .text : code
; =============================================================================
section .text
default rel                             ; adressage relatif à RIP (NASM 3 déprécie l'absolu implicite)
[warning -reloc-rel-dword]              ; accès RIP-relatif entre sections : normal, avertissement inutile
global _start

; _start : boucle principale. Afficher -> lire -> déplacer -> tester la fin.
_start:
    mov qword [position], POS_DEPART
    mov qword [coups], 0
    mov qword [msg_len], 0

boucle_jeu:
    call afficher_plateau
    lea rsi, [invite]
    mov rdx, invite_len
    call ecrire

    call lire_commande                  ; AL = touche (0 si fin d'entrée)

    cmp al, 0
    je fin_abandon
    cmp al, 'a'
    je fin_abandon
    cmp al, LF                          ; juste Entrée : on ignore
    je boucle_jeu
    cmp al, 'z'
    je .haut
    cmp al, 's'
    je .bas
    cmp al, 'q'
    je .gauche
    cmp al, 'd'
    je .droite

    lea rax, [msg_inconnu]              ; touche inconnue
    mov [msg_ptr], rax
    mov qword [msg_len], msg_inconnu_len
    jmp boucle_jeu

.haut:
    mov rdi, -LARGEUR                   ; chaque direction met son décalage dans RDI
    jmp .bouger
.bas:
    mov rdi, LARGEUR
    jmp .bouger
.gauche:
    mov rdi, -1
    jmp .bouger
.droite:
    mov rdi, 1

.bouger:
    call deplacer                       ; RAX = DEP_MUR / DEP_OK / DEP_SORTIE
    cmp rax, DEP_SORTIE                 ; victoire testée avant la limite
    je fin_victoire
    cmp qword [coups], MAX_COUPS
    jae fin_defaite
    jmp boucle_jeu


; Fins de partie : on affiche le résultat puis on quitte avec le code 0.
fin_victoire:
    call afficher_plateau
    lea rsi, [msg_victoire]
    mov rdx, msg_victoire_len
    call ecrire
    mov rax, [coups]                    ; score = nombre de déplacements
    call afficher_nombre
    lea rsi, [msg_coups_fin]
    mov rdx, msg_coups_fin_len
    call ecrire
    xor rdi, rdi
    jmp quitter

fin_defaite:
    call afficher_plateau
    lea rsi, [msg_defaite]
    mov rdx, msg_defaite_len
    call ecrire
    mov rax, MAX_COUPS
    call afficher_nombre
    lea rsi, [msg_coups_fin]
    mov rdx, msg_coups_fin_len
    call ecrire
    xor rdi, rdi
    jmp quitter

fin_abandon:
    lea rsi, [msg_abandon]
    mov rdx, msg_abandon_len
    call ecrire
    xor rdi, rdi
    jmp quitter


; deplacer : collision puis déplacement. Entrée : RDI = décalage d'index.
; Sortie : RAX = DEP_MUR, DEP_OK ou DEP_SORTIE. Un mur ne coûte pas de coup.
deplacer:
    push rbx                            ; RBX est non volatil

    mov rbx, [position]
    add rbx, rdi                        ; RBX = case visée
    cmp rbx, TAILLE_GRILLE              ; hors tableau ? (négatif = énorme en non signé)
    jae .mur

    lea rax, [grille]
    movzx eax, byte [rax + rbx]         ; contenu de la case visée
    cmp al, MUR
    je .mur

    mov [position], rbx                 ; case libre : on valide
    inc qword [coups]
    mov qword [msg_len], 0
    cmp al, SORTIE
    je .sortie
    mov rax, DEP_OK
    jmp .fin

.sortie:
    mov rax, DEP_SORTIE
    jmp .fin

.mur:
    lea rax, [msg_mur]
    mov [msg_ptr], rax
    mov qword [msg_len], msg_mur_len
    mov rax, DEP_MUR

.fin:
    pop rbx
    ret


; lire_commande : AL = premier caractère de la ligne tapée, en minuscule
; (LF si ligne vide, 0 si fin d'entrée). Lecture octet par octet : le reste de
; la ligne est jeté, donc "zzzz" ne compte qu'une fois.
lire_commande:
    push rbx

    mov rax, SYS_READ
    mov rdi, STDIN
    lea rsi, [tampon_entree]
    mov rdx, 1
    syscall
    cmp rax, 0                          ; 0 = fin d'entrée, <0 = erreur
    jle .eof

    movzx ebx, byte [tampon_entree]     ; BL = commande
    cmp bl, LF
    je .convertir

.vider:                                 ; jette la fin de la ligne
    mov rax, SYS_READ
    mov rdi, STDIN
    lea rsi, [tampon_entree]
    mov rdx, 1
    syscall
    cmp rax, 0
    jle .convertir
    cmp byte [tampon_entree], LF
    jne .vider

.convertir:
    mov al, bl
    cmp al, 'A'
    jb .fin
    cmp al, 'Z'
    ja .fin
    add al, 32                          ; majuscule -> minuscule

    jmp .fin

.eof:
    xor eax, eax

.fin:
    pop rbx
    ret


; afficher_plateau : efface l'écran puis affiche titre, grille, compteur et
; message éventuel (affiché une seule fois).
afficher_plateau:
    lea rsi, [efface]
    mov rdx, efface_len
    call ecrire
    lea rsi, [titre]
    mov rdx, titre_len
    call ecrire

    call construire_grille
    lea rsi, [tampon_ecran]
    mov rdx, TAILLE_ECRAN
    call ecrire

    lea rsi, [txt_coups]                  ; "Coups : n / 50"
    mov rdx, txt_coups_len
    call ecrire
    mov rax, [coups]
    call afficher_nombre
    lea rsi, [txt_sur]
    mov rdx, txt_sur_len
    call ecrire
    mov rax, MAX_COUPS
    call afficher_nombre
    lea rsi, [saut_ligne]
    mov rdx, 1
    call ecrire

    mov rdx, [msg_len]
    test rdx, rdx                       ; ZF = 1 si pas de message
    jz .fin
    mov rsi, [msg_ptr]
    call ecrire
    mov qword [msg_len], 0

.fin:
    ret


; construire_grille : double boucle (lignes, colonnes) qui copie la grille dans
; tampon_ecran, avec @ à la place du joueur et un \n en fin de ligne.
; RCX = index grille, RDX = index tampon, R8 = ligne, R9 = colonne.
construire_grille:
    lea rsi, [grille]
    lea rdi, [tampon_ecran]
    mov r10, [position]
    xor rcx, rcx
    xor rdx, rdx
    xor r8, r8

.ligne:
    xor r9, r9

.colonne:
    mov al, [rsi + rcx]
    cmp rcx, r10                        ; case du joueur ?
    jne .copier
    mov al, JOUEUR

.copier:
    mov [rdi + rdx], al
    inc rcx
    inc rdx
    inc r9
    cmp r9, LARGEUR
    jl .colonne

    mov byte [rdi + rdx], LF
    inc rdx
    inc r8
    cmp r8, HAUTEUR
    jl .ligne
    ret


; afficher_nombre : affiche RAX en décimal. On divise par 10 en boucle : chaque
; reste est un chiffre (de droite à gauche), converti en ASCII avec + '0'.
; DIV divise RDX:RAX, donc RDX doit être remis à 0 avant chaque division.
afficher_nombre:
    push rbx

    lea rsi, [tampon_nombre + 20]         ; on remplit le tampon par la fin
    mov rbx, 10
    xor rcx, rcx                        ; RCX = nombre de chiffres

.chiffre:
    xor rdx, rdx
    div rbx                             ; RAX = quotient, RDX = reste
    add dl, '0'
    dec rsi
    mov [rsi], dl
    inc rcx
    test rax, rax
    jnz .chiffre

    mov rdx, rcx                        ; RSI = début, RDX = taille
    call ecrire

    pop rbx
    ret


; ecrire : write sur la sortie standard. RSI = adresse, RDX = taille.
ecrire:
    mov rax, SYS_WRITE
    mov rdi, STDOUT
    syscall
    ret


; quitter : exit avec le code de retour dans RDI.
quitter:
    mov rax, SYS_EXIT
    syscall
