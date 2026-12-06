`timescale 1ns/1ps

module tb_control;
    reg  [6:0] op;
    reg  [2:0] funct3;
    reg        funct7_bit30;
    reg        branch;
    wire       illegal, a_zero, mem_write, alu_src, reg_write;
    wire [1:0] pc_src, result_src;
    wire [2:0] imm_src;
    wire [3:0] alu_ctrl;

    integer erros = 0, testes = 0;

    // palavra de controle completa (16 bits), na ordem da tabela:
    // {illegal, reg_write, alu_src, a_zero, mem_write, imm_src, result_src, pc_src, alu_ctrl}
    wire [15:0] controle = {illegal, reg_write, alu_src, a_zero, mem_write,
                            imm_src, result_src, pc_src, alu_ctrl};

    // opcodes
    localparam OP_R     = 7'b0110011, OP_IMM = 7'b0010011, OP_LOAD  = 7'b0000011,
               OP_STORE = 7'b0100011, OP_BR  = 7'b1100011, OP_JAL   = 7'b1101111,
               OP_JALR  = 7'b1100111, OP_LUI = 7'b0110111, OP_AUIPC = 7'b0010111,
               OP_SYS   = 7'b1110011, OP_FENCE = 7'b0001111;
    // opcodes que não pertencem ao RV32I
    localparam OP_INV_ZERO = 7'b0000000, OP_INV_UNS = 7'b1111111, OP_INV_FP = 7'b1010011;

    // funct3
    localparam F3_ADD = 3'b000, F3_SLL = 3'b001, F3_SLT = 3'b010, F3_SLTU = 3'b011,
               F3_XOR = 3'b100, F3_SR  = 3'b101, F3_OR  = 3'b110, F3_AND  = 3'b111;
    localparam F3_B = 3'b000, F3_H = 3'b001, F3_W = 3'b010, F3_BU = 3'b100, F3_HU = 3'b101;
    localparam F3_BEQ = 3'b000, F3_BNE = 3'b001, F3_BLT = 3'b100, F3_BGE = 3'b101,
               F3_BLTU = 3'b110, F3_BGEU = 3'b111;

    // códigos da ALU
    localparam ADD  = 4'b0000, SUB = 4'b1000, SLL = 4'b0001, SLT = 4'b0010,
               SLTU = 4'b0011, XOR = 4'b0100, SRL = 4'b0101, SRA = 4'b1101,
               OR   = 4'b0110, AND = 4'b0111;
    // imm_src
    localparam IMM_I = 3'b000, IMM_S = 3'b001, IMM_B = 3'b010, IMM_J = 3'b011, IMM_U = 3'b100;
    // result_src
    localparam RES_ALU = 2'b00, RES_MEM = 2'b01, RES_PC4 = 2'b10, RES_PCIMM = 2'b11;
    // pc_src
    localparam PC_4 = 2'b00, PC_IMM = 2'b01, PC_ALU = 2'b10;

    // monta a palavra de controle esperada a partir das colunas da tabela
        function [15:0] cw(input il, input rw, input as, input az, input mw, input [2:0] imm,
                       input [1:0] res, input [1:0] pc, input [3:0] alu);
        cw = {il, rw, as, az, mw, imm, res, pc, alu};
    endfunction

    // palavras de controle esperadas por classe
    `define CW_R(alu)    cw(0, 1, 0, 0, 0, IMM_I, RES_ALU,   PC_4,   alu)
    `define CW_IMM(alu)  cw(0, 1, 1, 0, 0, IMM_I, RES_ALU,   PC_4,   alu)
    `define CW_LOAD      cw(0, 1, 1, 0, 0, IMM_I, RES_MEM,   PC_4,   ADD)
    `define CW_STORE     cw(0, 0, 1, 0, 1, IMM_S, RES_ALU,   PC_4,   ADD)
    `define CW_BR(pc)    cw(0, 0, 0, 0, 0, IMM_B, RES_ALU,   pc,     ADD)
    `define CW_JAL       cw(0, 1, 0, 0, 0, IMM_J, RES_PC4,   PC_IMM, ADD)
    `define CW_JALR      cw(0, 1, 1, 0, 0, IMM_I, RES_PC4,   PC_ALU, ADD)
    `define CW_LUI       cw(0, 1, 1, 1, 0, IMM_U, RES_ALU,   PC_4,   ADD)
    `define CW_AUIPC     cw(0, 1, 0, 0, 0, IMM_U, RES_PCIMM, PC_4,   ADD)
    `define CW_NADA      cw(0, 0, 0, 0, 0, IMM_I, RES_ALU,   PC_4,   ADD)   // nop válido
    `define CW_INV       cw(1, 0, 0, 0, 0, IMM_I, RES_ALU,   PC_4,   ADD)   // instrução inválida

    control dut (.op(op), .funct3(funct3), .funct7_bit30(funct7_bit30), .branch(branch),
                 .illegal(illegal), .a_zero(a_zero), .mem_write(mem_write), .alu_src(alu_src),
                 .reg_write(reg_write), .pc_src(pc_src), .result_src(result_src),
                 .imm_src(imm_src), .alu_ctrl(alu_ctrl));

    // compara a palavra de controle completa com a esperada e conta erros
    task verifica(input [15:0] esperado, input [8*32-1:0] nome);
        begin
            #1 testes = testes + 1;
            if (controle !== esperado) begin
                erros = erros + 1;
                $display("ERRO %0s: op=%b f3=%b b30=%b br=%b -> il=%b rw=%b as=%b az=%b mw=%b imm=%b res=%b pc=%b alu=%b (esperado il=%b rw=%b as=%b az=%b mw=%b imm=%b res=%b pc=%b alu=%b)",
                         nome, op, funct3, funct7_bit30, branch,
                         controle[15], controle[14], controle[13], controle[12], controle[11],
                         controle[10:8], controle[7:6], controle[5:4], controle[3:0],
                         esperado[15], esperado[14], esperado[13], esperado[12], esperado[11],
                         esperado[10:8], esperado[7:6], esperado[5:4], esperado[3:0]);
            end
        end
    endtask

    // aplica as entradas e verifica
    task testa(input [6:0] o, input [2:0] f3, input b30, input br,
               input [15:0] esperado, input [8*32-1:0] nome);
        begin
            op = o; funct3 = f3; funct7_bit30 = b30; branch = br;
            verifica(esperado, nome);
        end
    endtask

    initial begin
        // ---------------- tipo R ----------------
        testa(OP_R, F3_ADD,  0, 0, `CW_R(ADD),  "add");
        testa(OP_R, F3_ADD,  1, 0, `CW_R(SUB),  "sub");
        testa(OP_R, F3_SLL,  0, 0, `CW_R(SLL),  "sll");
        testa(OP_R, F3_SLT,  0, 0, `CW_R(SLT),  "slt");
        testa(OP_R, F3_SLTU, 0, 0, `CW_R(SLTU), "sltu");
        testa(OP_R, F3_XOR,  0, 0, `CW_R(XOR),  "xor");
        testa(OP_R, F3_SR,   0, 0, `CW_R(SRL),  "srl");
        testa(OP_R, F3_SR,   1, 0, `CW_R(SRA),  "sra");
        testa(OP_R, F3_OR,   0, 0, `CW_R(OR),   "or");
        testa(OP_R, F3_AND,  0, 0, `CW_R(AND),  "and");

        // ---------------- tipo I aritmético ----------------
        testa(OP_IMM, F3_ADD,  0, 0, `CW_IMM(ADD),  "addi");
        testa(OP_IMM, F3_SLT,  0, 0, `CW_IMM(SLT),  "slti");
        testa(OP_IMM, F3_SLTU, 0, 0, `CW_IMM(SLTU), "sltiu");
        testa(OP_IMM, F3_XOR,  0, 0, `CW_IMM(XOR),  "xori");
        testa(OP_IMM, F3_OR,   0, 0, `CW_IMM(OR),   "ori");
        testa(OP_IMM, F3_AND,  0, 0, `CW_IMM(AND),  "andi");
        testa(OP_IMM, F3_SLL,  0, 0, `CW_IMM(SLL),  "slli");
        testa(OP_IMM, F3_SR,   0, 0, `CW_IMM(SRL),  "srli");
        testa(OP_IMM, F3_SR,   1, 0, `CW_IMM(SRA),  "srai");
        // pegadinha: imediato negativo deixa o bit 30 em 1, mas não pode virar SUB/inválido
        testa(OP_IMM, F3_ADD,  1, 0, `CW_IMM(ADD),  "addi imm negativo");
        testa(OP_IMM, F3_SLT,  1, 0, `CW_IMM(SLT),  "slti imm negativo");
        testa(OP_IMM, F3_SLTU, 1, 0, `CW_IMM(SLTU), "sltiu imm negativo");
        testa(OP_IMM, F3_XOR,  1, 0, `CW_IMM(XOR),  "xori imm negativo");
        testa(OP_IMM, F3_OR,   1, 0, `CW_IMM(OR),   "ori imm negativo");
        testa(OP_IMM, F3_AND,  1, 0, `CW_IMM(AND),  "andi imm negativo");

        // ---------------- loads ----------------
        testa(OP_LOAD, F3_B,  0, 0, `CW_LOAD, "lb");
        testa(OP_LOAD, F3_H,  0, 0, `CW_LOAD, "lh");
        testa(OP_LOAD, F3_W,  0, 0, `CW_LOAD, "lw");
        testa(OP_LOAD, F3_BU, 0, 0, `CW_LOAD, "lbu");
        testa(OP_LOAD, F3_HU, 0, 0, `CW_LOAD, "lhu");
        testa(OP_LOAD, F3_W,  1, 0, `CW_LOAD, "lw offset negativo");   // bit 30 = 1 não muda a ALU

        // ---------------- stores ----------------
        testa(OP_STORE, F3_B, 0, 0, `CW_STORE, "sb");
        testa(OP_STORE, F3_H, 0, 0, `CW_STORE, "sh");
        testa(OP_STORE, F3_W, 0, 0, `CW_STORE, "sw");
        testa(OP_STORE, F3_W, 1, 0, `CW_STORE, "sw offset negativo");

        // ---------------- branches (desvio não tomado e tomado) ----------------
        testa(OP_BR, F3_BEQ,  0, 0, `CW_BR(PC_4),   "beq nao tomado");
        testa(OP_BR, F3_BEQ,  0, 1, `CW_BR(PC_IMM), "beq tomado");
        testa(OP_BR, F3_BNE,  0, 0, `CW_BR(PC_4),   "bne nao tomado");
        testa(OP_BR, F3_BNE,  0, 1, `CW_BR(PC_IMM), "bne tomado");
        testa(OP_BR, F3_BLT,  0, 0, `CW_BR(PC_4),   "blt nao tomado");
        testa(OP_BR, F3_BLT,  0, 1, `CW_BR(PC_IMM), "blt tomado");
        testa(OP_BR, F3_BGE,  0, 0, `CW_BR(PC_4),   "bge nao tomado");
        testa(OP_BR, F3_BGE,  0, 1, `CW_BR(PC_IMM), "bge tomado");
        testa(OP_BR, F3_BLTU, 0, 0, `CW_BR(PC_4),   "bltu nao tomado");
        testa(OP_BR, F3_BLTU, 0, 1, `CW_BR(PC_IMM), "bltu tomado");
        testa(OP_BR, F3_BGEU, 0, 0, `CW_BR(PC_4),   "bgeu nao tomado");
        testa(OP_BR, F3_BGEU, 0, 1, `CW_BR(PC_IMM), "bgeu tomado");
        testa(OP_BR, F3_BNE,  1, 1, `CW_BR(PC_IMM), "bne tomado offset negativo");

        // ---------------- saltos ----------------
        testa(OP_JAL,  F3_ADD, 0, 0, `CW_JAL,  "jal");
        testa(OP_JAL,  F3_ADD, 1, 0, `CW_JAL,  "jal offset negativo");
        testa(OP_JALR, F3_ADD, 0, 0, `CW_JALR, "jalr");

        // ---------------- tipo U ----------------
        testa(OP_LUI,   F3_ADD, 0, 0, `CW_LUI,   "lui");
        testa(OP_LUI,   F3_SR,  1, 0, `CW_LUI,   "lui (bits do imm em f3/b30)");
        testa(OP_AUIPC, F3_ADD, 0, 0, `CW_AUIPC, "auipc");

        // ---------------- sistema / fence: tudo em 0 ----------------
        testa(OP_SYS,   F3_ADD, 0, 0, `CW_NADA, "ecall");
        testa(OP_SYS,   F3_ADD, 0, 0, `CW_NADA, "ebreak");   // difere de ecall só no imm (bit 20)
        testa(OP_FENCE, F3_ADD, 0, 0, `CW_NADA, "fence");

        // ---------------- opcodes inválidos: illegal = 1 ----------------
        testa(OP_INV_ZERO, F3_ADD, 0, 0, `CW_INV, "invalido 0000000");
        testa(OP_INV_UNS,  F3_AND, 1, 1, `CW_INV, "invalido 1111111");
        testa(OP_INV_FP,   F3_ADD, 0, 1, `CW_INV, "invalido 1010011 (OP-FP)");

        // ---------------- entrada de desvio em 1 fora de branch não muda nada ----------------
        testa(OP_R,     F3_ADD, 0, 1, `CW_R(ADD), "add com branch=1");
        testa(OP_STORE, F3_W,   0, 1, `CW_STORE,  "sw com branch=1");
        testa(OP_JAL,   F3_ADD, 0, 1, `CW_JAL,    "jal com branch=1");
        testa(OP_JALR,  F3_ADD, 0, 1, `CW_JALR,   "jalr com branch=1");
        testa(OP_SYS,   F3_ADD, 0, 1, `CW_NADA,   "ecall com branch=1");

        // resultado
        if (erros == 0) $display("TESTE OK: tb_control (%0d verificacoes)", testes);
        else            $display("FALHOU: tb_control (%0d de %0d)", erros, testes);
        $finish;
    end
endmodule
