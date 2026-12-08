; ==============================================================================
; BLACKJACK RPG - 5 CHEFES (Arquitetura ICMC / ARCHMB - 16 bits)
; ==============================================================================
; Resolucao de Video : 40 colunas x 30 linhas (1200 posicoes: 0 a 1199)
; Formula de Tela    : pos = (linha * 40) + coluna
; Cores Utilizadas   : 0 = Branco | 2048 = Cinza | 2304 = Vermelho
;                      2560 = Lima | 2816 = Amarelo | 3584 = Aqua
;
; Regras Gerais:
; - Campanha sequencial contra 5 chefes, cada um com mecanica propria.
; - Vitoria na mao: causa (2 x aposta) de dano; Blackjack Natural (21 nas
;   2 cartas iniciais) causa (3 x aposta) de dano + bonus de 20 fichas.
; - Derrota na mao: desconta (1 x aposta) das fichas do jogador.
; - Empate: fichas devolvidas.
; ==============================================================================

jmp main

; ==============================================================================
; PARTE 1: VARIAVEIS GLOBAIS, VETORES E STRINGS DE INTERFACE
; ==============================================================================

; --- Constantes de Estagio ---
; 1 = CAPANGA | 2 = O GANANCIOSO | 3 = O INTIMIDADOR
; 4 = O MENTIROSO | 5 = CHEFE DA MAFIA

; --- Estado da Campanha e Economia ---
estagio:        var #1      ; Estagio atual (1..5; >5 indica campanha zerada)
fichas:         var #1      ; Saldo atual de fichas do jogador (inicia com 150)
aposta:         var #1      ; Valor apostado na mao atual
hp_chefe:       var #1      ; Pontos de vida restantes do chefe atual
dobrado:        var #1      ; Flag: 1 se usou Double Down na mao, 0 caso contrario

; --- Flags de Combate e Habilidades Especiais ---
bj_natural:     var #1      ; Flag: 1 se fez 21 logo nas 2 cartas iniciais
cargas_espiar:  var #1      ; Cargas disponiveis da habilidade [E] Espiar
cargas_trocar:  var #1      ; Cargas disponiveis da habilidade [T] Trocar
espiar_ativo:   var #1      ; Flag: 1 se a 2a carta do dealer foi revelada
estouro_deal: var #1      ; Limite de pontos (21 padrao; 24 no Ganancioso)

; --- Mao do Jogador (capacidade maxima de 12 cartas) ---
mao_jog:        var #12     ; Vetor com os ranks (1..13) das cartas do jogador
qtd_jog:        var #1      ; Quantidade atual de cartas na mao do jogador
pontos_jog:     var #1      ; Soma atual de pontos do jogador (Ases ja ajustados)
as_jog:         var #1      ; Quantidade de Ases ainda valendo 11 pontos

; --- Mao do Dealer / Chefe (capacidade maxima de 12 cartas) ---
mao_deal:       var #12     ; Vetor com os ranks (1..13) das cartas do dealer
qtd_deal:       var #1      ; Quantidade atual de cartas na mao do dealer
pontos_deal:    var #1      ; Soma atual de pontos do dealer (Ases ja ajustados)
as_deal:        var #1      ; Quantidade de Ases do dealer ainda valendo 11

; --- Auxiliares de Sistema, Renderizacao e Gerador Aleatorio (PRNG) ---
seed:           var #1      ; Semente do gerador congruencial linear (LCG)
letra:          var #1      ; Ultimo codigo ASCII lido do teclado
cursor_pos:     var #1      ; Posicao base na tela para desenho das cartas
cor_atual:      var #1      ; Mascara de cor ativa na renderizacao das cartas
tmp_mao_ptr:    var #1      ; Ponteiro temporario para mao_jog ou mao_deal
tmp_qtd:        var #1      ; Quantidade de cartas da mao sendo desenhada
tmp_ocultar:    var #1      ; Flag: 1 oculta a 2a carta (indice 1) da mao
tmp_linha:      var #1      ; Linha atual (0..5) da carta ASCII sendo impressa
tmp_idx:        var #1      ; Indice da carta atual dentro do vetor da mao
tmp_rank:       var #1      ; Rank (1..13) da carta atual sendo desenhada
tmp_inicio:     var #1      ; Indice inicial de exibicao (max 5 cartas visiveis)

; --- Nomes dos 5 Chefes ---
strChefe1:      string "CAPANGA"
strChefe2:      string "O GANANCIOSO"
strChefe3:      string "O INTIMIDADOR"
strChefe4:      string "O MENTIROSO"
strChefe5:      string "CHEFE DA MAFIA"

; --- Separadores e Textos do Cabecalho da Mesa ---
strSepDuplo:    string "========================================"
strSepSimples:  string "----------------------------------------"
strEstagio:     string "ESTAGIO "
strDoisPontos:  string ": "
strHpChefe:     string "HP CHEFE: "
strFichas:      string "FICHAS: "
strPipeAposta:  string " | APOSTA: "
strApostaAtual: string "APOSTA ATUAL: "
strDobrada:     string " [2X]"
strDealer:      string "DEALER (Pontos: "
strMaisOculta:  string " + ?)"
strFechaPar:    string ")"
strJogador:     string "JOGADOR (Pontos: "
strBarraLim:    string " / Lim: "
strSemCartas:   string "(sem cartas)"

; --- Moldes das Cartas ASCII (8 colunas x 6 linhas por carta) ---
strCardTopo:    string ".------."
strCardBase:    string "`------'"
strCardOculta1: string "| .--. |"
strCardOculta2: string "| :??: |"
strCardOculta4: string "| '--' |"
strCardMeio2:   string "| :/\\: |"
strCardMeio3:   string "| :\\/: |"
strCard10Top:   string "|10.--.|"
strCard10Bot:   string "|'--'10|"

; --- Textos do Menu de Apostas ---
strApTitulo:    string "--- DEFINA SUA APOSTA ---"
strApOpcoes1:   string "[1] +25   [2] +50   [3] ALL-IN"
strApOpcoes2:   string "[R] Resetar         [C] Confirmar"

; --- Textos de Comandos e Feedback das Habilidades ---
strHab1:        string "[E] Espiar ("
strHab2:        string ")  [T] Trocar ("
strAcoesBase:   string "[H] Hit  [S] Stand"
strAcaoDouble:  string "  [D] Double"
strMsgSemEsp:   string "Sem cargas de ESPIAR!"
strMsgJaRev:    string "Carta oculta ja revelada!"
strMsgEspOk:    string "ESPIAR: Carta do dealer revelada!"
strMsgSemTrc:   string "Sem cargas de TROCAR!"
strMsgTrcOk:    string "TROCAR: Nova carta comprada!"
strMsgNoDbl:    string "DOUBLE DOWN indisponivel agora!"
strMsgDblOk:    string "DOUBLE DOWN! 1 carta e encerra."
strMsgIntim:    string "INTIMIDADOR: Stand < 17 forcado HIT!"
strMsgStand:    string "Voce parou. Turno do dealer..."
strMsgEstourou: string "ESTOUROU! Passou do limite."
strMsgExato:    string "PONTUACAO MAXIMA! Turno encerrado."

; --- Textos do Turno do Dealer ---
strDealMafia:   string "MAFIA mantem 20 pontos fixos!"
strDealCompra:  string "Dealer compra uma carta..."
strDealMentiu:  string "MENTIROSO: Estourou, mas mentiu 20!"
strDealFim:     string "Dealer encerrou o turno."
strContTecla:   string "[Pressione qualquer tecla]"

; --- Textos da Tela de Resultado da Rodada ---
strResTitulo:   string "--- RESULTADO DA MAO ---"
strMotEst:      string "MOTIVO: Voce estourou!"
strMotMaf21:    string "MOTIVO: 21 exato contra a Mafia!"
strMotMafPerd:  string "MOTIVO: Mafia tem 20 pontos."
strMotDealEst:  string "MOTIVO: Dealer estourou!"
strMotVenc:     string "MOTIVO: Voce fez mais pontos!"
strMotEmp:      string "MOTIVO: Empate! Fichas devolvidas."
strMotPerd:     string "MOTIVO: Dealer fez mais pontos."
strDanoCaus:    string "DANO CAUSADO: "
strBonusBJ:     string "BONUS BLACKJACK NATURAL: +20 fichas!"
strPerdeuFic:   string "VOCE PERDEU FICHAS: -"

; --- Textos de Progressao, Vitoria Final e Game Over ---
strDerrotou:    string "VOCE DERROTOU: "
strRecomp1:     string "RECOMPENSA: +"
strRecomp2:     string " fichas, +1 Esp/Trc"
strGameOver1:   string "G A M E   O V E R !"
strGameOver2:   string "Fichas insuficientes para o chefe."
strJogarNov:    string "Jogar novamente? [Y/N]"
strVitoria1:    string "PARABENS! VOCE ZEROU O JOGO!"
strVitoria2:    string "Todos os 5 chefes derrotados!"
strFichasFin:   string "FICHAS FINAIS: "

; --- Textos do Menu Principal e Tela de Instrucoes ---
strMenuTit:     string "             BLACKJACK RPG        "
strMenu1:       string "  [1] INICIAR CAMPANHA"
strMenu2:       string "  [2] INSTRUCOES E CHEFES"
strMenu0:       string "  [0] SAIR"
strMenuEsc:     string "  Escolha uma opcao: "

strInstTit:     string "          INSTRUCOES E REGRAS           "
strInst1:       string "- Aposte fichas antes de cada mao."
strInst2:       string "- Vitoria: dano 2x aposta (3x no 21"
strInst3:       string "  natural + 20 fichas)."
strInst4:       string "- [H] Hit | [S] Stand | [D] Double"
strInst5:       string "- [E] Espiar | [T] Trocar ultima carta"
strInst6:       string "CHEFES:"
strInst7:       string "1.Capanga: dealer compra ate 17."
strInst8:       string "2.Ganancioso: limite de estouro = 24."
strInst9:       string "3.Intimidador: Stand < 17 forca Hit."
strInst10:      string "4.Mentiroso: se estourar, vira 20."
strInst11:      string "5.Mafia: 20 fixo (apenas 21 vence)"
strSaindo:      string "Encerrando jogo..."


; ==============================================================================
; PARTE 2: UTILITARIOS DE VIDEO, TECLADO, PRNG E TABELAS DOS CHEFES
; ==============================================================================

; ------------------------------------------------------------------------------
; ApagaTela: Preenche todas as 1200 posicoes (40x30) da tela com espacos (' ')
; ------------------------------------------------------------------------------
ApagaTela:
    push r0
    push r1
    loadn r0, #1200
    loadn r1, #' '
  ApagaTela_Loop:
    dec r0
    outchar r1, r0
    jnz ApagaTela_Loop
    pop r1
    pop r0
    rts

; ------------------------------------------------------------------------------
; LimpaFaixa: Limpa um intervalo especifico de posicoes de video
; Entrada: r0 = posicao inicial | r1 = posicao final (exclusivo)
; ------------------------------------------------------------------------------
LimpaFaixa:
    push r0
    push r1
    push r2
    loadn r2, #' '
  LimpaFaixa_Loop:
    cmp r0, r1
    jeq LimpaFaixa_Fim
    outchar r2, r0
    inc r0
    jmp LimpaFaixa_Loop
  LimpaFaixa_Fim:
    pop r2
    pop r1
    pop r0
    rts

; ------------------------------------------------------------------------------
; ImprimeStr: Imprime uma string terminada em '\0' aplicando cor
; Entrada: r0 = posicao inicial | r1 = endereco da string | r2 = cor
; Saida:   r0 = proxima coluna livre apos a string
; ------------------------------------------------------------------------------
ImprimeStr:
    push r1
    push r2
    push r3
    push r4
    loadn r3, #'\0'
  ImprimeStr_Loop:
    loadi r4, r1
    cmp r4, r3
    jeq ImprimeStr_Fim
    add r4, r4, r2
    outchar r4, r0
    inc r0
    inc r1
    jmp ImprimeStr_Loop
  ImprimeStr_Fim:
    pop r4
    pop r3
    pop r2
    pop r1
    rts

; ------------------------------------------------------------------------------
; ImprimeNum: Imprime um inteiro sem sinal (0 a 65535) sem zeros a esquerda
; Entrada: r0 = posicao inicial | r1 = valor inteiro | r2 = cor
; Saida:   r0 = proxima coluna livre apos os digitos
; ------------------------------------------------------------------------------
ImprimeNum:
    push r1
    push r2
    push r3
    push r4
    push r5
    push r6

    ; Testa dezena de milhar (r1 >= 10000)
    loadn r3, #10000
    cmp r1, r3
    jeg ImpNum_DezenaMilhar
    jmp ImpNum_Testa1000

  ImpNum_DezenaMilhar:
    div r4, r1, r3
    mod r1, r1, r3
    loadn r5, #'0'
    add r4, r4, r5
    add r4, r4, r2
    outchar r4, r0
    inc r0
    jmp ImpNum_MilharForcada

    ; Testa milhar (r1 >= 1000)
  ImpNum_Testa1000:
    loadn r3, #1000
    cmp r1, r3
    jeg ImpNum_MilharForcada
    jmp ImpNum_Testa100

  ImpNum_MilharForcada:
    loadn r3, #1000
    div r4, r1, r3
    mod r1, r1, r3
    loadn r5, #'0'
    add r4, r4, r5
    add r4, r4, r2
    outchar r4, r0
    inc r0
    jmp ImpNum_CentenaForcada

    ; Testa centena (r1 >= 100)
  ImpNum_Testa100:
    loadn r3, #100
    cmp r1, r3
    jeg ImpNum_CentenaForcada
    jmp ImpNum_Testa10

  ImpNum_CentenaForcada:
    loadn r3, #100
    div r4, r1, r3
    mod r1, r1, r3
    loadn r5, #'0'
    add r4, r4, r5
    add r4, r4, r2
    outchar r4, r0
    inc r0
    jmp ImpNum_DezenaForcada

    ; Testa dezena (r1 >= 10)
  ImpNum_Testa10:
    loadn r3, #10
    cmp r1, r3
    jeg ImpNum_DezenaForcada
    jmp ImpNum_Unidade

  ImpNum_DezenaForcada:
    loadn r3, #10
    div r4, r1, r3
    mod r1, r1, r3
    loadn r5, #'0'
    add r4, r4, r5
    add r4, r4, r2
    outchar r4, r0
    inc r0

    ; Imprime unidade (sempre exibida, inclusive para o numero 0)
  ImpNum_Unidade:
    loadn r5, #'0'
    add r4, r1, r5
    add r4, r4, r2
    outchar r4, r0
    inc r0

    pop r6
    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    rts

; ------------------------------------------------------------------------------
; DigLetra: Le uma tecla com debounce (espera soltar antes e depois do toque)
;           e incrementa 'seed' continuamente para gerar entropia humana.
; Saida:    r0 = codigo ASCII da tecla | 'letra' = codigo ASCII da tecla
; ------------------------------------------------------------------------------
DigLetra:
    push r1
    push r2
    loadn r1, #255          ; 255 = nenhuma tecla pressionada no ICMC

    ; 1. Aguarda o teclado ficar livre (evita leitura fantasma da tela anterior)
  DigLetra_EsperaLivre:
    load r2, seed
    inc r2
    store seed, r2
    inchar r0
    cmp r0, r1
    jne DigLetra_EsperaLivre

    ; 2. Aguarda o jogador pressionar uma tecla
  DigLetra_Loop:
    load r2, seed
    inc r2
    store seed, r2
    inchar r0
    cmp r0, r1
    jeq DigLetra_Loop

    store letra, r0

    ; 3. Aguarda o jogador soltar a tecla (evita multiplos disparos no toque)
  DigLetra_Solta:
    load r2, seed
    inc r2
    store seed, r2
    inchar r2
    cmp r2, r1
    jne DigLetra_Solta

    pop r2
    pop r1
    rts

; ------------------------------------------------------------------------------
; SortearCarta: Gera um rank pseudo-aleatorio de 1 (As) a 13 (Rei)
; Formula: seed = (((seed AND 4095) * 5) 1) mod 4096; rank = (seed mod 13) + 1
; Saida:   r0 = rank sorteado (1..13)
; ------------------------------------------------------------------------------
SortearCarta:
    push r1
    push r2
    load r0, seed

    ; Mantem apenas os 12 bits inferiores da seed
    loadn r1, #4095
    and r0, r0, r1

    ; seed = (seed * 5 + 1) mod 4096
    loadn r1, #5
    mul r0, r0, r1

    loadn r1, #1
    add r0, r0, r1
    loadn r1, #4096
    mod r0, r0, r1
    store seed, r0
    
    ; Converte a seed em um rank de 1 a 13
    loadn r1, #13
    mod r0, r0, r1
    inc r0

    pop r2
    pop r1
    rts

; ------------------------------------------------------------------------------
; ObterNomeChefe: Retorna em r1 o ponteiro para o nome do chefe do 'estagio'
; ------------------------------------------------------------------------------
ObterNomeChefe:
    push r0
    push r2
    load r0, estagio
    loadn r2, #1
    cmp r0, r2
    jeq ONC_1
    loadn r2, #2
    cmp r0, r2
    jeq ONC_2
    loadn r2, #3
    cmp r0, r2
    jeq ONC_3
    loadn r2, #4
    cmp r0, r2
    jeq ONC_4
    loadn r1, #strChefe5
    jmp ONC_Fim
  ONC_1:
    loadn r1, #strChefe1
    jmp ONC_Fim
  ONC_2:
    loadn r1, #strChefe2
    jmp ONC_Fim
  ONC_3:
    loadn r1, #strChefe3
    jmp ONC_Fim
  ONC_4:
    loadn r1, #strChefe4
  ONC_Fim:
    pop r2
    pop r0
    rts

; ------------------------------------------------------------------------------
; ObterHpInicialChefe: Retorna em r0 o HP maximo do chefe do 'estagio'
; Tabela: 1=150 | 2=180 | 3=220 | 4=260 | 5=175
; ------------------------------------------------------------------------------
ObterHpInicialChefe:
    push r1
    load r0, estagio
    loadn r1, #1
    cmp r0, r1
    jeq OHP_1
    loadn r1, #2
    cmp r0, r1
    jeq OHP_2
    loadn r1, #3
    cmp r0, r1
    jeq OHP_3
    loadn r1, #4
    cmp r0, r1
    jeq OHP_4
    loadn r0, #175
    jmp OHP_Fim
  OHP_1:
    loadn r0, #150
    jmp OHP_Fim
  OHP_2:
    loadn r0, #180
    jmp OHP_Fim
  OHP_3:
    loadn r0, #220
    jmp OHP_Fim
  OHP_4:
    loadn r0, #260
  OHP_Fim:
    pop r1
    rts

; ------------------------------------------------------------------------------
; ObterPremioChefe: Retorna em r0 o premio em fichas ao vencer o 'estagio'
; Tabela: 1=75 | 2=100 | 3=125 | 4=175 | 5=0 (vitoria final)
; ------------------------------------------------------------------------------
ObterPremioChefe:
    push r1
    load r0, estagio
    loadn r1, #1
    cmp r0, r1
    jeq OPR_1
    loadn r1, #2
    cmp r0, r1
    jeq OPR_2
    loadn r1, #3
    cmp r0, r1
    jeq OPR_3
    loadn r1, #4
    cmp r0, r1
    jeq OPR_4
    loadn r0, #0
    jmp OPR_Fim
  OPR_1:
    loadn r0, #75
    jmp OPR_Fim
  OPR_2:
    loadn r0, #100
    jmp OPR_Fim
  OPR_3:
    loadn r0, #125
    jmp OPR_Fim
  OPR_4:
    loadn r0, #175
  OPR_Fim:
    pop r1
    rts


; ==============================================================================
; PARTE 3: LOGICA DAS CARTAS, ASES E PONTUACAO
; ==============================================================================

; ------------------------------------------------------------------------------
; ZerarMaos: Reinicia contadores de cartas, pontos e Ases do jogador e dealer
; ------------------------------------------------------------------------------
ZerarMaos:
    push r0
    loadn r0, #0
    store qtd_jog, r0
    store pontos_jog, r0
    store as_jog, r0
    store qtd_deal, r0
    store pontos_deal, r0
    store as_deal, r0
    pop r0
    rts

; ------------------------------------------------------------------------------
; ValorCarta: Converte um rank (1..13) no seu valor de Blackjack
; Entrada: r0 = rank (1=As, 2..10=face, 11=J, 12=Q, 13=K)
; Saida:   r1 = valor (As=11, Figuras=10, Numericas=2..10)
; ------------------------------------------------------------------------------
ValorCarta:
    push r2
    loadn r2, #1
    cmp r0, r2
    jeq VC_As
    loadn r2, #10
    cmp r0, r2
    jeg VC_Dez
    loadn r2, #0
    add r1, r0, r2
    jmp VC_Fim
  VC_As:
    loadn r1, #11
    jmp VC_Fim
  VC_Dez:
    loadn r1, #10
  VC_Fim:
    pop r2
    rts

; ------------------------------------------------------------------------------
; AdicionarCartaJog: Insere carta em mao_jog, soma pontos e converte Ases
;                    (11 -> 1) quando pontos_jog > 21.
; Entrada: r0 = rank da carta (1..13)
; ------------------------------------------------------------------------------
AdicionarCartaJog:
    push r0
    push r1
    push r2
    push r3

    load r1, qtd_jog
    loadn r2, #12
    cmp r1, r2
    jeq ACJ_Fim

    ; mao_jog[qtd_jog] = rank
    loadn r2, #mao_jog
    add r2, r2, r1
    storei r2, r0

    inc r1
    store qtd_jog, r1

    ; Se for As (rank == 1), incrementa contador de Ases valendo 11
    loadn r2, #1
    cmp r0, r2
    jne ACJ_Soma
    load r3, as_jog
    inc r3
    store as_jog, r3

  ACJ_Soma:
    call ValorCarta
    load r2, pontos_jog
    add r2, r2, r1
    store pontos_jog, r2

    ; while (pontos_jog > 21 && as_jog > 0) { pontos_jog -= 10; as_jog--; }
  ACJ_WhileAs:
    load r2, pontos_jog
    loadn r3, #21
    cmp r2, r3
    jel ACJ_Fim
    load r3, as_jog
    loadn r1, #0
    cmp r3, r1
    jeq ACJ_Fim
    loadn r1, #10
    sub r2, r2, r1
    store pontos_jog, r2
    dec r3
    store as_jog, r3
    jmp ACJ_WhileAs

  ACJ_Fim:
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; ------------------------------------------------------------------------------
; AdicionarCartaDeal: Insere carta em mao_deal, soma pontos e converte Ases
;                     (11 -> 1) enquanto pontos_deal > estouro_deal.
; Entrada: r0 = rank da carta (1..13)
; ------------------------------------------------------------------------------
AdicionarCartaDeal:
    push r0
    push r1
    push r2
    push r3

    load r1, qtd_deal
    loadn r2, #12
    cmp r1, r2
    jeq ACD_Fim

    ; mao_deal[qtd_deal] = rank
    loadn r2, #mao_deal
    add r2, r2, r1
    storei r2, r0

    inc r1
    store qtd_deal, r1

    ; Se for As (rank == 1), incrementa contador de Ases valendo 11
    loadn r2, #1
    cmp r0, r2
    jne ACD_Soma
    load r3, as_deal
    inc r3
    store as_deal, r3

  ACD_Soma:
    call ValorCarta
    load r2, pontos_deal
    add r2, r2, r1
    store pontos_deal, r2

    ; while (pontos_deal > estouro_deal && as_deal > 0) { pontos_deal -= 10; as_deal--; }
  ACD_WhileAs:
    load r2, pontos_deal
    load r3, estouro_deal
    cmp r2, r3
    jel ACD_Fim
    load r3, as_deal
    loadn r1, #0
    cmp r3, r1
    jeq ACD_Fim
    loadn r1, #10
    sub r2, r2, r1
    store pontos_deal, r2
    dec r3
    store as_deal, r3
    jmp ACD_WhileAs

  ACD_Fim:
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; ------------------------------------------------------------------------------
; RecalcularMaoJog: Recalcula pontos_jog e as_jog do zero a partir de mao_jog[]
;                   (utilizado apos a habilidade [T] Trocar substituir uma carta)
; ------------------------------------------------------------------------------
RecalcularMaoJog:
    push r0
    push r1
    push r2
    push r3
    push r4

    loadn r0, #0
    store pontos_jog, r0
    store as_jog, r0
    loadn r4, #0            ; i = 0

  RMJ_For:
    load r1, qtd_jog
    cmp r4, r1
    jeq RMJ_Fim

    loadn r2, #mao_jog
    add r2, r2, r4
    loadi r0, r2            ; r0 = mao_jog[i]

    loadn r2, #1
    cmp r0, r2
    jne RMJ_Soma
    load r3, as_jog
    inc r3
    store as_jog, r3

  RMJ_Soma:
    call ValorCarta
    load r2, pontos_jog
    add r2, r2, r1
    store pontos_jog, r2

  RMJ_WhileAs:
    load r2, pontos_jog
    loadn r3, #21
    cmp r2, r3
    jel RMJ_Prox
    load r3, as_jog
    loadn r1, #0
    cmp r3, r1
    jeq RMJ_Prox
    loadn r1, #10
    sub r2, r2, r1
    store pontos_jog, r2
    dec r3
    store as_jog, r3
    jmp RMJ_WhileAs

  RMJ_Prox:
    inc r4
    jmp RMJ_For

  RMJ_Fim:
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; ------------------------------------------------------------------------------
; VerificarBJNatural: Define bj_natural = 1 se qtd_jog == 2 e pontos_jog == 21
; ------------------------------------------------------------------------------
VerificarBJNatural:
    push r0
    push r1
    loadn r0, #0
    store bj_natural, r0

    load r0, qtd_jog
    loadn r1, #2
    cmp r0, r1
    jne VBJ_Fim

    load r0, pontos_jog
    loadn r1, #21
    cmp r0, r1
    jne VBJ_Fim

    loadn r0, #1
    store bj_natural, r0
  VBJ_Fim:
    pop r1
    pop r0
    rts


; ==============================================================================
; PARTE 4: RENDERIZACAO GRAFICA DA MESA E CARTAS ASCII (6 LINHAS)
; ==============================================================================

; ------------------------------------------------------------------------------
; RankParaChar: Converte rank (1..13) no caractere ASCII para desenhar na carta
; Entrada: r0 = rank | Saida: r0 = 'A', '2'..'9', 'J', 'Q' ou 'K'
; ------------------------------------------------------------------------------
RankParaChar:
    push r1
    loadn r1, #1
    cmp r0, r1
    jeq RPC_A
    loadn r1, #11
    cmp r0, r1
    jeq RPC_J
    loadn r1, #12
    cmp r0, r1
    jeq RPC_Q
    loadn r1, #13
    cmp r0, r1
    jeq RPC_K
    loadn r1, #'0'
    add r0, r0, r1
    jmp RPC_Fim
  RPC_A:
    loadn r0, #'A'
    jmp RPC_Fim
  RPC_J:
    loadn r0, #'J'
    jmp RPC_Fim
  RPC_Q:
    loadn r0, #'Q'
    jmp RPC_Fim
  RPC_K:
    loadn r0, #'K'
  RPC_Fim:
    pop r1
    rts

; ------------------------------------------------------------------------------
; ImprimirMaoAscii: Renderiza lado a lado ate 5 cartas em arte ASCII (8x6)
; Parametros via memoria: tmp_mao_ptr, tmp_qtd, tmp_ocultar, cursor_pos, cor_atual
; ------------------------------------------------------------------------------
ImprimirMaoAscii:
    push r0
    push r1
    push r2
    push r3
    push r4
    push r5

    load r0, cursor_pos
    load r2, cor_atual
    load r3, tmp_qtd
    loadn r4, #0
    cmp r3, r4
    jne IMA_TemCartas

    loadn r1, #strSemCartas
    call ImprimeStr
    jmp IMA_Fim

  IMA_TemCartas:
    ; Se houver mais de 5 cartas, mostra as 5 ultimas (5 * 8 = 40 colunas)
    loadn r4, #0
    store tmp_inicio, r4
    loadn r4, #5
    cmp r3, r4
    jel IMA_InitLinha
    sub r4, r3, r4
    store tmp_inicio, r4

  IMA_InitLinha:
    loadn r4, #0
    store tmp_linha, r4     ; linha = 0..5

  IMA_LoopLinha:
    load r4, tmp_linha
    loadn r5, #6
    cmp r4, r5
    jeq IMA_Fim

    load r4, tmp_inicio
    store tmp_idx, r4       ; i = tmp_inicio

  IMA_LoopCarta:
    load r4, tmp_idx
    load r5, tmp_qtd
    cmp r4, r5
    jeq IMA_ProxLinha

    ; Carrega rank = mao[i]
    load r1, tmp_mao_ptr
    add r1, r1, r4
    loadi r1, r1
    store tmp_rank, r1

    ; Verifica se a 2a carta do dealer (i == 1) deve ficar oculta
    loadn r5, #0
    load r1, tmp_ocultar
    loadn r3, #1
    cmp r1, r3
    jne IMA_ChecaLinha
    cmp r4, r3
    jne IMA_ChecaLinha
    loadn r5, #1            ; oculta = 1

  IMA_ChecaLinha:
    load r4, tmp_linha
    loadn r3, #0
    cmp r4, r3
    jeq IMA_L0
    loadn r3, #1
    cmp r4, r3
    jeq IMA_L1
    loadn r3, #2
    cmp r4, r3
    jeq IMA_L2
    loadn r3, #3
    cmp r4, r3
    jeq IMA_L3
    loadn r3, #4
    cmp r4, r3
    jeq IMA_L4
    jmp IMA_L5

    ; Linha 0: ".------."
  IMA_L0:
    loadn r1, #strCardTopo
    call ImprimeStr
    jmp IMA_ProxCarta

    ; Linha 1: "|R.--. |" (ou "|10.--.|" ou "| .--. |" se oculta)
  IMA_L1:
    loadn r3, #1
    cmp r5, r3
    jeq IMA_L1_Oculta
    load r1, tmp_rank
    loadn r3, #10
    cmp r1, r3
    jeq IMA_L1_Dez
    loadn r1, #'|'
    add r1, r1, r2
    outchar r1, r0
    inc r0
    load r3, tmp_rank
    push r0
    loadn r0, #0
    add r0, r3, r0
    call RankParaChar
    add r3, r0, r2
    pop r0
    outchar r3, r0
    inc r0
    loadn r3, #'.'
    add r3, r3, r2
    outchar r3, r0
    inc r0
    loadn r3, #'-'
    add r3, r3, r2
    outchar r3, r0
    inc r0
    outchar r3, r0
    inc r0
    loadn r3, #'.'
    add r3, r3, r2
    outchar r3, r0
    inc r0
    loadn r3, #' '
    add r3, r3, r2
    outchar r3, r0
    inc r0
    loadn r3, #'|'
    add r3, r3, r2
    outchar r3, r0
    inc r0
    jmp IMA_ProxCarta
  IMA_L1_Oculta:
    loadn r1, #strCardOculta1
    call ImprimeStr
    jmp IMA_ProxCarta
  IMA_L1_Dez:
    loadn r1, #strCard10Top
    call ImprimeStr
    jmp IMA_ProxCarta

    ; Linha 2: "| :/\: |" (ou "| :??: |" se oculta)
  IMA_L2:
    loadn r3, #1
    cmp r5, r3
    jeq IMA_L2_Oculta
    loadn r1, #strCardMeio2
    call ImprimeStr
    jmp IMA_ProxCarta
  IMA_L2_Oculta:
    loadn r1, #strCardOculta2
    call ImprimeStr
    jmp IMA_ProxCarta

    ; Linha 3: "| :\/: |" (ou "| :??: |" se oculta)
  IMA_L3:
    loadn r3, #1
    cmp r5, r3
    jeq IMA_L3_Oculta
    loadn r1, #strCardMeio3
    call ImprimeStr
    jmp IMA_ProxCarta
  IMA_L3_Oculta:
    loadn r1, #strCardOculta2
    call ImprimeStr
    jmp IMA_ProxCarta

    ; Linha 4: "| '--'R|" (ou "|'--'10|" ou "| '--' |" se oculta)
  IMA_L4:
    loadn r3, #1
    cmp r5, r3
    jeq IMA_L4_Oculta
    load r1, tmp_rank
    loadn r3, #10
    cmp r1, r3
    jeq IMA_L4_Dez
    loadn r3, #'|'
    add r3, r3, r2
    outchar r3, r0
    inc r0
    loadn r3, #' '
    add r3, r3, r2
    outchar r3, r0
    inc r0
    loadn r3, #39
    add r3, r3, r2
    outchar r3, r0
    inc r0
    loadn r3, #'-'
    add r3, r3, r2
    outchar r3, r0
    inc r0
    outchar r3, r0
    inc r0
    loadn r3, #39
    add r3, r3, r2
    outchar r3, r0
    inc r0
    load r3, tmp_rank
    push r0
    loadn r0, #0
    add r0, r3, r0
    call RankParaChar
    add r3, r0, r2
    pop r0
    outchar r3, r0
    inc r0
    loadn r3, #'|'
    add r3, r3, r2
    outchar r3, r0
    inc r0
    jmp IMA_ProxCarta
  IMA_L4_Oculta:
    loadn r1, #strCardOculta4
    call ImprimeStr
    jmp IMA_ProxCarta
  IMA_L4_Dez:
    loadn r1, #strCard10Bot
    call ImprimeStr
    jmp IMA_ProxCarta

    ; Linha 5: "`------'"
  IMA_L5:
    loadn r1, #strCardBase
    call ImprimeStr

  IMA_ProxCarta:
    load r4, tmp_idx
    inc r4
    store tmp_idx, r4
    jmp IMA_LoopCarta

  IMA_ProxLinha:
    ; Desce 1 linha na tela (+40 colunas) para desenhar a proxima fatia das cartas
    load r0, cursor_pos
    loadn r4, #40
    add r0, r0, r4
    store cursor_pos, r0

    load r4, tmp_linha
    inc r4
    store tmp_linha, r4
    jmp IMA_LoopLinha

  IMA_Fim:
    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; ------------------------------------------------------------------------------
; ImprimirMesa: Desenha o HUD completo (estagio, HP, fichas, aposta) e as maos
; Entrada: r5 = ocultar_dealer (1 = esconde 2a carta do dealer, 0 = mostra tudo)
; ------------------------------------------------------------------------------
ImprimirMesa:
    push r0
    push r1
    push r2
    push r3
    push r4

    call ApagaTela

    ; Linha 0 (pos 0): Separador duplo amarelo
    loadn r0, #0
    loadn r1, #strSepDuplo
    loadn r2, #2816
    call ImprimeStr

    ; Linha 1 (pos 40): ESTAGIO X: NOME_CHEFE
    loadn r0, #40
    loadn r1, #strEstagio
    loadn r2, #2816
    call ImprimeStr
    load r1, estagio
    call ImprimeNum
    loadn r1, #strDoisPontos
    call ImprimeStr
    call ObterNomeChefe
    loadn r2, #2304
    call ImprimeStr

    ; Linha 2 (pos 80): HP CHEFE: XXX
    loadn r0, #80
    loadn r1, #strHpChefe
    loadn r2, #0
    call ImprimeStr
    load r1, hp_chefe
    loadn r2, #2304
    call ImprimeNum

    ; Linha 3 (pos 120): FICHAS: XXX | APOSTA: XXX [2X]
    loadn r0, #120
    loadn r1, #strFichas
    loadn r2, #2560
    call ImprimeStr
    load r1, fichas
    call ImprimeNum
    loadn r1, #strPipeAposta
    loadn r2, #0
    call ImprimeStr
    load r1, aposta
    loadn r2, #3584
    call ImprimeNum
    load r3, dobrado
    loadn r4, #1
    cmp r3, r4
    jne IM_Linha4
    loadn r1, #strDobrada
    loadn r2, #2816
    call ImprimeStr

  IM_Linha4:
    ; Linha 4 (pos 160): Separador duplo amarelo
    loadn r0, #160
    loadn r1, #strSepDuplo
    loadn r2, #2816
    call ImprimeStr

    ; Linha 5 (pos 200): DEALER (Pontos: X + ?) ou (Pontos: XX)
    loadn r0, #200
    loadn r1, #strDealer
    loadn r2, #2304
    call ImprimeStr

    loadn r4, #1
    cmp r5, r4
    jne IM_DealerTotal
    load r3, qtd_deal
    cmp r3, r4
    jel IM_DealerTotal
    loadn r3, #mao_deal
    loadi r0, r3
    call ValorCarta
    loadn r0, #216          ; Coluna logo apos "DEALER (Pontos: "
    loadn r2, #0
    call ImprimeNum
    loadn r1, #strMaisOculta
    call ImprimeStr
    jmp IM_CartasDealer

  IM_DealerTotal:
    load r1, pontos_deal
    loadn r2, #0
    call ImprimeNum
    loadn r1, #strFechaPar
    call ImprimeStr

  IM_CartasDealer:
    ; Linhas 6..11 (pos 240): Cartas do Dealer em vermelho
    loadn r0, #240
    store cursor_pos, r0
    loadn r0, #mao_deal
    store tmp_mao_ptr, r0
    load r0, qtd_deal
    store tmp_qtd, r0
    store tmp_ocultar, r5
    loadn r0, #2304
    store cor_atual, r0
    call ImprimirMaoAscii

    ; Linha 13 (pos 520): JOGADOR (Pontos: XX / Lim: XX)
    loadn r0, #520
    loadn r1, #strJogador
    loadn r2, #3584
    call ImprimeStr
    load r1, pontos_jog
    loadn r2, #0
    call ImprimeNum
    loadn r1, #strBarraLim
    call ImprimeStr
    loadn r1, #21
    call ImprimeNum
    loadn r1, #strFechaPar
    call ImprimeStr

    ; Linhas 14..19 (pos 560): Cartas do Jogador em branco
    loadn r0, #560
    store cursor_pos, r0
    loadn r0, #mao_jog
    store tmp_mao_ptr, r0
    load r0, qtd_jog
    store tmp_qtd, r0
    loadn r0, #0
    store tmp_ocultar, r0
    loadn r0, #0
    store cor_atual, r0
    call ImprimirMaoAscii

    ; Linha 20 (pos 800): Separador simples cinza
    loadn r0, #800
    loadn r1, #strSepSimples
    loadn r2, #2048
    call ImprimeStr

    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts


; ==============================================================================
; PARTE 5: MENU DE APOSTAS, HABILIDADES E TURNOS (JOGADOR E DEALER)
; ==============================================================================

; ------------------------------------------------------------------------------
; EscolherAposta: Permite ajustar a aposta ([1] +25, [2] +50, [3] All-in,
;                 [R] Resetar, [C] Confirmar) limitada ao saldo de 'fichas'.
; ------------------------------------------------------------------------------
EscolherAposta:
    push r0
    push r1
    push r2
    push r3

    ; aposta = (fichas >= 25) ? 25 : fichas
    load r0, fichas
    loadn r1, #25
    cmp r0, r1
    jeg EA_Padrao25
    store aposta, r0
    jmp EA_Loop
  EA_Padrao25:
    store aposta, r1

  EA_Loop:
    call ApagaTela

    loadn r0, #40
    loadn r1, #strSepDuplo
    loadn r2, #2816
    call ImprimeStr

    loadn r0, #80
    loadn r1, #strEstagio
    loadn r2, #2816
    call ImprimeStr
    load r1, estagio
    call ImprimeNum
    loadn r1, #strDoisPontos
    call ImprimeStr
    call ObterNomeChefe
    loadn r2, #2304
    call ImprimeStr

    loadn r0, #120
    loadn r1, #strHpChefe
    loadn r2, #0
    call ImprimeStr
    load r1, hp_chefe
    loadn r2, #2304
    call ImprimeNum

    loadn r0, #200
    loadn r1, #strApTitulo
    loadn r2, #3584
    call ImprimeStr

    loadn r0, #280
    loadn r1, #strFichas
    loadn r2, #2560
    call ImprimeStr
    load r1, fichas
    call ImprimeNum

    loadn r0, #320
    loadn r1, #strApostaAtual
    loadn r2, #0
    call ImprimeStr
    load r1, aposta
    loadn r2, #2816
    call ImprimeNum

    loadn r0, #440
    loadn r1, #strApOpcoes1
    loadn r2, #0
    call ImprimeStr

    loadn r0, #480
    loadn r1, #strApOpcoes2
    loadn r2, #0
    call ImprimeStr

    call DigLetra
    load r0, letra

    loadn r1, #'1'
    cmp r0, r1
    jeq EA_Mais25

    loadn r1, #'2'
    cmp r0, r1
    jeq EA_Mais50

    loadn r1, #'3'
    cmp r0, r1
    jeq EA_AllIn

    loadn r1, #'r'
    cmp r0, r1
    jeq EA_Reset
    loadn r1, #'R'
    cmp r0, r1
    jeq EA_Reset

    loadn r1, #'c'
    cmp r0, r1
    jeq EA_Confirmar
    loadn r1, #'C'
    cmp r0, r1
    jeq EA_Confirmar

    jmp EA_Loop

  EA_Mais25:
    load r1, aposta
    loadn r2, #25
    add r1, r1, r2
    load r3, fichas
    cmp r1, r3
    jel EA_SalvaAp
    loadn r2, #0
    add r1, r3, r2
    jmp EA_SalvaAp

  EA_Mais50:
    load r1, aposta
    loadn r2, #50
    add r1, r1, r2
    load r3, fichas
    cmp r1, r3
    jel EA_SalvaAp
    loadn r2, #0
    add r1, r3, r2
    jmp EA_SalvaAp

  EA_AllIn:
    load r1, fichas
    jmp EA_SalvaAp

  EA_Reset:
    load r3, fichas
    loadn r1, #25
    cmp r3, r1
    jeg EA_SalvaAp
    loadn r2, #0
    add r1, r3, r2

  EA_SalvaAp:
    store aposta, r1
    jmp EA_Loop

  EA_Confirmar:
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; ------------------------------------------------------------------------------
; PrepararRodada: Zera maos, aplica regra de limite do Ganancioso (estagio 2)
;                 e distribui as 2 cartas iniciais do Jogador e do Dealer.
; ------------------------------------------------------------------------------
PrepararRodada:
    push r0
    push r1

    call ZerarMaos
    loadn r0, #0
    store dobrado, r0
    store espiar_ativo, r0

    ; Estagio 2 (O Ganancioso): limite de estouro = 24; demais chefes = 21
    load r0, estagio
    loadn r1, #2
    cmp r0, r1
    jeq PR_Lim24
    loadn r0, #21
    store estouro_deal, r0
    jmp PR_CartasJog
  PR_Lim24:
    loadn r0, #24
    store estouro_deal, r0

  PR_CartasJog:
    call SortearCarta
    call AdicionarCartaJog
    call SortearCarta
    call AdicionarCartaJog
    call VerificarBJNatural

    ; Estagio 5 (Chefe da Mafia): comeca sempre com dois 10 (20 pontos fixos)
    load r0, estagio
    loadn r1, #5
    cmp r0, r1
    jeq PR_DealMafia

    call SortearCarta
    call AdicionarCartaDeal
    call SortearCarta
    call AdicionarCartaDeal
    jmp PR_Fim

  PR_DealMafia:
    loadn r0, #10
    call AdicionarCartaDeal
    loadn r0, #10
    call AdicionarCartaDeal

  PR_Fim:
    pop r1
    pop r0
    rts

; ------------------------------------------------------------------------------
; UsarEspiar: Consome 1 carga de 'cargas_espiar' para revelar a carta oculta
; ------------------------------------------------------------------------------
UsarEspiar:
    push r0
    push r1
    push r2

    load r0, cargas_espiar
    loadn r1, #0
    cmp r0, r1
    jel UE_SemCarga

    load r0, espiar_ativo
    loadn r1, #1
    cmp r0, r1
    jeq UE_JaAtivo

    load r0, cargas_espiar
    dec r0
    store cargas_espiar, r0
    loadn r0, #1
    store espiar_ativo, r0
    loadn r1, #strMsgEspOk
    loadn r2, #2560
    jmp UE_ExibeMsg

  UE_SemCarga:
    loadn r1, #strMsgSemEsp
    loadn r2, #2304
    jmp UE_ExibeMsg

  UE_JaAtivo:
    loadn r1, #strMsgJaRev
    loadn r2, #2816

  UE_ExibeMsg:
    loadn r0, #880
    call ImprimeStr
    loadn r0, #920
    loadn r1, #strContTecla
    loadn r2, #2048
    call ImprimeStr
    call DigLetra
    pop r2
    pop r1
    pop r0
    rts

; ------------------------------------------------------------------------------
; UsarTrocar: Consome 1 carga de 'cargas_trocar', substitui a ultima carta do
;             jogador por um novo sorteio e recalcula pontos e BJ Natural.
; ------------------------------------------------------------------------------
UsarTrocar:
    push r0
    push r1
    push r2

    load r0, cargas_trocar
    loadn r1, #0
    cmp r0, r1
    jel UT_SemCarga

    load r0, qtd_jog
    loadn r1, #0
    cmp r0, r1
    jel UT_SemCarga

    load r0, cargas_trocar
    dec r0
    store cargas_trocar, r0

    load r1, qtd_jog
    dec r1
    call SortearCarta
    loadn r2, #mao_jog
    add r2, r2, r1
    storei r2, r0
    call RecalcularMaoJog
    call VerificarBJNatural

    loadn r1, #strMsgTrcOk
    loadn r2, #2560
    jmp UT_ExibeMsg

  UT_SemCarga:
    loadn r1, #strMsgSemTrc
    loadn r2, #2304

  UT_ExibeMsg:
    loadn r0, #880
    call ImprimeStr
    loadn r0, #920
    loadn r1, #strContTecla
    loadn r2, #2048
    call ImprimeStr
    call DigLetra
    pop r2
    pop r1
    pop r0
    rts

; ------------------------------------------------------------------------------
; TurnoJogador: Loop de decisoes do jogador ([H]it, [S]tand, [D]ouble,
;               [E]spiar, [T]rocar) incluindo a regra do Intimidador (est. 3).
; Saida:        r6 = 1 se parou ou atingiu o limite | r6 = 0 se estourou
; ------------------------------------------------------------------------------
TurnoJogador:
    push r0
    push r1
    push r2
    push r3
    push r4
    push r5

  TJ_Loop:
    ; Define ocultar_dealer = (espiar_ativo == 1) ? 0 : 1
    load r0, espiar_ativo
    loadn r1, #1
    cmp r0, r1
    jeq TJ_NaoOculta
    loadn r5, #1
    jmp TJ_Desenha
  TJ_NaoOculta:
    loadn r5, #0

  TJ_Desenha:
    call ImprimirMesa

    ; Verifica estouro (pontos_jog > 21)
    load r0, pontos_jog
    loadn r1, #21
    cmp r0, r1
    jgr TJ_Estourou

    ; Verifica pontuacao maxima exata (pontos_jog == 21)
    cmp r0, r1
    jeq TJ_Exato

    ; Exibe HUD de habilidades e comandos disponiveis
    loadn r0, #960
    loadn r1, #strHab1
    loadn r2, #3584
    call ImprimeStr
    load r1, cargas_espiar
    call ImprimeNum
    loadn r1, #strHab2
    call ImprimeStr
    load r1, cargas_trocar
    call ImprimeNum
    loadn r1, #strFechaPar
    call ImprimeStr

    loadn r0, #1040
    loadn r1, #strAcoesBase
    loadn r2, #0
    call ImprimeStr

    ; Habilita [D] Double apenas com 2 cartas e fichas >= 2 * aposta
    load r3, qtd_jog
    loadn r4, #2
    cmp r3, r4
    jne TJ_LeTecla
    load r3, aposta
    mul r3, r3, r4
    load r4, fichas
    cmp r4, r3
    jeg TJ_MostraDbl
    jmp TJ_LeTecla

  TJ_MostraDbl:
    loadn r1, #strAcaoDouble
    loadn r2, #2816
    call ImprimeStr

  TJ_LeTecla:
    call DigLetra
    load r0, letra

    loadn r1, #'e'
    cmp r0, r1
    jeq TJ_CmdE
    loadn r1, #'E'
    cmp r0, r1
    jeq TJ_CmdE

    loadn r1, #'t'
    cmp r0, r1
    jeq TJ_CmdT
    loadn r1, #'T'
    cmp r0, r1
    jeq TJ_CmdT

    loadn r1, #'d'
    cmp r0, r1
    jeq TJ_CmdD
    loadn r1, #'D'
    cmp r0, r1
    jeq TJ_CmdD

    loadn r1, #'s'
    cmp r0, r1
    jeq TJ_CmdS
    loadn r1, #'S'
    cmp r0, r1
    jeq TJ_CmdS

    loadn r1, #'h'
    cmp r0, r1
    jeq TJ_CmdH
    loadn r1, #'H'
    cmp r0, r1
    jeq TJ_CmdH

    jmp TJ_Loop

  TJ_CmdE:
    call UsarEspiar
    jmp TJ_Loop

  TJ_CmdT:
    call UsarTrocar
    jmp TJ_Loop

  TJ_CmdD:
    load r3, qtd_jog
    loadn r4, #2
    cmp r3, r4
    jne TJ_DblInvalido
    load r3, aposta
    mul r3, r3, r4
    load r4, fichas
    cmp r4, r3
    jeg TJ_DblExec
  
  TJ_DblInvalido:
    loadn r0, #880
    loadn r1, #strMsgNoDbl
    loadn r2, #2304
    call ImprimeStr
    loadn r0, #920
    loadn r1, #strContTecla
    loadn r2, #2048
    call ImprimeStr
    call DigLetra
    jmp TJ_Loop

  TJ_DblExec:
    store aposta, r3
    loadn r4, #1
    store dobrado, r4
    call SortearCarta
    call AdicionarCartaJog
    call ImprimirMesa

    load r0, pontos_jog
    loadn r1, #21
    cmp r0, r1
    jgr TJ_Estourou

    loadn r0, #880
    loadn r1, #strMsgDblOk
    loadn r2, #2560
    call ImprimeStr
    loadn r0, #960
    loadn r1, #strContTecla
    loadn r2, #2048
    call ImprimeStr
    call DigLetra
    loadn r6, #1
    jmp TJ_Fim

  TJ_CmdS:
    ; Estagio 3 (O Intimidador): impede Stand com menos de 17 pontos
    load r3, estagio
    loadn r4, #3
    cmp r3, r4
    jne TJ_StandOk
    load r3, pontos_jog
    loadn r4, #17
    cmp r3, r4
    jeg TJ_StandOk

    loadn r0, #880
    loadn r1, #strMsgIntim
    loadn r2, #2304
    call ImprimeStr
    loadn r0, #920
    loadn r1, #strContTecla
    loadn r2, #2048
    call ImprimeStr
    call DigLetra
    jmp TJ_CmdH

  TJ_StandOk:
    loadn r0, #880
    loadn r1, #strMsgStand
    loadn r2, #3584
    call ImprimeStr
    loadn r0, #960
    loadn r1, #strContTecla
    loadn r2, #2048
    call ImprimeStr
    call DigLetra
    loadn r6, #1
    jmp TJ_Fim

  TJ_CmdH:
    call SortearCarta
    call AdicionarCartaJog
    jmp TJ_Loop

  TJ_Estourou:
    loadn r0, #880
    loadn r1, #strMsgEstourou
    loadn r2, #2304
    call ImprimeStr
    loadn r0, #960
    loadn r1, #strContTecla
    loadn r2, #2048
    call ImprimeStr
    call DigLetra
    loadn r6, #0
    jmp TJ_Fim

  TJ_Exato:
    loadn r0, #880
    loadn r1, #strMsgExato
    loadn r2, #2560
    call ImprimeStr
    loadn r0, #960
    loadn r1, #strContTecla
    loadn r2, #2048
    call ImprimeStr
    call DigLetra
    loadn r6, #1

  TJ_Fim:
    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; ------------------------------------------------------------------------------
; TurnoDealer: Revela a carta oculta e compra ate atingir >= 17 pontos.
;              Aplica as passivas do Mentiroso (est. 4) e da Mafia (est. 5).
; ------------------------------------------------------------------------------
TurnoDealer:
    push r0
    push r1
    push r2
    push r5

    loadn r5, #0            ; Revela todas as cartas do dealer

    ; Estagio 5 (Chefe da Mafia): nao compra cartas (mantem 20 fixos)
    load r0, estagio
    loadn r1, #5
    cmp r0, r1
    jne TD_Normal

    call ImprimirMesa
    loadn r0, #880
    loadn r1, #strDealMafia
    loadn r2, #2304
    call ImprimeStr
    loadn r0, #960
    loadn r1, #strContTecla
    loadn r2, #2048
    call ImprimeStr
    call DigLetra
    jmp TD_Fim

  TD_Normal:
    call ImprimirMesa

    ; while (pontos_deal < 17) compra carta
  TD_While:
    load r0, pontos_deal
    loadn r1, #17
    cmp r0, r1
    jeg TD_FimWhile

    loadn r0, #880
    loadn r1, #strDealCompra
    loadn r2, #2816
    call ImprimeStr
    loadn r0, #960
    loadn r1, #strContTecla
    loadn r2, #2048
    call ImprimeStr
    call DigLetra

    call SortearCarta
    call AdicionarCartaDeal
    call ImprimirMesa
    jmp TD_While

  TD_FimWhile:
    ; Estagio 4 (O Mentiroso): se estourar (> limite), mente o placar para 20
    load r0, estagio
    loadn r1, #4
    cmp r0, r1
    jne TD_Encerra
    load r0, pontos_deal
    load r1, estouro_deal
    cmp r0, r1
    jel TD_Encerra

    loadn r0, #20
    store pontos_deal, r0
    call ImprimirMesa
    loadn r0, #880
    loadn r1, #strDealMentiu
    loadn r2, #2304
    call ImprimeStr
    loadn r0, #960
    loadn r1, #strContTecla
    loadn r2, #2048
    call ImprimeStr
    call DigLetra
    jmp TD_Fim

  TD_Encerra:
    loadn r0, #880
    loadn r1, #strDealFim
    loadn r2, #3584
    call ImprimeStr
    loadn r0, #960
    loadn r1, #strContTecla
    loadn r2, #2048
    call ImprimeStr
    call DigLetra

  TD_Fim:
    pop r5
    pop r2
    pop r1
    pop r0
    rts


; ==============================================================================
; PARTE 6: AVALIACAO DE COMBATE, CAMPANHA, INSTRUCOES E MAIN
; ==============================================================================

; ------------------------------------------------------------------------------
; AvaliarRodada: Compara placares, aplica dano no chefe (2x ou 3x) ou desconta
;                fichas do jogador, protegendo subtracoes contra underflow.
; Entrada:       r6 = 1 se jogador nao estourou | r6 = 0 se estourou
; ------------------------------------------------------------------------------
AvaliarRodada:
    push r0
    push r1
    push r2
    push r3
    push r4
    push r5

    loadn r5, #0
    call ImprimirMesa

    loadn r0, #840
    loadn r1, #strResTitulo
    loadn r2, #2816
    call ImprimeStr

    loadn r4, #0            ; Flag local: r4 = 1 (vitoria) | r4 = 0 (derrota)

    ; Verifica se jogador estourou
    loadn r3, #0
    cmp r6, r3
    jeq AR_JogEstourou
    load r0, pontos_jog
    loadn r1, #21
    cmp r0, r1
    jgr AR_JogEstourou

    ; Regra especial Estagio 5 (Chefe da Mafia: 20 fixo)
    load r0, estagio
    loadn r1, #5
    cmp r0, r1
    jne AR_RegrasNormais

    loadn r0, #20
    store pontos_deal, r0
    load r0, pontos_jog
    loadn r1, #21
    cmp r0, r1
    jeq AR_Mafia21
    loadn r1, #20
    cmp r0, r1
    jeq AR_Empate

    loadn r0, #920
    loadn r1, #strMotMafPerd
    loadn r2, #2304
    call ImprimeStr
    loadn r4, #0
    jmp AR_AplicaResultado

  AR_Mafia21:
    loadn r0, #920
    loadn r1, #strMotMaf21
    loadn r2, #2560
    call ImprimeStr
    loadn r4, #1
    jmp AR_AplicaResultado

  AR_JogEstourou:
    loadn r0, #920
    loadn r1, #strMotEst
    loadn r2, #2304
    call ImprimeStr
    loadn r4, #0
    jmp AR_AplicaResultado

  AR_RegrasNormais:
    load r0, pontos_deal
    load r1, estouro_deal
    cmp r0, r1
    jgr AR_DealEstourou

    load r0, pontos_jog
    load r1, pontos_deal
    cmp r0, r1
    jgr AR_JogMaior
    jeq AR_Empate

    loadn r0, #920
    loadn r1, #strMotPerd
    loadn r2, #2304
    call ImprimeStr
    loadn r4, #0
    jmp AR_AplicaResultado

  AR_DealEstourou:
    loadn r0, #920
    loadn r1, #strMotDealEst
    loadn r2, #2560
    call ImprimeStr
    loadn r4, #1
    jmp AR_AplicaResultado

  AR_JogMaior:
    loadn r0, #920
    loadn r1, #strMotVenc
    loadn r2, #2560
    call ImprimeStr
    loadn r4, #1
    jmp AR_AplicaResultado

  AR_Empate:
    loadn r0, #920
    loadn r1, #strMotEmp
    loadn r2, #3584
    call ImprimeStr
    jmp AR_EsperaFim

  AR_AplicaResultado:
    loadn r3, #1
    cmp r4, r3
    jne AR_Derrota

    ; Calcula dano: bj_natural ? (aposta * 3) : (aposta * 2)
    load r1, aposta
    load r2, bj_natural
    cmp r2, r3
    jeq AR_Dano3x
    loadn r3, #2
    mul r1, r1, r3
    jmp AR_SubtraiHP
  AR_Dano3x:
    loadn r3, #3
    mul r1, r1, r3

  AR_SubtraiHP:
    ; Compara antes de subtrair para evitar underflow em 16 bits sem sinal
    load r2, hp_chefe
    cmp r2, r1
    jel AR_ZeraHP
    sub r2, r2, r1
    jmp AR_SalvaHP
  AR_ZeraHP:
    loadn r2, #0
  AR_SalvaHP:
    store hp_chefe, r2

    loadn r0, #1000
    loadn r1, #strDanoCaus
    loadn r2, #2560
    call ImprimeStr
    load r1, aposta
    load r2, bj_natural
    loadn r3, #1
    cmp r2, r3
    jeq AR_Imp3x
    loadn r3, #2
    mul r1, r1, r3
    jmp AR_ImpDanoNum
  AR_Imp3x:
    loadn r3, #3
    mul r1, r1, r3
  AR_ImpDanoNum:
    loadn r2, #2560
    call ImprimeNum

    ; Aplica bonus de +20 fichas no Blackjack Natural
    load r2, bj_natural
    loadn r3, #1
    cmp r2, r3
    jne AR_EsperaFim
    load r1, fichas
    loadn r2, #20
    add r1, r1, r2
    store fichas, r1
    loadn r0, #1040
    loadn r1, #strBonusBJ
    loadn r2, #2816
    call ImprimeStr
    jmp AR_EsperaFim

  AR_Derrota:
    ; Desconta aposta das fichas com protecao contra underflow
    load r1, fichas
    load r2, aposta
    cmp r1, r2
    jel AR_ZeraFichas
    sub r1, r1, r2
    jmp AR_SalvaFichas
  AR_ZeraFichas:
    loadn r1, #0
  AR_SalvaFichas:
    store fichas, r1

    loadn r0, #1000
    loadn r1, #strPerdeuFic
    loadn r2, #2304
    call ImprimeStr
    load r1, aposta
    call ImprimeNum

  AR_EsperaFim:
    loadn r0, #1120
    loadn r1, #strContTecla
    loadn r2, #2048
    call ImprimeStr
    call DigLetra

    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; ------------------------------------------------------------------------------
; DerrotaImpossivel: Verifica se fichas == 0.
; Saida:             r0 = 1 se derrota matematica | r0 = 0 se ainda pode vencer
; ------------------------------------------------------------------------------
DerrotaImpossivel:
    push r1
    push r2
    load r1, fichas
    loadn r2, #0
    cmp r1, r2
    jel DI_Sim

  DI_Nao:
    loadn r0, #0
    jmp DI_Fim
  DI_Sim:
    loadn r0, #1
  DI_Fim:
    pop r2
    pop r1
    rts

; ------------------------------------------------------------------------------
; LerSimNao: Le 'Y' ou 'N' (maiusculo ou minusculo) do jogador
; Saida:     r0 = 'Y' ou 'N'
; ------------------------------------------------------------------------------
LerSimNao:
    push r1
  LSN_Loop:
    call DigLetra
    load r0, letra
    loadn r1, #'y'
    cmp r0, r1
    jeq LSN_Sim
    loadn r1, #'Y'
    cmp r0, r1
    jeq LSN_Sim
    loadn r1, #'n'
    cmp r0, r1
    jeq LSN_Nao
    loadn r1, #'N'
    cmp r0, r1
    jeq LSN_Nao
    jmp LSN_Loop
  LSN_Sim:
    loadn r0, #'Y'
    jmp LSN_Fim
  LSN_Nao:
    loadn r0, #'N'
  LSN_Fim:
    pop r1
    rts

; ------------------------------------------------------------------------------
; JogarCampanha: Controla toda a progressao dos 5 chefes, recompensas,
;                tela de Game Over (com retry) e tela de Vitoria Final.
; ------------------------------------------------------------------------------
JogarCampanha:
    push r0
    push r1
    push r2
    push r6

  JC_ResetCampanha:
    loadn r0, #1
    store estagio, r0
    store cargas_espiar, r0
    store cargas_trocar, r0
    loadn r0, #150
    store fichas, r0
    call ObterHpInicialChefe
    store hp_chefe, r0

  JC_WhileEstagio:
    load r0, estagio
    loadn r1, #5
    cmp r0, r1
    jgr JC_VitoriaFinal

    call EscolherAposta
    call PrepararRodada
    call TurnoJogador       ; Retorna r6 = 1 (ok) ou r6 = 0 (estourou)

    loadn r1, #1
    cmp r6, r1
    jne JC_Avalia
    call TurnoDealer

  JC_Avalia:
    call AvaliarRodada

    ; Verifica se o chefe atual foi derrotado (hp_chefe == 0)
    load r0, hp_chefe
    loadn r1, #0
    cmp r0, r1
    jel JC_ChefeDerrotado

    ; Verifica se o jogador ficou sem recursos matematicos para vencer
    call DerrotaImpossivel
    loadn r1, #1
    cmp r0, r1
    jeq JC_GameOver

    jmp JC_WhileEstagio

  JC_ChefeDerrotado:
    call ApagaTela
    loadn r0, #280
    loadn r1, #strDerrotou
    loadn r2, #2560
    call ImprimeStr
    call ObterNomeChefe
    loadn r2, #2816
    call ImprimeStr

    load r0, estagio
    loadn r1, #5
    cmp r0, r1
    jeq JC_AvancaFinal

    ; Entrega recompensas dos estagios 1 a 4 (fichas + 1 Espiar + 1 Trocar)
    call ObterPremioChefe
    load r1, fichas
    add r1, r1, r0
    store fichas, r1

    load r1, cargas_espiar
    inc r1
    store cargas_espiar, r1
    load r1, cargas_trocar
    inc r1
    store cargas_trocar, r1

    loadn r0, #360
    loadn r1, #strRecomp1
    loadn r2, #3584
    call ImprimeStr
    call ObterPremioChefe
    loadn r1, #0
    add r1, r0, r1
    loadn r0, #373          ; Coluna exata apos "RECOMPENSA: +" (360 + 13)
    call ImprimeNum
    loadn r1, #strRecomp2
    call ImprimeStr

    loadn r0, #520
    loadn r1, #strContTecla
    loadn r2, #2048
    call ImprimeStr
    call DigLetra

    load r0, estagio
    inc r0
    store estagio, r0
    call ObterHpInicialChefe
    store hp_chefe, r0
    jmp JC_WhileEstagio

  JC_AvancaFinal:
    loadn r0, #520
    loadn r1, #strContTecla
    loadn r2, #2048
    call ImprimeStr
    call DigLetra

    load r0, estagio
    inc r0
    store estagio, r0
    jmp JC_WhileEstagio

  JC_GameOver:
    call ApagaTela
    loadn r0, #320
    loadn r1, #strGameOver1
    loadn r2, #2304
    call ImprimeStr
    loadn r0, #400
    loadn r1, #strGameOver2
    loadn r2, #0
    call ImprimeStr
    loadn r0, #520
    loadn r1, #strJogarNov
    loadn r2, #2816
    call ImprimeStr

    call LerSimNao
    loadn r1, #'Y'
    cmp r0, r1
    jeq JC_ResetCampanha
    jmp JC_Fim

  JC_VitoriaFinal:
    call ApagaTela
    loadn r0, #280
    loadn r1, #strSepDuplo
    loadn r2, #2816
    call ImprimeStr
    loadn r0, #360
    loadn r1, #strVitoria1
    loadn r2, #2560
    call ImprimeStr
    loadn r0, #440
    loadn r1, #strVitoria2
    loadn r2, #3584
    call ImprimeStr
    loadn r0, #520
    loadn r1, #strFichasFin
    loadn r2, #0
    call ImprimeStr
    load r1, fichas
    loadn r2, #2816
    call ImprimeNum
    loadn r0, #600
    loadn r1, #strSepDuplo
    loadn r2, #2816
    call ImprimeStr
    loadn r0, #720
    loadn r1, #strContTecla
    loadn r2, #2048
    call ImprimeStr
    call DigLetra

  JC_Fim:
    pop r6
    pop r2
    pop r1
    pop r0
    rts

; ------------------------------------------------------------------------------
; MostrarInstrucoes: Exibe o resumo das regras de combate e habilidades dos chefes
; ------------------------------------------------------------------------------
MostrarInstrucoes:
    push r0
    push r1
    push r2

    call ApagaTela
    loadn r0, #0
    loadn r1, #strSepDuplo
    loadn r2, #2816
    call ImprimeStr
    loadn r0, #40
    loadn r1, #strInstTit
    loadn r2, #3584
    call ImprimeStr
    loadn r0, #80
    loadn r1, #strSepDuplo
    loadn r2, #2816
    call ImprimeStr

    loadn r0, #160
    loadn r1, #strInst1
    loadn r2, #0
    call ImprimeStr
    loadn r0, #200
    loadn r1, #strInst2
    call ImprimeStr
    loadn r0, #240
    loadn r1, #strInst3
    call ImprimeStr
    loadn r0, #280
    loadn r1, #strInst4
    call ImprimeStr
    loadn r0, #320
    loadn r1, #strInst5
    call ImprimeStr

    loadn r0, #400
    loadn r1, #strSepSimples
    loadn r2, #2048
    call ImprimeStr
    loadn r0, #440
    loadn r1, #strInst6
    loadn r2, #2304
    call ImprimeStr

    loadn r0, #520
    loadn r1, #strInst7
    loadn r2, #0
    call ImprimeStr
    loadn r0, #560
    loadn r1, #strInst8
    call ImprimeStr
    loadn r0, #600
    loadn r1, #strInst9
    call ImprimeStr
    loadn r0, #640
    loadn r1, #strInst10
    call ImprimeStr
    loadn r0, #680
    loadn r1, #strInst11
    call ImprimeStr

    loadn r0, #800
    loadn r1, #strSepDuplo
    loadn r2, #2816
    call ImprimeStr
    loadn r0, #880
    loadn r1, #strContTecla
    loadn r2, #2048
    call ImprimeStr
    call DigLetra

    pop r2
    pop r1
    pop r0
    rts

; ------------------------------------------------------------------------------
; main: Inicializa a seed e gerencia o Menu Principal do jogo
; ------------------------------------------------------------------------------
main:
    loadn r0, #1337
    store seed, r0

  Menu_Loop:
    call ApagaTela

    loadn r0, #120
    loadn r1, #strSepDuplo
    loadn r2, #2816
    call ImprimeStr

    loadn r0, #160
    loadn r1, #strMenuTit
    loadn r2, #3584
    call ImprimeStr

    loadn r0, #200
    loadn r1, #strSepDuplo
    loadn r2, #2816
    call ImprimeStr

    loadn r0, #320
    loadn r1, #strMenu1
    loadn r2, #2560
    call ImprimeStr

    loadn r0, #400
    loadn r1, #strMenu2
    loadn r2, #0
    call ImprimeStr

    loadn r0, #480
    loadn r1, #strMenu0
    loadn r2, #2304
    call ImprimeStr

    loadn r0, #600
    loadn r1, #strSepSimples
    loadn r2, #2048
    call ImprimeStr

    loadn r0, #680
    loadn r1, #strMenuEsc
    loadn r2, #2816
    call ImprimeStr

    call DigLetra
    load r0, letra

    loadn r1, #'1'
    cmp r0, r1
    jeq Menu_Jogar

    loadn r1, #'2'
    cmp r0, r1
    jeq Menu_Inst

    loadn r1, #'0'
    cmp r0, r1
    jeq Menu_Sair

    jmp Menu_Loop

  Menu_Jogar:
    call JogarCampanha
    jmp Menu_Loop

  Menu_Inst:
    call MostrarInstrucoes
    jmp Menu_Loop

  Menu_Sair:
    call ApagaTela
    loadn r0, #520
    loadn r1, #strSaindo
    loadn r2, #2304
    call ImprimeStr
    halt