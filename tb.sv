`timescale 1ns/1ps
module verify;
  bit clk,reset,start;
  always #5 clk=~clk;
  logic signed [15:0] a,b;
  wire signed [31:0] p;
  wire done;
  booth_multiplier dut(clk,reset,start,a,b,p,done);
  integer total=0, errors=0, seed=412, i,j;
  shortint signed vals[0:7];
  task automatic check(input logic signed [15:0] x,y);
    integer expected,cycles;
    begin
      @(negedge clk); reset=1; start=0;
      @(negedge clk); if(done!==0) $fatal(1,"reset");
      reset=0; a=x; b=y; start=1; expected=x*y;
      @(negedge clk); start=0; cycles=0;
      while(done!==1 && cycles<55) begin @(negedge clk); cycles++; end
      if(done!==1) $fatal(1,"timeout");
      total++;
      if(p!==expected) begin
        errors++;
        if(errors<=10) $display("FAIL %0d x %0d expected %0d actual %0d",x,y,expected,p);
      end
    end
  endtask
  initial begin
    vals[0]=-32768; vals[1]=-32767; vals[2]=-2; vals[3]=-1;
    vals[4]=0; vals[5]=1; vals[6]=2; vals[7]=32767;
    check(-32768,1); check(5,3); check(10,12); check(7,8);
    for(i=0;i<8;i++) for(j=0;j<8;j++) check(vals[i],vals[j]);
    repeat(999) check($random(seed),$random(seed));
    $display("Tests %0d passed %0d failed %0d",total,total-errors,errors);
    if(errors) $fatal(1,"signed regression failed");
    $finish;
  end
  initial begin
    $dumpfile("trace.vcd");
    $dumpvars(0,clk,reset,start,done,dut.DP.ldA,dut.DP.sftA,a,b,p);
    #420 $dumpoff;
  end
endmodule
