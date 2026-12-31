`timescale 1ns / 1ps

module pc_reg(
    input wire clk,
    input wire rst_n,     // active-low reset
    input wire StallF,    
    input wire [31:0] PCNextF,   
    output reg [31:0] PCF        
);

    always @(posedge clk) begin
        if(!rst_n)
            PCF<=32'h0000_0000;
        else if(!StallF)
            PCF<=PCNextF;
    end

endmodule
