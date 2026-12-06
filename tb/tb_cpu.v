`include "cpu.v"

module tb_cpu;
    reg clk = 0;
    reg rst = 1;
    reg [8*256-1:0] instr_arq, dados_arq;

    wire halt_ecall, halt_ebreak;

    cpu dut (.clk(clk), .rst(rst),
             .halt_ecall(halt_ecall), .halt_ebreak(halt_ebreak));

    always #5 clk = ~clk;

    // estado da memória (útil no teste do tipo s, por exemplo)
    task mostra_memoria;
        $display("v[0]=%0d  v[2]=%0d  pilha(0x3ff8)=%0d",
                 $signed(dut.D_MEM.mem[0]),
                 $signed(dut.D_MEM.mem[2]),
                 $signed(dut.D_MEM.mem[2046]));
    endtask

    initial begin
        // caso o arquivo de instruções não tenha sido informado, mostrar erro
        if (!$value$plusargs("PROG=%s", instr_arq)) begin
            $display("Informe o programa: vvp cpu_sim +PROG=hex/arquivo.hex");
            $finish;
        end
        $readmemh(instr_arq, dut.I_MEM.mem);

        // carregar dados se o arquivo for informado
        if ($value$plusargs("DATA=%s", dados_arq))
            $readmemh(dados_arq, dut.D_MEM.mem);

        $dumpfile("build/cpu.vcd");
        $dumpvars(0, tb_cpu);

        #8 rst = 0;     // rst ativo na 1ª subida, então PC = 0
        #300;

        $display("*** limite de tempo atingido ***");
        mostra_memoria;
        $finish;
    end

    // mostra a instrução executada por ciclo, result, ra, t0, t1 e t2
    always @(negedge clk) begin
        if (!rst) begin
            $display("PC=%h  instr=%h  | result=%0d | ra=%0d t0=%0d t1=%0d t2=%0d",
                     dut.pc, dut.instr, $signed(dut.result),
                     $signed(dut.REG_FILE.mem[1]),
                     $signed(dut.REG_FILE.mem[5]),
                     $signed(dut.REG_FILE.mem[6]),
                     $signed(dut.REG_FILE.mem[7]));

            if (halt_ebreak) begin
                $display("*** ebreak detectado - fim da execução ***");
                mostra_memoria;
                $finish;
            end

            // se a7 == 10, finalizar execução
            if (halt_ecall && dut.REG_FILE.mem[17] == 10) begin
                $display("*** ecall (a7 == 10) - fim da execução ***");
                mostra_memoria;
                $finish;
            end
        end
    end
endmodule