`timescale 1ns/1ps

module tb_alu;
    reg  [3:0]  alu_ctrl;
    reg  [31:0] src_a, src_b;
    wire [31:0] alu_result;
    wire        zero;

    integer erros = 0, testes = 0, i;

    // códigos da ALU
    localparam ADD  = 4'b0000, SUB = 4'b1000, SLL = 4'b0001, SLT = 4'b0010,
               SLTU = 4'b0011, XOR = 4'b0100, SRL = 4'b0101, SRA = 4'b1101,
               OR   = 4'b0110, AND = 4'b0111;

    alu dut (.alu_ctrl(alu_ctrl), .src_a(src_a), .src_b(src_b),
             .alu_result(alu_result), .zero(zero));

    // compara o resultado com o esperado e conta erros
    task verifica(input [31:0] esperado, input [8*32-1:0] nome);
        begin
            #1 testes = testes + 1;
            if (alu_result !== esperado) begin
                erros = erros + 1;
                $display("ERRO %0s: a=%h b=%h op=%b -> %h (esperado %h)",
                         nome, src_a, src_b, alu_ctrl, alu_result, esperado);
            end
        end
    endtask

    // compara a saída zero com o esperado (útil para as instruções de comparação)
    task verifica_zero(input esperado, input [8*32-1:0] nome);
        begin
            #1 testes = testes + 1;
            if (zero !== esperado) begin
                erros = erros + 1;
                $display("ERRO %0s: a=%h b=%h op=%b -> zero=%b (esperado %b)",
                         nome, src_a, src_b, alu_ctrl, zero, esperado);
            end
        end
    endtask

    initial begin
        // 1) casos dirigidos: bordas e pegadinhas
        src_a = 32'h7FFFFFFF; src_b = 1; alu_ctrl = ADD; verifica(32'h80000000, "add: overflow");
        src_a = -1; src_b = 1; alu_ctrl = ADD; verifica(0, "add: -1 + 1");

        src_a = 0; src_b = 1; alu_ctrl = SUB; verifica(-1, "sub: negativo");
        src_a = 32'h80000000; src_b = 1; alu_ctrl = SUB; verifica(32'h7FFFFFFF, "sub: menor - 1");

        src_a = 32'hF0F0F0F0; src_b = 32'hFF00FF00; alu_ctrl = AND; verifica(32'hF000F000, "and");
        src_a = 32'hF0F0F0F0; src_b = 32'hFF00FF00; alu_ctrl = OR; verifica(32'hFFF0FFF0, "or");
        src_a = 32'hF0F0F0F0; src_b = 32'hFF00FF00; alu_ctrl = XOR; verifica(32'h0FF00FF0, "xor");
        
        src_a = 1; src_b = 31; alu_ctrl = SLL; verifica(32'h80000000, "sll: maior deslocamento");
        src_a = 1; src_b = 35; alu_ctrl = SLL; verifica(32'h00000008, "sll: 5 bits lsb são considerados");

        src_a = 32'h80000000; src_b = 31; alu_ctrl = SRL; verifica(1, "srl: maior deslocamento");
        src_a = 32'hFFFFFFF9; src_b = 3; alu_ctrl = SRL; verifica(32'h1FFFFFFF, "srl: 0 à esq");

        src_a = 32'hFFFFFFF9; src_b = 3; alu_ctrl = SRA; verifica(32'hFFFFFFFF, "sra: mantém o sinal");
        src_a = 32'h80000000; src_b = 31; alu_ctrl = SRA; verifica(32'hFFFFFFFF, "sra: mantém o sinal");

        src_a = 32'hFFFFFFFF; src_b = 1; alu_ctrl = SLT; verifica(1, "slt: -1 < 1");
        src_a = 1; src_b = 32'hFFFFFFFF; alu_ctrl = SLT; verifica(0, "slt: 1 < -1");
        src_a = 1; src_b = 1; alu_ctrl = SLT; verifica(0, "slt: 1 < 1");
        src_a = 32'h80000000; src_b = 32'h7FFFFFFF; alu_ctrl = SLT; verifica(1, "slt: min < max");

        src_a = 32'hFFFFFFFF; src_b = 1; alu_ctrl = SLTU; verifica(0, "sltu: número gigante < 1");
        src_a = 1; src_b = 32'hFFFFFFFF; alu_ctrl = SLTU; verifica(1, "sltu: 1 < número gigante");
        src_a = 32'h80000000; src_b = 32'h7FFFFFFF; alu_ctrl = SLTU; verifica(0, "sltu: 0x80000000 < 0x7FFFFFFF");

        // saída 0
        src_a = 7; src_b = 7; alu_ctrl = SUB; verifica_zero(1, "zero: 7 - 7");
        src_a = 7; src_b = 5; alu_ctrl = SUB; verifica_zero(0, "zero: 7 - 5");
        src_a = 32'h80000000; src_b = 0; alu_ctrl = SUB; verifica_zero(0, "zero: bit de sinal diferente, resto igual");

        // 2) casos aleatorios contra um modelo de referencia comportamental
        for (i = 0; i < 1000; i = i + 1) begin
            src_a = $urandom; src_b = $urandom;
            
            alu_ctrl = ADD; verifica(src_a + src_b, "add aleatorio");
            alu_ctrl = SUB; verifica(src_a - src_b, "sub aleatorio");
            alu_ctrl = AND; verifica(src_a & src_b, "and aleatorio");
            alu_ctrl = OR; verifica(src_a | src_b, "or aleatorio");
            alu_ctrl = XOR; verifica(src_a ^ src_b, "xor aleatorio");
            alu_ctrl = SLL; verifica(src_a << src_b[4:0], "sll aleatorio");
            alu_ctrl = SRL; verifica(src_a >> src_b[4:0], "srl aleatorio");
            alu_ctrl = SRA; verifica($signed(src_a) >>> src_b[4:0], "sra aleatorio");
            alu_ctrl = SLT; verifica($signed(src_a) < $signed(src_b), "slt aleatorio");
            alu_ctrl = SLTU; verifica(src_a < src_b, "sltu aleatorio");
        end

        // resultado
        if (erros == 0) $display("TESTE OK: tb_alu (%0d verificacoes)", testes);
        else            $display("FALHOU: tb_alu (%0d de %0d)", erros, testes);
        $finish;
    end
endmodule