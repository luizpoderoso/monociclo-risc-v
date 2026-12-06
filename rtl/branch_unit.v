`timescale 1ns/1ps

module branch_unit(
    input [31:0] a,
    input [31:0] b,
    input [2:0] funct3,
    output reg branch
);
    always @(*) begin
        case (funct3)
            3'b000: branch = a == b;                    // beq
            3'b001: branch = a != b;                    // bne
            3'b100: branch = $signed(a) < $signed(b);   // blt
            3'b101: branch = $signed(a) >= $signed(b);  // bge
            3'b110: branch = a < b;                     // bltu
            3'b111: branch = a >= b;                    // bgeu
            default: branch = 1'b0;
        endcase
    end
endmodule