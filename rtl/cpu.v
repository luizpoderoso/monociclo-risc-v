`include "alu.v"
`include "control.v"
`include "data_mem.v"
`include "imm_gen.v"
`include "instr_mem.v"
`include "pc_reg.v"
`include "reg_file.v"
`include "branch_unit.v"
`include "load_unit.v"
`include "store_unit.v"

module cpu(
    input clk, 
    input rst,
    output halt_ecall,      // se ecall, 1
    output halt_ebreak);    // se ebreak, 1
    // ================== FIOS ==================
    // Instrução + PC
    wire [31:0] pc, pc_next, pc_target, pc_plus4, instr;
    // ALU
    wire [31:0] imm_ext, rd1, src_a, src_b, alu_result;
    wire branch, a_zero;
    // Memória de Dados + Result
    wire [31:0] write_data, new_word, read_data, load_data, result;
    // Control
    wire mem_write, alu_src, reg_write;
    wire [1:0] result_src, pc_src;
    wire [2:0] imm_src;
    wire [3:0] alu_ctrl;

    // ================== ecall / ebreak ==================
    assign halt_ecall  = (instr == 32'h00000073);
    assign halt_ebreak = (instr == 32'h00100073);

    // ================== VALORES PC ==================
    assign pc_plus4 = pc + 4;
    assign pc_target = pc + imm_ext;

    // ================== MUX ==================
    assign src_a = a_zero ? 32'd0 : rd1;
    assign src_b = alu_src ? imm_ext : write_data;

    assign result = (result_src == 2'b00) ? alu_result :
                (result_src == 2'b01) ? load_data  :
                (result_src == 2'b10) ? pc_plus4   :
                                        pc_target;   // 2'b11

    assign pc_next = (pc_src == 2'b00) ? pc_plus4   :
                 (pc_src == 2'b01) ? pc_target  :
                 (pc_src == 2'b10) ? {alu_result[31:1], 1'b0} :  // endereço par
                                     pc_plus4;                   // 2'b11 não é usado

    // ================== Datapath ==================
    pc_reg PC (
        .clk(clk),
        .rst(rst),
        .pc_next(pc_next),
        .pc(pc)
    );

    instr_mem I_MEM(
        .pc(pc),
        .instr(instr)
    );

    control CTRL(
        .op(instr[6:0]),
        .funct3(instr[14:12]),
        .funct7_bit30(instr[30]),
        .branch(branch),
        .a_zero(a_zero),
        .mem_write(mem_write),
        .alu_src(alu_src),
        .reg_write(reg_write),
        .pc_src(pc_src),
        .result_src(result_src),
        .alu_ctrl(alu_ctrl),
        .imm_src(imm_src)
    );

    reg_file REG_FILE(
        .we3(reg_write),
        .clk(clk),
        .a1(instr[19:15]),
        .a2(instr[24:20]),
        .a3(instr[11:7]),
        .wd3(result),
        .rd1(rd1),
        .rd2(write_data)
    );

    imm_gen IMM_GEN(
        .imm_src(imm_src),
        .imm(instr[31:7]),
        .imm_ext(imm_ext)
    );

    alu ALU(
        .alu_ctrl(alu_ctrl),
        .src_a(src_a),
        .src_b(src_b),
        .alu_result(alu_result),
        .zero() // não é mais utilizado pelo cpu, substituí pelo fio 'branch' mas decidi deixar aq
    );

    branch_unit BRANCH_UNIT(
        .a(rd1),
        .b(write_data), // rd2
        .funct3(instr[14:12]),
        .branch(branch)
    );

    data_mem D_MEM(
        .we(mem_write),
        .clk(clk),
        .addr(alu_result),
        .wd(new_word),
        .rd(read_data)
    );

    load_unit LOAD_UNIT(
        .word(read_data),
        .offset(alu_result[1:0]),
        .funct3(instr[14:12]),
        .load_data(load_data)
    );

    store_unit STORE_UNIT(
        .old_word(read_data),
        .store_data(write_data),
        .offset(alu_result[1:0]),
        .funct3(instr[14:12]),
        .new_word(new_word)
    );
endmodule