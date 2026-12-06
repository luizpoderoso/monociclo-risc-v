# ============================================================================
#  COMP0415 - Arquitetura de Computadores - UFS/DCOMP - 2026.2
#  Projeto: Processador RISC-V RV32I de ciclo único em Verilog
# ----------------------------------------------------------------------------
#  Makefile (ARQUIVO FORNECIDO - NÃO MODIFIQUE; é substituído na correção)
#  Requer: Icarus Verilog >= 11 (iverilog, vvp); opcional: GTKWave, Verilator.
#
#  make                          compila o processador + tb/top/tb_riscv.v
#  make simulation               executa PROG (padrão: programa.hex) e imprime
#                                o estado final
#  make simulation verbose       idem, com uma linha por instrução
#  make simulation wave          idem, gerando onda.vcd e abrindo o GTKWave
#  make unit [M=alu]             testbenches tb/unidade/tb_*.v (ou só tb_alu)
#  make integration              testbenches tb/integracao/tb_int_*.v
#  make test                     programas/*.hex comparados com os .esperado
#  make expected                 (re)gera os .esperado com o seu processador
#  make lint                     verificação de estilo com o Verilator
#  make entrega MATRICULA=...    roda unit + integration e gera <MATRICULA>.tar.gz
#  make verificar                confere se os arquivos fornecidos estão intactos
#  make clean                    remove arquivos gerados
#
#  Variáveis: PROG=arquivo.hex DATA=dados.hex MAX=1000000
#    Ex.: make simulation verbose PROG=programas/fibonacci.hex
#  Se DATA não for informado e existir <PROG sem .hex>.dados.hex (ou
#  dados.hex, para o programa padrão), ele é carregado automaticamente.
# ============================================================================

IVERILOG := iverilog -g2012 -Wall -Irtl
VVP      := vvp -n
RTL      := $(filter-out rtl/riscv_defs.vh,$(wildcard rtl/*.v))
SIM      := build/sim.vvp
FILTRO   := grep -v -e '\$$finish called' -e '^VCD info'

PROG    ?= programa.hex
MAX     ?= 1000000
DATA    ?= $(firstword $(wildcard $(PROG:.hex=.dados.hex)) \
                       $(if $(filter programa.hex,$(PROG)),$(wildcard dados.hex)))

FLAGS :=
ifneq ($(filter verbose,$(MAKECMDGOALS)),)
  FLAGS += +VERBOSE
endif
ifneq ($(filter wave,$(MAKECMDGOALS)),)
  FLAGS += +VCD
endif

PROGRAMAS := $(filter-out %.dados.hex,$(wildcard programas/*.hex))
UNIT      := $(if $(M),tb/unidade/tb_$(M).v,$(wildcard tb/unidade/tb_*.v))
INTEG     := $(wildcard tb/integracao/tb_int_*.v)
KIT       := Makefile rtl/riscv_defs.vh tb/top/tb_riscv.v

.PHONY: all simulation verbose wave unit integration test expected lint entrega verificar clean

all: $(SIM)

$(SIM): $(RTL) rtl/riscv_defs.vh tb/top/tb_riscv.v | build
	$(IVERILOG) -s tb_riscv -o $@ $(RTL) tb/top/tb_riscv.v

build:
	@mkdir -p build

# ---------------------------------------------------------------- execução --
simulation: $(SIM)
	@$(VVP) $(SIM) +PROG=$(PROG) $(if $(DATA),+DATA=$(DATA)) +MAX=$(MAX) $(FLAGS) | $(FILTRO)
	@if [ -n "$(filter wave,$(MAKECMDGOALS))" ]; then \
	   (command -v gtkwave > /dev/null && gtkwave onda.vcd > /dev/null 2>&1 &) || \
	   echo "onda.vcd gerado (GTKWave não encontrado)"; fi

verbose wave: simulation
	@:

# --------------------------------------------- testbenches do aluno (TDD) --
# Cada testbench é compilado com todo o rtl/ e deve imprimir TESTE OK ou FALHOU.
define RODA_TB
	ok=0; falha=0; for t in $(1); do \
	  nome=$$(basename $$t .v); \
	  if ! $(IVERILOG) -s $$nome -o build/$$nome.vvp $(RTL) $$t > build/$$nome.log 2>&1; then \
	    echo "[ NAO COMPILOU ] $$nome   (veja build/$$nome.log)"; falha=$$((falha+1)); continue; fi; \
	  timeout 60 $(VVP) build/$$nome.vvp >> build/$$nome.log 2>&1; \
	  if grep -q "FALHOU" build/$$nome.log || ! grep -q "TESTE OK" build/$$nome.log; then \
	    echo "[    FALHOU    ] $$nome   (veja build/$$nome.log)"; falha=$$((falha+1)); \
	  else echo "[      OK      ] $$nome"; ok=$$((ok+1)); fi; \
	done; echo "Resultado: $$ok OK, $$falha com falha."; [ $$falha -eq 0 ]
endef

unit: | build
	@$(call RODA_TB,$(UNIT))

integration: | build
	@$(call RODA_TB,$(INTEG))

# ---------------------------------------------------------------- programas --
test: $(SIM)
	@ok=0; falha=0; for t in $(PROGRAMAS); do \
	  b=$${t%.hex}; d=""; [ -f $$b.dados.hex ] && d="+DATA=$$b.dados.hex"; \
	  $(VVP) $(SIM) +PROG=$$t $$d +MAX=$(MAX) 2>&1 | $(FILTRO) > $$b.saida; \
	  if [ ! -f $$b.esperado ]; then echo "[ SEM GABARITO ] $$t"; \
	  elif diff -q $$b.esperado $$b.saida > /dev/null; then \
	    echo "[      OK      ] $$t"; ok=$$((ok+1)); \
	  else echo "[    FALHOU    ] $$t   (diff $$b.esperado $$b.saida)"; falha=$$((falha+1)); fi; \
	done; echo "Resultado: $$ok OK, $$falha com falha."; [ $$falha -eq 0 ]

expected: $(SIM)
	@for t in $(PROGRAMAS); do \
	  b=$${t%.hex}; d=""; [ -f $$b.dados.hex ] && d="+DATA=$$b.dados.hex"; \
	  $(VVP) $(SIM) +PROG=$$t $$d +MAX=$(MAX) 2>&1 | $(FILTRO) > $$b.esperado; echo "gerado $$b.esperado"; \
	done

lint:
	verilator --lint-only -Wall -Wno-DECLFILENAME -Wno-UNUSEDSIGNAL -Irtl --top-module riscv_cpu $(RTL)

# ------------------------------------------------------------------ entrega --
entrega:
	@test -n "$(MATRICULA)" || { echo "Uso: make entrega MATRICULA=<sua matrícula>"; exit 1; }
	@test -f relatorio.pdf  || { echo "Falta relatorio.pdf na raiz do projeto."; exit 1; }
	@test -f README.md      || { echo "Falta README.md na raiz do projeto."; exit 1; }
	@echo "== testes unitários ==";     $(MAKE) -s unit        || echo "ATENÇÃO: há testes unitários falhando."
	@echo "== testes de integração =="; $(MAKE) -s integration || echo "ATENÇÃO: há testes de integração falhando."
	@$(MAKE) -s clean > /dev/null
	tar czf $(MATRICULA).tar.gz Makefile README.md relatorio.pdf rtl tb programas
	@echo "Entrega gerada: $(MATRICULA).tar.gz"

verificar:
	@sha256sum -c kit.sha256

clean:
	rm -rf build onda.vcd programas/*.saida
