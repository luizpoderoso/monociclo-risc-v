`include "store_unit.v"

module tb_store_unit;
    reg  [31:0] old_word, store_data;
    reg  [1:0]  offset;
    reg  [2:0]  funct3;
    wire [31:0] new_word;

    integer erros = 0, testes = 0;

    // códigos funct3 dos stores
    localparam SB = 3'b000, SH = 3'b001, SW = 3'b010;
    localparam OFF0 = 2'd0, OFF1 = 2'd1, OFF2 = 2'd2, OFF3 = 2'd3;
    // palavra antiga com bytes distintos (AA BB CC DD) e dado a gravar (55 66 77 88);
    // sb usa só 0x88 e sh só 0x7788
    localparam [31:0] ANTIGA = 32'hAABBCCDD, DADO = 32'h55667788;

    store_unit dut (.old_word(old_word), .store_data(store_data), .offset(offset),
                    .funct3(funct3), .new_word(new_word));

    // compara a nova palavra com o esperado e conta erros
    task verifica(input [31:0] esperado, input [8*32-1:0] nome);
        begin
            #1 testes = testes + 1;
            if (new_word !== esperado) begin
                erros = erros + 1;
                $display("ERRO %0s: old=%h data=%h offset=%0d funct3=%b -> %h (esperado %h)",
                         nome, old_word, store_data, offset, funct3, new_word, esperado);
            end
        end
    endtask

    initial begin
        old_word = ANTIGA; store_data = DADO;

        // sb: só o byte do offset muda
        funct3 = SB; offset = OFF0; verifica(32'hAABBCC88, "sb off0");
                     offset = OFF1; verifica(32'hAABB88DD, "sb off1");
                     offset = OFF2; verifica(32'hAA88CCDD, "sb off2");
                     offset = OFF3; verifica(32'h88BBCCDD, "sb off3");
        // sh: só a meia palavra do offset muda
        funct3 = SH; offset = OFF0; verifica(32'hAABB7788, "sh off0");
                     offset = OFF2; verifica(32'h7788CCDD, "sh off2");
        // sw: a palavra inteira é substituída
        funct3 = SW; offset = OFF0; verifica(DADO,         "sw");

        // palavra antiga toda em 1 e dado todo em 0: os bytes preservados devem continuar FF
        old_word = 32'hFFFFFFFF; store_data = 32'h00000000;
        funct3 = SB; offset = OFF0; verifica(32'hFFFFFF00, "sb off0 (zeros sobre uns)");
                     offset = OFF1; verifica(32'hFFFF00FF, "sb off1 (zeros sobre uns)");
                     offset = OFF2; verifica(32'hFF00FFFF, "sb off2 (zeros sobre uns)");
                     offset = OFF3; verifica(32'h00FFFFFF, "sb off3 (zeros sobre uns)");
        funct3 = SH; offset = OFF0; verifica(32'hFFFF0000, "sh off0 (zeros sobre uns)");
                     offset = OFF2; verifica(32'h0000FFFF, "sh off2 (zeros sobre uns)");
        funct3 = SW; offset = OFF0; verifica(32'h00000000, "sw (zeros sobre uns)");

        // palavra antiga em 0 e dado todo em 1: os bits altos de store_data não podem vazar
        old_word = 32'h00000000; store_data = 32'hFFFFFFFF;
        funct3 = SB; offset = OFF0; verifica(32'h000000FF, "sb off0 (uns sobre zeros)");
                     offset = OFF1; verifica(32'h0000FF00, "sb off1 (uns sobre zeros)");
                     offset = OFF2; verifica(32'h00FF0000, "sb off2 (uns sobre zeros)");
                     offset = OFF3; verifica(32'hFF000000, "sb off3 (uns sobre zeros)");
        funct3 = SH; offset = OFF0; verifica(32'h0000FFFF, "sh off0 (uns sobre zeros)");
                     offset = OFF2; verifica(32'hFFFF0000, "sh off2 (uns sobre zeros)");
        funct3 = SW; offset = OFF0; verifica(32'hFFFFFFFF, "sw (uns sobre zeros)");

        // resultado
        if (erros == 0) $display("TESTE OK: tb_store_unit (%0d verificacoes)", testes);
        else            $display("FALHOU: tb_store_unit (%0d de %0d)", erros, testes);
        $finish;
    end
endmodule
