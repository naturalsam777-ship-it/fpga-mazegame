`timescale 1ns/1ps
// Reference frames, emitting each RGB565 word as high byte then low byte.
module tb_video;
  reg [9:0] x,y;
  reg [2:0] st; reg lv;
  reg [3:0] col,row; reg [5:0] sec;
  wire [15:0] pixel;
  maze_video video(x,y,st,lv,col,row,sec,pixel);
  task capture(input [2:0] s,input level,input [5:0] seconds,input [255:0] filename);
    integer f;
    begin
      st=s;lv=level;sec=seconds;col=lv?8:6;row=lv?14:12;
      f=$fopen(filename,"wb");
      if(f==0) $fatal(1,"frame file error");
      for(y=0;y<480;y=y+1) for(x=0;x<640;x=x+1) begin
        #1;
        if(^pixel===1'bx) $fatal(1,"undefined pixel");
        $fwrite(f,"%c%c",pixel[15:8],pixel[7:0]);
      end
      $fclose(f); $display("PASS %0s: 307200 pixels defined",filename);
    end
  endtask
  initial begin
    capture(0,0,45,"build/start.rgb");
    capture(1,0,45,"build/maze1.rgb");
    capture(2,0,33,"build/clear.rgb");
    capture(1,1,60,"build/maze2.rgb");
    capture(3,1,44,"build/win.rgb");
    capture(4,1,0,"build/timeout.rgb");
    $finish;
  end
endmodule
