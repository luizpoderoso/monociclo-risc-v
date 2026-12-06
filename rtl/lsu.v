`timescale 1ns/1ps

// módulo casca que engloba o load_unit e store_unit
// só existe para satisfazer o modelo esperado pela tb do professor
module lsu(
    input  [31:0] addr,
    input  [31:0] store_data,
    input  [2:0]  funct3,
    input  [31:0] dmem_rdata,
    output [31:0] dmem_wdata,
    output [31:0] load_data,
    output        fault
);
    load_unit u_load (
        .word(dmem_rdata), .offset(addr[1:0]), .funct3(funct3),
        .load_data(load_data)
    );

    store_unit u_store (
        .old_word(dmem_rdata), .store_data(store_data),
        .offset(addr[1:0]), .funct3(funct3),
        .new_word(dmem_wdata)
    );

    assign fault = 1'b0;
endmodule