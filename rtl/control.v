`timescale 1ns/1ps

module control(
    input [6:0] op,
    input [2:0] funct3,
    input funct7_bit30,
    input branch,
    output reg a_zero,
    output reg mem_write,
    output reg alu_src,
    output reg reg_write,
    output reg illegal,
    output reg [1:0] pc_src,
    output reg [1:0] result_src,
    output reg [2:0] imm_src,
    output reg [3:0] alu_ctrl
);
    always @(*) begin
        mem_write  = 1'b0;     // não pode escrever na memória
        alu_src    = 1'b0;     // src_b = write_data
        reg_write  = 1'b0;     // não pode escrever no reg
        a_zero     = 1'b0;     // src_a = rd1
        pc_src     = 2'b00;    // pc + 4
        result_src = 2'b00;    // result vem da ALU
        imm_src    = 3'b000;   // tipo I
        alu_ctrl   = 4'b0000;  // soma
        illegal    = 1'b0;     // operação ilegal apenas se um opcode inválido for detectado

        case (op)
            7'b0010011: begin          // tipo I (exceto os de carregamento e jalr)
                reg_write = 1'b1;      // grava em rd
                alu_src   = 1'b1;      // src_b = imediato
                imm_src   = 3'b000;    // tipo I
                
                if (funct3 == 3'b101) alu_ctrl = {funct7_bit30, funct3};
                else alu_ctrl = {1'b0, funct3};
            end
            7'b1100111: begin          // tipo I - jalr
                reg_write  = 1'b1;     // grava em rd
                alu_src    = 1'b1;     // src_b = imediato   ← faltava
                result_src = 2'b10;    // result = pc + 4
                pc_src     = 2'b10;    // pc = rs1 + imm (saída da ALU)
            end
            7'b0000011: begin          // tipo I - carregamento (lw, lb, lh, etc.)
                reg_write  = 1'b1;     // grava em rd
                alu_src    = 1'b1;     // src_b = imediato
                result_src = 2'b01;    // result vem da memória
            end
            7'b0100011: begin          // tipo S
                mem_write = 1'b1;      // pode escrever na memória
                alu_src   = 1'b1;      // src_b = imediato
                imm_src   = 3'b001;    // tipo S
            end
            7'b0110111: begin          // lui
                reg_write = 1'b1;      // grava em rd
                a_zero = 1'b1;         // src_a = 0
                alu_src = 1'b1;        // src_b = imediato
                imm_src = 3'b100;      // tipo U
            end
            7'b0010111: begin          // auipc
                reg_write  = 1'b1;     // grava em rd
                imm_src    = 3'b100;   // tipo U
                result_src = 2'b11;    // result = pc + imm
            end
            7'b1101111: begin          // jal
                reg_write  = 1'b1;     // grava em rd
                imm_src    = 3'b011;   // tipo J
                result_src = 2'b10;    // result = pc + 4
                pc_src     = 2'b01;    // pc = pc + imm
            end
            7'b0110011: begin          // tipo R
                reg_write = 1'b1;      // pode escrever no reg
                alu_ctrl = {funct7_bit30, funct3};
            end
            7'b1100011: begin          // tipo B
                imm_src = 3'b010;      // tipo B
                if (branch)            // condição validada pra desvio
                    pc_src = 2'b01;    // desvio
            end
            7'b1110011: begin
            end
            7'b0001111: begin
            end
            default: begin
                illegal = 1;
            end
            // o opcode '1110011' de ecall/ebreak foi ignorado conscientemente, pois o
            // comportamento que decidi aplicar para ambas as instruções foi ignorar.
            // de qualquer forma, quando uma dessas instruções é decodificada, um indicador
            // é retornado por "cpu.v" e cabe ao testbench tratar o ecall/ebreak
        endcase
    end
endmodule