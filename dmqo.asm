;xywh dos parametros da func de desenhar caixa
x : var #1  
y : var #1  
w : var #1
h : var #1
c : var #1

boardTable : var #16; matriz do tabuleiro
VetorLinha : var #4

; isso vai guardar oq vai imprimir na tela em cada bloco
numPos : var #1
numVal : var #1 

btnPress : var #1

clearY : var #1


RandIdx:   var #1
RandVal:   var #1          ; guarda o último número sorteado (0 a 15)

RandTable: var #16
static RandTable + #0,  #7
static RandTable + #1,  #14
static RandTable + #2,  #2
static RandTable + #3,  #11
static RandTable + #4,  #0
static RandTable + #5,  #9
static RandTable + #6,  #5
static RandTable + #7,  #15
static RandTable + #8,  #3
static RandTable + #9,  #12
static RandTable + #10, #6
static RandTable + #11, #1
static RandTable + #12, #13
static RandTable + #13, #4
static RandTable + #14, #10
static RandTable + #15, #8

main:
    ;seta o tamanho padrao dos quadrados
    call initValues
    call printTitle
    call drawTilesBG
    jmp loop

loop:

    call drawTilesBG

    call clearTileValues
    call drawTileValues
    call processInput

    call processLogic 


    jmp loop

initValues:
    ; salva valores padrao do quadrado
    loadn r1, #5
    store w, r1 
    store h, r1 
    loadn r1, #3
    store c, r1 

    call spawnTile
    call spawnTile
    
    rts

; ====================================================================
; sampleRandom: Pega o próximo número da RandTable e salva em RandVal
; ====================================================================
sampleRandom:
    push r0
    push r1
    push r2

    load r0, RandIdx        ; r0 = índice atual (0 a 15)
    loadn r1, #RandTable
    add r1, r1, r0          ; r1 = endereço de RandTable[RandIdx]
    loadi r2, r1            ; r2 = valor sorteado
    store RandVal, r2       ; salva em RandVal

    ; avança o índice (circular: 0..15)
    inc r0
    loadn r1, #16
    cmp r0, r1
    jne sampleRandomSave
    loadn r0, #0            ; se chegou em 16, volta para 0

sampleRandomSave:
    store RandIdx, r0

    pop r2
    pop r1
    pop r0
    rts


; ====================================================================
; spawnTile: Coloca o valor 2 em uma casa vazia (0) do boardTable
; ====================================================================
spawnTile:
    push r0
    push r1
    push r2
    push r3
    push r4

    loadn r3, #0            ; contador de tentativas
    loadn r4, #16           ; máximo de 16 tentativas

spawnLoop:
    cmp r3, r4
    jeq spawnFim            ; tabuleiro cheio: sai sem travar

    call sampleRandom
    load r0, RandVal        ; r0 = posição sorteada (0..15)
    loadn r1, #boardTable
    add r1, r1, r0          ; r1 = endereço de boardTable[RandVal]
    loadi r2, r1            ; r2 = valor atual naquela casa

    loadn r0, #0
    cmp r2, r0              ; a casa está vazia?
    jeq spawnColoca

    inc r3
    jmp spawnLoop

spawnColoca:
    loadn r2, #2
    storei r1, r2           ; boardTable[RandVal] = 2

spawnFim:
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

MergeLinha:
    push r0
    push r1
    push r2
    push r3
    push r4
    push r5
    push r6
    push r7

    ; Passo 1: Compacta para tirar zeros no meio
    call CompactaLinha

    ; Passo 2: Junta pares adjacentes iguais (i = 0, 1, 2)
    loadn r0, #VetorLinha   ; Base do vetor
    loadn r1, #0            ; Indice i = 0
    loadn r2, #3            ; Limite do loop (compara ate i=2 com i+1=3)
    loadn r5, #0            ; Constante 0

MergeLoop:
    cmp r1, r2
    jeq MergeFimLoop

    add r6, r0, r1          ; r6 = endereco de VetorLinha[i]
    loadi r3, r6            ; r3 = VetorLinha[i]

    cmp r3, r5              ; Se VetorLinha[i] == 0, pula
    jeq MergeProx

    mov r7, r6
    inc r7                  ; r7 = endereco de VetorLinha[i+1]
    loadi r4, r7            ; r4 = VetorLinha[i+1]

    cmp r3, r4              ; Se VetorLinha[i] != VetorLinha[i+1], pula
    jne MergeProx

    ; Sao iguais e diferentes de 0: soma e zera o proximo
    add r3, r3, r4          ; r3 = r3 * 2
    storei r6, r3           ; VetorLinha[i] = soma
    storei r7, r5           ; VetorLinha[i+1] = 0

MergeProx:
    inc r1
    jmp MergeLoop

MergeFimLoop:
    ; Passo 3: Compacta novamente para empurrar os novos zeros para o fim
    call CompactaLinha

    pop r7
    pop r6
    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; ====================================================================
; CompactaLinha: Empurra valores != 0 para a esquerda em VetorLinha
; ====================================================================
CompactaLinha:
    push r0
    push r1
    push r2
    push r3
    push r4
    push r5
    push r6

    loadn r0, #VetorLinha   ; Base do vetor
    loadn r1, #0            ; Indice de leitura (i)
    loadn r2, #0            ; Indice de escrita (pos)
    loadn r4, #0            ; Constante 0
    loadn r5, #4            ; Tamanho do vetor

CompactaLoop:
    cmp r1, r5
    jeq CompactaZeraResto

    add r6, r0, r1          ; Endereco de VetorLinha[i]
    loadi r3, r6            ; r3 = VetorLinha[i]

    cmp r3, r4              ; Se for 0, ignora
    jeq CompactaProx

    add r6, r0, r2          ; Endereco de VetorLinha[pos]
    storei r6, r3           ; VetorLinha[pos] = r3
    inc r2                  ; pos++

CompactaProx:
    inc r1                  ; i++
    jmp CompactaLoop

CompactaZeraResto:
    cmp r2, r5              ; Enquanto pos < 4, preenche com 0
    jeq CompactaFim

    add r6, r0, r2
    storei r6, r4           ; VetorLinha[pos] = 0
    inc r2
    jmp CompactaZeraResto

CompactaFim:
    pop r6
    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; ====================================================================
; processLogic: Lê btnPress e executa o movimento nas 4 direções
; ====================================================================
processLogicMoved:
    loadn r0, #0
    store btnPress, r0 ; reseta o botao
    call spawnTile
    jmp processLogicEnd

processLogic:
    push r7
    push r6
    push r5
    push r4
    push r3
    push r2
    push r1
    push r0

    load r0, btnPress

    loadn r1, #'a'
    cmp r0, r1
    jeq processLogicLeft

    loadn r1, #'d'
    cmp r0, r1
    jeq processLogicRight

    loadn r1, #'w'
    cmp r0, r1
    jeq processLogicUp

    loadn r1, #'s'
    cmp r0, r1
    jeq processLogicDown

    jmp processLogicEnd

; ====================================================================
; ESQUERDA ('a'): lê cada linha da esquerda para a direita (0 -> 3)
; ====================================================================
processLogicLeft:
    loadn r0, #boardTable   ; começa em boardTable[0]
    loadn r1, #VetorLinha
    loadn r3, #4            ; offset para próxima linha
    loadn r4, #0            ; contador de linhas
    loadn r5, #4            ; total de linhas

LeftLoop:
    cmp r4, r5
    jeq processLogicMoved

    ; vetor recebe linha (índices 0, 1, 2, 3)
    loadi r2, r0
    storei r1, r2
    inc r0
    inc r1
    loadi r2, r0
    storei r1, r2
    inc r0
    inc r1
    loadi r2, r0
    storei r1, r2
    inc r0
    inc r1
    loadi r2, r0
    storei r1, r2

    call MergeLinha

    ; devolve para a linha (índices 3, 2, 1, 0)
    loadi r2, r1
    storei r0, r2
    dec r0
    dec r1
    loadi r2, r1
    storei r0, r2
    dec r0
    dec r1
    loadi r2, r1
    storei r0, r2
    dec r0
    dec r1
    loadi r2, r1
    storei r0, r2

    add r0, r0, r3          ; avança para o início da próxima linha (4, 8, 12)
    inc r4
    jmp LeftLoop

; ====================================================================
; DIREITA ('d'): lê cada linha da direita para a esquerda (3 -> 0)
; ====================================================================
processLogicRight:
    loadn r0, #boardTable
    loadn r2, #3
    add r0, r0, r2          ; começa em boardTable[3]
    loadn r1, #VetorLinha
    loadn r3, #4            ; offset para próxima linha
    loadn r4, #0            ; contador de linhas
    loadn r5, #4            ; total de linhas

RightLoop:
    cmp r4, r5
    jeq processLogicMoved

    ; vetor recebe linha invertida (índices 3, 2, 1, 0)
    loadi r2, r0
    storei r1, r2
    dec r0
    inc r1
    loadi r2, r0
    storei r1, r2
    dec r0
    inc r1
    loadi r2, r0
    storei r1, r2
    dec r0
    inc r1
    loadi r2, r0
    storei r1, r2

    call MergeLinha

    ; devolve para a linha (índices 0, 1, 2, 3)
    loadi r2, r1
    storei r0, r2
    inc r0
    dec r1
    loadi r2, r1
    storei r0, r2
    inc r0
    dec r1
    loadi r2, r1
    storei r0, r2
    inc r0
    dec r1
    loadi r2, r1
    storei r0, r2

    add r0, r0, r3          ; avança para o fim da próxima linha (7, 11, 15)
    inc r4
    jmp RightLoop

; ====================================================================
; CIMA ('w'): lê cada coluna de cima para baixo (0 -> 4 -> 8 -> 12)
; ====================================================================
processLogicUp:
    loadn r0, #boardTable   ; começa em boardTable[0]
    loadn r1, #VetorLinha
    loadn r3, #4            ; passo vertical (+4)
    loadn r4, #0            ; contador de colunas
    loadn r5, #4            ; total de colunas

UpLoop:
    cmp r4, r5
    jeq processLogicMoved

    ; vetor recebe coluna (topo -> base)
    loadi r2, r0
    storei r1, r2
    add r0, r0, r3
    inc r1
    loadi r2, r0
    storei r1, r2
    add r0, r0, r3
    inc r1
    loadi r2, r0
    storei r1, r2
    add r0, r0, r3
    inc r1
    loadi r2, r0
    storei r1, r2

    call MergeLinha

    ; devolve para a coluna (base -> topo)
    loadi r2, r1
    storei r0, r2
    sub r0, r0, r3
    dec r1
    loadi r2, r1
    storei r0, r2
    sub r0, r0, r3
    dec r1
    loadi r2, r1
    storei r0, r2
    sub r0, r0, r3
    dec r1
    loadi r2, r1
    storei r0, r2

    inc r0                  ; avança para o topo da próxima coluna (1, 2, 3)
    inc r4
    jmp UpLoop

; ====================================================================
; BAIXO ('s'): lê cada coluna de baixo para cima (12 -> 8 -> 4 -> 0)
; ====================================================================
processLogicDown:
    loadn r0, #boardTable
    loadn r2, #12
    add r0, r0, r2          ; começa em boardTable[12]
    loadn r1, #VetorLinha
    loadn r3, #4            ; passo vertical (-4)
    loadn r4, #0            ; contador de colunas
    loadn r5, #4            ; total de colunas

DownLoop:
    cmp r4, r5
    jeq processLogicMoved

    ; vetor recebe coluna invertida (base -> topo)
    loadi r2, r0
    storei r1, r2
    sub r0, r0, r3
    inc r1
    loadi r2, r0
    storei r1, r2
    sub r0, r0, r3
    inc r1
    loadi r2, r0
    storei r1, r2
    sub r0, r0, r3
    inc r1
    loadi r2, r0
    storei r1, r2

    call MergeLinha

    ; devolve para a coluna (topo -> base)
    loadi r2, r1
    storei r0, r2
    add r0, r0, r3
    dec r1
    loadi r2, r1
    storei r0, r2
    add r0, r0, r3
    dec r1
    loadi r2, r1
    storei r0, r2
    add r0, r0, r3
    dec r1
    loadi r2, r1
    storei r0, r2

    inc r0                  ; avança para a base da próxima coluna (13, 14, 15)
    inc r4
    jmp DownLoop

; ====================================================================
; Fim da processLogic: restaura registradores e retorna
; ====================================================================


processLogicEnd:
    pop r0
    pop r1
    pop r2
    pop r3
    pop r4
    pop r5
    pop r6
    pop r7
    rts
; ====================================================================
; clearTileValues: Apaga os números antigos (4 dígitos) das 16 casas
; ====================================================================
clearTileValues:
    push r0
    push r1
    push r2
    push r3
    push r4
    push r5
    push r6
    push r7

    loadn r3, #252          ; pos inicial da linha 1 (igual ao drawTileValues)
    loadn r4, #6            ; distância horizontal entre blocos
    loadn r5, #216          ; 240 (pulo de linha) - 24 (4 * 6 avançados)
    loadn r6, #' '          ; caractere espaço para apagar
    loadn r7, #4            ; limite de 4 linhas / 4 colunas
    loadn r0, #0            ; contador de linhas

clearLoopLinhas:
    cmp r0, r7
    jeq clearFim

    loadn r1, #0            ; contador de colunas

clearLoopColunas:
    cmp r1, r7
    jeq clearProxLinha

    ; apaga 4 caracteres a partir da posição r3 (cobre até 2048)
    mov r2, r3
    outchar r6, r2
    dec r2
    outchar r6, r2
    dec r2
    outchar r6, r2
    dec r2
    outchar r6, r2

    add r3, r3, r4          ; próxima coluna na tela (+6)
    inc r1
    jmp clearLoopColunas

clearProxLinha:
    add r3, r3, r5          ; vai para o início da próxima linha (492, 732, 972)
    inc r0
    jmp clearLoopLinhas

clearFim:
    pop r7
    pop r6
    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

processInput:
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

    rts; return antes de salva a input

    endProcessInput:
    store btnPress, r0

    rts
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

    ;; (x%10) /10 -> pega o ultimo digito e da um shift 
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
    push r6
    push r7

    loadn r6, #boardTable   ; ponteiro para boardTable[0]
    loadn r3, #252          ; pos inicial da linha 1
    loadn r4, #6            ; distancia horizontal entre blocos
    loadn r5, #216          ; 240 (pulo de linha) - 24 (4 * 6 avancados na linha)
    loadn r7, #4            ; limite de 4 linhas / 4 colunas
    loadn r0, #0            ; contador de linhas

drawLoopLinhas:
    cmp r0, r7
    jeq drawFim

    loadn r1, #0            ; contador de colunas

drawLoopColunas:
    cmp r1, r7
    jeq drawProxLinha

    loadi r2, r6
    store numVal, r2
    store numPos, r3
    call drawNumber

    add r3, r3, r4          ; proxima coluna na tela (+6)
    inc r6                  ; proximo elemento de boardTable (+1)
    inc r1
    jmp drawLoopColunas

drawProxLinha:
    add r3, r3, r5          ; vai para o inicio da proxima linha na tela (492, 732, 972)
    inc r0
    jmp drawLoopLinhas

drawFim:
    pop r7
    pop r6
    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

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
    ;TODO: fazer bitmask pra imprimir
    ;-cada coisa 16 bit
    ;-o miolo do 8 é ignorado no bitmask

    ;0110111010101110 - 28334
    ;0010101010101010 - 10922
    ;0100101011101010 - 19178
    ;0110111000101110 - 28206

    ; imprime '2048' de forma grande na tela
    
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
    ; desenha uma caixa de tamanho e posição arbitrario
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

    ;; INICIO das quinas inferiores
    rts
