`include "branch_unit.v"

module tb_branch_unit;
    reg  [31:0] a, b;
    reg  [2:0]  funct3;
    wire        branch;

    integer erros = 0, testes = 0, i, k;
    reg     modelo; // resposta do modelo de referência

    // códigos funct3 das instruções de desvio
    localparam BEQ  = 3'b000, BNE = 3'b001, BLT  = 3'b100, BGE = 3'b101,
               BLTU = 3'b110, BGEU = 3'b111;
    // funct3 que não correspondem a desvio
    localparam INV2 = 3'b010, INV3 = 3'b011;

    localparam TOMADO = 1'b1, NAO_TOMADO = 1'b0;

    branch_unit dut (.a(a), .b(b), .funct3(funct3), .branch(branch));

    // compara a decisão de desvio com o esperado e conta erros
    task verifica(input esperado, input [8*40-1:0] nome);
        begin
            #1 testes = testes + 1;
            if (branch !== esperado) begin
                erros = erros + 1;
                $display("ERRO %0s: a=%h b=%h funct3=%b -> branch=%b (esperado %b)",
                         nome, a, b, funct3, branch, esperado);
            end
        end
    endtask

    // modelo de referência comportamental (especificação RV32I)
    function ref_branch(input [2:0] f3, input [31:0] x, input [31:0] y);
        begin
            case (f3)
                BEQ:  ref_branch = (x == y);
                BNE:  ref_branch = (x != y);
                BLT:  ref_branch = ($signed(x) <  $signed(y));
                BGE:  ref_branch = ($signed(x) >= $signed(y));
                BLTU: ref_branch = (x <  y);
                BGEU: ref_branch = (x >= y);
                default: ref_branch = 1'b0;
            endcase
        end
    endfunction

    initial begin
        // 1) casos dirigidos
        // beq
        a = 32'h12345678; b = 32'h12345678; funct3 = BEQ; verifica(TOMADO,     "beq: iguais");
        a = 32'h12345678; b = 32'h12345679; funct3 = BEQ; verifica(NAO_TOMADO, "beq: diferentes");
        a = 32'h80000000; b = 32'h00000000; funct3 = BEQ; verifica(NAO_TOMADO, "beq: so o bit de sinal difere");

        // bne
        a = 32'hFFFFFFFF; b = 32'h00000001; funct3 = BNE; verifica(TOMADO,     "bne: diferentes");
        a = 32'hFFFFFFFF; b = 32'hFFFFFFFF; funct3 = BNE; verifica(NAO_TOMADO, "bne: iguais");

        // blt (com sinal)
        a = 32'hFFFFFFFF; b = 32'h00000001; funct3 = BLT; verifica(TOMADO,     "blt: -1 < 1");
        a = 32'h00000001; b = 32'hFFFFFFFF; funct3 = BLT; verifica(NAO_TOMADO, "blt: 1 < -1");
        a = 32'h00000005; b = 32'h00000005; funct3 = BLT; verifica(NAO_TOMADO, "blt: iguais");
        a = 32'h80000000; b = 32'h7FFFFFFF; funct3 = BLT; verifica(TOMADO,     "blt: min < max");

        // bge (com sinal)
        a = 32'h00000001; b = 32'hFFFFFFFF; funct3 = BGE; verifica(TOMADO,     "bge: 1 >= -1");
        a = 32'hFFFFFFFF; b = 32'h00000001; funct3 = BGE; verifica(NAO_TOMADO, "bge: -1 >= 1");
        a = 32'hFFFFFFFF; b = 32'hFFFFFFFF; funct3 = BGE; verifica(TOMADO,     "bge: iguais (-1)");
        a = 32'h7FFFFFFF; b = 32'h80000000; funct3 = BGE; verifica(TOMADO,     "bge: max >= min");

        // bltu (sem sinal)
        a = 32'h00000001; b = 32'hFFFFFFFF; funct3 = BLTU; verifica(TOMADO,     "bltu: 1 < 0xFFFFFFFF");
        a = 32'hFFFFFFFF; b = 32'h00000001; funct3 = BLTU; verifica(NAO_TOMADO, "bltu: 0xFFFFFFFF < 1");
        a = 32'h00000005; b = 32'h00000005; funct3 = BLTU; verifica(NAO_TOMADO, "bltu: iguais");

        // bgeu (sem sinal)
        a = 32'hFFFFFFFF; b = 32'h00000001; funct3 = BGEU; verifica(TOMADO,     "bgeu: 0xFFFFFFFF >= 1");
        a = 32'h00000001; b = 32'hFFFFFFFF; funct3 = BGEU; verifica(NAO_TOMADO, "bgeu: 1 >= 0xFFFFFFFF");
        a = 32'h00000000; b = 32'h00000000; funct3 = BGEU; verifica(TOMADO,     "bgeu: iguais (0)");
        a = 32'h80000000; b = 32'h80000000; funct3 = BGEU; verifica(TOMADO,     "bgeu: iguais (0x80000000)");

        // funct3 010/011 nunca desviam, mesmo com operandos iguais ou diferentes
        a = 32'h00000007; b = 32'h00000007; funct3 = INV2; verifica(NAO_TOMADO, "funct3=010: iguais");
        a = 32'hFFFFFFFF; b = 32'h00000001; funct3 = INV2; verifica(NAO_TOMADO, "funct3=010: diferentes");
        a = 32'h00000007; b = 32'h00000007; funct3 = INV3; verifica(NAO_TOMADO, "funct3=011: iguais");
        a = 32'h00000001; b = 32'hFFFFFFFF; funct3 = INV3; verifica(NAO_TOMADO, "funct3=011: diferentes");

        // 2) casos aleatórios contra o modelo de referência (1000 por condição)
        for (k = 0; k < 6; k = k + 1) begin
            case (k)
                0: funct3 = BEQ;  1: funct3 = BNE;  2: funct3 = BLT;
                3: funct3 = BGE;  4: funct3 = BLTU; default: funct3 = BGEU;
            endcase
            for (i = 0; i < 1000; i = i + 1) begin
                a = $urandom;
                // 1 em cada 8 vetores usa operandos iguais para exercitar a igualdade
                b = (i % 8 == 0) ? a : $urandom;
                modelo = ref_branch(funct3, a, b);
                verifica(modelo, "aleatorio");
            end
        end

        // resultado
        if (erros == 0) $display("TESTE OK: tb_branch_unit (%0d verificacoes)", testes);
        else            $display("FALHOU: tb_branch_unit (%0d de %0d)", erros, testes);
        $finish;
    end
endmodule
