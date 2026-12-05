`include "cpu.v"

module tb_cpu;
    reg clk = 0;
    reg rst = 1;
    reg [8*256-1:0] instr_arq, dados_arq;

    cpu dut (.clk(clk), .rst(rst));

    always #5 clk = ~clk;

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
        // estado da memória (util no teste 07, do sw)
        $display("v[0]=%0d  v[2]=%0d  pilha(0x3ff8)=%0d",
                 $signed(dut.D_MEM.mem[0]),
                 $signed(dut.D_MEM.mem[2]),
                 $signed(dut.D_MEM.mem[2046]));
        $finish;
    end

    // mostra a instrução executada por ciclo, result, ra, t0, t1 e t2
    always @(negedge clk) begin
        if (!rst)
            $display("PC=%h  instr=%h  | result=%0d | ra=%0d t0=%0d t1=%0d t2=%0d",
                     dut.pc, dut.instr, $signed(dut.result),
                     $signed(dut.REG_FILE.mem[1]),
                     $signed(dut.REG_FILE.mem[5]),
                     $signed(dut.REG_FILE.mem[6]),
                     $signed(dut.REG_FILE.mem[7]));
    end
endmodule