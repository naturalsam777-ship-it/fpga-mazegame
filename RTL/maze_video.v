`timescale 1ns/1ps
// Pixel generator. The character ROM follows the group title and win graphics.
// Text slots are 6 by 7, including a blank column. The first bit is top left.
module maze_video(input wire [9:0] x, y, input wire [2:0] state,
    input wire level, input wire [3:0] col, row, input wire [5:0] seconds,
    output reg [15:0] pixel);
  localparam START=0, PLAY=1, CLEAR=2, WIN=3, TIME_UP=4;
  localparam [15:0] PAPER=16'hF7BE, INK=16'h18E4, GREEN=16'h048C,
                    SOFT=16'h5269, RULE=16'hE71B, BLUE=16'h22FA,
                    MINT=16'hCF78, RED=16'hC8C6;
  wire [9:0] left = level ? 140 : 138;
  wire [9:0] span = level ? 360 : 364;
  wire [9:0] dx=x-left, dy=y-65;
  wire [4:0] pitch = level ? 24 : 28;
  wire [3:0] cx = level ? dx/10'd24 : dx/10'd28;
  wire [3:0] cy = level ? dy/10'd24 : dy/10'd28;
  wire [4:0] u=dx-cx*pitch, v=dy-cy*pitch;
  wire [3:0] edges;
  maze_map at_pixel(level,cx,cy,edges);
  wire wall = (edges[3] && u<2) || (edges[2] && u>=pitch-2)
           || (edges[1] && v<2) || (edges[0] && v>=pitch-2);
  wire [3:0] gate = level ? 6 : 5;
  wire [9:0] gate_x = level ? 296 : 292;
  wire [9:0] distance_x = x>gate_x ? x-gate_x : gate_x-x;
  wire arrow = y>=52 && y<63 &&
           ((y<=59 && distance_x<=y-52) || distance_x<2);

  function [34:0] glyph;
    input [7:0] ch;
    begin
      case (ch)
        "0": glyph = 35'b01110_10001_10011_10101_11001_10001_01110;
        "1": glyph = 35'b00100_01100_00100_00100_00100_00100_01110;
        "2": glyph = 35'b01110_10001_00001_00010_00100_01000_11111;
        "3": glyph = 35'b11110_00001_00001_01110_00001_00001_11110;
        "4": glyph = 35'b00010_00110_01010_10010_11111_00010_00010;
        "5": glyph = 35'b11111_10000_10000_11110_00001_00001_11110;
        "6": glyph = 35'b01110_10000_10000_11110_10001_10001_01110;
        "7": glyph = 35'b11111_00001_00010_00100_01000_01000_01000;
        "8": glyph = 35'b01110_10001_10001_01110_10001_10001_01110;
        "9": glyph = 35'b01110_10001_10001_01111_00001_00001_01110;
        "A": glyph = 35'b01110_10001_10001_11111_10001_10001_10001;
        "B": glyph = 35'b11110_10001_10001_11110_10001_10001_11110;
        "C": glyph = 35'b01111_10000_10000_10000_10000_10000_01111;
        "D": glyph = 35'b11110_10001_10001_10001_10001_10001_11110;
        "E": glyph = 35'b11111_10000_10000_11110_10000_10000_11111;
        "F": glyph = 35'b11111_10000_10000_11110_10000_10000_10000;
        "G": glyph = 35'b01111_10000_10000_10111_10001_10001_01111;
        "H": glyph = 35'b10001_10001_10001_11111_10001_10001_10001;
        "I": glyph = 35'b11111_00100_00100_00100_00100_00100_11111;
        "L": glyph = 35'b10000_10000_10000_10000_10000_10000_11111;
        "M": glyph = 35'b10001_11011_10101_10101_10001_10001_10001;
        "N": glyph = 35'b10001_11001_10101_10011_10001_10001_10001;
        "O": glyph = 35'b01110_10001_10001_10001_10001_10001_01110;
        "P": glyph = 35'b11110_10001_10001_11110_10000_10000_10000;
        "R": glyph = 35'b11110_10001_10001_11110_10100_10010_10001;
        "S": glyph = 35'b01111_10000_10000_01110_00001_00001_11110;
        "T": glyph = 35'b11111_00100_00100_00100_00100_00100_00100;
        "U": glyph = 35'b10001_10001_10001_10001_10001_10001_01110;
        "V": glyph = 35'b10001_10001_10001_10001_10001_01010_00100;
        "W": glyph = 35'b10001_10001_10001_10101_10101_11011_10001;
        "X": glyph = 35'b10001_10001_01010_00100_01010_10001_10001;
        "Y": glyph = 35'b10001_10001_01010_00100_00100_00100_00100;
        "Z": glyph = 35'b11111_00001_00010_00100_01000_10000_11111;
        default: glyph = 0;
      endcase
    end
  endfunction
  // Decimal display of 00 through 60.
  wire [7:0] tens = 8'd48 + seconds / 6'd10;
  wire [7:0] ones = 8'd48 + seconds % 6'd10;
  wire [7:0] number = level ? "2" : "1";
  reg [7:0] letter;
  reg [15:0] colour;
  reg [9:0] tx, ty;
  reg [4:0] line;
  wire [4:0] index = tx/10'd6;
  wire [2:0] gx = tx%10'd6;
  wire [34:0] bitmap = glyph(letter);
  wire glyph_on = (gx<5 && ty<7) && bitmap[34-ty*5-gx];
  // Separate position selection from ROM lookup to give combinational defaults.
  always @* begin
    tx = 0; ty = 0; colour = INK; line = 0;
    case (state)
      3'd0: begin
        if (y>=90 && y<118 && x>=212 && x<428) begin
          tx = (x-212) >> 2; ty = (y-90) >> 2;
          colour = INK; line = 1;
        end
        if (y>=160 && y<174 && x>=230 && x<410) begin
          tx = (x-230) >> 1; ty = (y-160) >> 1;
          colour = SOFT; line = 2;
        end
        if (y>=223 && y<237 && x>=206 && x<434) begin
          tx = (x-206) >> 1; ty = (y-223) >> 1;
          colour = INK; line = 3;
        end
        if (y>=251 && y<265 && x>=194 && x<446) begin
          tx = (x-194) >> 1; ty = (y-251) >> 1;
          colour = GREEN; line = 4;
        end
        if (y>=330 && y<344 && x>=200 && x<440) begin
          tx = (x-200) >> 1; ty = (y-330) >> 1;
          colour = PAPER; line = 5;
        end
        if (y>=420 && y<434 && x>=188 && x<452) begin
          tx = (x-188) >> 1; ty = (y-420) >> 1;
          colour = SOFT; line = 6;
        end
      end
      3'd1: begin
        if (y>=20 && y<34 && x>=170 && x<470) begin
          tx = (x-170) >> 1; ty = (y-20) >> 1;
          colour = INK; line = 7;
        end
        if (y>=452 && y<466 && x>=164 && x<476) begin
          tx = (x-164) >> 1; ty = (y-452) >> 1;
          colour = SOFT; line = 8;
        end
      end
      3'd2: begin
        if (y>=90 && y<118 && x>=200 && x<440) begin
          tx = (x-200) >> 2; ty = (y-90) >> 2;
          colour = GREEN; line = 9;
        end
        if (y>=172 && y<186 && x>=224 && x<416) begin
          tx = (x-224) >> 1; ty = (y-172) >> 1;
          colour = INK; line = 10;
        end
        if (y>=237 && y<251 && x>=164 && x<476) begin
          tx = (x-164) >> 1; ty = (y-237) >> 1;
          colour = SOFT; line = 11;
        end
        if (y>=330 && y<344 && x>=182 && x<458) begin
          tx = (x-182) >> 1; ty = (y-330) >> 1;
          colour = PAPER; line = 12;
        end
      end
      3'd3: begin
        if (y>=90 && y<118 && x>=236 && x<404) begin
          tx = (x-236) >> 2; ty = (y-90) >> 2;
          colour = GREEN; line = 13;
        end
        if (y>=180 && y<194 && x>=206 && x<434) begin
          tx = (x-206) >> 1; ty = (y-180) >> 1;
          colour = INK; line = 14;
        end
        if (y>=242 && y<256 && x>=230 && x<410) begin
          tx = (x-230) >> 1; ty = (y-242) >> 1;
          colour = SOFT; line = 15;
        end
        if (y>=330 && y<344 && x>=194 && x<446) begin
          tx = (x-194) >> 1; ty = (y-330) >> 1;
          colour = PAPER; line = 16;
        end
      end
      3'd4: begin
        if (y>=90 && y<118 && x>=236 && x<404) begin
          tx = (x-236) >> 2; ty = (y-90) >> 2;
          colour = RED; line = 17;
        end
        if (y>=180 && y<194 && x>=206 && x<434) begin
          tx = (x-206) >> 1; ty = (y-180) >> 1;
          colour = INK; line = 18;
        end
        if (y>=242 && y<256 && x>=206 && x<434) begin
          tx = (x-206) >> 1; ty = (y-242) >> 1;
          colour = SOFT; line = 19;
        end
        if (y>=330 && y<344 && x>=200 && x<440) begin
          tx = (x-200) >> 1; ty = (y-330) >> 1;
          colour = PAPER; line = 20;
        end
      end
      default: line = 0;
    endcase
  end
  always @* begin
    letter = " ";
    case (line)
      5'd1: begin // LINE MAZE
        case (index)
          5'd0: letter = "L";
          5'd1: letter = "I";
          5'd2: letter = "N";
          5'd3: letter = "E";
          5'd5: letter = "M";
          5'd6: letter = "A";
          5'd7: letter = "Z";
          5'd8: letter = "E";
          default: letter = " ";
        endcase
      end
      5'd2: begin // TWO TIMED MAZES
        case (index)
          5'd0: letter = "T";
          5'd1: letter = "W";
          5'd2: letter = "O";
          5'd4: letter = "T";
          5'd5: letter = "I";
          5'd6: letter = "M";
          5'd7: letter = "E";
          5'd8: letter = "D";
          5'd10: letter = "M";
          5'd11: letter = "A";
          5'd12: letter = "Z";
          5'd13: letter = "E";
          5'd14: letter = "S";
          default: letter = " ";
        endcase
      end
      5'd3: begin // ENTER AT THE BOTTOM
        case (index)
          5'd0: letter = "E";
          5'd1: letter = "N";
          5'd2: letter = "T";
          5'd3: letter = "E";
          5'd4: letter = "R";
          5'd6: letter = "A";
          5'd7: letter = "T";
          5'd9: letter = "T";
          5'd10: letter = "H";
          5'd11: letter = "E";
          5'd13: letter = "B";
          5'd14: letter = "O";
          5'd15: letter = "T";
          5'd16: letter = "T";
          5'd17: letter = "O";
          5'd18: letter = "M";
          default: letter = " ";
        endcase
      end
      5'd4: begin // LEAVE THROUGH THE TOP
        case (index)
          5'd0: letter = "L";
          5'd1: letter = "E";
          5'd2: letter = "A";
          5'd3: letter = "V";
          5'd4: letter = "E";
          5'd6: letter = "T";
          5'd7: letter = "H";
          5'd8: letter = "R";
          5'd9: letter = "O";
          5'd10: letter = "U";
          5'd11: letter = "G";
          5'd12: letter = "H";
          5'd14: letter = "T";
          5'd15: letter = "H";
          5'd16: letter = "E";
          5'd18: letter = "T";
          5'd19: letter = "O";
          5'd20: letter = "P";
          default: letter = " ";
        endcase
      end
      5'd5: begin // B2 OR ENTER TO START
        case (index)
          5'd0: letter = "B";
          5'd1: letter = "2";
          5'd3: letter = "O";
          5'd4: letter = "R";
          5'd6: letter = "E";
          5'd7: letter = "N";
          5'd8: letter = "T";
          5'd9: letter = "E";
          5'd10: letter = "R";
          5'd12: letter = "T";
          5'd13: letter = "O";
          5'd15: letter = "S";
          5'd16: letter = "T";
          5'd17: letter = "A";
          5'd18: letter = "R";
          5'd19: letter = "T";
          default: letter = " ";
        endcase
      end
      5'd6: begin // ARROWS OR WASD TO MOVE
        case (index)
          5'd0: letter = "A";
          5'd1: letter = "R";
          5'd2: letter = "R";
          5'd3: letter = "O";
          5'd4: letter = "W";
          5'd5: letter = "S";
          5'd7: letter = "O";
          5'd8: letter = "R";
          5'd10: letter = "W";
          5'd11: letter = "A";
          5'd12: letter = "S";
          5'd13: letter = "D";
          5'd15: letter = "T";
          5'd16: letter = "O";
          5'd18: letter = "M";
          5'd19: letter = "O";
          5'd20: letter = "V";
          5'd21: letter = "E";
          default: letter = " ";
        endcase
      end
      5'd7: begin // MAZE # OF 2    TIME 0@% S
        case (index)
          5'd0: letter = "M";
          5'd1: letter = "A";
          5'd2: letter = "Z";
          5'd3: letter = "E";
          5'd5: letter = number;
          5'd7: letter = "O";
          5'd8: letter = "F";
          5'd10: letter = "2";
          5'd15: letter = "T";
          5'd16: letter = "I";
          5'd17: letter = "M";
          5'd18: letter = "E";
          5'd20: letter = "0";
          5'd21: letter = tens;
          5'd22: letter = ones;
          5'd24: letter = "S";
          default: letter = " ";
        endcase
      end
      5'd8: begin // ARROWS OR WASD     R RESET
        case (index)
          5'd0: letter = "A";
          5'd1: letter = "R";
          5'd2: letter = "R";
          5'd3: letter = "O";
          5'd4: letter = "W";
          5'd5: letter = "S";
          5'd7: letter = "O";
          5'd8: letter = "R";
          5'd10: letter = "W";
          5'd11: letter = "A";
          5'd12: letter = "S";
          5'd13: letter = "D";
          5'd19: letter = "R";
          5'd21: letter = "R";
          5'd22: letter = "E";
          5'd23: letter = "S";
          5'd24: letter = "E";
          5'd25: letter = "T";
          default: letter = " ";
        endcase
      end
      5'd9: begin // FIRST EXIT
        case (index)
          5'd0: letter = "F";
          5'd1: letter = "I";
          5'd2: letter = "R";
          5'd3: letter = "S";
          5'd4: letter = "T";
          5'd6: letter = "E";
          5'd7: letter = "X";
          5'd8: letter = "I";
          5'd9: letter = "T";
          default: letter = " ";
        endcase
      end
      5'd10: begin // LEVEL 1 COMPLETE
        case (index)
          5'd0: letter = "L";
          5'd1: letter = "E";
          5'd2: letter = "V";
          5'd3: letter = "E";
          5'd4: letter = "L";
          5'd6: letter = "1";
          5'd8: letter = "C";
          5'd9: letter = "O";
          5'd10: letter = "M";
          5'd11: letter = "P";
          5'd12: letter = "L";
          5'd13: letter = "E";
          5'd14: letter = "T";
          5'd15: letter = "E";
          default: letter = " ";
        endcase
      end
      5'd11: begin // NEXT   MAZE 2   60 SECONDS
        case (index)
          5'd0: letter = "N";
          5'd1: letter = "E";
          5'd2: letter = "X";
          5'd3: letter = "T";
          5'd7: letter = "M";
          5'd8: letter = "A";
          5'd9: letter = "Z";
          5'd10: letter = "E";
          5'd12: letter = "2";
          5'd16: letter = "6";
          5'd17: letter = "0";
          5'd19: letter = "S";
          5'd20: letter = "E";
          5'd21: letter = "C";
          5'd22: letter = "O";
          5'd23: letter = "N";
          5'd24: letter = "D";
          5'd25: letter = "S";
          default: letter = " ";
        endcase
      end
      5'd12: begin // B2 OR ENTER FOR LEVEL 2
        case (index)
          5'd0: letter = "B";
          5'd1: letter = "2";
          5'd3: letter = "O";
          5'd4: letter = "R";
          5'd6: letter = "E";
          5'd7: letter = "N";
          5'd8: letter = "T";
          5'd9: letter = "E";
          5'd10: letter = "R";
          5'd12: letter = "F";
          5'd13: letter = "O";
          5'd14: letter = "R";
          5'd16: letter = "L";
          5'd17: letter = "E";
          5'd18: letter = "V";
          5'd19: letter = "E";
          5'd20: letter = "L";
          5'd22: letter = "2";
          default: letter = " ";
        endcase
      end
      5'd13: begin // YOU WIN
        case (index)
          5'd0: letter = "Y";
          5'd1: letter = "O";
          5'd2: letter = "U";
          5'd4: letter = "W";
          5'd5: letter = "I";
          5'd6: letter = "N";
          default: letter = " ";
        endcase
      end
      5'd14: begin // BOTH MAZES COMPLETE
        case (index)
          5'd0: letter = "B";
          5'd1: letter = "O";
          5'd2: letter = "T";
          5'd3: letter = "H";
          5'd5: letter = "M";
          5'd6: letter = "A";
          5'd7: letter = "Z";
          5'd8: letter = "E";
          5'd9: letter = "S";
          5'd11: letter = "C";
          5'd12: letter = "O";
          5'd13: letter = "M";
          5'd14: letter = "P";
          5'd15: letter = "L";
          5'd16: letter = "E";
          5'd17: letter = "T";
          5'd18: letter = "E";
          default: letter = " ";
        endcase
      end
      5'd15: begin // TWO EXITS FOUND
        case (index)
          5'd0: letter = "T";
          5'd1: letter = "W";
          5'd2: letter = "O";
          5'd4: letter = "E";
          5'd5: letter = "X";
          5'd6: letter = "I";
          5'd7: letter = "T";
          5'd8: letter = "S";
          5'd10: letter = "F";
          5'd11: letter = "O";
          5'd12: letter = "U";
          5'd13: letter = "N";
          5'd14: letter = "D";
          default: letter = " ";
        endcase
      end
      5'd16: begin // B2 OR ENTER TO REPLAY
        case (index)
          5'd0: letter = "B";
          5'd1: letter = "2";
          5'd3: letter = "O";
          5'd4: letter = "R";
          5'd6: letter = "E";
          5'd7: letter = "N";
          5'd8: letter = "T";
          5'd9: letter = "E";
          5'd10: letter = "R";
          5'd12: letter = "T";
          5'd13: letter = "O";
          5'd15: letter = "R";
          5'd16: letter = "E";
          5'd17: letter = "P";
          5'd18: letter = "L";
          5'd19: letter = "A";
          5'd20: letter = "Y";
          default: letter = " ";
        endcase
      end
      5'd17: begin // TIME UP
        case (index)
          5'd0: letter = "T";
          5'd1: letter = "I";
          5'd2: letter = "M";
          5'd3: letter = "E";
          5'd5: letter = "U";
          5'd6: letter = "P";
          default: letter = " ";
        endcase
      end
      5'd18: begin // MAZE #   TIME 000 S
        case (index)
          5'd0: letter = "M";
          5'd1: letter = "A";
          5'd2: letter = "Z";
          5'd3: letter = "E";
          5'd5: letter = number;
          5'd9: letter = "T";
          5'd10: letter = "I";
          5'd11: letter = "M";
          5'd12: letter = "E";
          5'd14: letter = "0";
          5'd15: letter = "0";
          5'd16: letter = "0";
          5'd18: letter = "S";
          default: letter = " ";
        endcase
      end
      5'd19: begin // TRY THIS MAZE AGAIN
        case (index)
          5'd0: letter = "T";
          5'd1: letter = "R";
          5'd2: letter = "Y";
          5'd4: letter = "T";
          5'd5: letter = "H";
          5'd6: letter = "I";
          5'd7: letter = "S";
          5'd9: letter = "M";
          5'd10: letter = "A";
          5'd11: letter = "Z";
          5'd12: letter = "E";
          5'd14: letter = "A";
          5'd15: letter = "G";
          5'd16: letter = "A";
          5'd17: letter = "I";
          5'd18: letter = "N";
          default: letter = " ";
        endcase
      end
      5'd20: begin // B2 OR ENTER TO RETRY
        case (index)
          5'd0: letter = "B";
          5'd1: letter = "2";
          5'd3: letter = "O";
          5'd4: letter = "R";
          5'd6: letter = "E";
          5'd7: letter = "N";
          5'd8: letter = "T";
          5'd9: letter = "E";
          5'd10: letter = "R";
          5'd12: letter = "T";
          5'd13: letter = "O";
          5'd15: letter = "R";
          5'd16: letter = "E";
          5'd17: letter = "T";
          5'd18: letter = "R";
          5'd19: letter = "Y";
          default: letter = " ";
        endcase
      end
      default: letter = " ";
    endcase
  end
  always @* begin
    pixel = (y==46 || y==438) ? RULE : PAPER;
    if (state != PLAY && x>=154 && x<486 && y>=315 && y<360)
      pixel = (state==TIME_UP) ? RED : GREEN;
    if (state==PLAY) begin
      if (dx<span && dy<span) begin
        if (cy==0 && cx==gate) pixel = MINT;
        if (wall) pixel = INK;
        if (cx==col && cy==row && u>=6 && u<pitch-6 && v>=6 && v<pitch-6)
          pixel = (u>=8 && u<10 && v>=8 && v<10) ? PAPER : BLUE;
      end
      if (arrow) pixel = GREEN;
    end
    if (glyph_on) pixel = colour;
  end
endmodule
