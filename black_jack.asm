; ============================================================================
; BLACKJACK (21) - Processador ICMC (16 bits)
; Tela: 40 colunas x 30 linhas (posicoes 0..1199)
; ============================================================================

jmp main

; ============================================================================
; SECAO DE VARIAVEIS E STRINGS
; ============================================================================

; --- Economia e placar ---
Saldo: var #1
  static Saldo, #100

Aposta: var #1
  static Aposta, #10

ApostaMin: var #1
  static ApostaMin, #10

ApostaPasso: var #1
  static ApostaPasso, #10

Vitorias: var #1
  static Vitorias, #0

Derrotas: var #1
  static Derrotas, #0

Empates: var #1
  static Empates, #0

; --- Controle de estado e aleatoriedade ---
SeedPRNG: var #1
  static SeedPRNG, #37

; EstadoJogo: 0=Aposta, 1=Turno Jogador, 2=Turno Dealer, 3=Fim Rodada
EstadoJogo: var #1
  static EstadoJogo, #0

; --- Baralho (52 cartas: 0..51) e maos ---
Baralho: var #52
TopoBaralho: var #1
  static TopoBaralho, #0

MaoJogador: var #12
QtdJogador: var #1
  static QtdJogador, #0

PontosJogador: var #1
  static PontosJogador, #0

MaoDealer: var #12
QtdDealer: var #1
  static QtdDealer, #0

PontosDealer: var #1
  static PontosDealer, #0

; 1 = segunda carta do dealer oculta, 0 = revelada
DealerOculto: var #1
  static DealerOculto, #1

; --- Tabelas e moldes das cartas 5x5 ---
TabRanks:   string "A23456789TJQK"
TabNaipes:  string "COEP"
StrCardTop: string "+---+"
StrCardMid: string "|   |"
StrCardHid: string "|###|"

; --- Strings da Tela Inicial ---
StrIniLin:  string "===================================="
StrIniTit:  string "B L A C K J A C K  ( 2 1 )"
StrIniC1:   string "+-----+   +-----+"
StrIniC2:   string "|A    |   |K    |"
StrIniC3:   string "|  *  |   |  +  |"
StrIniC4:   string "|    A|   |    K|"
StrIniC5:   string "+-----+   +-----+"
StrIniObj1: string "CHEGUE O MAIS PERTO DE 21 SEM ESTOURAR"
StrIniObj2: string "E SUPERE A MAO DO DEALER PARA VENCER"
StrIniCtrl: string "CONTROLES NA MESA:"
StrIniCmd1: string "[H] PEDIR CARTA      [S] PARAR"
StrIniCmd2: string "[+][-] APOSTA        [Q] SAIR"
StrIniEnt:  string ">> PRESSIONE ENTER PARA JOGAR <<"

; --- Strings da Mesa Principal ---
StrMesaTit:     string "BLACKJACK 21"
StrSaldo:       string "SALDO: $"
StrDealer:      string "DEALER"
StrJogador:     string "JOGADOR"
StrPontos:      string "PONTOS:"
StrAposta:      string "APOSTA: $"
StrVit:         string "VIT:"
StrDer:         string "DER:"
StrStatus:      string "STATUS:"
StrMsgPronta:   string "MESA PRONTA! [M] MENU  [Q] SAIR"
StrMsgAposta:   string "AJUSTE APOSTA [+][-] E [ENTER]"
StrMsgTurnoJog: string "SUA VEZ: [H] PEDIR OU [S] PARAR"
StrMsgSemSaldo: string "SALDO INSUFICIENTE PARA A APOSTA!"
StrMsgEstourou: string "ESTOUROU! DEALER VENCEU! [ENTER] NOVA"
StrMsgVenceu:   string "VOCE VENCEU! [ENTER] NOVA RODADA"
StrMsgEmpate:   string "EMPATE! APOSTA DEVOLVIDA. [ENTER]"
StrMsgDerrota:  string "DEALER VENCEU! [ENTER] NOVA RODADA"
StrMsgLimCart:  string "LIMITE DE 6 CARTAS! USE [S] PARAR"
StrCmdTit:      string "COMANDOS:"
StrCmd1:        string "[H] PEDIR CARTA    [S] PARAR"
StrCmd2:        string "[+] [-] APOSTA     [ENTER] CONFIRMAR"
StrCmd3:        string "[M] MENU INICIAL   [Q] SAIR"

; --- Strings da Tela de Game Over e Saida ---
StrGO1:   string "GAME OVER - SALDO ZERADO!"
StrGO2:   string "[ENTER] REINICIAR   [Q] SAIR"
StrGOEmp: string "EMP:"
StrSair1: string "OBRIGADO POR JOGAR BLACKJACK 21!"
StrSair2: string "EXECUCAO FINALIZADA (HALT)."

; ============================================================================
; BLOCO PRINCIPAL (MAIN)
; ============================================================================

main:

MenuPrincipal:
  call InicializaJogo         ; Garante reinicio limpo ao iniciar ou voltar [M]
  call TelaInicial            ; Exibe abertura e aguarda ENTER (gera entropia)

InicioMesa:
  call DesenhaTelaJogo        ; Desenha layout fixo da mesa 40x30
  call EmbaralhaBaralho       ; Embaralha baralho com a entropia acumulada
  call AtualizaHUD            ; Atualiza Saldo, Aposta, Pontos e Placar

  loadn r0, #StrMsgAposta
  loadn r1, #2816             ; Amarelo
  call MostraStatus

LoopPrincipal:
  call LerTecla               ; Retorna codigo ASCII em r0 (atualiza SeedPRNG)

  ; Tecla 'q' (113) ou 'Q' (81) -> Encerra o jogo
  loadn r1, #113
  cmp r0, r1
  jeq FimJogo
  loadn r1, #81
  cmp r0, r1
  jeq FimJogo

  ; Tecla 'm' (109) ou 'M' (77) -> Volta ao menu inicial (reinicia mesa limpa)
  loadn r1, #109
  cmp r0, r1
  jeq MenuPrincipal
  loadn r1, #77
  cmp r0, r1
  jeq MenuPrincipal

  ; Despacho conforme o estado atual do jogo
  load r1, EstadoJogo
  loadn r2, #0
  cmp r1, r2
  jeq FaseAposta

  loadn r2, #1
  cmp r1, r2
  jeq FaseJogador

  loadn r2, #3
  cmp r1, r2
  jeq FaseFimRodada

  jmp LoopPrincipal

; --- EstadoJogo == 0: Ajuste de aposta e distribuicao inicial ---
FaseAposta:
  ; '+' (43) -> Aumenta aposta em ApostaPasso ate o limite de Saldo
  loadn r1, #43
  cmp r0, r1
  jeq Aposta_Aumenta

  ; '-' (45) -> Diminui aposta em ApostaPasso ate o limite de ApostaMin
  loadn r1, #45
  cmp r0, r1
  jeq Aposta_Diminui

  ; ENTER (13 ou 10) -> Confirma aposta e distribui as cartas iniciais
  loadn r1, #13
  cmp r0, r1
  jeq Aposta_Confirmar
  loadn r1, #10
  cmp r0, r1
  jeq Aposta_Confirmar

  jmp LoopPrincipal

Aposta_Aumenta:
  load r1, Aposta
  load r2, ApostaPasso
  load r3, Saldo
  add r4, r1, r2              ; r4 = Aposta + ApostaPasso
  cmp r4, r3
  jgr Aposta_LimMax           ; Se passou do saldo, limita ao saldo
  store Aposta, r4
  jmp Aposta_Atualiza

Aposta_LimMax:
  store Aposta, r3
  jmp Aposta_Atualiza

Aposta_Diminui:
  load r1, Aposta
  load r2, ApostaPasso
  load r3, ApostaMin
  add r4, r3, r2              ; r4 = ApostaMin + ApostaPasso (evita underflow)
  cmp r1, r4
  jle Aposta_LimMin           ; Se Aposta < ApostaMin + Passo, fixa no minimo
  sub r1, r1, r2
  store Aposta, r1
  jmp Aposta_Atualiza

Aposta_LimMin:
  store Aposta, r3

Aposta_Atualiza:
  call AtualizaHUD
  jmp LoopPrincipal

Aposta_Confirmar:
  load r1, Saldo
  load r2, Aposta
  cmp r1, r2
  jle Aposta_SemSaldo         ; Se Saldo < Aposta, impede inicio da rodada

  call IniciaRodada
  jmp LoopPrincipal

Aposta_SemSaldo:
  loadn r0, #StrMsgSemSaldo
  loadn r1, #2304             ; Vermelho
  call MostraStatus
  jmp LoopPrincipal

; --- EstadoJogo == 1: Turno do Jogador ([H] Hit / [S] Stand) ---
FaseJogador:
  ; 'h' (104) ou 'H' (72) -> Pedir carta (HIT)
  loadn r1, #104
  cmp r0, r1
  jeq Jogador_Hit
  loadn r1, #72
  cmp r0, r1
  jeq Jogador_Hit

  ; 's' (115) ou 'S' (83) -> Parar (STAND)
  loadn r1, #115
  cmp r0, r1
  jeq Jogador_Stand
  loadn r1, #83
  cmp r0, r1
  jeq Jogador_Stand

  jmp LoopPrincipal

Jogador_Hit:
  ; Respeita limite visual de 6 cartas na linha
  load r1, QtdJogador
  loadn r2, #6
  cmp r1, r2
  jeg Jogador_HitLim

  call DarCartaJogador

  loadn r0, #MaoJogador
  load r1, QtdJogador
  call CalculaPontos
  store PontosJogador, r0

  call DesenhaMaoJogador
  call AtualizaHUD

  ; Verifica estouro (> 21) ou 21 exato
  load r1, PontosJogador
  loadn r2, #21
  cmp r1, r2
  jgr Jogador_Estourou
  jeq Jogador_Stand

  jmp LoopPrincipal

Jogador_HitLim:
  loadn r0, #StrMsgLimCart
  loadn r1, #2816             ; Amarelo
  call MostraStatus
  jmp LoopPrincipal

Jogador_Estourou:
  ; Revela a carta oculta do Dealer e contabiliza derrota
  loadn r1, #0
  store DealerOculto, r1
  call DesenhaMaoDealer

  load r1, Derrotas
  inc r1
  store Derrotas, r1

  loadn r1, #3
  store EstadoJogo, r1
  call AtualizaHUD

  loadn r0, #StrMsgEstourou
  loadn r1, #2304             ; Vermelho
  call MostraStatus
  jmp LoopPrincipal

Jogador_Stand:
  loadn r1, #2
  store EstadoJogo, r1
  call TurnoDealer
  jmp LoopPrincipal

; --- EstadoJogo == 3: Fim da rodada (aguarda ENTER para nova rodada/Game Over) ---
FaseFimRodada:
  loadn r1, #13
  cmp r0, r1
  jeq FimRod_CheckSaldo
  loadn r1, #10
  cmp r0, r1
  jeq FimRod_CheckSaldo

  jmp LoopPrincipal

FimRod_CheckSaldo:
  load r1, Saldo
  load r2, ApostaMin
  cmp r1, r2
  jle FimRod_GameOver         ; Se Saldo < ApostaMin, faliu -> Game Over

  ; Ajusta Aposta = Saldo caso Aposta > Saldo
  load r2, Aposta
  cmp r2, r1
  jel FimRod_ApostaOk
  store Aposta, r1

FimRod_ApostaOk:
  ; Limpa areas de cartas e reseta variaveis da rodada
  call LimpaAreaDealer
  call LimpaAreaJogador

  loadn r1, #0
  store QtdJogador, r1
  store QtdDealer, r1
  store PontosJogador, r1
  store PontosDealer, r1
  store EstadoJogo, r1

  loadn r1, #1
  store DealerOculto, r1

  call AtualizaHUD

  loadn r0, #StrMsgAposta
  loadn r1, #2816             ; Amarelo
  call MostraStatus
  jmp LoopPrincipal

FimRod_GameOver:
  call TelaGameOver

GameOver_Loop:
  call LerTecla

  ; ENTER (13 ou 10) -> Reinicia sessao limpa
  loadn r1, #13
  cmp r0, r1
  jeq GameOver_Reinicia
  loadn r1, #10
  cmp r0, r1
  jeq GameOver_Reinicia

  ; 'q' (113) ou 'Q' (81) -> Encerra jogo
  loadn r1, #113
  cmp r0, r1
  jeq FimJogo
  loadn r1, #81
  cmp r0, r1
  jeq FimJogo

  jmp GameOver_Loop

GameOver_Reinicia:
  call InicializaJogo
  jmp InicioMesa

FimJogo:
  call TelaSaida
  jmp FimPrograma

; ============================================================================
; SUB-ROTINAS DE CONTROLE DO JOGO
; ============================================================================

; ----------------------------------------------------------------------------
; InicializaJogo
; Entrada: nenhuma
; Saida: nenhuma (reseta variaveis de sessao na memoria)
; Alterados internamente: r0
; ----------------------------------------------------------------------------
InicializaJogo:
  push r0

  loadn r0, #100
  store Saldo, r0

  loadn r0, #10
  store Aposta, r0

  loadn r0, #0
  store Vitorias, r0
  store Derrotas, r0
  store Empates, r0
  store EstadoJogo, r0
  store TopoBaralho, r0
  store QtdJogador, r0
  store PontosJogador, r0
  store QtdDealer, r0
  store PontosDealer, r0

  loadn r0, #1
  store DealerOculto, r0

  pop r0
  rts

; ----------------------------------------------------------------------------
; IniciaRodada
; Entrada: nenhuma (assume Saldo >= Aposta)
; Saida: nenhuma (desconta aposta, distribui 2 cartas para cada lado,
;        calcula pontos, desenha maos e dispara TurnoDealer se 21 natural)
; Alterados internamente: r0, r1, r2
; ----------------------------------------------------------------------------
IniciaRodada:
  push r0
  push r1
  push r2

  ; Desconta Aposta do Saldo
  load r0, Saldo
  load r1, Aposta
  sub r0, r0, r1
  store Saldo, r0

  ; Limpa maos e oculta segunda carta do dealer
  loadn r0, #0
  store QtdJogador, r0
  store QtdDealer, r0
  store PontosJogador, r0
  store PontosDealer, r0

  loadn r0, #1
  store DealerOculto, r0

  ; Distribuicao inicial: 2 cartas para o Jogador e 2 para o Dealer
  call DarCartaJogador
  call DarCartaDealer
  call DarCartaJogador
  call DarCartaDealer

  ; Calcula pontuacoes iniciais
  loadn r0, #MaoJogador
  load r1, QtdJogador
  call CalculaPontos
  store PontosJogador, r0

  loadn r0, #MaoDealer
  load r1, QtdDealer
  call CalculaPontos
  store PontosDealer, r0

  ; Desenha as cartas na mesa
  call DesenhaMaoDealer
  call DesenhaMaoJogador

  ; Se jogador ja recebeu 21 natural, avanca automaticamente para o Dealer
  load r0, PontosJogador
  loadn r1, #21
  cmp r0, r1
  jeq IniciaRod_Natural

  ; Caso normal: Turno do Jogador
  loadn r0, #1
  store EstadoJogo, r0

  call AtualizaHUD

  loadn r0, #StrMsgTurnoJog
  loadn r1, #3584             ; Aqua
  call MostraStatus
  jmp IniciaRod_Fim

IniciaRod_Natural:
  loadn r0, #2
  store EstadoJogo, r0
  call TurnoDealer

IniciaRod_Fim:
  pop r2
  pop r1
  pop r0
  rts

; ----------------------------------------------------------------------------
; TurnoDealer
; Entrada: nenhuma
; Saida: nenhuma (revela carta oculta do Dealer, compra ate >= 17 ou 6 cartas
;        e chama ResolveRodada)
; Alterados internamente: r0, r1
; ----------------------------------------------------------------------------
TurnoDealer:
  push r0
  push r1

  ; Revela a segunda carta do Dealer e atualiza HUD com pontos reais
  loadn r0, #0
  store DealerOculto, r0
  call DesenhaMaoDealer
  call AtualizaHUD

TurnoDealer_Loop:
  ; Para se PontosDealer >= 17
  load r0, PontosDealer
  loadn r1, #17
  cmp r0, r1
  jeg TurnoDealer_Fim

  ; Para se QtdDealer >= 6 (limite visual)
  load r0, QtdDealer
  loadn r1, #6
  cmp r0, r1
  jeg TurnoDealer_Fim

  ; Compra carta para o Dealer, recalcula e redesenha
  call DarCartaDealer

  loadn r0, #MaoDealer
  load r1, QtdDealer
  call CalculaPontos
  store PontosDealer, r0

  call DesenhaMaoDealer
  call AtualizaHUD
  jmp TurnoDealer_Loop

TurnoDealer_Fim:
  call ResolveRodada

  pop r1
  pop r0
  rts

; ----------------------------------------------------------------------------
; ResolveRodada
; Entrada: nenhuma (usa PontosJogador, PontosDealer, Aposta e Saldo)
; Saida: nenhuma (paga aposta, atualiza placar/HUD/status e muda EstadoJogo=3)
; Alterados internamente: r0, r1, r2, r3
; ----------------------------------------------------------------------------
ResolveRodada:
  push r0
  push r1
  push r2
  push r3

  load r0, PontosJogador
  load r1, PontosDealer

  ; Se Dealer estourou (> 21) -> Vitoria do Jogador
  loadn r2, #21
  cmp r1, r2
  jgr Resolve_Vitoria

  ; Compara PontosJogador com PontosDealer
  cmp r0, r1
  jgr Resolve_Vitoria
  jeq Resolve_Empate

Resolve_Derrota:
  load r2, Derrotas
  inc r2
  store Derrotas, r2

  loadn r0, #StrMsgDerrota
  loadn r1, #2304             ; Vermelho
  call MostraStatus
  jmp Resolve_Fim

Resolve_Vitoria:
  ; Soma Aposta * 2 ao Saldo (Aposta ja foi descontada no inicio da rodada)
  load r2, Aposta
  add r2, r2, r2
  load r3, Saldo
  add r3, r3, r2
  store Saldo, r3

  load r2, Vitorias
  inc r2
  store Vitorias, r2

  loadn r0, #StrMsgVenceu
  loadn r1, #512              ; Verde
  call MostraStatus
  jmp Resolve_Fim

Resolve_Empate:
  ; Devolve Aposta ao Saldo
  load r2, Aposta
  load r3, Saldo
  add r3, r3, r2
  store Saldo, r3

  load r2, Empates
  inc r2
  store Empates, r2

  loadn r0, #StrMsgEmpate
  loadn r1, #2816             ; Amarelo
  call MostraStatus

Resolve_Fim:
  loadn r0, #3
  store EstadoJogo, r0
  call AtualizaHUD

  pop r3
  pop r2
  pop r1
  pop r0
  rts

; ----------------------------------------------------------------------------
; LerTecla
; Entrada: nenhuma
; Saida: r0 (codigo ASCII da tecla pressionada)
; Alterados internamente: r1, r2 (atualiza SeedPRNG na memoria)
; ----------------------------------------------------------------------------
LerTecla:
  push r1
  push r2

  loadn r1, #255              ; 255 = nenhuma tecla pressionada
  load r2, SeedPRNG

LerTecla_Loop:
  inc r2                      ; Acumula entropia enquanto aguarda o jogador
  inchar r0
  cmp r0, r1
  jeq LerTecla_Loop

  store SeedPRNG, r2

  pop r2
  pop r1
  rts

; ============================================================================
; SUB-ROTINAS DE BARALHO, PRNG E PONTUACAO
; ============================================================================

; ----------------------------------------------------------------------------
; ProximoRand
; Entrada: nenhuma
; Saida: r0 (numero pseudoaleatorio em 0..511; atualiza SeedPRNG sem overflow)
; Alterados internamente: r1, r2
; ----------------------------------------------------------------------------
ProximoRand:
  push r1
  push r2

  ; LCG seguro em 16 bits (periodo 2048):
  ; Seed = ((Seed & 2047) * 29 + 13) & 2047 (max 59376 < 65535 -> sem overflow)
  load r0, SeedPRNG
  loadn r2, #2047
  and r0, r0, r2
  loadn r1, #29
  mul r0, r0, r1
  loadn r1, #13
  add r0, r0, r1
  and r0, r0, r2
  store SeedPRNG, r0

  ; Descarta os 2 bits baixos para melhorar distribuicao no mod
  loadn r1, #4
  div r0, r0, r1

  pop r2
  pop r1
  rts

; ----------------------------------------------------------------------------
; EmbaralhaBaralho
; Entrada: nenhuma
; Saida: nenhuma (preenche Baralho[0..51], embaralha via Fisher-Yates
;        e zera TopoBaralho)
; Alterados internamente: r0, r1, r2, r3, r4, r5, r6, r7
; ----------------------------------------------------------------------------
EmbaralhaBaralho:
  push r0
  push r1
  push r2
  push r3
  push r4
  push r5
  push r6
  push r7

  ; Preenche Baralho[0..51] com 0..51
  loadn r0, #Baralho
  loadn r1, #0
  loadn r2, #52

Embaralha_Fill:
  add r3, r0, r1
  storei r3, r1
  inc r1
  cmp r1, r2
  jne Embaralha_Fill

  ; Embaralhamento Fisher-Yates: i = 51 ate 1
  loadn r1, #51
  loadn r4, #Baralho

Embaralha_FY:
  mov r2, r1
  inc r2                      ; r2 = i + 1 (intervalo 0..i)
  call ProximoRand            ; r0 = pseudoaleatorio
  mod r3, r0, r2              ; r3 = j em 0..i

  ; Troca Baralho[i] <-> Baralho[j]
  add r5, r4, r1              ; r5 = &Baralho[i]
  add r6, r4, r3              ; r6 = &Baralho[j]
  loadi r0, r5                ; r0 = Baralho[i]
  loadi r7, r6                ; r7 = Baralho[j]
  storei r5, r7               ; Baralho[i] = val_j
  storei r6, r0               ; Baralho[j] = val_i

  dec r1
  loadn r0, #0
  cmp r1, r0
  jne Embaralha_FY

  ; Zera o topo do baralho
  loadn r0, #0
  store TopoBaralho, r0

  pop r7
  pop r6
  pop r5
  pop r4
  pop r3
  pop r2
  pop r1
  pop r0
  rts

; ----------------------------------------------------------------------------
; CompraCarta
; Entrada: nenhuma
; Saida: r0 (codigo da proxima carta 0..51; incrementa TopoBaralho)
; Alterados internamente: r1, r2
; ----------------------------------------------------------------------------
CompraCarta:
  push r1
  push r2

  load r1, TopoBaralho
  loadn r2, #52
  cmp r1, r2
  jle CompraCarta_Ok          ; Se TopoBaralho < 52, compra normalmente

  call EmbaralhaBaralho       ; Baralho acabou: reembaralha e zera topo
  load r1, TopoBaralho

CompraCarta_Ok:
  loadn r2, #Baralho
  add r2, r2, r1
  loadi r0, r2                ; r0 = Baralho[TopoBaralho]

  inc r1
  store TopoBaralho, r1

  pop r2
  pop r1
  rts

; ----------------------------------------------------------------------------
; DarCartaJogador
; Entrada: nenhuma
; Saida: nenhuma (adiciona 1 carta a MaoJogador se QtdJogador < 12)
; Alterados internamente: r0, r1, r2
; ----------------------------------------------------------------------------
DarCartaJogador:
  push r0
  push r1
  push r2

  load r1, QtdJogador
  loadn r2, #12
  cmp r1, r2
  jeg DarCartaJog_Fim         ; Protecao contra estouro do vetor MaoJogador

  call CompraCarta            ; Carta em r0
  loadn r2, #MaoJogador
  add r2, r2, r1
  storei r2, r0

  inc r1
  store QtdJogador, r1

DarCartaJog_Fim:
  pop r2
  pop r1
  pop r0
  rts

; ----------------------------------------------------------------------------
; DarCartaDealer
; Entrada: nenhuma
; Saida: nenhuma (adiciona 1 carta a MaoDealer se QtdDealer < 12)
; Alterados internamente: r0, r1, r2
; ----------------------------------------------------------------------------
DarCartaDealer:
  push r0
  push r1
  push r2

  load r1, QtdDealer
  loadn r2, #12
  cmp r1, r2
  jeg DarCartaDlr_Fim         ; Protecao contra estouro do vetor MaoDealer

  call CompraCarta            ; Carta em r0
  loadn r2, #MaoDealer
  add r2, r2, r1
  storei r2, r0

  inc r1
  store QtdDealer, r1

DarCartaDlr_Fim:
  pop r2
  pop r1
  pop r0
  rts

; ----------------------------------------------------------------------------
; CalculaPontos
; Entrada: r0 = endereco do vetor da mao, r1 = quantidade de cartas
; Saida: r0 = soma total da mao (com reducao automatica de Ases 11 -> 1)
; Alterados internamente: r1, r2, r3, r4, r5, r6, r7
; ----------------------------------------------------------------------------
CalculaPontos:
  push r1
  push r2
  push r3
  push r4
  push r5
  push r6
  push r7

  mov r4, r0                  ; r4 = ponteiro atual na mao
  mov r5, r1                  ; r5 = cartas restantes
  loadn r2, #0                ; r2 = soma acumulada
  loadn r3, #0                ; r3 = quantidade de Ases valendo 11

CalcPts_Loop:
  loadn r6, #0
  cmp r5, r6
  jeq CalcPts_Ases            ; Terminou de somar todas as cartas

  loadi r7, r4                ; r7 = codigo da carta (0..51)
  loadn r6, #13
  mod r7, r7, r6              ; r7 = rank (0=As, 1..8=2..9, 9..12=10/J/Q/K)

  ; rank == 0 -> As (vale 11 inicialmente)
  loadn r6, #0
  cmp r7, r6
  jeq CalcPts_As

  ; rank < 9 -> cartas numericas 2..9 (valor = rank + 1)
  loadn r6, #9
  cmp r7, r6
  jle CalcPts_Num

  ; rank 9..12 -> 10, J, Q, K (valem 10)
  loadn r6, #10
  add r2, r2, r6
  jmp CalcPts_Prox

CalcPts_As:
  loadn r6, #11
  add r2, r2, r6
  inc r3
  jmp CalcPts_Prox

CalcPts_Num:
  inc r7                      ; rank 1..8 -> 2..9
  add r2, r2, r7

CalcPts_Prox:
  inc r4
  dec r5
  jmp CalcPts_Loop

CalcPts_Ases:
  ; Enquanto soma > 21 e houver As valendo 11, subtrai 10
  loadn r6, #21
  cmp r2, r6
  jel CalcPts_Fim             ; Se soma <= 21, encerra

  loadn r6, #0
  cmp r3, r6
  jeq CalcPts_Fim             ; Sem Ases para reduzir, encerra

  loadn r6, #10
  sub r2, r2, r6
  dec r3
  jmp CalcPts_Ases

CalcPts_Fim:
  mov r0, r2                  ; Retorno em r0

  pop r7
  pop r6
  pop r5
  pop r4
  pop r3
  pop r2
  pop r1
  rts

; ============================================================================
; SUB-ROTINAS DE TELAS
; ============================================================================

; ----------------------------------------------------------------------------
; TelaInicial
; Entrada: nenhuma
; Saida: nenhuma (retorna ao pressionar ENTER; atualiza SeedPRNG)
; Alterados internamente: r0, r1, r2, r3, r4
; ----------------------------------------------------------------------------
TelaInicial:
  push r0
  push r1
  push r2
  push r3
  push r4

  call LimpaTela

  ; Moldura externa amarela (#2816)
  loadn r0, #2816
  call DesenhaMoldura

  ; Banner do titulo (Linhas 3, 5 e 7)
  loadn r0, #122              ; Linha 3, Col 2
  loadn r1, #StrIniLin
  loadn r2, #2816             ; Amarelo
  call ImprimeStr

  loadn r0, #207              ; Linha 5, Col 7
  loadn r1, #StrIniTit
  loadn r2, #2816             ; Amarelo
  call ImprimeStr

  loadn r0, #282              ; Linha 7, Col 2
  loadn r1, #StrIniLin
  loadn r2, #2816             ; Amarelo
  call ImprimeStr

  ; Ilustracao de cartas (Linhas 10..14, Col 11)
  loadn r0, #411
  loadn r1, #StrIniC1
  loadn r2, #0                ; Branco
  call ImprimeStr

  loadn r0, #451
  loadn r1, #StrIniC2
  loadn r2, #2304             ; Vermelho
  call ImprimeStr

  loadn r0, #491
  loadn r1, #StrIniC3
  loadn r2, #2304             ; Vermelho
  call ImprimeStr

  loadn r0, #531
  loadn r1, #StrIniC4
  loadn r2, #2304             ; Vermelho
  call ImprimeStr

  loadn r0, #571
  loadn r1, #StrIniC5
  loadn r2, #0                ; Branco
  call ImprimeStr

  ; Objetivo (Linhas 17 e 18)
  loadn r0, #681              ; Linha 17, Col 1
  loadn r1, #StrIniObj1
  loadn r2, #3584             ; Aqua
  call ImprimeStr

  loadn r0, #722              ; Linha 18, Col 2
  loadn r1, #StrIniObj2
  loadn r2, #3584             ; Aqua
  call ImprimeStr

  ; Resumo de controles (Linhas 21..23)
  loadn r0, #851              ; Linha 21, Col 11
  loadn r1, #StrIniCtrl
  loadn r2, #0                ; Branco
  call ImprimeStr

  loadn r0, #885              ; Linha 22, Col 5
  loadn r1, #StrIniCmd1
  loadn r2, #512              ; Verde
  call ImprimeStr

  loadn r0, #925              ; Linha 23, Col 5
  loadn r1, #StrIniCmd2
  loadn r2, #512              ; Verde
  call ImprimeStr

  ; Prompt de inicio (Linha 26, Col 4)
  loadn r0, #1044
  loadn r1, #StrIniEnt
  loadn r2, #2816             ; Amarelo
  call ImprimeStr

  ; Aguarda ENTER (ASCII 13 ou 10) incrementando SeedPRNG
  loadn r1, #13               ; CR (Enter)
  loadn r2, #10               ; LF (compatibilidade)
  load r3, SeedPRNG

TelaInicial_Loop:
  inc r3
  inchar r0
  cmp r0, r1
  jeq TelaInicial_Sai
  cmp r0, r2
  jeq TelaInicial_Sai
  jmp TelaInicial_Loop

TelaInicial_Sai:
  store SeedPRNG, r3

  pop r4
  pop r3
  pop r2
  pop r1
  pop r0
  rts

; ----------------------------------------------------------------------------
; DesenhaTelaJogo
; Entrada: nenhuma
; Saida: nenhuma (desenha a estrutura fixa da mesa de Blackjack)
; Alterados internamente: r0, r1, r2
; ----------------------------------------------------------------------------
DesenhaTelaJogo:
  push r0
  push r1
  push r2

  call LimpaTela

  ; Moldura externa da mesa em verde (#512)
  loadn r0, #512
  call DesenhaMoldura

  ; Separadores horizontais da mesa
  loadn r1, #512              ; Verde
  loadn r0, #80               ; Linha 2 (abaixo do cabecalho)
  call DesenhaSep
  loadn r0, #400              ; Linha 10 (entre Dealer e Jogador)
  call DesenhaSep
  loadn r0, #720              ; Linha 18 (abaixo da area do Jogador)
  call DesenhaSep
  loadn r0, #800              ; Linha 20 (abaixo da barra de Aposta/Placar)
  call DesenhaSep
  loadn r0, #960              ; Linha 24 (acima dos Comandos)
  call DesenhaSep

  ; --- Cabecalho (Linha 1) ---
  loadn r0, #42               ; Linha 1, Col 2
  loadn r1, #StrMesaTit
  loadn r2, #2816             ; Amarelo
  call ImprimeStr

  loadn r0, #61               ; Linha 1, Col 21
  loadn r1, #StrSaldo
  loadn r2, #512              ; Verde
  call ImprimeStr

  ; --- Area do Dealer (Linha 3; cartas ocupam Linhas 4..9) ---
  loadn r0, #122              ; Linha 3, Col 2
  loadn r1, #StrDealer
  loadn r2, #2304             ; Vermelho
  call ImprimeStr

  loadn r0, #145              ; Linha 3, Col 25
  loadn r1, #StrPontos
  loadn r2, #0                ; Branco
  call ImprimeStr

  ; --- Area do Jogador (Linha 11; cartas ocupam Linhas 12..17) ---
  loadn r0, #442              ; Linha 11, Col 2
  loadn r1, #StrJogador
  loadn r2, #3584             ; Aqua
  call ImprimeStr

  loadn r0, #465              ; Linha 11, Col 25
  loadn r1, #StrPontos
  loadn r2, #0                ; Branco
  call ImprimeStr

  ; --- Barra de Aposta e Placar (Linha 19) ---
  loadn r0, #762              ; Linha 19, Col 2
  loadn r1, #StrAposta
  loadn r2, #2816             ; Amarelo
  call ImprimeStr

  loadn r0, #780              ; Linha 19, Col 20
  loadn r1, #StrVit
  loadn r2, #512              ; Verde
  call ImprimeStr

  loadn r0, #789              ; Linha 19, Col 29
  loadn r1, #StrDer
  loadn r2, #2304             ; Vermelho
  call ImprimeStr

  ; --- Barra de Status / Mensagens (Linhas 21 e 22) ---
  loadn r0, #842              ; Linha 21, Col 2
  loadn r1, #StrStatus
  loadn r2, #0                ; Branco
  call ImprimeStr

  loadn r0, #882              ; Linha 22, Col 2
  loadn r1, #StrMsgPronta
  loadn r2, #2816             ; Amarelo
  call ImprimeStr

  ; --- Painel de Comandos (Linhas 25..28) ---
  loadn r0, #1002             ; Linha 25, Col 2
  loadn r1, #StrCmdTit
  loadn r2, #0                ; Branco
  call ImprimeStr

  loadn r0, #1042             ; Linha 26, Col 2
  loadn r1, #StrCmd1
  loadn r2, #3584             ; Aqua
  call ImprimeStr

  loadn r0, #1082             ; Linha 27, Col 2
  loadn r1, #StrCmd2
  loadn r2, #3584             ; Aqua
  call ImprimeStr

  loadn r0, #1122             ; Linha 28, Col 2
  loadn r1, #StrCmd3
  loadn r2, #1792             ; Prata
  call ImprimeStr

  pop r2
  pop r1
  pop r0
  rts

; ----------------------------------------------------------------------------
; AtualizaHUD
; Entrada: nenhuma
; Saida: nenhuma (atualiza Saldo, Aposta, Pontos e Placar; mostra '?' para
;        o Dealer enquanto DealerOculto == 1 e houver cartas na mesa)
; Alterados internamente: r0, r1, r2
; ----------------------------------------------------------------------------
AtualizaHUD:
  push r0
  push r1
  push r2

  ; --- Saldo (Linha 1, Col 29..34) ---
  loadn r0, #69
  loadn r1, #32               ; Espaco para limpar digitos antigos
  loadn r2, #6
  call DesenhaLinhaH

  load r0, Saldo
  loadn r1, #69
  loadn r2, #2816             ; Amarelo
  call ImprimeNum

  ; --- Pontos Dealer (Linha 3, Col 33..35) ---
  loadn r0, #153
  loadn r1, #32
  loadn r2, #3
  call DesenhaLinhaH

  ; Exibe '?' se DealerOculto == 1 e o dealer ja recebeu cartas
  load r0, QtdDealer
  loadn r1, #0
  cmp r0, r1
  jeq AtualizaHUD_PtsDlr

  load r0, DealerOculto
  loadn r1, #1
  cmp r0, r1
  jne AtualizaHUD_PtsDlr

  loadn r0, #63               ; ASCII '?'
  loadn r1, #2304             ; Vermelho
  add r0, r0, r1
  loadn r1, #153
  outchar r0, r1
  jmp AtualizaHUD_Jog

AtualizaHUD_PtsDlr:
  load r0, PontosDealer
  loadn r1, #153
  loadn r2, #2304             ; Vermelho
  call ImprimeNum

AtualizaHUD_Jog:
  ; --- Pontos Jogador (Linha 11, Col 33..35) ---
  loadn r0, #473
  loadn r1, #32
  loadn r2, #3
  call DesenhaLinhaH

  load r0, PontosJogador
  loadn r1, #473
  loadn r2, #3584             ; Aqua
  call ImprimeNum

  ; --- Aposta (Linha 19, Col 11..15) ---
  loadn r0, #771
  loadn r1, #32
  loadn r2, #5
  call DesenhaLinhaH

  load r0, Aposta
  loadn r1, #771
  loadn r2, #2816             ; Amarelo
  call ImprimeNum

  ; --- Vitorias (Linha 19, Col 25..27) ---
  loadn r0, #785
  loadn r1, #32
  loadn r2, #3
  call DesenhaLinhaH

  load r0, Vitorias
  loadn r1, #785
  loadn r2, #512              ; Verde
  call ImprimeNum

  ; --- Derrotas (Linha 19, Col 34..36) ---
  loadn r0, #794
  loadn r1, #32
  loadn r2, #3
  call DesenhaLinhaH

  load r0, Derrotas
  loadn r1, #794
  loadn r2, #2304             ; Vermelho
  call ImprimeNum

  pop r2
  pop r1
  pop r0
  rts

; ----------------------------------------------------------------------------
; MostraStatus
; Entrada: r0 = endereco da string de status, r1 = cor
; Saida: nenhuma (limpa Linha 22 cols 2..38 e imprime a mensagem)
; Alterados internamente: r0, r1, r2, r3, r4
; ----------------------------------------------------------------------------
MostraStatus:
  push r0
  push r1
  push r2
  push r3
  push r4

  mov r3, r0                  ; Preserva endereco da string
  mov r4, r1                  ; Preserva cor

  ; Limpa cols 2..38 da linha 22 (37 caracteres)
  loadn r0, #882
  loadn r1, #32               ; Espaco
  loadn r2, #37
  call DesenhaLinhaH

  ; Imprime nova mensagem de status
  loadn r0, #882
  mov r1, r3
  mov r2, r4
  call ImprimeStr

  pop r4
  pop r3
  pop r2
  pop r1
  pop r0
  rts

; ----------------------------------------------------------------------------
; TelaGameOver
; Entrada: nenhuma
; Saida: nenhuma (exibe aviso de falencia, placar final e opcoes)
; Alterados internamente: r0, r1, r2
; ----------------------------------------------------------------------------
TelaGameOver:
  push r0
  push r1
  push r2

  call LimpaTela

  loadn r0, #2304             ; Vermelho
  call DesenhaMoldura

  loadn r0, #242              ; Linha 6, Col 2
  loadn r1, #StrIniLin
  loadn r2, #2304             ; Vermelho
  call ImprimeStr

  loadn r0, #327              ; Linha 8, Col 7
  loadn r1, #StrGO1
  loadn r2, #2304             ; Vermelho
  call ImprimeStr

  loadn r0, #402              ; Linha 10, Col 2
  loadn r1, #StrIniLin
  loadn r2, #2304             ; Vermelho
  call ImprimeStr

  ; Resumo da sessao (Vitorias, Derrotas e Empates)
  loadn r0, #570              ; Linha 14, Col 10
  loadn r1, #StrVit
  loadn r2, #512              ; Verde
  call ImprimeStr

  load r0, Vitorias
  loadn r1, #575
  loadn r2, #512
  call ImprimeNum

  loadn r0, #582              ; Linha 14, Col 22
  loadn r1, #StrDer
  loadn r2, #2304             ; Vermelho
  call ImprimeStr

  load r0, Derrotas
  loadn r1, #587
  loadn r2, #2304
  call ImprimeNum

  loadn r0, #650              ; Linha 16, Col 10
  loadn r1, #StrGOEmp
  loadn r2, #2816             ; Amarelo
  call ImprimeStr

  load r0, Empates
  loadn r1, #655
  loadn r2, #2816
  call ImprimeNum

  ; Prompt de reinicio ou saida
  loadn r0, #806              ; Linha 20, Col 6
  loadn r1, #StrGO2
  loadn r2, #2816             ; Amarelo
  call ImprimeStr

  pop r2
  pop r1
  pop r0
  rts

; ----------------------------------------------------------------------------
; TelaSaida
; Entrada: nenhuma
; Saida: nenhuma (exibe mensagem de despedida antes do HALT)
; Alterados internamente: r0, r1, r2
; ----------------------------------------------------------------------------
TelaSaida:
  push r0
  push r1
  push r2

  call LimpaTela

  loadn r0, #2816             ; Amarelo
  call DesenhaMoldura

  loadn r0, #484              ; Linha 12, Col 4
  loadn r1, #StrSair1
  loadn r2, #2816             ; Amarelo
  call ImprimeStr

  loadn r0, #606              ; Linha 15, Col 6
  loadn r1, #StrSair2
  loadn r2, #1792             ; Prata
  call ImprimeStr

  pop r2
  pop r1
  pop r0
  rts

; ============================================================================
; SUB-ROTINAS DE DESENHO DAS CARTAS E MAOS
; ============================================================================

; ----------------------------------------------------------------------------
; LimpaAreaDealer
; Entrada: nenhuma
; Saida: nenhuma (limpa linhas 4..9, colunas 2..37)
; Alterados internamente: r0, r1, r2, r3, r4, r5
; ----------------------------------------------------------------------------
LimpaAreaDealer:
  push r0
  push r1
  push r2
  push r3
  push r4
  push r5

  loadn r0, #162              ; Linha 4, Col 2
  loadn r1, #32               ; Espaco
  loadn r2, #36               ; Cols 2..37
  loadn r3, #6                ; 6 linhas (4..9)
  loadn r4, #40               ; Passo de linha
  loadn r5, #0

LimpaDealer_Loop:
  call DesenhaLinhaH
  add r0, r0, r4
  dec r3
  cmp r3, r5
  jne LimpaDealer_Loop

  pop r5
  pop r4
  pop r3
  pop r2
  pop r1
  pop r0
  rts

; ----------------------------------------------------------------------------
; LimpaAreaJogador
; Entrada: nenhuma
; Saida: nenhuma (limpa linhas 12..17, colunas 2..37)
; Alterados internamente: r0, r1, r2, r3, r4, r5
; ----------------------------------------------------------------------------
LimpaAreaJogador:
  push r0
  push r1
  push r2
  push r3
  push r4
  push r5

  loadn r0, #482              ; Linha 12, Col 2
  loadn r1, #32               ; Espaco
  loadn r2, #36               ; Cols 2..37
  loadn r3, #6                ; 6 linhas (12..17)
  loadn r4, #40               ; Passo de linha
  loadn r5, #0

LimpaJogador_Loop:
  call DesenhaLinhaH
  add r0, r0, r4
  dec r3
  cmp r3, r5
  jne LimpaJogador_Loop

  pop r5
  pop r4
  pop r3
  pop r2
  pop r1
  pop r0
  rts

; ----------------------------------------------------------------------------
; DesenhaCarta
; Entrada: r0 = pos canto superior esquerdo, r1 = codigo carta (0..51),
;          r2 = oculta (0=visivel, 1=oculta)
; Saida: nenhuma (desenha carta compacta de 5x5 caracteres)
; Alterados internamente: r0, r1, r2, r3, r4, r5, r6
; ----------------------------------------------------------------------------
DesenhaCarta:
  push r0
  push r1
  push r2
  push r3
  push r4
  push r5
  push r6

  mov r3, r0                  ; r3 = posicao base da carta
  mov r5, r1                  ; r5 = codigo da carta (0..51)

  ; Verifica se a carta deve ser desenhada virada para baixo
  loadn r6, #1
  cmp r2, r6
  jeq DesCarta_Oculta

  ; 1) Desenha moldura branca (#0) da carta 5x5
  loadn r2, #0
  loadn r6, #40

  mov r0, r3                  ; Linha +0
  loadn r1, #StrCardTop
  call ImprimeStr

  add r0, r0, r6              ; Linha +1
  loadn r1, #StrCardMid
  call ImprimeStr

  add r0, r0, r6              ; Linha +2
  call ImprimeStr

  add r0, r0, r6              ; Linha +3
  call ImprimeStr

  add r0, r0, r6              ; Linha +4
  loadn r1, #StrCardTop
  call ImprimeStr

  ; 2) Extrai rank (0..12) em r4 e naipe (0..3) em r5
  loadn r6, #13
  mod r4, r5, r6              ; r4 = rank (0=A, 1..8=2..9, 9=10, 10=J, 11=Q, 12=K)
  div r5, r5, r6              ; r5 = naipe (0=C, 1=O, 2=E, 3=P)

  ; 3) Define cor (r2) e caractere do naipe (r1)
  loadn r6, #0
  cmp r5, r6
  jeq DesCarta_Copas

  loadn r6, #1
  cmp r5, r6
  jeq DesCarta_Ouros

  loadn r6, #2
  cmp r5, r6
  jeq DesCarta_Espadas

  ; Naipe 3: Paus ('P' = 80, branco #0)
  loadn r1, #80
  loadn r2, #0
  jmp DesCarta_DesNaipe

DesCarta_Copas:
  loadn r1, #67               ; 'C'
  loadn r2, #2304             ; Vermelho
  jmp DesCarta_DesNaipe

DesCarta_Ouros:
  loadn r1, #79               ; 'O'
  loadn r2, #2304             ; Vermelho
  jmp DesCarta_DesNaipe

DesCarta_Espadas:
  loadn r1, #69               ; 'E'
  loadn r2, #0                ; Branco

DesCarta_DesNaipe:
  add r1, r1, r2
  loadn r6, #82               ; Centro da carta (linha +2, col +2)
  add r0, r3, r6
  outchar r1, r0

  ; 4) Define e desenha o rank nos cantos (+41 e +123)
  loadn r6, #0
  cmp r4, r6
  jeq DesCarta_As

  loadn r6, #9
  cmp r4, r6
  jle DesCarta_Num            ; r4 em 1..8 -> '2'..'9'
  jeq DesCarta_Dez            ; r4 == 9 -> "10"

  loadn r6, #10
  cmp r4, r6
  jeq DesCarta_J

  loadn r6, #11
  cmp r4, r6
  jeq DesCarta_Q

  ; Rank 12: Rei ('K' = 75)
  loadn r1, #75
  jmp DesCarta_DesRank

DesCarta_As:
  loadn r1, #65               ; 'A'
  jmp DesCarta_DesRank

DesCarta_Num:
  loadn r6, #49               ; 1 + 49 = 50 ('2') ... 8 + 49 = 57 ('9')
  add r1, r4, r6
  jmp DesCarta_DesRank

DesCarta_J:
  loadn r1, #74               ; 'J'
  jmp DesCarta_DesRank

DesCarta_Q:
  loadn r1, #81               ; 'Q'

DesCarta_DesRank:
  add r1, r1, r2

  loadn r6, #41               ; Canto superior esquerdo (linha +1, col +1)
  add r0, r3, r6
  outchar r1, r0

  loadn r6, #123              ; Canto inferior direito (linha +3, col +3)
  add r0, r3, r6
  outchar r1, r0
  jmp DesCarta_Fim

DesCarta_Dez:
  loadn r1, #49               ; '1'
  add r1, r1, r2
  loadn r5, #48               ; '0'
  add r5, r5, r2

  loadn r6, #41               ; Topo: "10" em +41..+42
  add r0, r3, r6
  outchar r1, r0
  inc r0
  outchar r5, r0

  loadn r6, #122              ; Base: "10" em +122..+123
  add r0, r3, r6
  outchar r1, r0
  inc r0
  outchar r5, r0
  jmp DesCarta_Fim

DesCarta_Oculta:
  ; Carta virada: moldura e verso prata (#1792) com '?' amarelo (#2816) no centro
  loadn r2, #1792
  loadn r6, #40

  mov r0, r3                  ; Linha +0
  loadn r1, #StrCardTop
  call ImprimeStr

  add r0, r0, r6              ; Linha +1
  loadn r1, #StrCardHid
  call ImprimeStr

  add r0, r0, r6              ; Linha +2
  call ImprimeStr

  add r0, r0, r6              ; Linha +3
  call ImprimeStr

  add r0, r0, r6              ; Linha +4
  loadn r1, #StrCardTop
  call ImprimeStr

  loadn r1, #63               ; '?'
  loadn r2, #2816             ; Amarelo
  add r1, r1, r2
  loadn r6, #82
  add r0, r3, r6
  outchar r1, r0

DesCarta_Fim:
  pop r6
  pop r5
  pop r4
  pop r3
  pop r2
  pop r1
  pop r0
  rts

; ----------------------------------------------------------------------------
; DesenhaMaoDealer
; Entrada: nenhuma
; Saida: nenhuma (limpa area e desenha ate 6 cartas do Dealer, ocultando
;        a segunda carta quando DealerOculto == 1)
; Alterados internamente: r0, r1, r2, r3, r4, r5, r6, r7
; ----------------------------------------------------------------------------
DesenhaMaoDealer:
  push r0
  push r1
  push r2
  push r3
  push r4
  push r5
  push r6
  push r7

  call LimpaAreaDealer

  loadn r3, #0                ; Indice da carta
  load r4, QtdDealer          ; Total de cartas
  loadn r5, #162              ; Posicao inicial: Linha 4, Col 2
  loadn r6, #MaoDealer

DesMaoDlr_Loop:
  cmp r3, r4
  jeg DesMaoDlr_Fim           ; Fim se indice >= QtdDealer

  loadn r7, #6
  cmp r3, r7
  jeg DesMaoDlr_Fim           ; Limite de 6 cartas visiveis por linha

  mov r0, r5
  add r7, r6, r3
  loadi r1, r7                ; Codigo da carta

  loadn r2, #0                ; Visivel por padrao
  loadn r7, #1
  cmp r3, r7
  jne DesMaoDlr_Draw
  load r2, DealerOculto       ; 2a carta (indice 1) obedece DealerOculto

DesMaoDlr_Draw:
  call DesenhaCarta

  loadn r7, #6                ; 5 colunas da carta + 1 espaco
  add r5, r5, r7
  inc r3
  jmp DesMaoDlr_Loop

DesMaoDlr_Fim:
  pop r7
  pop r6
  pop r5
  pop r4
  pop r3
  pop r2
  pop r1
  pop r0
  rts

; ----------------------------------------------------------------------------
; DesenhaMaoJogador
; Entrada: nenhuma
; Saida: nenhuma (limpa area e desenha ate 6 cartas do Jogador)
; Alterados internamente: r0, r1, r2, r3, r4, r5, r6, r7
; ----------------------------------------------------------------------------
DesenhaMaoJogador:
  push r0
  push r1
  push r2
  push r3
  push r4
  push r5
  push r6
  push r7

  call LimpaAreaJogador

  loadn r3, #0                ; Indice da carta
  load r4, QtdJogador         ; Total de cartas
  loadn r5, #482              ; Posicao inicial: Linha 12, Col 2
  loadn r6, #MaoJogador

DesMaoJog_Loop:
  cmp r3, r4
  jeg DesMaoJog_Fim           ; Fim se indice >= QtdJogador

  loadn r7, #6
  cmp r3, r7
  jeg DesMaoJog_Fim           ; Limite de 6 cartas visiveis por linha

  mov r0, r5
  add r7, r6, r3
  loadi r1, r7                ; Codigo da carta
  loadn r2, #0                ; Cartas do jogador sempre visiveis
  call DesenhaCarta

  loadn r7, #6                ; 5 colunas da carta + 1 espaco
  add r5, r5, r7
  inc r3
  jmp DesMaoJog_Loop

DesMaoJog_Fim:
  pop r7
  pop r6
  pop r5
  pop r4
  pop r3
  pop r2
  pop r1
  pop r0
  rts

; ============================================================================
; SUB-ROTINAS AUXILIARES DE VIDEO (OUTCHAR)
; ============================================================================

; ----------------------------------------------------------------------------
; LimpaTela
; Entrada: nenhuma
; Saida: nenhuma (preenche as 1200 posicoes com espaco)
; Alterados internamente: r0, r1, r2
; ----------------------------------------------------------------------------
LimpaTela:
  push r0
  push r1
  push r2

  loadn r0, #1200
  loadn r1, #32               ; ASCII ' '
  loadn r2, #0

LimpaTela_Loop:
  dec r0
  outchar r1, r0
  cmp r0, r2
  jne LimpaTela_Loop

  pop r2
  pop r1
  pop r0
  rts

; ----------------------------------------------------------------------------
; ImprimeStr
; Entrada: r0 = posicao inicial (0..1199), r1 = endereco da string, r2 = cor
; Saida: nenhuma
; Alterados internamente: r0, r1, r3, r4
; ----------------------------------------------------------------------------
ImprimeStr:
  push r0
  push r1
  push r3
  push r4

  loadn r3, #0                ; Terminador nulo '\0'

ImprimeStr_Loop:
  loadi r4, r1
  cmp r4, r3
  jeq ImprimeStr_Fim
  add r4, r4, r2              ; Aplica cor ao caractere ASCII
  outchar r4, r0
  inc r0
  inc r1
  jmp ImprimeStr_Loop

ImprimeStr_Fim:
  pop r4
  pop r3
  pop r1
  pop r0
  rts

; ----------------------------------------------------------------------------
; ImprimeNum
; Entrada: r0 = valor inteiro (0..65535), r1 = posicao na tela, r2 = cor
; Saida: nenhuma
; Alterados internamente: r0, r1, r3, r4, r5, r6
; ----------------------------------------------------------------------------
ImprimeNum:
  push r0
  push r1
  push r3
  push r4
  push r5
  push r6

  loadn r3, #10               ; Base decimal
  loadn r4, #0                ; Contador de digitos empilhados
  loadn r5, #0                ; Zero para comparacao

ImprimeNum_Push:
  mod r6, r0, r3              ; Digito menos significativo
  push r6
  inc r4
  div r0, r0, r3
  cmp r0, r5
  jne ImprimeNum_Push

  loadn r3, #48               ; ASCII '0'

ImprimeNum_Pop:
  pop r6
  add r6, r6, r3              ; Converte digito para ASCII
  add r6, r6, r2              ; Aplica cor
  outchar r6, r1
  inc r1
  dec r4
  cmp r4, r5
  jne ImprimeNum_Pop

  pop r6
  pop r5
  pop r4
  pop r3
  pop r1
  pop r0
  rts

; ----------------------------------------------------------------------------
; DesenhaLinhaH
; Entrada: r0 = pos inicial, r1 = caractere+cor, r2 = quantidade
; Saida: nenhuma
; Alterados internamente: r0, r2, r3
; ----------------------------------------------------------------------------
DesenhaLinhaH:
  push r0
  push r2
  push r3

  loadn r3, #0

DesenhaLinhaH_Lp:
  cmp r2, r3
  jeq DesenhaLinhaH_Fim
  outchar r1, r0
  inc r0
  dec r2
  jmp DesenhaLinhaH_Lp

DesenhaLinhaH_Fim:
  pop r3
  pop r2
  pop r0
  rts

; ----------------------------------------------------------------------------
; DesenhaMoldura
; Entrada: r0 = cor da moldura (ex: 512 verde, 2816 amarelo)
; Saida: nenhuma (desenha borda externa 40x30)
; Alterados internamente: r0, r1, r2, r3, r4, r5, r6
; ----------------------------------------------------------------------------
DesenhaMoldura:
  push r0
  push r1
  push r2
  push r3
  push r4
  push r5
  push r6

  mov r6, r0                  ; Preserva a cor base em r6

  ; Linha 0: '+' nos cantos e '-' no miolo
  loadn r3, #43               ; '+'
  add r3, r3, r6
  loadn r0, #0
  outchar r3, r0
  loadn r0, #39
  outchar r3, r0

  loadn r1, #45               ; '-'
  add r1, r1, r6
  loadn r0, #1
  loadn r2, #38
  call DesenhaLinhaH

  ; Linha 29: '+' nos cantos e '-' no miolo
  loadn r0, #1160
  outchar r3, r0
  loadn r0, #1199
  outchar r3, r0

  loadn r0, #1161
  loadn r2, #38
  call DesenhaLinhaH

  ; Bordas laterais (Linhas 1..28, colunas 0 e 39)
  loadn r1, #124              ; '|'
  add r1, r1, r6
  loadn r2, #40               ; Inicio da linha 1 (col 0)
  loadn r3, #79               ; Fim da linha 1 (col 39)
  loadn r4, #40               ; Incremento de linha
  loadn r5, #1160             ; Inicio da linha 29 (parada)

DesenhaMold_Lat:
  outchar r1, r2
  outchar r1, r3
  add r2, r2, r4
  add r3, r3, r4
  cmp r2, r5
  jne DesenhaMold_Lat

  pop r6
  pop r5
  pop r4
  pop r3
  pop r2
  pop r1
  pop r0
  rts

; ----------------------------------------------------------------------------
; DesenhaSep
; Entrada: r0 = posicao inicial da linha (multiplo de 40), r1 = cor
; Saida: nenhuma (desenha "+--------------------------------------+")
; Alterados internamente: r0, r1, r2, r3
; ----------------------------------------------------------------------------
DesenhaSep:
  push r0
  push r1
  push r2
  push r3

  mov r3, r1                  ; Preserva cor em r3

  loadn r1, #43               ; '+'
  add r1, r1, r3
  outchar r1, r0              ; Coluna 0

  loadn r2, #39
  add r2, r0, r2
  outchar r1, r2              ; Coluna 39

  inc r0
  loadn r1, #45               ; '-'
  add r1, r1, r3
  loadn r2, #38
  call DesenhaLinhaH          ; Colunas 1..38

  pop r3
  pop r2
  pop r1
  pop r0
  rts

; ============================================================================
; ENCERRAMENTO DO PROGRAMA
; ============================================================================

FimPrograma:
  halt