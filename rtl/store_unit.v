`timescale 1ns/1ps

module store_unit(
    input [31:0] old_word,
    input [31:0] store_data,
    input [1:0] offset,
    input [2:0] funct3,
    output reg [31:0] new_word
);
    always @(*) begin
        new_word = store_data;

        case (funct3)
            3'b000: begin                 // sb
                case (offset)
                    2'b00: new_word = {old_word[31:8], store_data[7:0]};
                    2'b01: new_word = {old_word[31:16], store_data[7:0], old_word[7:0]};
                    2'b10: new_word = {old_word[31:24], store_data[7:0], old_word[15:0]};
                    2'b11: new_word = {store_data[7:0], old_word[23:0]};
                endcase
            end

            3'b001: begin                 // sh
                if (offset[1] == 1'b0) new_word = {old_word[31:16], store_data[15:0]};
                else                   new_word = {store_data[15:0], old_word[15:0]};
            end

            3'b010: new_word = store_data; // sw
        endcase
    end
endmodule