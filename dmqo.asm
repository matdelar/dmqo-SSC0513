;xywh dos parametros da func de desenhar caixa
x : var #1  
y : var #1  
w : var #1
h : var #1
c : var #1


boardTable : var #16; matriz do tabuleiro
undoTable : var #16; matriz de ctrl + z
animTable : var #16; matriz para fazer animação

moveStack : var #4 ; vetor para carregar uma linha/coluna de movimento
moveEnd : var #4 ; vet que salva a posição final do movimento de uma linha
moveAnim : var #4 ; vet que guarda a animação calcula 
movescore : var #1 ; var para guarda o score de uma linha 
merged : var #1; flag de logica
idxEnd : var #1; var de logica
idxStk : var #1 ; variavel p pilha

; isso vai guardar oq vai imprimir na tela em cada bloco
numPos : var #1
numVal : var #1 

btnPress : var #1

clearY : var #1
; const para movimento na matriz, +4, -4, -1, 1
DIR_UP : var#1
DIR_DOWN : var#1
DIR_LEFT : var#1
DIR_RIGHT : var#1

KEY_UP : var#1
KEY_DOWN : var#1
KEY_LEFT : var#1
KEY_RIGHT : var#1


cur_dir : var #1 ; variavel p carregar o movimento

main:
    ;seta o tamanho padrao dos quadrados
    call initValues
    call printTitle
    call drawTilesBG
    jmp loop

initValues:
    ; salva valores padrao do quadrado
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
    dec r1; r1 = -4
    store DIR_UP, r1 


    loadn r1, #'a'
    store KEY_LEFT, r1
    loadn r1, #'d'
    store KEY_RIGHT, r1
    loadn r1, #'w'
    store KEY_UP, r1
    loadn r1, #'s'
    store KEY_DOWN, r1

    ; r0 = &vet[0]
    loadn r0, #boardTable
    loadn r1, #2

    storei r0, r1
    inc r0
    inc r0
    
    ; seta valor default, fazer rng dps
    storei r0, r1

    loadn r1, #2
    
    rts

loop:
    call clearline

    call drawTileValues
    call processInput

    call processLogic 
    call setAnimation


    ;; TODO: fazer printMenu
    load r0, btnPress
    loadn r1, #'0'
    outchar r0, r1
    ; offset para pegar a letra maiuscula
    ;loadn r1, #32
    ;sub r0, r0, r1

    jmp loop

clearline:

    loadn r0, #6;; y linha

    loadn r1, #40
    loadn r2, #0

    mul r0, r0, r1


    clearlineLoop:
        add r3, r1, r0
        dec r1

        outchar r2, r3
        jnz clearlineLoop


rts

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
    ; idxStk++ e teste de saída (no topo)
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

    ; X = (atual ^ fim[idxEnd]) | merged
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

processLogic:
    load r0, btnPress
    load r1, KEY_LEFT       ; ou: loadn r1, #KEY_LEFT, se for constante
    cmp r0, r1
    jne processLogicEnd     ; por enquanto, só trata a esquerda

processLogicLeft:
    loadn r0, #99
    loadn r1, #boardTable
    storei r1, r0           ; boardTable[0] = 99
    ; ... resto
    ; ---- tabuleiro (linha 0) -> moveStack ----
    loadn r0, #moveStack
    loadn r1, #boardTable

    loadi r2, r1
    storei r0, r2
    inc r1
    inc r0
    loadi r2, r1
    storei r0, r2
    inc r1
    inc r0
    loadi r2, r1
    storei r0, r2
    inc r1
    inc r0
    loadi r2, r1
    storei r0, r2

    call processRow

    ; ---- moveEnd[1..4] -> tabuleiro (linha 0) ----
    loadn r0, #moveEnd
    inc r0                  ; pula o sentinela
    loadn r1, #boardTable

    loadi r2, r0            ; lê de moveEnd
    storei r1, r2           ; grava no tabuleiro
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

processLogicEnd:
    rts
setAnimation:
    ;funcao para setar os valores para executar a animacao
    ;todos os valores são salvos em animParam de forma que:
    ;64 ints, sendo 4 para cada peça
    ;valor, inicio, fim, e offsetRestante(quanto tem que animar ainda)
    ;i/16 = indice da peça 0 top-left e 15 bottom-right
    ;i/16 + i%4 = peça+offset de valores
    ;
    load r0, btnPress
    loadn r1, #'a'
    cmp r0, r1
    jeq setAnimationLeft
    jmp setAnimation_end



    setAnimationLeft:
        
        ;linha 1:
        loadn r7, #boardTable ;; vet
        inc r7
        inc r7
        inc r7
        loadi r6, r7
        push r6
        dec r7
        loadi r6, r7
        push r6
        dec r7
        loadi r6, r7
        push r6
        dec r7
        loadi r6, r7
        push r6
    
        ; coloca os valores na pilha na ordem invertida 
        loadn r6, #0; indice para colocar
        loadn r0, #5; elementos popados

        pop_left_zero_loop_1:
            dec r0
            jz setAnimation_end
            pop r5
            jz pop_left_zero_loop_1
        
        storei r7, r5   

        


        ; 0 1 1 4
        ; pilha: 0411
        ; 1 0 0 1
        ; 2 2 0 0 


        setAnimation_end:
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
    loadn r7, #3    
    loadn r6, #boardTable ; vet[0]
    loadn r5, #4 ; array offset
    loadn r4, #6 ; block offset
    loadn r3, #252 ; pos inicial
    

    loadi r2, r6
    store numVal, r2
    store numPos, r3
    call drawNumber; pos 0

    add r3, r3, r4; changes to next pos
    inc r6

    loadi r2, r6
    store numVal, r2
    store numPos, r3
    call drawNumber; pos 1

    add r3, r3, r4; changes to next pos
    inc r6
    
    loadi r2, r6
    store numVal, r2
    store numPos, r3
    call drawNumber; pos 2

    add r3, r3, r4; changes to next pos
    inc r6
    
    loadi r2, r6
    store numVal, r2
    store numPos, r3
    call drawNumber; pos 3

    ;; linha 2
    ; loadn r3, #492
; 
    ; add r6, r6, r5; changes to next number
    ; loadi r2, r6
    ; store numVal, r2
    ; store numPos, r3
    ; call drawNumber; pos 0
; 
    ; add r3, r3, r4; changes to next pos
    ; add r6, r6, r5; changes to next number
; 
    ; loadi r2, r6
    ; store numVal, r2
    ; store numPos, r3
    ; call drawNumber; pos 1
; 
    ; add r3, r3, r4; changes to next pos
    ; add r6, r6, r5; changes to next number
; 
    ; loadi r2, r6
    ; store numVal, r2
    ; store numPos, r3
    ; call drawNumber; pos 2
; 
    ; add r3, r3, r4; changes to next pos
    ; add r6, r6, r5; changes to next number
; 
    ; loadi r2, r6
    ; store numVal, r2
    ; store numPos, r3
    ; call drawNumber; pos 3


   ; ;; linha 3
   ; loadn r3, #732
   ; add r6, r6, r5; changes to next number
;
   ; loadi r2, r6
   ; store numVal, r2
   ; store numPos, r3
   ; call drawNumber; pos 0
;
   ; add r3, r3, r4; changes to next pos
   ; add r6, r6, r5; changes to next number
;
   ; loadi r2, r6
   ; store numVal, r2
   ; store numPos, r3
   ; call drawNumber; pos 1
;
   ; add r3, r3, r4; changes to next pos
   ; add r6, r6, r5; changes to next number
;
   ; loadi r2, r6
   ; store numVal, r2
   ; store numPos, r3
   ; call drawNumber; pos 2
;
   ; add r3, r3, r4; changes to next pos
   ; add r6, r6, r5; changes to next number
;
   ; loadi r2, r6
   ; store numVal, r2
   ; store numPos, r3
   ; call drawNumber; pos 3
;
;
   ; ;; linha 4
   ; loadn r3, #972
   ; add r6, r6, r5; changes to next number

  ;  loadi r2, r6
  ;  store numVal, r2
  ;  store numPos, r3
  ;  call drawNumber; pos 0
;
  ;  add r3, r3, r4; changes to next pos
  ;  add r6, r6, r5; changes to next number
;
  ;  loadi r2, r6
  ;  store numVal, r2
  ;  store numPos, r3
  ;  call drawNumber; pos 1
;
  ;  add r3, r3, r4; changes to next pos
  ;  add r6, r6, r5; changes to next number
;
  ;  loadi r2, r6
  ;  store numVal, r2
  ;  store numPos, r3
  ;  call drawNumber; pos 2
;
  ;  add r3, r3, r4; changes to next pos
  ;  add r6, r6, r5; changes to next number
;
  ;  loadi r2, r6
  ;  store numVal, r2
  ;  store numPos, r3
  ;  call drawNumber; pos 3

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
