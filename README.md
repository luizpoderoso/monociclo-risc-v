# Processador RISC-V Monociclo

O projeto consiste em uma descrição em Verilog de um processador RV32I que executa programas montados no RARS, sendo o problema da Torre de Hanói o programa principal. O algoritmo em Assembly RISC-V pode ser encontrado em [algoritmo/hanoi.asm](algoritmo/hanoi.asm).

## Instruções implementadas

Inicialmente, o objetivo do projeto era implementar um processador voltado exclusivamente para a execução do algoritmo utilizado para resolver a [Torre de Hanói](algoritmo/hanoi.asm). Porém, com o passar dos dias, o processador foi ganhando suporte para cada vez mais instruções, chegando a abranger todas que estão na especificação do RV32I base.

| Formato | Instruções |
|---|---|
| R | `add`, `sub`, `sll`, `slt`, `sltu`, `xor`, `srl`, `sra`, `or`, `and` |
| I (aritméticas) | `addi`, `slti`, `sltiu`, `xori`, `ori`, `andi`, `slli`, `srli`, `srai` |
| I (loads) | `lb`, `lh`, `lw`, `lbu`, `lhu` |
| I (salto) | `jalr` |
| S | `sb`, `sh`, `sw` |
| B | `beq`, `bne`, `blt`, `bge`, `bltu`, `bgeu` |
| U | `lui`, `auipc` |
| J | `jal` |
| Sistema | `ecall`, `ebreak`, `fence` |

> [!WARNING]
> As instruções `ecall` e `ebreak` dependem de um sistema operacional ou depurador, e `fence` só tem efeito com vários núcleos. Por isso, `fence` é tratada como nop, e `ecall`/`ebreak` apenas sinalizam a parada da execução.

## Arquitetura

O processador é monociclo: cada instrução é buscada, decodificada e executada em um único ciclo de clock. As memórias de instruções e de dados são separadas.

| Módulo | Função |
|---|---|
| `cpu` | Topo do processador: instancia os módulos, liga os fios e contém os somadores `PC + 4` e `PC + imm` e os multiplexadores do caminho de dados |
| `pc_reg` | Registrador do PC: recebe o próximo endereço na borda de subida e vai para 0 no reset |
| `instr_mem` | Memória de instruções (256 palavras), com leitura combinacional |
| `control` | Decodifica `opcode`, `funct3` e o bit 30 da instrução e gera os sinais de controle |
| `reg_file` | Banco com 32 registradores: duas leituras combinacionais e uma escrita na borda de subida; `x0` é sempre 0 e `sp` começa em `0x3ffc` |
| `imm_gen` | Monta o imediato de 32 bits nos formatos I, S, B, J e U, com extensão de sinal |
| `alu` | Executa as 10 operações do RV32I: soma, subtração, AND, OR, XOR, deslocamentos e comparações |
| `branch_unit` | Decide se um desvio é tomado, comparando dois registradores com e sem sinal |
| `data_mem` | Memória de dados e pilha (`0x2000` a `0x3fff`, 2048 palavras) |
| `load_unit` | Seleciona o byte ou a meia palavra lida e faz a extensão de sinal ou de zeros |
| `store_unit` | Monta a palavra a ser gravada em `sb`/`sh`, preservando os bytes que não mudam |

### Decisões de projeto

- **Código da ULA igual a `{bit 30, funct3}`:** no tipo R, a própria instrução já indica a operação, sem tabela de tradução no controle. No tipo I, o bit 30 é ignorado (ele faz parte do imediato), exceto em `srli`/`srai`.
- **Comparador de desvios separado da ULA:** a ULA calcula valores (incluindo `slt`/`sltu`), e o `branch_unit` decide o próximo PC. Cada condição de desvio fica legível e testável isoladamente.
- **Entrada A da ULA com opção de zero:** um multiplexador permite que a ULA calcule `0 + imediato`, usado pelo `lui`.
- **`sb`/`sh` por leitura-modificação-escrita:** a memória de dados sempre grava palavras inteiras e o `store_unit` substitui apenas o pedaço gravado na palavra lida no mesmo ciclo.
- **`ecall` e `ebreak`:** o processador detecta as duas instruções e expõe os sinais `halt_ecall` e `halt_ebreak`. Quem encerra a simulação é o testbench (no caso do `ecall`, quando `a7 = 10`, como no RARS). `fence` é tratada como nop.
- **Mapa de memória igual ao do RARS** em "Compact, Text at Address 0": código a partir de `0x0000`, dados a partir de `0x2000` e pilha a partir de `0x3ffc`, crescendo para baixo.

## Sobre o problema da Torre de Hanói

O problema da Torre de Hanói consiste em re-empilhar os discos de tamanhos diferentes da torre de origem na torre de destino, com a presença da torre auxiliar para ajudar nos movimentos. A principal regra é que os discos maiores não podem ficar acima de discos menores.

## Algoritmo

Inicialmente, o algoritmo foi implementado em Python ([algoritmo/hanoi.py](algoritmo/hanoi.py)), a fim de destrinchar o funcionamento lógico da resolução do problema.

Após isso, o algoritmo em Assembly foi escrito de forma a introduzir melhorias pontuais em relação ao algoritmo em Python:

- **Chamada na cauda:** quando resta um único disco (as folhas da recursão), `hanoi` desvia direto para `mover` com `beq`, sem empilhar nada. O `ret` de `mover` volta direto para quem chamou `hanoi`. Como metade das chamadas são folhas, metade das chamadas não cria quadro na pilha. Em Python, cada folha faz duas chamadas de função (`hanoi` e `mover_disco`) e dois retornos.
- **Parâmetros em registradores:** em Python, cada chamada recebe as três listas como argumentos, empacotados num novo quadro de função. Em Assembly, os pinos ficam sempre nos registradores `s0`–`s5`, e mudar a ordem dos argumentos é só trocar o conteúdo deles. Assim, cada camada da recursão aloca apenas 8 bytes na pilha (`ra` e `n`). Isso só é possível porque cada troca é desfeita, com a troca inversa, depois da chamada.
- **Vetores fixos:** em Python, `append` e `pop` envolvem busca de métodos, contagem de referências, verificação de limites e, às vezes, realocação da lista. Em Assembly, mover um disco custa um número fixo de instruções. Parte dessa diferença vem da linguagem, e diminuiria numa versão em C.

Apesar disso, sabe-se que a implementação não é perfeita, havendo ainda possibilidade de melhorias. Atualmente, por exemplo, antes da segunda chamada recursiva, é realizada a troca inversa (para obter o estado da camada de recursão atual) e depois `mover` é chamada, realizando uma quantidade significativa de trocas desnecessárias ao invés de fazer uma rotação das 3 torres de forma direta.

> [!NOTE]
> O motivo dessa melhoria não ter sido realizada é que ela tornaria o código Assembly menos legível, fugindo do intuito da construção desse projeto.

## Estrutura do Projeto

```
.
├── algoritmo/      # Torre de Hanói em Python e em Assembly
├── hex/            # dumps do RARS (.hex) usados nas simulações
├── rtl/            # módulos do processador
├── tb/             # testbenches do processador (tb_cpu.v, tb_hanoi.v)
│   └── unidade/    # testbenches por módulo
├── build/          # gerado pela compilação (simuladores e .vcd)
└── run_unit.sh     # roda todos os testbenches por módulo
```

## Como visualizar?

Antes de começarmos, verifique se os programas Icarus Verilog e GTKWave estão instalados na sua máquina. Além disso, não é necessário montar o código da Torre de Hanói com RARS, os dumps das memórias estão na pasta [/hex](/hex), sendo `hanoi.hex` o da memória de instruções e `hanoi-dados.hex` o da memória de dados.

De qualquer forma, caso deseje escrever, montar e fazer o dump do próprio código `.asm` no RARS, também é possível executá-lo com esse processador.

> [!WARNING]
> Se for utilizar o próprio código, é fundamental que a opção 'Compact, Text at Address 0' esteja habilitada no RARS. Para isso, na barra superior do programa, clique em `Settings > Memory Configuration... > Compact, Text at Address 0`.

### Torre de Hanói

Execute o seguinte comando para gerar o binário com o Icarus Verilog.

```bash
iverilog -I rtl -o build/hanoi_sim tb/tb_hanoi.v
```

> [!NOTE]
> O arquivo `.hex` que contém as instruções do algoritmo é importado dentro do `tb_hanoi.v`, não sendo necessário informá-lo novamente.

Após isso, rode o seguinte para gerar o `.vcd` para alimentar o GTKWave. Além disso, o comando seguinte exibe informações acerca do resultado do processamento do algoritmo.

```bash
vvp build/hanoi_sim
```

O output esperado é:

```bash
1: VCD info: dumpfile build/hanoi.vcd opened for output.
2: WARNING: tb/tb_hanoi.v:31: $readmemh(hex/hanoi.hex): Not enough words in the file for the requested range [0:255].
3: WARNING: tb/tb_hanoi.v:32: $readmemh(hex/hanoi-dados.hex): Not enough words in the file for the requested range [0:2047].
4: *** fim da execução ***
5: origem   = 1 2 1
6: destino  = 3 2 1
7: auxiliar = 2 1 0
8: topos: s1=-1 s3=2 s5=-1 | sp=00003ffc | PC=00000034
9: tb/tb_hanoi.v:47: $finish called at 1920 (1s)
```

> As linhas `5-7` exibem o estado atual de cada torre. Perceba que as torres `origem` e `auxiliar` ainda possuem valores. Esse comportamento não é um erro, e sim decorrente da forma que o algoritmo funciona. Ao invés de limpar as posições que tiverem elementos removidos, o programa controla o índice de topo das torres com os registradores `s1`, `s3` e `s5`. Dessa forma, perceba que, na linha `8`, os índices armazenados em `s1` e `s5` são iguais a -1, indicando que as torres estão vazias (não possuem discos), enquanto o de `s3` (torre de destino) é 2, ou seja, possui 3 discos.

Por fim, para visualizar a *testbench* no visualizador de ondas:

```bash
gtkwave build/hanoi.vcd
```

### Executar um Algoritmo Qualquer

O processador não executa apenas o algoritmo que escrevi da Torre de Hanói. Para executar um outro programa em Assembly RISC-V pro RV32I, seja ele escrito por você ou algum que está presente em `hex/`, siga as instruções a seguir.

Primeiramente, você deve garantir que os dumps no formato hexadecimal da memória de instruções e o da memória de dados (quando necessário) estejam em `hex/`.

Já existe um testbench específico nesse repositório para visualizar, passo a passo, a execução de um algoritmo qualquer (`tb/tb_cpu.v`). Com isso, basta compilar o código Verilog e executá-lo com o `vvp`, informando apenas os dumps no momento da execução.

De forma análoga a como fizemos para visualizar a Torre de Hanói,

```bash
iverilog -I rtl -o build/cpu_sim tb/tb_cpu.v
```

Após isso, devemos executar, informando os dumps:

```bash
vvp build/cpu_sim +PROG=hex/tipo-s.hex +DATA=hex/tipo-s-dados.hex
```

Substitua o que vem após `+PROG=...` e `+DATA=...` pelo algoritmo que você deseja executar.

> [!NOTE]
> Não é necessário informar o dump da memória de dados quando ela não é utilizada pelo seu algoritmo.

Observe que o resultado só mostra posições fixas da memória de dados, sendo uma testbench voltada para visualizar a execução das instruções. Caso deseje fazer alterações em `tb/tb_cpu.v` para ver diferentes informações, sinta-se livre!

## Testes

### Programas de teste

A pasta `hex/` contém um programa de teste por formato de instrução, além do Hanói. Todos os programas de teste podem ser executados por `tb_cpu.v` e a tabela mostra os valores finais esperados de `ra`, `t0`, `t1` e `t2`.

| Programa `.hex` | Cobertura | Valores finais esperados |
|---|---|---|
| `tipo-r` | as 10 instruções do tipo R | `t0=-16 t1=2 t2=-14` |
| `tipo-i` | aritméticas com imediato, incluindo imediatos negativos | `t0=-16 t1=-16 t2=-17` |
| `tipo-i-loads` | `lb`, `lh`, `lw`, `lbu`, `lhu` em todos os deslocamentos | `t0=-2147352704 t1=32769 t2=1` |
| `tipo-s` | `sb`, `sh`, `sw` e acesso à pilha | `t0=-2 t1=-65538 t2=-2` |
| `tipo-b` | os 6 desvios, tomados e não tomados, e desvio para trás | `t0=0 t1=0 t2=6` |
| `tipo-u` | `lui` e `auipc` | `t0=305418240 t1=4116 t2=305419896` |
| `saltos` | `jal` e `jalr` (chamada, retorno e salto com deslocamento) | `ra=20 t0=2 t1=3 t2=16` |

Para rodar um teste (os que usam `.data` precisam também do `+DATA`):

```bash
vvp build/cpu_sim +PROG=hex/tipo-r.hex
vvp build/cpu_sim +PROG=hex/tipo-i-loads.hex +DATA=hex/tipo-i-loads-dados.hex
```

Além dos valores finais, cada linha da saída mostra o `result` da instrução executada.

### Testbenches por módulo

Além das testbenches apresentadas anteriormente (`tb_cpu.v` e `tb_hanoi.v`), o projeto conta com uma testbench por módulo de `rtl/`. Você pode encontrar essas tbs em `tb/unidade/`. 

No repositório, existe um script `.sh` para executar todas essas testbenches em sequência (`run_unit.sh`). Para executá-lo, rode:

```bash
./run_unit.sh
```