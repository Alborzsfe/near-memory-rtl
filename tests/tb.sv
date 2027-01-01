`timescale 1ns/1ps
module tb;
logic clk=0, rst=1;
always #5 clk=~clk;
logic wr_valid=0, wr_ready;
logic [9:0] wr_addr;
logic [15:0] wr_data;
logic cmd_valid=0,cmd_ready;
logic [15:0] cmd_base,cmd_count,cmd_stride,cmd_threshold;
logic out_valid,out_ready=0,out_error;
logic [63:0] out_sum;
logic [15:0] out_count;
logic [31:0] out_cycles;
banked_reduce dut(.*);
logic [15:0] data [0:1023];
integer fd,n,rc,b,c,s,t,e,ec,cy,waited;
logic [63:0] es;
integer hold_cycles;
initial begin
    $readmemh("tests/memory.hex",data);
    repeat(3) @(negedge clk);
    rst=0;
    for(integer j=0;j<1024;j=j+1) begin
        @(negedge clk);
        wr_valid=1; wr_addr=j; wr_data=data[j];
        if(!wr_ready) $fatal(1,"unexpected write stall");
    end
    @(negedge clk);wr_valid=0;
    fd=$fopen("tests/cases.txt","r");
    if(fd==0) $fatal(1,"missing generated case file");
    n=0;
    while(!$feof(fd)) begin
        rc=$fscanf(fd,"%d %d %d %d %d %d %d %d",b,c,s,t,e,es,ec,cy);
        if(rc==8) begin
            @(negedge clk);
            if(!cmd_ready) $fatal(1,"not ready before command");
            cmd_valid=1; cmd_base=b;cmd_count=c;cmd_stride=s;cmd_threshold=t;
            @(negedge clk);cmd_valid=0;
            waited=0;
            while(!out_valid) begin
                if(wr_ready || cmd_ready) $fatal(1,"accepted traffic while scanning");
                @(negedge clk); waited=waited+1;
                if(waited>65536) $fatal(1,"timeout");
            end
            if(out_error!==e[0] || out_sum!==es || out_count!==ec[15:0] ||
               out_cycles!==cy || waited!==cy)
                $fatal(1,"case %0d: got err=%0d sum=%0d count=%0d cycles=%0d waited=%0d expected %0d %0d %0d %0d",n,out_error,out_sum,out_count,out_cycles,waited,e,es,ec,cy);
            hold_cycles = n%5 + 1;
            repeat(hold_cycles) begin
                @(negedge clk);
                if(!out_valid || out_error!==e[0] || out_sum!==es || out_count!==ec[15:0] || out_cycles!==cy)
                    $fatal(1,"unstable held response");
                if(wr_ready||cmd_ready) $fatal(1,"busy accepted traffic");
            end
            out_ready=1;
            @(negedge clk);out_ready=0;
            if(out_valid) $fatal(1,"response not retired");
            n=n+1;
        end else if (!(rc <= 0 && $feof(fd))) $fatal(1,"invalid test record: fields=%0d at case %0d",rc,n);
    end
    $fclose(fd);
    if(n!=311) $fatal(1,"case count %0d",n);
    $display("PASS %0d reference cases, backpressure, cycles and invalid commands",n);
    $finish;
end
endmodule
