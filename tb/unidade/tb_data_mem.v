`include "data_mem.v"

module tb_data_mem;
    reg         clk = 0;
    reg         we;
    reg  [31:0] addr, wd;
    wire [31:0] rd;

    integer erros = 0, testes = 0, i;

    localparam [31:0] INICIO_DADOS = 32'h00002000;   // primeira palavra de dados
    localparam [31:0] TOPO_PILHA   = 32'h00003ffc;   // última palavra (sp inicial)
    localparam [31:0] MEIO         = 32'h00002abc;   // endereço alinhado no meio
    localparam        BYTES_PALAVRA = 4;

    data_mem dut (.we(we), .clk(clk), .addr(addr), .wd(wd), .rd(rd));

    always #5 clk = ~clk;

    // compara a leitura com o esperado e conta erros
    task verifica(input [31:0] esperado, input [8*40-1:0] nome);
        begin
            #1 testes = testes + 1;
            if (rd !== esperado) begin
                erros = erros + 1;
                $display("ERRO %0s: addr=%h -> rd=%h (esperado %h)", nome, addr, rd, esperado);
            end
        end
    endtask

    // grava uma palavra: entradas na borda de descida, efeito na borda de subida
    task escreve(input [31:0] endereco, input [31:0] valor, input habilita);
        begin
            @(negedge clk);
            we = habilita; addr = endereco; wd = valor;
            @(posedge clk);
            #1;
            @(negedge clk);
            we = 0;
        end
    endtask

    initial begin
        we = 0; addr = INICIO_DADOS; wd = 0;

        // 1) escreve e lê de volta nos limites e no meio da região
        escreve(INICIO_DADOS,                 32'h11111111, 1'b1);
        escreve(INICIO_DADOS + BYTES_PALAVRA, 32'h22222222, 1'b1);
        escreve(MEIO,                         32'h33333333, 1'b1);
        escreve(TOPO_PILHA - BYTES_PALAVRA,   32'h44444444, 1'b1);
        escreve(TOPO_PILHA,                   32'h55555555, 1'b1);
        addr = INICIO_DADOS;                 verifica(32'h11111111, "inicio dos dados (0x2000)");
        addr = INICIO_DADOS + BYTES_PALAVRA; verifica(32'h22222222, "palavra seguinte (0x2004)");
        addr = MEIO;                         verifica(32'h33333333, "meio (0x2abc)");
        addr = TOPO_PILHA - BYTES_PALAVRA;   verifica(32'h44444444, "pilha (0x3ff8)");
        addr = TOPO_PILHA;                   verifica(32'h55555555, "topo da pilha (0x3ffc)");

        // 2) sobrescrever uma palavra não afeta as vizinhas
        escreve(INICIO_DADOS + BYTES_PALAVRA, 32'hA5A5A5A5, 1'b1);
        addr = INICIO_DADOS;                 verifica(32'h11111111, "vizinha anterior preservada");
        addr = INICIO_DADOS + BYTES_PALAVRA; verifica(32'hA5A5A5A5, "sobrescrita");

        // 3) we = 0 não grava
        escreve(MEIO, 32'hDEADBEEF, 1'b0);
        addr = MEIO; verifica(32'h33333333, "we=0 nao grava");

        // 4) leitura combinacional: a escrita só aparece depois da borda
        addr = TOPO_PILHA;
        @(negedge clk);
        we = 1; wd = 32'hCAFEF00D;
        verifica(32'h55555555, "antes da borda: valor antigo");
        @(posedge clk);
        verifica(32'hCAFEF00D, "depois da borda: valor novo");
        @(negedge clk);
        we = 0;

        // 5) leitura combinacional sem clock: carrega o vetor interno por referência
        //    hierárquica e troca só o endereço (índice = (addr - 0x2000) / 4)
        for (i = 0; i < 16; i = i + 1)
            dut.mem[(32'h2400 - INICIO_DADOS) / BYTES_PALAVRA + i] = 32'h0BAD0000 + i;
        for (i = 0; i < 16; i = i + 1) begin
            addr = 32'h2400 + i * BYTES_PALAVRA;
            verifica(32'h0BAD0000 + i, "leitura combinacional (pre-carga)");
        end

        // 6) inspeciona o vetor interno após uma escrita pela porta
        escreve(32'h00003000, 32'h600DF00D, 1'b1);
        testes = testes + 1;
        if (dut.mem[(32'h3000 - INICIO_DADOS) / BYTES_PALAVRA] !== 32'h600DF00D) begin
            erros = erros + 1;
            $display("ERRO inspecao hierarquica: mem[0x3000] = %h (esperado 600df00d)",
                     dut.mem[(32'h3000 - INICIO_DADOS) / BYTES_PALAVRA]);
        end

        // resultado
        if (erros == 0) $display("TESTE OK: tb_data_mem (%0d verificacoes)", testes);
        else            $display("FALHOU: tb_data_mem (%0d de %0d)", erros, testes);
        $finish;
    end
endmodule
