`include "cpu.v"

module tb_hanoi;
    reg clk = 0;
    reg rst = 1;
    wire halt_ecall, halt_ebreak;

    cpu dut (.clk(clk), .rst(rst),
             .halt_ecall(halt_ecall), .halt_ebreak(halt_ebreak));

    always #5 clk = ~clk;

    task estado_final;
        begin
            $display("origem   = %0d %0d %0d", dut.D_MEM.mem[0], dut.D_MEM.mem[1], dut.D_MEM.mem[2]);
            $display("destino  = %0d %0d %0d", dut.D_MEM.mem[3], dut.D_MEM.mem[4], dut.D_MEM.mem[5]);
            $display("auxiliar = %0d %0d %0d", dut.D_MEM.mem[6], dut.D_MEM.mem[7], dut.D_MEM.mem[8]);
            $display("topos: s1=%0d s3=%0d s5=%0d | sp=%h | PC=%h",
                $signed(dut.REG_FILE.mem[9]),    // s1: topo da origem
                $signed(dut.REG_FILE.mem[19]),   // s3: topo do destino
                $signed(dut.REG_FILE.mem[21]),   // s5: topo do auxiliar
                dut.REG_FILE.mem[2], dut.pc);
        end
    endtask

    initial begin
        $dumpfile("build/hanoi.vcd");
        $dumpvars(0, tb_hanoi);

        // carregar memórias de instruções e dados
        $readmemh("hex/hanoi.hex", dut.I_MEM.mem);
        $readmemh("hex/hanoi-dados.hex", dut.D_MEM.mem);

        #8 rst = 0;     // rst ativo na 1ª subida, então PC = 0
        #3000;

        $display("*** limite de tempo atingido ***");
        estado_final;
        $finish;
    end

    // parar quando achar ecall/ebreak
    always @(negedge clk) begin
        if (!rst && (halt_ebreak || (halt_ecall && dut.REG_FILE.mem[17] == 10))) begin
            $display("*** fim da execução ***");
            estado_final;
            $finish;
        end
    end
endmodule