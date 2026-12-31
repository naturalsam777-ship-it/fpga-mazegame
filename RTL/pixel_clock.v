`timescale 1ns/1ps
// Nominal board input 50 MHz. Reset starts the divided clock low.
module pixel_clock(input wire sys_clk, sys_rst_n, output reg pix_clk);
  always @(posedge sys_clk or negedge sys_rst_n)
    if (!sys_rst_n) pix_clk <= 1'b0;
    else pix_clk <= ~pix_clk;
endmodule
