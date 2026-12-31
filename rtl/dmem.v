`timescale 1ns / 1ps

module dmem #(
    parameter DEPTH=256,
    parameter ADDR_BITS=8
)(
    input  wire clk,
    input  wire MemWriteM,
    input  wire [2:0] funct3M,
    input  wire [31:0] ALUResultM,
    input  wire [31:0] WriteDataM,
    output reg [31:0] ReadDataM
);
    
    localparam SB=3'b000;  // name all the functions
    localparam SH=3'b001;
    localparam SW=3'b010;
    
    
    reg [31:0] ram[0:DEPTH-1]; // initailise ram
    wire [ADDR_BITS-1:0] Addr; // address of the ram row
    wire [1:0] Byteoff; // identify byte
    
    reg [31:0] Data; //read data
    reg [7:0] SelByte; //selected byte
    reg [15:0] SelHalf; //selected half word
    integer i;
    
    assign Addr=ALUResultM[ADDR_BITS+1:2];
    assign Byteoff=ALUResultM[1:0];
    
    initial begin                   //initialise to 0
        for(i=0;i<DEPTH;i=i+1)
            ram[i]=32'd0;
    end
    
    always @(posedge clk) begin //Writing in ram
        if(MemWriteM) begin
            case(funct3M)
                SB: begin
                  case(Byteoff)
                    2'b00 : ram[Addr][7:0]<=WriteDataM[7:0];
                    2'b01 : ram[Addr][15:8]<=WriteDataM[7:0];
                    2'b10 : ram[Addr][23:16]<=WriteDataM[7:0];
                    2'b11 : ram[Addr][31:24]<=WriteDataM[7:0];
                   endcase
               end
               
               SH: begin
                if(Byteoff[1]==1'b0) ram[Addr][15:0]<=WriteDataM[15:0];
                else ram[Addr][31:16]<=WriteDataM[15:0];
               end 
               
               SW: begin
                 ram[Addr]<=WriteDataM;
               end  
               
               default: ;
             endcase
        end
      end       
                             
     always @(*) begin     // reading from ram
        Data=ram[Addr];
        
        case(Byteoff)
            2'b00: SelByte=Data[7:0];
            2'b01: SelByte=Data[15:8];
            2'b10: SelByte=Data[23:16];
            2'b11: SelByte=Data[31:24];
        endcase
        
       SelHalf=(Byteoff[1]==1'b0)?Data[15:0]:Data[31:16];    
       
       case (funct3M)
            3'b000: ReadDataM={{24{SelByte[7]}},SelByte}; // LB
            3'b001: ReadDataM={{16{SelHalf[15]}},SelHalf}; // LH
            3'b010:  ReadDataM=Data;  // LW
            3'b100:  ReadDataM={24'd0,SelByte}; // LBU
            3'b101:  ReadDataM={{16'd0},SelHalf};//LHU
            default: ReadDataM=32'd0;
        endcase
    end    
     

endmodule
