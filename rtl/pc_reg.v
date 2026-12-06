`timescale 1ns/1ps

module pc_reg(
    input clk,
    input rst,
    input [31:0] pc_next,
    output reg [31:0] pc
);
    always @(posedge clk) begin
        if (rst)
            pc <= 32'b0;
        else
            pc <= pc_next;
    end
endmodule