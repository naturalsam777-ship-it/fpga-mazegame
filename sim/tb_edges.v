`timescale 1ns/1ps
module tb_edges;
  reg level; reg [3:0] col,row,dir,mask,ac,ar;
  wire hit,one,outside;
  wire [3:0] nx,ny,here,nearby;
  maze_step unit0(level,col,row,dir,mask,hit,one,outside,nx,ny);
  maze_map map_a(level,col,row,here);
  maze_map map_b(level,ac,ar,nearby);
  integer a,b,x,y,k,n,ex,ey,edges,cells,blocked,free_moves;
  reg valid,expect_hit;
  initial begin
    level=0; col=6; row=6; dir=0; mask=0; ac=0; ar=0;
    blocked=0; free_moves=0;
    for (a=0;a<16;a=a+1) for (b=0;b<16;b=b+1) begin
      mask=a; dir=b; #1;
      valid=(b==1 || b==2 || b==4 || b==8);
      expect_hit=(mask[0] && dir[0]) || (mask[1] && dir[1]) ||
                 (mask[2] && dir[2]) || (mask[3] && dir[3]);
      ex=6; ey=6;
      if (valid && !expect_hit) begin
        free_moves=free_moves+1;
        case (b)
          1: ey=7;
          2: ey=5;
          4: ex=7;
          8: ex=5;
        endcase
      end
      if (valid && expect_hit) blocked=blocked+1;
      if (hit!==expect_hit || valid!==one || nx!==ex || ny!==ey || outside!==0)
        $fatal(1,"Incorrect mask=%b dir=%b",mask,dir);
    end
    $display("PASS 256 pairs (16 wall masks x 16 inputs): %0d move, %0d blocked, 192 invalid",free_moves,blocked);
    edges=0; cells=0;
    for(k=0;k<2;k=k+1) begin
      n=k ? 15 : 13; level=k;
      for(y=0;y<n;y=y+1) for(x=0;x<n;x=x+1) begin
        col=x; row=y; ac=x+1; ar=y; #1;
        if (^here === 1'bx) $fatal(1,"unknown map word");
        cells=cells+1;
        if (x<n-1) begin
          if(here[2]!==nearby[3]) $fatal(1,"inconsistent vertical edge");
          edges=edges+1;
        end
        ac=x; ar=y+1; #1;
        if (y<n-1) begin
          if(here[0]!==nearby[1]) $fatal(1,"inconsistent horizontal edge");
          edges=edges+1;
        end
        if ((x==0 && !here[3]) || (x==n-1 && !here[2]) ||
            (y==0 && here[1]!=(x!=(k?6:5))) ||
            (y==n-1 && here[0]!=(x!=(k?8:6)))) $fatal(1,"perimeter");
      end
    end
    $display("PASS %0d cell words, %0d reciprocal interior edges, both perimeters",cells,edges);
    $finish;
  end
endmodule
