`timescale 1ns/1ps

module load_unit(
    input [31:0] word,
    input [1:0] offset,
    input [2:0] funct3,
    output reg [31:0] load_data
);
    reg [7:0]  byte_sel; // byte
    reg [15:0] half_sel; // meia palavra

    always @(*) begin
        byte_sel  = 8'b0;
        half_sel  = 16'b0;
        load_data = 32'b0;

        // definir o byte
        case (offset)
            2'b00: byte_sel = word[7:0];
            2'b01: byte_sel = word[15:8];
            2'b10: byte_sel = word[23:16];
            2'b11: byte_sel = word[31:24];
        endcase

        // definir meia palavra
        if (offset[1] == 1'b0) half_sel = word[15:0];
        else                   half_sel = word[31:16];

        // estender palavra para 32 bits
        case (funct3)
            3'b000: load_data = {{24{byte_sel[7]}}, byte_sel};      // lb
            3'b001: load_data = {{16{half_sel[15]}}, half_sel};     // lh
            3'b010: load_data = word;                               // lw
            3'b100: load_data = {24'd0, byte_sel};                  // lbu
            3'b101: load_data = {16'd0, half_sel};                  // lhu
        endcase
    end
endmodule