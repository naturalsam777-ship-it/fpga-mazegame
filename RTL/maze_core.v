`timescale 1ns/1ps
module maze_core(
    input wire pix_clk, sys_rst_n, frame_end, tick_cs,
    input wire [3:0] press, wall_mask,
    output reg [2:0] state, output reg level,
    output reg [3:0] col, row, output reg [5:0] seconds,
    output wire run);
  localparam START=3'd0, PLAY=3'd1, CLEAR=3'd2, WIN=3'd3, TIME_UP=3'd4;
  reg [6:0] fraction;
  reg [3:0] pending;
  wire [3:0] dir = pending | press;
  wire [3:0] next_col, next_row;
  wire blocked, one_dir, exit_up;
  maze_step step_logic(level, col, row, dir, wall_mask, blocked, one_dir,
                       exit_up, next_col, next_row);
  assign run = state == PLAY && seconds != 0;
  wire whole = tick_cs && fraction == 99;
  wire expired = seconds == 0 || (seconds == 1 && whole);
  wire next_level = state == CLEAR || (state == TIME_UP && level);

  always @(posedge pix_clk or negedge sys_rst_n) begin
    if (!sys_rst_n) begin
      state <= START; level <= 0;
      col <= 6; row <= 12; seconds <= 45; fraction <= 0;
      pending <= 0;
    end else begin
      // A pulse at the last pixel belongs to the ending frame.
      pending <= frame_end ? 4'b0 : dir;
      if (state == PLAY) begin
        if (run && tick_cs) begin
          if (whole) begin
            seconds <= seconds - 1'b1;
            fraction <= 0;
          end else fraction <= fraction + 1'b1;
        end
        if (frame_end) begin
          if (expired) state <= TIME_UP;
          else if (exit_up) state <= level ? WIN : CLEAR;
          else begin col <= next_col; row <= next_row; end
        end
      end else if (frame_end && dir == 4'b0010) begin
        state <= PLAY;
        level <= next_level;
        col <= next_level ? 8 : 6;
        row <= next_level ? 14 : 12;
        seconds <= next_level ? 60 : 45;
        fraction <= 0;
      end
    end
  end
endmodule
