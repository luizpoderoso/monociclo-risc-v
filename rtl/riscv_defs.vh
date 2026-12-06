// ============================================================================
//  COMP0415 - Arquitetura de Computadores - UFS/DCOMP - 2026.2
//  Projeto: Processador RISC-V RV32I de ciclo único em Verilog
//  riscv_defs.vh -- constantes do projeto (ARQUIVO FORNECIDO - NÃO MODIFIQUE)
// ============================================================================
`ifndef RISCV_DEFS_VH
`define RISCV_DEFS_VH

`timescale 1ns/1ps

// ---- opcodes (instr[6:0]) ---------------------------------------------------
`define OP_R       7'b0110011
`define OP_IMM     7'b0010011
`define OP_LOAD    7'b0000011
`define OP_STORE   7'b0100011
`define OP_BRANCH  7'b1100011
`define OP_LUI     7'b0110111
`define OP_AUIPC   7'b0010111
`define OP_JAL     7'b1101111
`define OP_JALR    7'b1100111
`define OP_SYSTEM  7'b1110011
`define OP_FENCE   7'b0001111

`define INSTR_ECALL  32'h00000073
`define INSTR_EBREAK 32'h00100073

// ---- operações da ALU (alu_op) --------------------------------------------
`define ALU_ADD   4'd0
`define ALU_SUB   4'd1
`define ALU_AND   4'd2
`define ALU_OR    4'd3
`define ALU_XOR   4'd4
`define ALU_SLL   4'd5
`define ALU_SRL   4'd6
`define ALU_SRA   4'd7
`define ALU_SLT   4'd8
`define ALU_SLTU  4'd9

// ---- seletor do imediato (imm_sel) ------------------------------------------
`define IMM_I  3'd0
`define IMM_S  3'd1
`define IMM_B  3'd2
`define IMM_U  3'd3
`define IMM_J  3'd4

// ---- mux da entrada A da ALU (asel) -----------------------------------------
`define ASEL_RS1   2'd0
`define ASEL_PC    2'd1
`define ASEL_ZERO  2'd2

// ---- mux da entrada B da ALU (bsel) -----------------------------------------
`define BSEL_RS2   1'b0
`define BSEL_IMM   1'b1

// ---- mux de write-back (wb_sel) ---------------------------------------------
`define WB_ALU  2'd0
`define WB_MEM  2'd1
`define WB_PC4  2'd2

// ---- mapa de memória (RARS: Compact, Text at Address 0) --------------------
`define TEXT_LAST  32'h00001FFC   // último endereço de instrução válido
`define DATA_BASE  32'h00002000   // início de .data (u_dmem.mem[0])
`define DATA_END   32'h00003FFF   // último byte de dados/pilha
`define SP_INIT    32'h00003FFC   // valor de reset de x2
`define GP_INIT    32'h00001800   // valor de reset de x3

`endif
