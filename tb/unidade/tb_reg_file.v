`timescale 1ns/1ps

module tb_reg_file;
    reg         clk = 0;
    reg         we3;
    reg  [4:0]  a1, a2, a3;
    reg  [31:0] wd3;
    wire [31:0] rd1, rd2;

    integer erros = 0, testes = 0, i;

    localparam [4:0]  X0 = 5'd0, X2 = 5'd2, X3 = 5'd3, X5 = 5'd5, X7 = 5'd7, X31 = 5'd31;
    localparam [31:0] SP_INICIAL = 32'h00003ffc;
    localparam [31:0] GP_INICIAL = 32'h00001800;
    localparam [31:0] BASE = 32'hA5000000;      // valor de xi = BASE + i * PASSO
    localparam [31:0] PASSO = 32'h01010101;
    localparam        NREGS = 32;

    reg_file dut (.we3(we3), .clk(clk), .a1(a1), .a2(a2), .a3(a3), .wd3(wd3),
                  .rd1(rd1), .rd2(rd2));

    always #5 clk = ~clk;

    // compara rd1 com o esperado e conta erros
    task verifica_rd1(input [31:0] esperado, input [8*40-1:0] nome);
        begin
            #1 testes = testes + 1;
            if (rd1 !== esperado) begin
                erros = erros + 1;
                $display("ERRO %0s: a1=%0d -> rd1=%h (esperado %h)", nome, a1, rd1, esperado);
            end
        end
    endtask

    // compara rd2 com o esperado e conta erros
    task verifica_rd2(input [31:0] esperado, input [8*40-1:0] nome);
        begin
            #1 testes = testes + 1;
            if (rd2 !== esperado) begin
                erros = erros + 1;
                $display("ERRO %0s: a2=%0d -> rd2=%h (esperado %h)", nome, a2, rd2, esperado);
            end
        end
    endtask

    // escreve um registrador: entradas na borda de descida, efeito na borda de subida
    task escreve(input [4:0] reg_dest, input [31:0] valor, input habilita);
        begin
            @(negedge clk);
            we3 = habilita; a3 = reg_dest; wd3 = valor;
            @(posedge clk);
            #1;
            @(negedge clk);
            we3 = 0;
        end
    endtask

    initial begin
        we3 = 0; a1 = 0; a2 = 0; a3 = 0; wd3 = 0;

        // 1) estado inicial: todos em 0, exceto x2 (sp) e x3 (gp)
        for (i = 0; i < NREGS; i = i + 1) begin
            a1 = i; a2 = i;
            verifica_rd1((i == X2) ? SP_INICIAL : (i == X3) ? GP_INICIAL : 32'b0, "estado inicial rd1");
            verifica_rd2((i == X2) ? SP_INICIAL : (i == X3) ? GP_INICIAL : 32'b0, "estado inicial rd2");
        end

        // 2) escreve valores distintos em x1..x31 e lê de volta pelas duas portas
        for (i = 1; i < NREGS; i = i + 1)
            escreve(i, BASE + i * PASSO, 1'b1);
        for (i = 1; i < NREGS; i = i + 1) begin
            a1 = i; a2 = i;
            verifica_rd1(BASE + i * PASSO, "leitura apos escrita rd1");
            verifica_rd2(BASE + i * PASSO, "leitura apos escrita rd2");
        end

        // 3) escrita em x0 é ignorada
        escreve(X0, 32'hDEADBEEF, 1'b1);
        a1 = X0; a2 = X0;
        verifica_rd1(32'b0, "x0 continua 0 (rd1)");
        verifica_rd2(32'b0, "x0 continua 0 (rd2)");

        // 4) we3 = 0 não altera nada
        escreve(X5, 32'h12345678, 1'b0);
        a1 = X5; verifica_rd1(BASE + X5 * PASSO, "we3=0 nao grava");

        // 5) leitura combinacional: valor antigo antes da borda, novo depois
        a1 = X7; a2 = X31;
        @(negedge clk);
        we3 = 1; a3 = X7; wd3 = 32'hCAFEF00D;
        verifica_rd1(BASE + X7 * PASSO, "antes da borda: valor antigo");
        @(posedge clk);
        verifica_rd1(32'hCAFEF00D,      "depois da borda: valor novo");
        // 6) duas leituras simultâneas de registradores diferentes
        verifica_rd2(BASE + X31 * PASSO, "leitura simultanea rd2 = x31");
        @(negedge clk);
        we3 = 0;

        // leituras simultâneas em pares variados
        for (i = 1; i < NREGS; i = i + 1) begin
            a1 = i; a2 = NREGS - i;
            verifica_rd1((i == X7) ? 32'hCAFEF00D : BASE + i * PASSO,
                         "par simultaneo rd1");
            verifica_rd2((NREGS - i == X7) ? 32'hCAFEF00D : BASE + (NREGS - i) * PASSO,
                         "par simultaneo rd2");
        end

        // resultado
        if (erros == 0) $display("TESTE OK: tb_reg_file (%0d verificacoes)", testes);
        else            $display("FALHOU: tb_reg_file (%0d de %0d)", erros, testes);
        $finish;
    end
endmodule
