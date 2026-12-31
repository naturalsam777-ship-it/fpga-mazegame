`timescale 1ns/1ps
// Synchronize one active-low input and require STABLE consecutive samples.
// Re-arm only after the release has passed the same filter.
module button_debounce #(parameter integer STABLE = 500000)(
    input wire pix_clk, sys_rst_n, raw_n,
    output reg stable_n, press);
  localparam WIDTH = STABLE > 1 ? $clog2(STABLE) : 1;
  reg [WIDTH-1:0] count;
  reg meta_n, sync_n;
  always @(posedge pix_clk or negedge sys_rst_n) begin
    if (!sys_rst_n) begin
      meta_n <= 1; sync_n <= 1; stable_n <= 1;
      count <= 0; press <= 0;
    end else begin
      meta_n <= raw_n;
      sync_n <= meta_n;
      press <= 0;
      if (sync_n == stable_n) count <= 0;
      else if (count == STABLE - 1) begin
        stable_n <= sync_n;
        press <= ~sync_n;
        count <= 0;
      end else count <= count + 1'b1;
    end
  end
endmodule

// At the board interface b_n[3:0] = {B5, B4, B3, B2}.
// B2 serves both as Up and as the menu confirmation button.
module buttons #(parameter integer STABLE = 500000)(
    input wire pix_clk, sys_rst_n, input wire [3:0] b_n,
    output wire [3:0] press);
  wire [3:0] raw_n = {b_n[2], b_n[3], b_n[0], b_n[1]};
  wire [3:0] stable_n;
  genvar i;
  generate
    for (i=0; i<4; i=i+1) begin : key
      button_debounce #(.STABLE(STABLE)) filter(
          pix_clk, sys_rst_n, raw_n[i], stable_n[i], press[i]);
    end
  endgenerate
endmodule
