`timescale 1ns/1ps
// Full clock and filter settings. Test active-first sample order on the
// registered outputs, i.e. x and y are observed just before the active edge.
module tb_top;
  reg sys_clk=0, rst=1; reg [3:0] b_n=15;
  always #10 sys_clk=~sys_clk;
  wire hs,vs; wire [15:0] rgb;
  maze_top dut(sys_clk,rst,b_n,hs,vs,rgb);
  integer i,j,f,vis,ls,fs,presses=0; time edge1;
  wire pix=dut.pix_clk;
  wire active=dut.raster.active;
  wire [3:0] press=dut.press;
  reg [9:0] sx, sy;
  reg valid_q;
  always @(posedge press[1]) presses=presses+1;
  task probe(input [15:0] colour);
    begin
      if(rgb!==colour) $fatal(1,"frame %d (%d,%d) got %h expected %h",f,sx,sy,rgb,colour);
      $display("RGB frame=%0d x=%0d y=%0d expected=%04h observed=%04h",f,sx,sy,colour,rgb);
    end
  endtask
  initial begin
    $dumpfile("evidence/scan.vcd");
    $dumpvars(0,hs,vs,valid_q,press,rst,dut.state,dut.frame_end);
    #1 rst=0; #30;
    if(rgb!==0 || hs!==1 || vs!==1 || dut.state!==0) $fatal(1,"reset");
    #9; rst=1; b_n=4'b1110;
    for (f=0;f<3;f=f+1) begin
      vis=0; ls=0; fs=0;
      for(j=0;j<525;j=j+1) for(i=0;i<800;i=i+1) begin
        @(posedge pix);
        sx=dut.x; sy=dut.y; valid_q=active;
        if (i==0 && j==0 && f==0) edge1=$time;
        if ($time-edge1 != 40*(f*420000+j*800+i)) $fatal(1,"clock error");
        if (sx!==i || sy!==j) $fatal(1,"counters");
        if (valid_q!==(i<640 && j<480)) $fatal(1,"active window");
        #1;
        if (hs!==(!(i>=656 && i<752)) || vs!==(!(j>=490 && j<492)))
          $fatal(1,"sync at %0d %0d",i,j);
        if (!hs) ls=ls+1;
        if (!vs) fs=fs+1;
        if (valid_q) vis=vis+1;
        if (!valid_q && rgb!==0) $fatal(1,"blanking");
        if(f==0) begin
          if(i==0 && j==0) probe(16'hf7be);
          if(i==212 && j==90) probe(16'h18e4);
          if(i==216 && j==90) probe(16'hf7be);
          if(i==154 && j==315) probe(16'h048c);
          if(i==639 && j==479) probe(16'hf7be);
          if(i==640 && j==479) probe(16'h0000);
        end
        if(f==2) begin
          if(i==306 && j==415) probe(16'h18e4);
          if(i==320 && j==401) probe(16'hf7be);
          if(i==320 && j==415) probe(16'h22fa);
          if(i==292 && j==79) probe(16'hcf78);
        end
      end
      if(vis!=307200 || ls!=50400 || fs!=1600) $fatal(1,"frame totals");
      $display("PASS frame %0d active=%0d HS-low pixels=%0d VS-low pixels=%0d state=%0d",f,vis,ls,fs,dut.state);
      if(dut.state!==(f==0?0:1)) $fatal(1,"pending press");
    end
    if (presses!=1 || dut.row!=12 || dut.col!=6) $fatal(1,"held B2 moved player");
    rst=0; #5;
    if(rgb!==0 || dut.state!==0) $fatal(1,"reset while playing");
    $display("PASS pixel=40 ns, line=32000 ns, frame=16800000 ns, held B2 starts once, reset");
    $finish;
  end
endmodule
