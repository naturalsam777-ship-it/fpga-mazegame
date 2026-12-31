`timescale 1ns/1ps
// One legal command addresses a single edge of the current cell.
// Leaving through the top is an event, never a subtraction from row zero.
module maze_step(input wire level, input wire [3:0] col, row, dir, wall_mask,
                 output wire blocked, one_dir, exit_up,
                 output reg [3:0] next_col, next_row);
  localparam LEFT=4'b1000, RIGHT=4'b0100, UP=4'b0010, DOWN=4'b0001;
  wire [3:0] last = level ? 4'd14 : 4'd12;
  assign one_dir = dir==LEFT || dir==RIGHT || dir==UP || dir==DOWN;
  assign blocked = |(dir & wall_mask);
  assign exit_up = (dir == UP) && !blocked && (row == 0)
                   && col == (level ? 4'd6 : 4'd5);
  always @* begin
    next_col = col;
    next_row = row;
    if (one_dir && !blocked) begin
      case (dir)
        LEFT:  if (col > 0)    next_col = col - 1'b1;
        RIGHT: if (col < last) next_col = col + 1'b1;
        UP:    if (row > 0)    next_row = row - 1'b1;
        DOWN:  if (row < last) next_row = row + 1'b1;
        default: begin next_col = col; next_row = row; end
      endcase
    end
  end
endmodule
