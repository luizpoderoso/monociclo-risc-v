`timescale 1ns/1ps

module alu(
    input [3:0] alu_ctrl,
    input [31:0] src_a,
    input [31:0] src_b,
    output reg [31:0] alu_result,
    output reg zero
);
    always @(*) begin
        case (alu_ctrl)
            4'b0000: alu_result = src_a + src_b;         // soma
            4'b1000: alu_result = src_a - src_b;         // subtração
            4'b0001: alu_result = src_a << src_b[4:0];   // shift à esq (com trava de 5 bits porque não faz sentido deslocar mais de 32 bits)
            4'b0010: alu_result = ($signed(src_a) < $signed(src_b)) ? 32'd1 : 32'd0; // a < b com sinal
            4'b0011: alu_result = (src_a < src_b) ? 32'd1 : 32'd0;                   // a < b sem sinal
            4'b0100: alu_result = src_a ^ src_b;        // xor bit a bit
            4'b0101: alu_result = src_a >> src_b[4:0];  // shift à dir (tb com trava de deslocamento)
            4'b1101: alu_result = $signed(src_a) >>> src_b[4:0];    // shift à dir (repetindo o sinal)
            4'b0110: alu_result = src_a | src_b;    // or bit a bit
            4'b0111: alu_result = src_a & src_b;    // and bit a bit
            default: alu_result = 32'b0;
        endcase

        zero = alu_result == 32'b0;
    end
endmodule