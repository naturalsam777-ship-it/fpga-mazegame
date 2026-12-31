`timescale 1ns/1ps
// Accelerated logic test. A cycle with tick_cs=1 counts as one game centisecond.
// Command cycles with tick_cs=0 do not advance simulated game time.
module tb_game;
  reg clk=0, rst=1, frame_end=0, tick=0;
  reg [3:0] press=0;
  always #20 clk=~clk;
  wire [3:0] wall,x,y;
  wire [2:0] state; wire lv,run; wire [5:0] sec;
  maze_map map(lv,x,y,wall);
  maze_core g(clk,rst,frame_end,tick,press,wall,state,lv,x,y,sec,run);
  reg [3:0] a [0:30]; reg [3:0] b [0:47];
  integer i,k,ec,er;
  task cycle(input [3:0] p,input last,input cs);
    begin
      @(negedge clk); press=p; frame_end=last; tick=cs;
      @(posedge clk); #1;
    end
  endtask
  task wait_ticks(input integer n);
    integer j;
    begin
      for(j=0;j<n;j=j+1) cycle(0,0,1);
    end
  endtask
  task verify(input [2:0] st,input lev,input [3:0] cx,cy,input [5:0] s);
    begin
      if ({state,lv,x,y,sec}!=={st,lev,cx,cy,s})
        $fatal(1,"Expected %0d %0d (%0d,%0d) %0d, got %0d %0d (%0d,%0d) %0d",
              st,lev,cx,cy,s,state,lv,x,y,sec);
    end
  endtask
  task route(input which);
    reg [3:0] p; integer j;
    begin
      ec=x; er=y;
      for(j=0;j<(which?48:31);j=j+1) begin
        p=which?b[j]:a[j];
        case(p)
          1: er=er+1;
          2: er=er-1;
          4: ec=ec+1;
          8: ec=ec-1;
        endcase
        cycle(p,1,0);
        verify(1,which,ec,er,which?60:45);
      end
    end
  endtask
  initial begin
    $readmemh("sim/route1.hex",a); $readmemh("sim/route2.hex",b);
    $dumpfile("evidence/game.vcd");
    $dumpvars(0,frame_end,tick,press,wall,x,y,state,lv,sec,g.fraction,g.blocked,g.dir,g.exit_up,g.expired);
    #1 rst=0; #4; verify(0,0,6,12,45); #15 rst=1;
    cycle(2,1,0); verify(1,0,6,12,45);
    if (wall!==4'b1100) $fatal(1,"mask at entrance");
    cycle(8,1,0); verify(1,0,6,12,45);
    cycle(1,1,0); verify(1,0,6,12,45);
    cycle(6,1,0); verify(1,0,6,12,45);
    cycle(2,0,0); verify(1,0,6,12,45);
    cycle(0,1,0); verify(1,0,6,11,45);
    cycle(0,1,0); verify(1,0,6,11,45);
    cycle(1,1,0); verify(1,0,6,12,45);
    $display("PASS left held, bottom bound held, 0110 rejected, queued Up moved once to (6,11)");
    route(0); verify(1,0,5,0,45);
    wait_ticks(4498);
    cycle(2,1,1); verify(2,0,5,0,1);
    if(g.fraction!==99) $fatal(1,"44.99 s");
    $display("PASS 31 moves + Up at 44.99 s: CLEAR, seconds=1, fraction=99");
    cycle(8,1,0); verify(2,0,5,0,1);
    cycle(2,1,0); verify(1,1,8,14,60);
    cycle(8,1,0); verify(1,1,7,14,60);
    wait_ticks(5999); verify(1,1,7,14,1);
    cycle(0,1,1); verify(4,1,7,14,0);
    cycle(8,1,0); verify(4,1,7,14,0);
    cycle(2,1,0); verify(1,1,8,14,60);
    $display("PASS Maze 2 at (7,14) 59.99 s left=1, 60.00 s TIME_UP, retry (8,14) left=60");
    route(1); verify(1,1,6,0,60);
    cycle(2,1,0); verify(3,1,6,0,60);
    cycle(4,1,0); verify(3,1,6,0,60);
    cycle(2,1,0); verify(1,0,6,12,45);
    $display("PASS 48 moves + Up: WIN, then replay in Maze 1 with 45 s");
    route(0); wait_ticks(4499);
    cycle(2,1,1); verify(4,0,5,0,0);
    $display("PASS Up coincides with 45.00 s: TIME_UP wins");
    cycle(2,1,0); verify(1,0,6,12,45);
    wait_ticks(4501); cycle(2,1,0); verify(4,0,6,12,0);
    rst=0; #2; verify(0,0,6,12,45);
    $display("PASS zero holds between frame decisions, no wrap, reset returns START");
    $finish;
  end
endmodule
