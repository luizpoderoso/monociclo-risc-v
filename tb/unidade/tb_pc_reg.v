`include "pc_reg.v"

module tb_pc_reg;
    reg         clk = 0;
    reg         rst;
    reg  [31:0] pc_next;
    wire [31:0] pc;

    integer erros = 0, testes = 0, i;

    localparam [31:0] PC_RESET = 32'h00000000;
    localparam [31:0] PASSO = 32'd4;

    pc_reg dut (.clk(clk), .rst(rst), .pc_next(pc_next), .pc(pc));

    always #5 clk = ~clk;

    // compara o pc com o esperado e conta erros
    task verifica(input [31:0] esperado, input [8*40-1:0] nome);
        begin
            #1 testes = testes + 1;
            if (pc !== esperado) begin
                erros = erros + 1;
                $display("ERRO %0s: rst=%b pc_next=%h -> pc=%h (esperado %h)",
                         nome, rst, pc_next, pc, esperado);
            end
        end
    endtask

    initial begin
        // 1) reset síncrono: só tem efeito na borda de subida
        @(negedge clk);
        rst = 1; pc_next = 32'hDEADBEEF;    // pc_next deve ser ignorado durante o reset
        verifica(32'bx, "antes da borda o reset ainda nao agiu");
        @(posedge clk);
        verifica(PC_RESET, "reset leva pc a 0");
        @(negedge clk);
        verifica(PC_RESET, "reset mantido continua em 0");

        // 2) sem reset, a cada borda pc recebe pc_next (sequência pc+4)
        for (i = 1; i <= 8; i = i + 1) begin
            @(negedge clk);
            rst = 0; pc_next = i * PASSO;
            verifica((i - 1) * PASSO, "pc so muda na borda");
            @(posedge clk);
            verifica(i * PASSO, "pc recebe pc_next na borda");
        end

        // 3) salto arbitrário (desvio/jal)
        @(negedge clk);
        pc_next = 32'h00000400;
        verifica(8 * PASSO, "salto: antes da borda");
        @(posedge clk);
        verifica(32'h00000400, "salto: depois da borda");

        // 4) mudar pc_next várias vezes entre bordas não altera pc
        @(negedge clk);
        pc_next = 32'h11111110; verifica(32'h00000400, "pc_next muda sem borda (1)");
        pc_next = 32'h22222220; verifica(32'h00000400, "pc_next muda sem borda (2)");
        @(posedge clk);
        verifica(32'h22222220, "vale o ultimo pc_next antes da borda");

        // 5) reset no meio da execução
        @(negedge clk);
        rst = 1; pc_next = 32'h00000040;
        verifica(32'h22222220, "reset no meio: antes da borda");
        @(posedge clk);
        verifica(PC_RESET, "reset no meio: pc volta a 0");
        @(negedge clk);
        rst = 0;
        @(posedge clk);
        verifica(32'h00000040, "saida do reset: pc recebe pc_next");

        // resultado
        if (erros == 0) $display("TESTE OK: tb_pc_reg (%0d verificacoes)", testes);
        else            $display("FALHOU: tb_pc_reg (%0d de %0d)", erros, testes);
        $finish;
    end
endmodule
