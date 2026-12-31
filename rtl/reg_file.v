`timescale 1ns / 1ps


module reg_file(
    input wire clk,
    input wire rst_n,
    input wire WE3,        // RegWriteW from write back stage
    input wire [4:0] A1,         // rs1 address
    input wire [4:0] A2,         // rs2 address
    input wire [4:0] A3,         // rd address 
    input wire [31:0] WD3,        // ResultW data
    output wire [31:0] RD1,        // Read data 1 
    output wire [31:0] RD2         // Read data 2 
);

    reg [31:0] rf [31:0];
    integer i;


    // writing stage
    always @(posedge clk) begin
        if(!rst_n)begin
            for(i=0;i<32;i=i+1)
                rf[i]<=32'd0;
        end else if(WE3&&(A3!=5'd0)) begin
            rf[A3]<=WD3;
        end
    end

    // asynchronous reads with bypass from WB
    assign RD1=(A1==5'd0)?32'd0:((WE3&&(A3==A1))?WD3:rf[A1]);
                 
    assign RD2=(A2==5'd0)?32'd0:((WE3&&(A3==A2))?WD3:rf[A2]);
                 


endmodule
