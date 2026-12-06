`include "imm_gen.v"

module tb_imm_gen;
    reg  [2:0]  imm_src;
    reg  [31:0] instr;          // palavra de instrução completa
    wire [31:0] imm_ext;

    integer erros = 0, testes = 0;

    // códigos de imm_src
    localparam IMM_I = 3'b000, IMM_S = 3'b001, IMM_B = 3'b010,
               IMM_J = 3'b011, IMM_U = 3'b100;

    // a porta imm recebe instr[31:7]
    imm_gen dut (.imm_src(imm_src), .imm(instr[31:7]), .imm_ext(imm_ext));

    // compara o imediato estendido com o esperado e conta erros
    task verifica(input [31:0] esperado, input [8*40-1:0] nome);
        begin
            #1 testes = testes + 1;
            if (imm_ext !== esperado) begin
                erros = erros + 1;
                $display("ERRO %0s: instr=%h imm_src=%b -> %h (esperado %h)",
                         nome, instr, imm_src, imm_ext, esperado);
            end
        end
    endtask

    initial begin
        // tipo I: imm[11:0] = instr[31:20]
        imm_src = IMM_I;
        instr = 32'h7FF00093; verifica(32'h000007FF, "I: maximo (addi x1, x0, 2047)");
        instr = 32'h80000093; verifica(32'hFFFFF800, "I: minimo (addi x1, x0, -2048)");
        instr = 32'h00510093; verifica(32'h00000005, "I: positivo (addi x1, x2, 5)");
        instr = 32'hFFF10093; verifica(32'hFFFFFFFF, "I: negativo (addi x1, x2, -1)");
        instr = 32'hFFC12283; verifica(32'hFFFFFFFC, "I: load (lw x5, -4(x2))");
        instr = 32'h00008067; verifica(32'h00000000, "I: zero (jalr x0, 0(x1))");

        // tipo S: imm[11:5] = instr[31:25], imm[4:0] = instr[11:7]
        imm_src = IMM_S;
        instr = 32'h80512023; verifica(32'hFFFFF800, "S: minimo (sw x5, -2048(x2))");
        instr = 32'h7E512FA3; verifica(32'h000007FF, "S: maximo (sw x5, 2047(x2))");
        instr = 32'h00512423; verifica(32'h00000008, "S: positivo (sw x5, 8(x2))");
        instr = 32'hFE618FA3; verifica(32'hFFFFFFFF, "S: negativo (sb x6, -1(x3))");

        // tipo B: imm[12|10:5] = instr[31:25], imm[4:1|11] = instr[11:7], imm[0] = 0
        imm_src = IMM_B;
        instr = 32'h80208063; verifica(32'hFFFFF000, "B: minimo (beq x1, x2, -4096)");
        instr = 32'h7E208FE3; verifica(32'h00000FFE, "B: maximo (beq x1, x2, 4094)");
        instr = 32'h00208463; verifica(32'h00000008, "B: positivo (beq x1, x2, 8)");
        instr = 32'hFE209CE3; verifica(32'hFFFFFFF8, "B: negativo (bne x1, x2, -8)");
        instr = 32'h0041D0E3; verifica(32'h00000800, "B: so o bit 11 (bge x3, x4, 2048)");

        // tipo J: imm[20|10:1|11|19:12] = instr[31:12], imm[0] = 0
        // obs.: +1 MiB não é representável; o máximo é 1 MiB - 2
        imm_src = IMM_J;
        instr = 32'h800000EF; verifica(32'hFFF00000, "J: minimo (jal x1, -1048576)");
        instr = 32'h7FFFF0EF; verifica(32'h000FFFFE, "J: maximo (jal x1, 1048574)");
        instr = 32'h001000EF; verifica(32'h00000800, "J: so o bit 11 (jal x1, 2048)");
        instr = 32'hFFDFF06F; verifica(32'hFFFFFFFC, "J: negativo (jal x0, -4)");
        instr = 32'h554550EF; verifica(32'h00055554, "J: bits alternados (jal x1, 0x55554)");

        // tipo U: imm[31:12] = instr[31:12], imm[11:0] = 0
        imm_src = IMM_U;
        instr = 32'hFFFFF2B7; verifica(32'hFFFFF000, "U: maximo (lui x5, 0xFFFFF)");
        instr = 32'h000012B7; verifica(32'h00001000, "U: minimo nao nulo (lui x5, 0x00001)");
        instr = 32'h800002B7; verifica(32'h80000000, "U: so o bit 31 (lui x5, 0x80000)");
        instr = 32'h12345097; verifica(32'h12345000, "U: auipc (auipc x1, 0x12345)");

        // resultado
        if (erros == 0) $display("TESTE OK: tb_imm_gen (%0d verificacoes)", testes);
        else            $display("FALHOU: tb_imm_gen (%0d de %0d)", erros, testes);
        $finish;
    end
endmodule
