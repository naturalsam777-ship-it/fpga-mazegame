`timescale 1ns/1ps
// A one-cycle enable, not a second clock domain. Pausing clears phase.
module maze_clock #(parameter integer DIV = 250000)(
    input wire pix_clk, sys_rst_n, run, output wire tick_cs);
  localparam WIDTH = DIV > 1 ? $clog2(DIV) : 1;
  reg [WIDTH-1:0] count;
  assign tick_cs = run && count == DIV-1;
  always @(posedge pix_clk or negedge sys_rst_n)
    if (!sys_rst_n) count <= 0;
    else if (!run || tick_cs) count <= 0;
    else count <= count + 1'b1;
endmodule
