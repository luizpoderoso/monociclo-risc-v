# Processador RISC-V RV32I Monociclo

- **Nome:** Luiz Cristóvão Rezende Poderoso

> [!NOTE]
> Inicialmente, esse processador foi desenvolvido em um formato distinto do esperado pela testbench do professor. Por conta disso, fiz alterações para adequar o RV32I. Caso deseje ver o processador original, com todos os `.hex` que usei para testar e desenvolver, além de um README mais descritivo, acesse o [repositório](https://github.com/luizpoderoso/monociclo-riscv).

## Onde estão os arquivos

| Caminho | Conteúdo |
|---|---|
| `rtl/` | Módulos do processador (topo: `riscv_cpu.v`) |
| `tb/top/tb_riscv.v` | Testbench do processador (fornecido, com as alterações descritas abaixo) |
| `tb/unidade/` | Testbenches unitários, um por módulo |
| `programas/` | Torre de Hanói: código original em Python (`hanoi.py`), Assembly comentado (`hanoi.asm`), dumps do RARS (`hanoi.hex`, `hanoi.dados.hex`) e saída esperada (`hanoi.esperado`) |
| `relatorio.pdf` | Relatório (slides) |

## Implementação

Processador monociclo que implementa as 40 instruções do RV32I base, com memórias de instruções e de dados separadas e o mesmo mapa de memória do RARS (considerando que a opção "Compact, Text at Address 0" está ativa).

Além dos módulos que vimos no processador monociclo RISC-V simplificado do Harris & Harris (`pc_reg`, `instr_mem`, `reg_file`, `imm_gen`, `alu`, `control`, `data_mem`), o projeto tem:

- `branch_unit`: decide os desvios, comparando dois registradores com e sem sinal;
- `lsu`: acessos de byte e meia palavra, reunindo o `load_unit` (seleção e extensão de sinal na leitura) e o `store_unit` (substitui apenas os bytes gravados em `sb`/`sh`).

`ecall` e `ebreak` são sinalizados ao testbench pelas saídas `halt_ecall` e `halt_ebreak`; `fence` é tratada como nop. A saída `fault` existe, mas não detecta acessos inválidos (vale sempre 0).

## Como executar

```bash
make simulation PROG=programas/hanoi.hex           # estado final
make simulation verbose PROG=programas/hanoi.hex   # uma linha por instrução
make unit                                          # testbenches unitários
make test                                          # compara com hanoi.esperado
```

## Observações

O `tb/top/tb_riscv.v` foi alterado, com autorização do professor, para compilar e rodar no Icarus Verilog 13:

1. **`$sformatf` → `$sformat`** na função `desmontar`: o Icarus 13 não aceita atribuir o resultado do `$sformatf` a um vetor de bits. O texto agora é montado numa variável auxiliar (`txt`).
2. **Leitura dos `.hex`** na tarefa `carregar`: o Icarus 13 devolve `0` (e não fim de arquivo) ao terminar a leitura, o que era interpretado como erro. A condição passou a ser `r == 0 && !$feof(fd)`.