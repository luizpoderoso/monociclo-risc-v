`timescale 1ns/1ps

module tb_instr_mem;
    reg  [31:0] pc;
    wire [31:0] instr;

    integer erros = 0, testes = 0, i;

    localparam NPALAVRAS = 2048;
    localparam BYTES_PALAVRA = 4;
    localparam [31:0] ASSINATURA = 32'hC0DE0000; // conteúdo de mem[i] = ASSINATURA ^ (i * 0x00010001)
    localparam [31:0] MISTURA = 32'h00010001;

    wire fault;
    instr_mem dut (.pc(pc), .instr(instr), .fault(fault));

    // compara a instrução lida com a esperada e conta erros
    task verifica(input [31:0] esperado, input [8*40-1:0] nome);
        begin
            #1 testes = testes + 1;
            if (instr !== esperado) begin
                erros = erros + 1;
                $display("ERRO %0s: pc=%h -> instr=%h (esperado %h)", nome, pc, instr, esperado);
            end
        end
    endtask

    // compara a saída fault com o esperado e conta erros
    task verifica_fault(input esperado, input [8*40-1:0] nome);
        begin
            #1 testes = testes + 1;
            if (fault !== esperado) begin
                erros = erros + 1;
                $display("ERRO %0s: pc=%h -> fault=%b (esperado %b)", nome, pc, fault, esperado);
            end
        end
    endtask

    initial begin
        // preenche o vetor interno por referência hierárquica (o módulo não tem $readmemh)
        for (i = 0; i < NPALAVRAS; i = i + 1)
            dut.mem[i] = ASSINATURA ^ (i * MISTURA);
        // algumas instruções reais em posições conhecidas
        dut.mem[0]   = 32'h00500093;   // addi x1, x0, 5
        dut.mem[1]   = 32'h00A00113;   // addi x2, x0, 10
        dut.mem[2]   = 32'h002081B3;   // add  x3, x1, x2
        dut.mem[2047] = 32'h00100073;   // ebreak

        // endereços dirigidos
        pc = 32'h00000000; verifica(32'h00500093, "pc=0 (addi x1, x0, 5)");
        pc = 32'h00000004; verifica(32'h00A00113, "pc=4 (addi x2, x0, 10)");
        pc = 32'h00000008; verifica(32'h002081B3, "pc=8 (add x3, x1, x2)");
        pc = 32'h0000000C; verifica(ASSINATURA ^ (3 * MISTURA),   "pc=0xC");
        pc = 32'h00000200; verifica(ASSINATURA ^ (128 * MISTURA), "pc=0x200 (meio)");
        pc = 32'h00001FFC; verifica(32'h00100073, "pc=0x1FFC (ultima palavra, ebreak)");

        // fault: endereços válidos não geram erro
        pc = 32'h00000000; verifica_fault(1'b0, "fault pc=0");
        pc = 32'h00001FFC; verifica_fault(1'b0, "fault pc=0x1FFC (ultima palavra)");

        // varredura completa: índice = pc[12:2]
        for (i = 3; i < NPALAVRAS - 1; i = i + 1) begin
            pc = i * BYTES_PALAVRA;
            verifica(ASSINATURA ^ (i * MISTURA), "varredura");
        end

        // resultado
        if (erros == 0) $display("TESTE OK: tb_instr_mem (%0d verificacoes)", testes);
        else            $display("FALHOU: tb_instr_mem (%0d de %0d)", erros, testes);
        $finish;
    end
endmodule
