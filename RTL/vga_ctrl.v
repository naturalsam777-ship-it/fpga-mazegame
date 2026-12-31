`timescale 1ns/1ps
// Active region first. The RGB and sync outputs use the same registered stage.
module vga_ctrl(input wire pix_clk, sys_rst_n, input wire [15:0] pixel,
    output reg [9:0] x, y, output wire frame_end,
    output reg hsync, vsync, output reg [15:0] rgb);
  wire active = x < 640 && y < 480;
  assign frame_end = x == 799 && y == 524;
  always @(posedge pix_clk or negedge sys_rst_n) begin
    if (!sys_rst_n) begin
      x <= 0; y <= 0; hsync <= 1; vsync <= 1; rgb <= 0;
    end else begin
      if (x == 799) begin
        x <= 0;
        y <= (y == 524) ? 0 : y + 1'b1;
      end else x <= x + 1'b1;
      hsync <= !(x >= 656 && x < 752);
      vsync <= !(y >= 490 && y < 492);
      rgb <= active ? pixel : 16'h0000;
    end
  end
endmodule
