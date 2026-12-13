# 🃏 Blackjack RPG — Processador ICMC

![Assembly](https://img.shields.io/badge/Language-Assembly%20ICMC-blue.svg)
![Architecture](https://img.shields.io/badge/Architecture-16--bit%20RISC%20ICMC-green.svg)
![Genre](https://img.shields.io/badge/Genre-Card%20Game%20%2F%20RPG-red.svg)

Projeto desenvolvido em linguagem **Assembly** para a arquitetura do **Processador ICMC** (Instituto de Ciências Matemáticas e de Computação — USP São Carlos). O software implementa um jogo de **Blackjack (21) com elementos de RPG**, onde o jogador progride por uma campanha enfrentando **5 chefes com mecânicas exclusivas**, gerenciando fichas, apostas, dano baseado na pontuação e habilidades especiais.

---

## 🎥 Vídeo de Apresentação

Confira a demonstração completa do funcionamento do jogo, explicação da arquitetura do código e gameplay no YouTube:

[![Vídeo de Apresentação - Blackjack RPG](https://img.youtube.com/vi/Fh7HGApaVtk/0.jpg)](https://youtu.be/Fh7HGApaVtk)

🔗 **Assista em:** https://youtu.be/Fh7HGApaVtk

---

## 🛠️ Manual de Instalação e Execução (Windows / Sublime Text 3)

Para montar e simular o projeto no ambiente padrão da disciplina:

1. Salve seus arquivos (`.asm`) dentro da pasta **`Simulador`**.
2. Tenha certeza de que o arquivo **`charmap.mif`** também está dentro da pasta **`Simulador`**.
3. Para programar, utilize o **`sublime_text.exe`** localizado dentro da pasta **`Sublime Text 3`**.
4. Com o arquivo `.asm` aberto no Sublime Text, pressione **`F7`** para **Montar e Simular** o código automaticamente.

### ❓ F.A.Q.

* **Meu `F7` não compila!**  
  Vá no menu superior em **`Tools > Build System`** e verifique se a opção **`Assembly ICMC`** está selecionada.


---

## 🐧 Compilação e Execução Nativa no Linux (Alternativa)

Caso queira rodar o simulador diretamente no Linux sem utilizar Wine:

1. Instale as dependências gráficas e de compilação:
   ```bash
   sudo apt update
   sudo apt install build-essential libgtk2.0-dev libao-dev
   ```
2. Compile o **Simulador** e o **Montador** a partir dos códigos-fonte:
   ```bash
   cd Simulator_Source && sh compila.sh && chmod +x sim* && cp sim* ..
   cd ../Montador_Source && gcc *.c -o montador && chmod +x montador && cp montador ..
   ```
3. Na pasta contendo `blackjack.asm` e `charmap.mif`, gere o `.mif` e inicie a simulação:
   ```bash
   ./montador blackjack.asm blackjack.mif
   ./sim blackjack.mif charmap.mif
   ```

---

## 🎮 Regras e Mecânicas do Jogo

### Fluxo da Partida
1. **Menu Principal:** Escolha entre iniciar a campanha (`1`), ler as instruções internas (`2`) ou encerrar (`0`).
2. **Fase de Apostas:** Defina quanto deseja arriscar na rodada (`+25`, `+50`, `A` para *All-in*, `R` para resetar e `C` para confirmar).
3. **Turno do Jogador:** Receba suas cartas iniciais e decida suas ações antes de estourar **21 pontos**.
4. **Turno do Dealer (Chefe):** O chefe revela sua carta oculta e executa sua estratégia específica.
5. **Avaliação de Dano / Fichas:**
   * **Vitória:** A pontuação final do jogador é convertida em **dano direto ao HP do chefe** (com multiplicador **3x** em caso de *Blackjack Natural*, e as fichas apostadas são mantidas).
   * **Empate:** Ninguém sofre dano e a aposta é devolvida.
   * **Derrota ou Estouro (> 21):** O jogador perde as fichas apostadas. Se as fichas chegarem a `0`, ocorre **Game Over**.

### Controles e Habilidades Especiais

| Tecla | Ação | Descrição |
| :---: | :--- | :--- |
| **`H`** | **Hit** | Compra uma nova carta do baralho. |
| **`S`** | **Stand** | Encerra o turno do jogador e passa a vez para o dealer. |
| **`D`** | **Double** | Dobra a aposta atual (disponível apenas na mão inicial com 2 cartas e fichas suficientes), compra **exatamente 1 carta** e encerra o turno. |
| **`E`** | **Espiar** | **Habilidade RPG:** Revela na mesa o valor real da carta oculta do dealer antes do fim do turno (consome 1 carga). |
| **`T`** | **Trocar** | **Habilidade RPG:** Descarta a última carta comprada pelo jogador, sorteia uma nova e recalcula a pontuação da mão (consome 1 carga). |

> **Regra do Ás (`A`):** Cada Ás vale inicialmente **11 pontos**. Caso a soma total da mão ultrapasse 21, o sistema converte automaticamente o valor de cada Ás necessário para **1 ponto**.

---

## 👹 Chefes da Campanha

Ao derrotar cada chefe, o jogador avança para o próximo estágio recebendo **fichas bônus** e **+1 carga** para cada habilidade (`Espiar` e `Trocar`):

| Estágio | Chefe | HP Inicial | Recompensa | Mecânica Especial |
| :---: | :--- | :---: | :---: | :--- |
| **1** | **Capanga** | 150 | +75 fichas e +1 Esp/Trc | **Padrão:** Compra cartas até atingir **17 ou mais** e estoura acima de **21**. |
| **2** | **O Ganancioso** | 180 | +100 fichas e +1 Esp/Trc | **Limite Estendido:** O limite de estouro do dealer sobe de 21 para **24** (o jogador continua limitado a 21). |
| **3** | **O Intimidador** | 220 | +125 fichas e +1 Esp/Trc | **Pressão Psicológica:** Bloqueia o comando `[S] Stand` caso o jogador tenha **menos de 17 pontos**, forçando um `[H] Hit`. |
| **4** | **O Mentiroso** | 260 | +175 fichas e +1 Esp/Trc | **Blefe no Estouro:** Se o dealer ultrapassar 21 ao comprar cartas, ele frauda o resultado e transforma sua pontuação em **20**. |
| **5** | **Chefe da Máfia** | 175 | Vitória da Campanha | **20 Pontos Fixos:** Começa com dois `10` na mesa e não compra cartas; apenas **21 exato** vence (**20** empata e **< 20** perde). |



---

## 📁 Estrutura de Arquivos

```text
├── blackjack.asm         # Código-fonte completo do jogo em Assembly ICMC
├── blackjack.mif         # Código de máquina montado pronto para execução
├── charmap.mif           # Mapa de caracteres (fonte) utilizado pelo vídeo do simulador
├── Simulador/            # Executáveis do Montador, Simulador e arquivos .mif
├── Sublime Text 3/       # Editor configurado com Build System "Assembly ICMC" (F7)
└── README.md             # Documentação do projeto
```
