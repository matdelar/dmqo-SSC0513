;==============================================================
; 2048 - ICMC
; Arquivo único: variáveis, main, lógica de movimento, input,
; desenho dos números e desenho das caixas.
;==============================================================

;xywh dos parametros da func de desenhar caixa
x : var #1
y : var #1
w : var #1
h : var #1
c : var #1

boardTable : var #16 ; matriz do tabuleiro
undoTable  : var #16 ; matriz de ctrl + z
animTable  : var #16 ; quanto cada peça andou (na célula de origem), p/ animação
prevTable  : var #16 ; tabuleiro antes do movimento

moveStack : var #4 ; entrada: moveStack[0] = peça mais perto da parede
moveEnd   : var #5 ; [0] sentinela (sempre 0), resultado em [1..4]
moveAnim  : var #4 ; quanto cada peça andou na linha
movescore : var #1 ; score de uma linha
merged    : var #1 ; flag de lógica
idxEnd    : var #1 ; var de lógica
idxStk    : var #1 ; índice da pilha

; direção do movimento atual
orderPtr   : var #1  ; endereço da tabela de ordem da direção atual
orderLeft  : var #16 ; orderX[4*L+k] = índice da k-ésima célula (a partir da parede) da linha L
orderRight : var #16
orderUp    : var #16
orderDown  : var #16

; animação
animDir    : var #1  ; 0 = esquerda, 1 = direita, 2 = cima, 3 = baixo
animI      : var #1  ; índice da célula sendo processada
animOff    : var #16 ; deslocamento atual (em meio-passos) de cada peça
animQty    : var #16 ; cópia de animTable: quantas casas a peça da célula anda
animDirty  : var #16 ; 1 = célula no caminho de alguma peça (precisa ser reparada)
animActive : var #1  ; quantas peças ainda se movem neste frame
oldX       : var #1  ; posição antiga da peça (meio-passos)
oldY       : var #1
nC0 : var #1         ; retângulo novo em caracteres: colunas [nC0, nC1) linhas [nR0, nR1)
nC1 : var #1
nR0 : var #1
nR1 : var #1
redraw     : var #1  ; 1 = precisa redesenhar o tabuleiro parado
tileColor  : var #1  ; cor do quadrado com número
emptyColor : var #1  ; cor do quadrado vazio

score     : var #1
scorePrev : var #1
undoScore : var #1
undoValid : var #1
moved     : var #1 ; 1 se o último movimento foi válido
rngSeed   : var #1

; guarda o que vai imprimir em cada bloco
numPos : var #1
numVal : var #1

btnPress : var #1

; constantes de movimento (+4, -4, -1, 1)
DIR_UP    : var #1
DIR_DOWN  : var #1
DIR_LEFT  : var #1
DIR_RIGHT : var #1

KEY_UP    : var #1
KEY_DOWN  : var #1
KEY_LEFT  : var #1
KEY_RIGHT : var #1

cur_dir : var #1

;==============================================================
; MAIN
;==============================================================
main:
    call initValues
    call printTitle
    call drawTilesBG
    jmp loop

initValues:
    ; zera o tabuleiro
    loadn r0, #boardTable
    loadn r1, #0
    loadn r2, #16
initZeroBoard:
    storei r0, r1
    inc r0
    dec r2
    jnz initZeroBoard

    ; tamanho padrão dos quadrados
    loadn r1, #5
    store w, r1
    store h, r1
    loadn r1, #3
    store c, r1

    loadn r1, #4
    store DIR_DOWN, r1
    dec r1
    dec r1
    dec r1 ; r1 = 1
    store DIR_RIGHT, r1
    dec r1
    dec r1 ; r1 = -1
    store DIR_LEFT, r1
    dec r1
    dec r1
    dec r1 ; r1 = -4
    store DIR_UP, r1

    loadn r1, #'a'
    store KEY_LEFT, r1
    loadn r1, #'d'
    store KEY_RIGHT, r1
    loadn r1, #'w'
    store KEY_UP, r1
    loadn r1, #'s'
    store KEY_DOWN, r1

    ; peças iniciais de teste: 2 0 2 0 na linha 0 (trocar por RNG depois)
    loadn r0, #boardTable
    loadn r1, #2
    storei r0, r1
    inc r0
    inc r0
    storei r0, r1

    call buildOrders

    loadn r1, #12345
    store rngSeed, r1
    loadn r1, #0
    store btnPress, r1
    store undoValid, r1
    store score, r1
    store moved, r1
    store animDir, r1

    loadn r1, #1
    store redraw, r1                ; desenha o tabuleiro no 1º frame
    loadn r1, #5
    store tileColor, r1             ; cor do quadrado com número (mude à vontade)
    loadn r1, #3
    store emptyColor, r1            ; cor do quadrado vazio
    rts

loop:
    call processInput
    call processLogic

    load r0, moved
    loadn r1, #0
    cmp r0, r1
    jeq loopNoAnim
    call animateMove                ; só anima se o movimento foi válido
loopNoAnim:
    load r0, redraw
    loadn r1, #0
    cmp r0, r1
    jeq loop
    call redrawBoard                ; tabuleiro parado (já com a peça nova)
    loadn r1, #0
    store redraw, r1
    jmp loop

;==============================================================
; LÓGICA DE UMA LINHA
; entrada: moveStack[0..3]  (moveStack[0] = peça mais perto da parede)
; saída:   moveEnd[1..4], moveAnim[0..3], movescore
;==============================================================
processRow:
    push r0
    push r1
    push r2
    push r3
    push r4
    push r5
    push r6
    push r7

    loadn r0, #0
    store merged, r0
    store idxEnd, r0            ; idxEnd = 0 (aponta para o sentinela)
    store movescore, r0

    ; zera moveEnd[0..4]
    loadn r1, #moveEnd
    loadn r2, #5
processRowZeraFim:
    storei r1, r0
    inc r1
    dec r2
    jnz processRowZeraFim

    ; zera moveAnim[0..3]
    loadn r1, #moveAnim
    loadn r2, #4
processRowZeraAnim:
    storei r1, r0
    inc r1
    dec r2
    jnz processRowZeraAnim

    dec r0                      ; r0 = -1
    store idxStk, r0            ; idxStk = -1

processRowLoop1:
    ; idxStk++ e teste de saída (no topo, p/ o continue funcionar)
    load r7, idxStk
    inc r7
    store idxStk, r7
    loadn r1, #4
    cmp r7, r1
    jeq processRowEnd           ; idxStk == 4 -> terminou

    ; atual = moveStack[idxStk]
    loadn r6, #moveStack
    add r6, r6, r7
    loadi r5, r6                ; r5 = atual
    loadn r6, #0
    cmp r5, r6
    jeq processRowLoop1         ; if (atual == 0) continue;

    ; r6 = fim[idxEnd]
    load r6, idxEnd
    loadn r4, #moveEnd
    add r6, r4, r6
    loadi r6, r6

    ; X = (atual ^ fim[idxEnd]) | merged   -> 0 só se iguais e merged == 0
    xor r4, r5, r6
    load r3, merged
    or r4, r4, r3
    jnz processLogicLoop1Sfz
    loadn r4, #1                ; r4 = flag = 1
    loadn r3, #0                ; r3 = !flag
    jmp processLogicLoop1Sfo
processLogicLoop1Sfz:
    loadn r4, #0                ; flag = 0
    loadn r3, #1                ; !flag = 1
processLogicLoop1Sfo:

    ; idxEnd += !flag
    load r2, idxEnd
    add r2, r2, r3
    store idxEnd, r2            ; r2 = idxEnd NOVO

    ; valor = atual * (1 + flag)
    loadn r1, #1
    add r3, r4, r1
    mul r6, r5, r3              ; r6 = valor final

    ; fim[idxEnd] = valor
    loadn r7, #moveEnd
    add r7, r7, r2
    storei r7, r6

    ; score += flag * valor
    mul r3, r6, r4
    load r5, movescore
    add r5, r5, r3
    store movescore, r5

    ; merged = flag
    store merged, r4

    ; moveAnim[idxStk] = idxStk - (idxEnd - 1)
    load r3, idxStk
    loadn r4, #moveAnim
    add r4, r4, r3
    dec r2
    sub r3, r3, r2
    storei r4, r3

    jmp processRowLoop1

processRowEnd:
    pop r7
    pop r6
    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

;==============================================================
; LÓGICA DO MOVIMENTO (4 direções, 4 linhas/colunas, undo, spawn)
;
; Em vez de passos +1/-1/+4/-4 (números negativos), cada direção
; usa uma tabela de índices: orderX[4*L+k] = célula k da linha L,
; contada a partir da parede. Só aritmética com positivos.
;==============================================================
processLogic:
    push r0
    push r1
    push r2
    push r3
    push r4
    push r5
    push r6
    push r7

    loadn r0, #0
    store moved, r0

    load r0, btnPress
    loadn r1, #0
    cmp r0, r1
    jeq processLogicExit            ; nenhuma tecla

    load r1, KEY_LEFT
    cmp r0, r1
    jeq processLogicSetLeft
    load r1, KEY_RIGHT
    cmp r0, r1
    jeq processLogicSetRight
    load r1, KEY_UP
    cmp r0, r1
    jeq processLogicSetUp
    load r1, KEY_DOWN
    cmp r0, r1
    jeq processLogicSetDown
    loadn r1, #'z'
    cmp r0, r1
    jeq processLogicUndo
    jmp processLogicExit

processLogicSetLeft:
    loadn r0, #orderLeft
    store orderPtr, r0
    loadn r0, #0
    store animDir, r0
    jmp processLogicRun

processLogicSetRight:
    loadn r0, #orderRight
    store orderPtr, r0
    loadn r0, #1
    store animDir, r0
    jmp processLogicRun

processLogicSetUp:
    loadn r0, #orderUp
    store orderPtr, r0
    loadn r0, #2
    store animDir, r0
    jmp processLogicRun

processLogicSetDown:
    loadn r0, #orderDown
    store orderPtr, r0
    loadn r0, #3
    store animDir, r0
    jmp processLogicRun

processLogicRun:
    ; ---- guarda o estado anterior ----
    loadn r0, #boardTable
    loadn r1, #prevTable
    call copy16
    load r0, score
    store scorePrev, r0

    ; ---- processa as 4 linhas/colunas ----
    load r0, orderPtr               ; r0 = ponteiro p/ orderX[4*L]
    loadn r7, #4                    ; r7 = linhas restantes

processLogicLineLoop:
    ; board[order[k]] -> moveStack[k]
    mov r1, r0
    loadn r2, #moveStack
    loadn r4, #4
processLogicLoadLoop:
    loadi r3, r1                    ; r3 = índice da célula
    loadn r5, #boardTable
    add r5, r5, r3
    loadi r5, r5                    ; r5 = board[célula]
    storei r2, r5
    inc r1
    inc r2
    dec r4
    jnz processLogicLoadLoop

    call processRow                 ; preserva r0..r7

    ; moveEnd[1..4] -> board[order[k]]
    mov r1, r0
    loadn r2, #moveEnd
    inc r2                          ; pula o sentinela
    loadn r4, #4
processLogicStoreLoop:
    loadi r3, r1
    loadn r5, #boardTable
    add r5, r5, r3                  ; r5 = &board[célula]
    loadi r6, r2                    ; r6 = moveEnd[k+1]
    storei r5, r6
    inc r1
    inc r2
    dec r4
    jnz processLogicStoreLoop

    ; moveAnim[k] -> animTable[order[k]]
    mov r1, r0
    loadn r2, #moveAnim
    loadn r4, #4
processLogicAnimLoop:
    loadi r3, r1
    loadn r5, #animTable
    add r5, r5, r3
    loadi r6, r2
    storei r5, r6
    inc r1
    inc r2
    dec r4
    jnz processLogicAnimLoop

    ; score += movescore
    load r5, movescore
    load r6, score
    add r6, r6, r5
    store score, r6

    ; próxima linha/coluna
    loadn r3, #4
    add r0, r0, r3                  ; próxima linha na tabela de ordem
    dec r7
    jnz processLogicLineLoop

    ; ---- algo mudou? compara board com prevTable ----
    loadn r1, #boardTable
    loadn r2, #prevTable
    loadn r4, #16
    loadn r6, #0                    ; r6 = quantidade de células diferentes
processLogicCmpLoop:
    loadi r5, r1
    loadi r3, r2
    cmp r5, r3
    jeq processLogicCmpNext
    inc r6
processLogicCmpNext:
    inc r1
    inc r2
    dec r4
    jnz processLogicCmpLoop

    loadn r0, #0
    cmp r6, r0
    jeq processLogicExit            ; nada mudou: sem undo, sem peça nova

    ; ---- movimento válido ----
    loadn r0, #prevTable
    loadn r1, #undoTable
    call copy16
    load r0, scorePrev
    store undoScore, r0
    loadn r0, #1
    store undoValid, r0
    store moved, r0
    store redraw, r0
    call spawnTile
    jmp processLogicExit

processLogicUndo:
    load r0, undoValid
    loadn r1, #0
    cmp r0, r1
    jeq processLogicExit            ; nada para desfazer
    loadn r0, #undoTable
    loadn r1, #boardTable
    call copy16
    load r0, undoScore
    store score, r0
    loadn r0, #1
    store redraw, r0
    loadn r0, #0
    store undoValid, r0             ; undo de 1 nível

processLogicExit:
    loadn r0, #0
    store btnPress, r0              ; consome a tecla
    pop r7
    pop r6
    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

;==============================================================
; AUXILIARES
;==============================================================

;==============================================================
; ANIMAÇÃO (só apaga a área de "diferença")
;
; A tela já mostra o tabuleiro ANTES do movimento (prevTable).
; A cada frame, para cada peça que ainda anda:
;   1. restante--, offset++  (1 casa = 12 meio-passos)
;   2. apaga só o que estava no retângulo antigo e NÃO está no novo
; depois:
;   3. repara os quadrados vazios/parados do caminho (animDirty)
;   4. desenha as peças em movimento (interior limpo + número + borda)
; No fim, redrawBoard sobrescreve com o tabuleiro final (sem apagar tudo).
;==============================================================

; x,y (meio-passos) da célula animI  ->  x = 17 + 12*col, y = 8 + 12*row
setCellXY:
    push r0
    push r1
    push r2
    push r3
    load r0, animI
    loadn r1, #4
    mod r2, r0, r1                  ; coluna
    div r3, r0, r1                  ; linha
    loadn r1, #12
    mul r2, r2, r1
    mul r3, r3, r1
    loadn r1, #17
    add r2, r2, r1
    loadn r1, #8
    add r3, r3, r1
    store x, r2
    store y, r3
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; x,y da peça da célula animI já com o offset da animação aplicado
setTileXY:
    push r0
    push r1
    push r2
    push r3
    push r4
    push r5
    call setCellXY
    load r0, animI
    loadn r1, #animOff
    add r1, r1, r0
    loadi r2, r1                    ; r2 = offset atual
    load r3, animDir
    loadn r4, #0
    cmp r3, r4
    jeq setTileLeft
    inc r4
    cmp r3, r4
    jeq setTileRight
    inc r4
    cmp r3, r4
    jeq setTileUp
    load r5, y                      ; baixo: y += off
    add r5, r5, r2
    store y, r5
    jmp setTileEnd
setTileLeft:
    load r5, x
    sub r5, r5, r2
    store x, r5
    jmp setTileEnd
setTileRight:
    load r5, x
    add r5, r5, r2
    store x, r5
    jmp setTileEnd
setTileUp:
    load r5, y
    sub r5, r5, r2
    store y, r5
setTileEnd:
    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; numPos a partir de x,y: linha = (y>>1)+2, coluna = (x>>1) + (x%2) + 3
calcNumPos:
    push r0
    push r1
    push r2
    load r0, y
    shiftr0 r0, #1
    loadn r1, #2
    add r0, r0, r1
    loadn r1, #40
    mul r0, r0, r1
    load r1, x
    loadn r2, #2
    mod r2, r1, r2                  ; x % 2
    shiftr0 r1, #1
    add r0, r0, r1
    add r0, r0, r2
    loadn r1, #3
    add r0, r0, r1
    store numPos, r0
    pop r2
    pop r1
    pop r0
    rts

; apaga os caracteres do retângulo em (oldX,oldY) que NÃO estão no retângulo em (x,y)
; retângulo em caracteres: coluna = X>>1, largura = w + X%2, linha = Y>>1, altura = h + Y%2
eraseDiff:
    push r0
    push r1
    push r2
    push r3
    push r4
    push r5
    push r6
    push r7

    ; retângulo novo -> nC0,nC1,nR0,nR1
    loadn r1, #2
    load r0, x
    mod r2, r0, r1
    shiftr0 r0, #1
    load r3, w
    add r3, r3, r2
    add r3, r3, r0
    store nC0, r0
    store nC1, r3
    load r0, y
    mod r2, r0, r1
    shiftr0 r0, #1
    load r3, h
    add r3, r3, r2
    add r3, r3, r0
    store nR0, r0
    store nR1, r3

    ; retângulo antigo: r0 = col inicial, r3 = col final, r4 = linha, r5 = linha final
    load r0, oldX
    mod r2, r0, r1
    shiftr0 r0, #1
    load r3, w
    add r3, r3, r2
    add r3, r3, r0
    load r4, oldY
    mod r2, r4, r1
    shiftr0 r4, #1
    load r5, h
    add r5, r5, r2
    add r5, r5, r4

eraseDiffRow:
    mov r6, r0                      ; coluna atual
eraseDiffCol:
    ; está dentro do retângulo novo? (c>=nC0 && c<nC1 && r>=nR0 && r<nR1)
    load r7, nC0
    cmp r6, r7
    jle eraseDiffOut
    load r7, nC1
    cmp r6, r7
    jgr eraseDiffOut
    jeq eraseDiffOut
    load r7, nR0
    cmp r4, r7
    jle eraseDiffOut
    load r7, nR1
    cmp r4, r7
    jgr eraseDiffOut
    jeq eraseDiffOut
    jmp eraseDiffNext
eraseDiffOut:                       ; fora do novo: apaga
    loadn r7, #40
    mul r7, r4, r7
    add r7, r7, r6
    loadn r2, #' '
    outchar r2, r7
eraseDiffNext:
    inc r6
    cmp r6, r3
    jle eraseDiffCol
    inc r4
    cmp r4, r5
    jle eraseDiffRow

    pop r7
    pop r6
    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; apaga só o INTERIOR do retângulo em (x,y) (a borda não é tocada, p/ não piscar)
blankInterior:
    push r0
    push r1
    push r2
    push r3
    push r4
    push r5
    push r6
    push r7
    loadn r1, #2
    load r0, x
    mod r2, r0, r1
    shiftr0 r0, #1
    load r3, w
    add r3, r3, r2
    add r3, r3, r0
    dec r3                          ; fim (exclusivo) do interior = c0 + W - 1
    inc r0                          ; início do interior = c0 + 1
    load r4, y
    mod r2, r4, r1
    shiftr0 r4, #1
    load r5, h
    add r5, r5, r2
    add r5, r5, r4
    dec r5
    inc r4
blankInteriorRow:
    mov r6, r0
blankInteriorCol:
    loadn r7, #40
    mul r7, r4, r7
    add r7, r7, r6
    loadn r2, #' '
    outchar r2, r7
    inc r6
    cmp r6, r3
    jle blankInteriorCol
    inc r4
    cmp r4, r5
    jle blankInteriorRow
    pop r7
    pop r6
    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; pequena pausa entre frames (ajuste 8 e 1000 para mais rápido/lento)
animDelay:
    push r0
    push r1
    loadn r1, #8
animDelayOuter:
    loadn r0, #1000
animDelayInner:
    dec r0
    jnz animDelayInner
    dec r1
    jnz animDelayOuter
    pop r1
    pop r0
    rts

; tabuleiro parado: quadrado colorido onde valor > 0, vazio onde valor == 0
; (sobrescreve tudo, então não precisa apagar a área antes)
redrawBoard:
    push r0
    push r1
    push r2
    push r3
    push r4
    push r5
    loadn r0, #0
    store animI, r0
redrawBoardLoop:
    load r0, animI
    loadn r1, #boardTable
    add r1, r1, r0
    loadi r2, r1                    ; r2 = valor da célula
    store numVal, r2
    call setCellXY
    loadn r3, #0
    cmp r2, r3
    jeq redrawBoardEmpty
    load r4, tileColor
    jmp redrawBoardDraw
redrawBoardEmpty:
    load r4, emptyColor
redrawBoardDraw:
    store c, r4
    call calcNumPos
    call drawNumber                 ; número primeiro, a borda depois
    call draw_any_box
    load r0, animI
    inc r0
    store animI, r0
    loadn r1, #16
    cmp r0, r1
    jne redrawBoardLoop
    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; marca em animDirty todas as células do caminho (origem..destino) de cada peça
animMarkDirty:
    push r0
    push r1
    push r2
    push r3
    push r4
    push r5
    push r6
    loadn r0, #0
    store animI, r0
markLoop:
    load r0, animI
    loadn r1, #animQty
    add r1, r1, r0
    loadi r2, r1                    ; r2 = casas que a peça anda
    loadn r3, #0
    cmp r2, r3
    jeq markNext

    load r5, animDir
    loadn r4, #1                    ; delta = 1 (esquerda/direita)
    loadn r3, #2
    cmp r5, r3
    jle markDeltaOk
    loadn r4, #4                    ; delta = 4 (cima/baixo)
markDeltaOk:
    loadn r3, #2
    mod r5, r5, r3                  ; 0 = esquerda/cima (subtrai), 1 = direita/baixo (soma)
    inc r2                          ; n = qty + 1 células (origem..destino)
    mov r6, r0                      ; célula atual
markCell:
    loadn r1, #animDirty
    add r1, r1, r6
    loadn r3, #1
    storei r1, r3                   ; animDirty[célula] = 1
    loadn r3, #0
    cmp r5, r3
    jeq markSub
    add r6, r6, r4
    jmp markStepDone
markSub:
    sub r6, r6, r4
markStepDone:
    dec r2
    jnz markCell
markNext:
    load r0, animI
    inc r0
    store animI, r0
    loadn r1, #16
    cmp r0, r1
    jne markLoop
    pop r6
    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; para cada peça com movimento restante: restante--, offset++ e apaga a diferença
animStepAll:
    push r0
    push r1
    push r2
    push r3
    push r4
    loadn r0, #0
    store animActive, r0
    store animI, r0
animStepLoop:
    load r0, animI
    loadn r1, #animTable
    add r1, r1, r0
    loadi r2, r1
    loadn r3, #0
    cmp r2, r3
    jeq animStepNext                ; essa peça já chegou (ou não anda)
    dec r2
    storei r1, r2                   ; restante--

    call setTileXY                  ; posição ANTIGA (offset ainda não mudou)
    load r4, x
    store oldX, r4
    load r4, y
    store oldY, r4

    load r0, animI
    loadn r1, #animOff
    add r1, r1, r0
    loadi r2, r1
    inc r2
    storei r1, r2                   ; offset++

    call setTileXY                  ; posição NOVA
    call eraseDiff                  ; apaga só (antigo - novo)

    load r4, animActive
    inc r4
    store animActive, r4
animStepNext:
    load r0, animI
    inc r0
    store animI, r0
    loadn r1, #16
    cmp r0, r1
    jne animStepLoop
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; redesenha os quadrados do caminho que NÃO são peças em movimento:
; vazios (ou casa de origem já desocupada) e peças paradas
repaintDirty:
    push r0
    push r1
    push r2
    push r3
    push r4
    push r5
    loadn r0, #0
    store animI, r0
repaintLoop:
    load r0, animI
    loadn r1, #animDirty
    add r1, r1, r0
    loadi r2, r1
    loadn r4, #0
    cmp r2, r4
    jeq repaintNext                 ; célula fora do caminho: não mexe

    loadn r1, #prevTable
    add r1, r1, r0
    loadi r2, r1                    ; r2 = valor antes do movimento
    loadn r1, #animQty
    add r1, r1, r0
    loadi r3, r1                    ; r3 = casas que a peça daqui anda
    cmp r2, r4
    jeq repaintEmpty                ; não tinha peça: quadrado vazio
    cmp r3, r4
    jne repaintEmpty                ; a peça saiu daqui: quadrado vazio
    load r5, tileColor              ; peça parada
    jmp repaintDraw
repaintEmpty:
    load r5, emptyColor
repaintDraw:
    store c, r5
    call setCellXY
    call draw_any_box
repaintNext:
    load r0, animI
    inc r0
    store animI, r0
    loadn r1, #16
    cmp r0, r1
    jne repaintLoop
    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; desenha todas as peças que se movem (inclusive as que já chegaram)
drawMovingTiles:
    push r0
    push r1
    push r2
    push r3
    push r4
    loadn r0, #0
    store animI, r0
drawMovLoop:
    load r0, animI
    loadn r1, #animQty
    add r1, r1, r0
    loadi r2, r1
    loadn r3, #0
    cmp r2, r3
    jeq drawMovNext                 ; essa peça não anda
    loadn r1, #prevTable
    add r1, r1, r0
    loadi r2, r1
    store numVal, r2
    call setTileXY
    call blankInterior              ; limpa só o interior (a borda é redesenhada)
    load r4, tileColor
    store c, r4
    call calcNumPos
    call drawNumber
    call draw_any_box
drawMovNext:
    load r0, animI
    inc r0
    store animI, r0
    loadn r1, #16
    cmp r0, r1
    jne drawMovLoop
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; roda a animação completa do último movimento
animateMove:
    push r0
    push r1
    push r2
    push r3
    push r4
    push r5
    push r6
    push r7

    ; animOff = 0, animQty = animTable, animTable *= 12, animDirty = 0
    loadn r0, #0
    loadn r1, #animOff
    loadn r2, #animTable
    loadn r6, #animQty
    loadn r7, #animDirty
    loadn r3, #16
    loadn r4, #12
animInitLoop:
    storei r1, r0
    loadi r5, r2
    storei r6, r5
    mul r5, r5, r4
    storei r2, r5
    storei r7, r0
    inc r1
    inc r2
    inc r6
    inc r7
    dec r3
    jnz animInitLoop

    call animMarkDirty

animFrame:
    call animStepAll
    load r0, animActive
    loadn r1, #0
    cmp r0, r1
    jeq animEnd                     ; ninguém se mexeu: acabou
    call repaintDirty
    call drawMovingTiles
    call animDelay
    jmp animFrame

animEnd:
    pop r7
    pop r6
    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; monta as 4 tabelas de ordem (chamada uma vez no initValues)
;  left : 4L+k      right: 4L+3-k
;  up   : 4k+L      down : 12-4k+L
buildOrders:
    push r0
    push r1
    push r2
    push r3
    push r4
    push r5

    loadn r0, #0                    ; L
buildOrdersL:
    loadn r1, #0                    ; k
buildOrdersK:
    loadn r2, #4
    mul r2, r0, r2
    add r2, r2, r1                  ; r2 = 4L+k

    loadn r3, #orderLeft
    add r3, r3, r2
    storei r3, r2                   ; left = 4L+k

    loadn r4, #4
    mul r4, r0, r4
    loadn r5, #3
    add r4, r4, r5
    sub r4, r4, r1                  ; 4L+3-k
    loadn r3, #orderRight
    add r3, r3, r2
    storei r3, r4

    loadn r4, #4
    mul r4, r1, r4
    add r4, r4, r0                  ; 4k+L
    loadn r3, #orderUp
    add r3, r3, r2
    storei r3, r4

    loadn r4, #4
    mul r4, r1, r4                  ; 4k
    loadn r5, #12
    sub r5, r5, r4
    add r5, r5, r0                  ; 12-4k+L
    loadn r3, #orderDown
    add r3, r3, r2
    storei r3, r5

    inc r1
    loadn r4, #4
    cmp r1, r4
    jne buildOrdersK
    inc r0
    cmp r0, r4
    jne buildOrdersL

    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; copia 16 posições: r0 = origem, r1 = destino
copy16:
    push r0
    push r1
    push r2
    push r4
    loadn r4, #16
copy16Loop:
    loadi r2, r0
    storei r1, r2
    inc r0
    inc r1
    dec r4
    jnz copy16Loop
    pop r4
    pop r2
    pop r1
    pop r0
    rts

; coloca um 2 (90%) ou 4 (10%) numa célula vazia aleatória
spawnTile:
    push r0
    push r1
    push r2
    push r3
    push r4
    push r5

    ; r2 = quantidade de células vazias
    loadn r0, #boardTable
    loadn r1, #16
    loadn r2, #0
    loadn r3, #0
spawnCount:
    loadi r4, r0
    cmp r4, r3
    jne spawnCountNext
    inc r2
spawnCountNext:
    inc r0
    dec r1
    jnz spawnCount

    cmp r2, r3
    jeq spawnEnd                    ; tabuleiro cheio

    ; aleatório: seed = seed*77 + 13
    load r4, rngSeed
    loadn r5, #77
    mul r4, r4, r5
    loadn r5, #13
    add r4, r4, r5
    store rngSeed, r4

    mov r5, r4
    shiftr0 r5, #4                  ; descarta os bits baixos (pouco aleatórios)
    mod r4, r5, r2                  ; r4 = índice da vazia escolhida

    loadn r3, #10
    mod r3, r5, r3
    loadn r2, #2                    ; valor = 2
    loadn r1, #0
    cmp r3, r1
    jne spawnValueOk
    loadn r2, #4                    ; 1 em 10 vira 4
spawnValueOk:

    ; acha a r4-ésima célula vazia
    loadn r0, #boardTable
    loadn r1, #16
    loadn r3, #0
spawnFind:
    loadi r5, r0
    cmp r5, r3
    jne spawnFindNext               ; ocupada
    cmp r4, r3
    jeq spawnPlace                  ; é a escolhida
    dec r4
spawnFindNext:
    inc r0
    dec r1
    jnz spawnFind
    jmp spawnEnd
spawnPlace:
    storei r0, r2
spawnEnd:
    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

;==============================================================
; INPUT
;==============================================================
processInput:
    load r1, rngSeed                ; a semente muda a cada frame
    inc r1
    store rngSeed, r1

    inchar r0

    loadn r1, #'d'
    cmp r0, r1
    jeq endProcessInput

    loadn r1, #'a'
    cmp r0, r1
    jeq endProcessInput

    loadn r1, #'w'
    cmp r0, r1
    jeq endProcessInput

    loadn r1, #'s'
    cmp r0, r1
    jeq endProcessInput

    loadn r1, #'z'
    cmp r0, r1
    jeq endProcessInput

    rts                             ; tecla inválida: não salva

endProcessInput:
    store btnPress, r0
    rts

;==============================================================
; DESENHO DOS NÚMEROS
;==============================================================
drawNumber:
    push r0
    push r1
    push r2
    push r3
    push r4
    push r5
    load r0, numPos
    load r1, numVal
    loadn r2, #10
    loadn r4, #'0'

    ; apaga as 4 posições da célula antes de desenhar
    loadn r5, #' '
    outchar r5, r0
    dec r0
    outchar r5, r0
    dec r0
    outchar r5, r0
    dec r0
    outchar r5, r0
    load r0, numPos                 ; restaura a posição

    ;; (x%10) /10 -> pega o último dígito e dá um shift
    mod r3, r1, r2
    div r1, r1, r2
    or r5, r1, r3
    jz drawNumberEnd
    add r3, r3, r4
    outchar r3, r0

    dec r0
    mod r3, r1, r2
    div r1, r1, r2
    or r5, r1, r3
    jz drawNumberEnd
    add r3, r3, r4
    outchar r3, r0

    dec r0
    mod r3, r1, r2
    div r1, r1, r2
    or r5, r1, r3
    jz drawNumberEnd
    add r3, r3, r4
    outchar r3, r0

    dec r0
    mod r3, r1, r2
    div r1, r1, r2
    or r5, r1, r3
    jz drawNumberEnd
    add r3, r3, r4
    outchar r3, r0

drawNumberEnd:
    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

drawTileValues:
    push r0
    push r1
    push r2
    push r3
    push r4
    push r5

    loadn r0, #boardTable
    loadn r1, #252                  ; posição da 1ª célula da linha
    loadn r2, #4                    ; linhas
drawRowLoop:
    mov r3, r1
    loadn r4, #4                    ; colunas
drawColLoop:
    loadi r5, r0
    store numVal, r5
    store numPos, r3
    call drawNumber                 ; preserva r0..r5
    inc r0
    loadn r5, #6
    add r3, r3, r5
    dec r4
    jnz drawColLoop
    loadn r5, #240
    add r1, r1, r5
    dec r2
    jnz drawRowLoop

    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

;==============================================================
; DESENHO DO FUNDO E DO TÍTULO
;==============================================================
drawTilesBG:
    loadn r1, #8
    store y, r1

    loadn r1, #17
    store x, r1
    call draw_any_box

    loadn r1, #29
    store x, r1
    call draw_any_box

    loadn r1, #41
    store x, r1
    call draw_any_box

    loadn r1, #53
    store x, r1
    call draw_any_box

    loadn r1, #20
    store y, r1

    loadn r1, #17
    store x, r1
    call draw_any_box

    loadn r1, #29
    store x, r1
    call draw_any_box

    loadn r1, #41
    store x, r1
    call draw_any_box

    loadn r1, #53
    store x, r1
    call draw_any_box

    loadn r1, #32
    store y, r1

    loadn r1, #17
    store x, r1
    call draw_any_box

    loadn r1, #29
    store x, r1
    call draw_any_box

    loadn r1, #41
    store x, r1
    call draw_any_box

    loadn r1, #53
    store x, r1
    call draw_any_box

    loadn r1, #44
    store y, r1

    loadn r1, #17
    store x, r1
    call draw_any_box

    loadn r1, #29
    store x, r1
    call draw_any_box

    loadn r1, #41
    store x, r1
    call draw_any_box

    loadn r1, #53
    store x, r1
    call draw_any_box
    rts

printTitle:
    ; imprime '2048' de forma grande na tela
    ;0110111010101110 - 28334
    ;0010101010101010 - 10922
    ;0100101011101010 - 19178
    ;0110111000101110 - 28206

    loadn r4, #2
    loadn r3, #28334
    loadn r2, #12
    loadn r0, #16

    titleLoop1:
        mod r1, r3, r4
        shiftr0 r3, #1
        shiftl0 r1, #1
        add r6, r2, r0
        outchar r1, r6
        dec r0
        jnz titleLoop1

    loadn r3, #10922
    loadn r2, #52
    loadn r0, #16

    titleLoop2:
        mod r1, r3, r4
        shiftr0 r3, #1
        shiftl0 r1, #1
        add r6, r2, r0
        outchar r1, r6
        dec r0
        jnz titleLoop2

    loadn r3, #19178
    loadn r2, #92
    loadn r0, #16

    titleLoop3:
        mod r1, r3, r4
        shiftr0 r3, #1
        shiftl0 r1, #1
        add r6, r2, r0
        outchar r1, r6
        dec r0
        jnz titleLoop3

    loadn r3, #28206
    loadn r2, #132
    loadn r0, #16

    titleLoop4:
        mod r1, r3, r4
        shiftr0 r3, #1
        shiftl0 r1, #1
        add r6, r2, r0
        outchar r1, r6
        dec r0
        jnz titleLoop4

    loadn r1, #1
    loadn r6, #66
    outchar r1, r6
    loadn r1, #3
    loadn r6, #106
    outchar r1, r6

    rts

draw_any_box:
    ; desenha uma caixa de tamanho e posição arbitrário
    ; os parametros sao as variaveis, x, y, w, h
    ; o tamanho é em caracteres variando de 1:20
    ; a posição usa halfstep, sendo o limite x[0:80] e y[0:60]

    loadn r1, #'a'
    loadn r6, #0

    ; FLAGS PARA DESENHO
    load r5, y
    loadn r4, #10
    loadn r3, #2
    mod r3, r5, r3
    mul r4, r3, r4
    add r1, r1, r4 ; add flag vertical no char

    load r5, x
    loadn r4, #2
    loadn r3, #2
    mod r3, r5, r3
    mul r4, r3, r4
    add r1, r1, r4 ; add flag horizontal no char

    ; CALCULO PARA POSICAO
    load r5, y
    shiftr0 r5, #1
    loadn r4, #40
    mul r6, r5, r4
    load r5, x
    shiftr0 r5, #1
    add r6, r6, r5

    load r0, c
    shiftl0 r0, #9
    add r1, r1, r0
    outchar r1, r6 ; desenha o top left do quadrado

    loadn r1, #'d'
    load r5, w
    loadn r3, #2

    dec r5
    dec r5

    ; add flag vertical
    load r4, y
    loadn r3, #2
    mod r4, r4, r3
    loadn r3, #10
    mul r4, r4, r3
    add r1, r1, r4

    load r0, c
    shiftl0 r0, #9
    add r1, r1, r0

    loadn r3, #2
    load r4, x
    mod r4, r4, r3 ; pega flag half horiz
    add r5, r5, r4 ; se flag add 1 char
    jz dab_tld_skip

    ;; INICIO desenha linha superior

    dab_top_line_draw:
        inc r6
        dec r5
        outchar r1, r6
        jnz dab_top_line_draw

    dab_tld_skip:

    inc r1; pega o top-right default
    inc r6

    load r5, x
    loadn r2, #2
    mod r5, r5, r2; pega flag x dnv
    loadn r2, #0

    cmp r2, r5 ; se mod == 0 nao tem flag horizontal dai tem q tirar o offset
    jne dab_draw_tr_skip ; mod != 0 pula essa etapa
        dec r1
        dec r1
        dec r1
    dab_draw_tr_skip:

    outchar r1, r6
    ;; FINAL desenha linha superior

    ;; INICIO linha esquerda

    ;primeiro pega o char correto
    loadn r1, #'p'

    load r0, c
    shiftl0 r0, #9
    add r1, r1, r0

    load r6, x
    loadn r5, #2
    mod r6, r6, r5
    shiftl0 r6, #1
    add r1, r1, r6

    ; pega a altura correta
    load r4, h
    dec r4
    dec r4

    ; se tiver flag de offset y add 1 na altura
    load r6, y
    loadn r5, #2
    mod r6, r6, r5
    add r4, r4, r6
    mov r2, r4 ; copia pra usar do outro lado

    ;calcula a posição de inicio
    load r6, y
    shiftr0 r6, #1
    loadn r5, #40
    mul r6, r6, r5
    load r5, x
    shiftr0 r5, #1
    add r6, r6, r5

    loadn r5, #40 ; tam da linha
    add r6, r6, r5; pula o topleft
    mov r0, r6
    loadn r3, #0

    dab_draw_left_line:
        outchar r1, r6
        add r6, r6, r5; desce a linha
        dec r4

        cmp r4, r3
        jgr dab_draw_left_line

    mov r6, r0; pega devolta a posição

    load r5, w
    dec r5
    add r6, r6, r5 ; pega a posicao da direita
    inc r1

    load r5, x
    loadn r4, #2
    mod r5, r5, r4
    add r1, r1, r5; add char offset
    add r6, r6, r5; add pos offset

    loadn r5, #40 ; tam da linha
    mov r4, r2; pega a altura calculada

    dab_draw_right_line:
        outchar r1, r6
        add r6, r6, r5; desce a linha
        dec r4

        cmp r4, r3
        jgr dab_draw_right_line

    ;; FINAL linha verticais
    loadn r1, #'f'; char padrao de bottom left

    load r0, c
    shiftl0 r0, #9
    add r1, r1, r0

    ; pega o char correto do bottom left
    load r5, y
    loadn r4, #2
    mod r5,r5,r4 ; pega flag
    loadn r4, #15
    mul r5,r5,r4 ; pega offset y
    add r1, r1, r5

    load r5, x
    loadn r4, #2
    mod r5,r5,r4 ; pega flag
    loadn r4, #2
    mul r5,r5,r4 ; pega offset x

    add r1, r1, r5

    ; pega a posição certa
    load r6, y
    loadn r5, #2
    mod r5, r6, r5
    shiftr0 r6, #1
    add r6, r6, r5 ;; add o y offset
    load r4, h
    dec r4
    add r6, r6, r4

    loadn r3, #15
    mul r5, r5, r3
    loadn r1, #'f' ;; seta o char correto
    add r1, r1, r5

    load r0, c
    shiftl0 r0, #9
    add r1, r1, r0

    load r5, x
    loadn r4, #2
    mod r5, r5, r4
    shiftl0 r5, #1 ; *2 pra offset correto
    add r1, r1, r5

    loadn r5, #40
    mul r6, r6, r5
    load r5, x
    shiftr0 r5, #1
    add r6, r6, r5

    ; bottom-left char
    outchar r1, r6
    inc r6

    loadn r1, #'i' ;; seta o char correto
    load r0, c
    shiftl0 r0, #9
    add r1, r1, r0

    load r5, y
    loadn r4, #2
    mod r5, r5, r4
    loadn r4, #15
    mul r5, r5, r4
    add r1, r1, r5

    load r5, w
    dec r5
    dec r5

    ;; flag horizontal p ajustar qtd de char
    load r4, x
    loadn r3, #2
    mod r4, r4, r3 ; pega flag half horiz
    add r5, r5, r4 ; se flag add 1 char
    jz dab_bld_skip

    dab_draw_bottom_line:
        outchar r1, r6
        inc r6
        dec r5
        jnz dab_draw_bottom_line
    dab_bld_skip:

    dec r1
    dec r1

    load r5, x
    loadn r4, #2
    mod r5, r5, r4
    loadn r4, #3
    mul r5, r5, r4

    add r1, r1, r5

    outchar r1, r6

    ;; FINAL linha inferior
    rts