`include "load_unit.v"

module tb_load_unit;
    reg  [31:0] word;
    reg  [1:0]  offset;
    reg  [2:0]  funct3;
    wire [31:0] load_data;

    integer erros = 0, testes = 0;

    // códigos funct3 dos loads
    localparam LB = 3'b000, LH = 3'b001, LW = 3'b010, LBU = 3'b100, LHU = 3'b101;
    // offsets (endereço[1:0])
    localparam OFF0 = 2'd0, OFF1 = 2'd1, OFF2 = 2'd2, OFF3 = 2'd3;
    // palavras de teste (little-endian: byte 0 = bits [7:0])
    //   PAL_A: bytes 0..3 = FF 01 80 7F  (bit 7 em 1, 0, 1, 0)
    //   PAL_B: bytes 0..3 = 12 FE 7F 80  (bit 7 em 0, 1, 0, 1)
    localparam [31:0] PAL_A = 32'h7F8001FF, PAL_B = 32'h807FFE12;

    load_unit dut (.word(word), .offset(offset), .funct3(funct3), .load_data(load_data));

    // compara o dado carregado com o esperado e conta erros
    task verifica(input [31:0] esperado, input [8*32-1:0] nome);
        begin
            #1 testes = testes + 1;
            if (load_data !== esperado) begin
                erros = erros + 1;
                $display("ERRO %0s: word=%h offset=%0d funct3=%b -> %h (esperado %h)",
                         nome, word, offset, funct3, load_data, esperado);
            end
        end
    endtask

    initial begin
        // ---------------- PAL_A = 7F 80 01 FF ----------------
        word = PAL_A;
        // lb: estende o sinal do byte selecionado
        funct3 = LB;  offset = OFF0; verifica(32'hFFFFFFFF, "lb A off0 (FF)");
                      offset = OFF1; verifica(32'h00000001, "lb A off1 (01)");
                      offset = OFF2; verifica(32'hFFFFFF80, "lb A off2 (80)");
                      offset = OFF3; verifica(32'h0000007F, "lb A off3 (7F)");
        // lbu: completa com zeros
        funct3 = LBU; offset = OFF0; verifica(32'h000000FF, "lbu A off0 (FF)");
                      offset = OFF1; verifica(32'h00000001, "lbu A off1 (01)");
                      offset = OFF2; verifica(32'h00000080, "lbu A off2 (80)");
                      offset = OFF3; verifica(32'h0000007F, "lbu A off3 (7F)");
        // lh: meia palavra com sinal
        funct3 = LH;  offset = OFF0; verifica(32'h000001FF, "lh A off0 (01FF)");
                      offset = OFF2; verifica(32'h00007F80, "lh A off2 (7F80)");
        // lhu: meia palavra sem sinal
        funct3 = LHU; offset = OFF0; verifica(32'h000001FF, "lhu A off0 (01FF)");
                      offset = OFF2; verifica(32'h00007F80, "lhu A off2 (7F80)");
        // lw: palavra inteira
        funct3 = LW;  offset = OFF0; verifica(PAL_A,        "lw A");

        // ---------------- PAL_B = 80 7F FE 12 ----------------
        word = PAL_B;
        funct3 = LB;  offset = OFF0; verifica(32'h00000012, "lb B off0 (12)");
                      offset = OFF1; verifica(32'hFFFFFFFE, "lb B off1 (FE)");
                      offset = OFF2; verifica(32'h0000007F, "lb B off2 (7F)");
                      offset = OFF3; verifica(32'hFFFFFF80, "lb B off3 (80)");
        funct3 = LBU; offset = OFF0; verifica(32'h00000012, "lbu B off0 (12)");
                      offset = OFF1; verifica(32'h000000FE, "lbu B off1 (FE)");
                      offset = OFF2; verifica(32'h0000007F, "lbu B off2 (7F)");
                      offset = OFF3; verifica(32'h00000080, "lbu B off3 (80)");
        funct3 = LH;  offset = OFF0; verifica(32'hFFFFFE12, "lh B off0 (FE12)");
                      offset = OFF2; verifica(32'hFFFF807F, "lh B off2 (807F)");
        funct3 = LHU; offset = OFF0; verifica(32'h0000FE12, "lhu B off0 (FE12)");
                      offset = OFF2; verifica(32'h0000807F, "lhu B off2 (807F)");
        funct3 = LW;  offset = OFF0; verifica(PAL_B,        "lw B");

        // resultado
        if (erros == 0) $display("TESTE OK: tb_load_unit (%0d verificacoes)", testes);
        else            $display("FALHOU: tb_load_unit (%0d de %0d)", erros, testes);
        $finish;
    end
endmodule
