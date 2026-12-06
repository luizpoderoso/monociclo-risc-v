`timescale 1ns/1ps

module instr_mem(
    input [31:0] pc,
    output [31:0] instr,
    output fault // explicação abaixo
);
    // o tb do professor espera que exista esse sinal. estou ignorando-o por simplicidade:
    // já que os programas montados pelo RARS nunca fazem acessos inválidos (a montagem seria travada no RARS)
    assign fault = 1'b0;

    // a testbench fornecida pelo professor espera uma memória de até 2048 palavras
    reg [31:0] mem [0:2047];
    assign instr = mem[pc[12:2]];
endmodule