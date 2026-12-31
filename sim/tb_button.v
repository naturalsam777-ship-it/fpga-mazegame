`timescale 1ns/1ps
module tb_button;
  reg clk=0, rst=1, raw_n=1, run=0;
  wire clean,press,tick_cs;
  integer pulses=0, ticks=0; time last_fall,edge_at;
  always #20 clk=~clk;
  button_debounce filter(clk,rst,raw_n,clean,press);
  maze_clock timer(clk,rst,run,tick_cs);
  always @(posedge press) begin pulses=pulses+1; edge_at=$time; end
  always @(posedge clk) if (tick_cs) begin
    ticks=ticks+1;
    if ($time != 10000000*ticks+20) $fatal(1,"tick time error");
  end
  initial begin
    $dumpfile("evidence/button.vcd");
    $dumpvars(0,raw_n,filter.sync_n,clean,press,tick_cs);
    #1 rst=0; #39; rst=1; run=1;
    #24999960 raw_n=0; // short 1 ms contact
    #1000000 raw_n=1;
    #2000000 raw_n=0; // short 3 ms contact
    #3000000 raw_n=1;
    #2000000 raw_n=0; last_fall=$time;
    #20000021;
    if (pulses!=0 || clean!==1 || filter.count!==499999)
      $fatal(1,"accepted before the threshold");
    #40;
    if (pulses!=1 || clean!==0 || press!==1 || edge_at-last_fall!=20000060)
      $fatal(1,"press threshold");
    #40; if (press!==0 || $time-edge_at!=41) $fatal(1,"pulse width");
    $display("PASS bounce rejected, count 499999 inactive, count 500000 active");
    $display("PASS final raw fall %0d ns, rise %0d ns, width 40 ns",last_fall,edge_at);
    #22000000; if(pulses!=1) $fatal(1,"repeated while pressed");
    @(negedge clk); raw_n=1;
    #1000000; raw_n=0; #1000000;
    if (clean!==0 || pulses!=1) $fatal(1,"release bounce");
    raw_n=1; #20000120; if (clean!==1) $fatal(1,"not rearmed");
    raw_n=0; #20000120; if (pulses!=2) $fatal(1,"no second press");
    if(ticks!=11) $fatal(1,"tick count");
    run=0; repeat(3) @(negedge clk);
    if(timer.count!==0 || tick_cs!==0) $fatal(1,"divider pause");
    $display("PASS hold, brief release, stable release and second press. 11 ticks 10 ms apart.");
    $finish;
  end
endmodule
