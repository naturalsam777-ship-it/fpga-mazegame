`timescale 1ns/1ps
// The connector is a logical interface to a virtual board.
// B2=Up/confirm, B3=Down, B4=Left, B5=Right, all active low.
module maze_top #(parameter integer STABLE=500000, DIV=250000)(
    input wire sys_clk, sys_rst_n, input wire [3:0] b_n,
    output wire hsync, vsync, output wire [15:0] rgb);
  wire pix_clk, tick_cs, frame_end, run, level;
  wire [3:0] press, col, row, wall_mask;
  wire [2:0] state;
  wire [5:0] seconds;
  wire [9:0] x,y;
  wire [15:0] pixel;

  pixel_clock divider(sys_clk, sys_rst_n, pix_clk);
  buttons #(.STABLE(STABLE)) keys(pix_clk, sys_rst_n, b_n, press);
  maze_clock #(.DIV(DIV)) timer(pix_clk, sys_rst_n, run, tick_cs);
  maze_map at_player(level, col, row, wall_mask);
  maze_core game(pix_clk, sys_rst_n, frame_end, tick_cs, press, wall_mask,
                 state, level, col, row, seconds, run);
  maze_video picture(x, y, state, level, col, row, seconds, pixel);
  vga_ctrl raster(pix_clk, sys_rst_n, pixel, x, y, frame_end, hsync, vsync, rgb);
endmodule
