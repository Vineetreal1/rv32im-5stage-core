`timescale 1ns / 1ps

module riscv_core(
    input  wire clk,
    input  wire rst_n,
    output wire [31:0] debug_pc, // These are the ports we created to check if outputs are correct or not
    output wire [31:0] debug_instr,
    output wire [31:0] debug_alu_res,
    output wire [31:0] debug_wb_data);
    
    //Fetch Stage
    wire [31:0] PCF,PCNextF,PCPlus4F,InstrF;
    wire [31:0] PCTargetE;
    wire PCSrcE;
    wire StallF,StallD,StallE;
    wire FlushD,FlushE,FlushM;

    assign PCPlus4F=PCF+32'd4;
    assign PCNextF=PCSrcE?PCTargetE:PCPlus4F; //PC MUX

    pc_reg pc(.clk(clk),
              .rst_n(rst_n),
              .StallF(StallF),
              .PCNextF(PCNextF),
              .PCF(PCF));
    
    imem u_imem(
        .PCF(PCF),
        .InstrF(InstrF));

    //IF ID Pipline
    reg [31:0] InstrD,PCD,PCPlus4D;

    always @(posedge clk) begin
        if(!rst_n||FlushD) begin
            InstrD<=32'h0000_0013;
            PCD<=32'd0;
            PCPlus4D<=32'd0;  
        end else if (!StallD) begin
            InstrD<=InstrF;
            PCD<=PCF;
            PCPlus4D<=PCPlus4F;    
        end
    end


   //Decode Stage
    wire [6:0] opcodeD=InstrD[6:0];
    wire [4:0] RdD=InstrD[11:7];
    wire [2:0] funct3D=InstrD[14:12];
    wire [4:0] Rs1D=InstrD[19:15];
    wire [4:0] Rs2D=InstrD[24:20];
    wire [6:0] funct7D=InstrD[31:25];

    wire RegWriteD,MemWriteD,JumpD,BranchD,ALUSrcD,IsMulDivD;
    wire [1:0] ResultSrcD;
    wire [3:0] ALUControlD;
    wire [2:0] ImmSrcD;
    
     control_unit cont_unit(
        .opcode(opcodeD),
        .funct3(funct3D),
        .funct7(funct7D),
        .RegWriteD(RegWriteD),
        .ResultSrcD(ResultSrcD),
        .MemWriteD(MemWriteD),
        .JumpD(JumpD),
        .BranchD(BranchD),
        .ALUControlD(ALUControlD),
        .ALUSrcD(ALUSrcD),
        .ImmSrcD(ImmSrcD),
        .IsMulDivD(IsMulDivD));
    
    wire [31:0] RD1D,RD2D,ImmExtD;
    wire [31:0] ResultW;
    wire [4:0] RdW;
    wire RegWriteW;
    
    wire IsLuiD=(opcodeD==7'b0110111);
    wire IsAuipcD=(opcodeD==7'b0010111);
    wire IsJalrD=(opcodeD==7'b1100111);

    reg_file regfile(
        .clk(clk),
        .rst_n(rst_n),
        .WE3(RegWriteW),
        .A1(Rs1D),
        .A2(Rs2D),
        .A3(RdW),
        .WD3(ResultW),
        .RD1(RD1D),
        .RD2(RD2D));
    
    imm_gen immgen(
        .InstrD(InstrD),
        .ImmSrcD(ImmSrcD),
        .ImmExtD(ImmExtD));
    
    // ID EX Pipline
       
    reg RegWriteE,MemWriteE,JumpE,BranchE,ALUSrcE,IsMulDivE;
    reg IsLuiE,IsAuipcE,IsJalrE;
    reg [1:0] ResultSrcE;
    reg [3:0] ALUControlE;
    reg [2:0] funct3E;
    reg [4:0] Rs1E,Rs2E,RdE;
    reg [31:0] RD1E,RD2E,PCE,ImmExtE,PCPlus4E;  
      
    always @(posedge clk) begin
        if(!rst_n||FlushE) begin
            RegWriteE<=1'b0;
            ResultSrcE<=2'b00;
            MemWriteE<=1'b0;
            JumpE<=1'b0;
            BranchE<=1'b0;
            ALUControlE<=4'b0000;
            ALUSrcE<=1'b0;
            IsMulDivE<=1'b0;
            IsLuiE<=1'b0;
            IsAuipcE<=1'b0;
            IsJalrE<=1'b0;
            funct3E<=3'b000;
            Rs1E<=5'd0;
            Rs2E<=5'd0;
            RdE<=5'd0;
            RD1E<=32'd0;
            RD2E<=32'd0;
            PCE<= 32'd0;
            ImmExtE<=32'd0;
            PCPlus4E<=32'd0;
        end else if(!StallE) begin
            RegWriteE<=RegWriteD;
            ResultSrcE<=ResultSrcD;
            MemWriteE<=MemWriteD;
            JumpE<=JumpD;
            BranchE<=BranchD;
            ALUControlE<=ALUControlD;
            ALUSrcE<=ALUSrcD;
            IsMulDivE<=IsMulDivD;
            IsLuiE<=IsLuiD;
            IsAuipcE<=IsAuipcD;
            IsJalrE<=IsJalrD;
            funct3E<=funct3D;
            Rs1E<=Rs1D;
            Rs2E<=Rs2D;
            RdE<=RdD;
            RD1E<=RD1D;
            RD2E<=RD2D;
            PCE<=PCD;
            ImmExtE<=ImmExtD;
            PCPlus4E<=PCPlus4D;
        end
    end


    //Execute Stage
    wire [1:0] ForwardAE,ForwardBE;
    reg [31:0] ALUResultM;
    wire [31:0] FwdAE,FwdBE;
    wire [31:0] SrcAE,SrcBE;
    wire [31:0] WriteDataE;
    wire [31:0] ALUResultRawE,ALUResultE;
    wire ZeroE;
    wire LessE,LessUE;
    
    //Forwarding muxes
    assign FwdAE=(ForwardAE==2'b10)?ALUResultM:(ForwardAE==2'b01)?ResultW:RD1E;
    assign FwdBE=(ForwardBE==2'b10)?ALUResultM:(ForwardBE == 2'b01)?ResultW:RD2E;
    
    //LUI uses 0,AUIPC uses PC,all others use forwarded rs1
    assign SrcAE=IsLuiE?32'd0: IsAuipcE?PCE:FwdAE;
    assign SrcBE=ALUSrcE?ImmExtE:FwdBE;
    assign WriteDataE=FwdBE;
    
    alu alu_unit(
                .SrcAE(SrcAE),
                .SrcBE(SrcBE),
                .ALUControlE(ALUControlE),
                .ALUResultE(ALUResultRawE),
                .ZeroE(ZeroE),
                .LessE(LessE),
                .LessUE(LessUE));
    
    
    //Multiply/Divide Unit
    wire [31:0] MulDivResultE;
    wire muldiv_busy,muldiv_done;

    muldiv_unit muldiv(
        .clk(clk),
        .rst_n(rst_n),
        .start(IsMulDivE),
        .funct3E(funct3E),
        .SrcAE(FwdAE),
        .SrcBE(FwdBE),
        .result(MulDivResultE),
        .busy(muldiv_busy),
        .done(muldiv_done));

    assign ALUResultE=IsMulDivE?MulDivResultE:ALUResultRawE;

    branch_unit branchunit(
        .BranchE(BranchE),
        .JumpE(JumpE),
        .funct3E(funct3E),
        .ZeroE(ZeroE),
        .LessE(LessE),
        .LessUE(LessUE),
        .PCSrcE(PCSrcE));

    assign PCTargetE= IsJalrE?((FwdAE+ImmExtE)&32'hFFFF_FFFE):(PCE+ImmExtE);
    
    //Pipeline EX/MEM 

    reg RegWriteM,MemWriteM;
    reg [1:0] ResultSrcM;
    reg [2:0] funct3M;
    reg [4:0] RdM;
    reg [31:0] WriteDataM,PCPlus4M;

    always @(posedge clk) begin
        if(!rst_n||FlushM) begin
            RegWriteM<=1'b0;
            ResultSrcM<=2'b00;
            MemWriteM<=1'b0;
            funct3M<=3'b000;
            RdM<=5'd0;
            ALUResultM<=32'd0;
            WriteDataM<=32'd0;
            PCPlus4M<=32'd0;
        end else begin
            RegWriteM<=RegWriteE;
            ResultSrcM<=ResultSrcE;
            MemWriteM<=MemWriteE;
            funct3M<=funct3E;
            RdM<=RdE;
            ALUResultM<=ALUResultE;
            WriteDataM<=WriteDataE;
            PCPlus4M<=PCPlus4E;
        end
    end


    //Mem Stage
    
    wire [31:0] ReadDataM;

    dmem u_dmem(
        .clk(clk),
        .MemWriteM(MemWriteM),
        .funct3M(funct3M),
        .ALUResultM(ALUResultM),
        .WriteDataM(WriteDataM),
        .ReadDataM(ReadDataM));
    
    //MEM WB pipline
    
    reg RegWriteW_reg; //seperately used as we have earlier assigned RegWriteW as wire in decode stage
    reg [1:0] ResultSrcW;
    reg [4:0] RdW_reg;
    reg [31:0] ALUResultW,ReadDataW,PCPlus4W;

    assign RegWriteW=RegWriteW_reg;
    assign RdW=RdW_reg;

    always @(posedge clk) begin
        if(!rst_n) begin
            RegWriteW_reg<=1'b0;
            ResultSrcW<=2'b00;
            RdW_reg<=5'd0;
            ALUResultW<=32'd0;
            ReadDataW<=32'd0;
            PCPlus4W<=32'd0;
        end else begin
            RegWriteW_reg<=RegWriteM;
            ResultSrcW<=ResultSrcM;
            RdW_reg<=RdM;
            ALUResultW<=ALUResultM;
            ReadDataW<=ReadDataM;
            PCPlus4W<=PCPlus4M;
        end
    end


    //Write Back stage
    
    assign ResultW=((ResultSrcW==2'b01)?ReadDataW:(ResultSrcW == 2'b10)?PCPlus4W:ALUResultW);

    //Hazard Unit
    
    wire rs1D=(opcodeD!=7'b0110111)&&(opcodeD!=7'b0010111)&&(opcodeD!=7'b1101111); //not LUI,AUIPC,JAL
    wire rs2D=(opcodeD==7'b0110011)||(opcodeD==7'b0100011)||(opcodeD==7'b1100011); //R type,STORE,BRANCH
    wire [4:0] Rs1D_hu=rs1D?Rs1D:5'd0;
    wire [4:0] Rs2D_hu=rs2D?Rs2D:5'd0;


    hazard_unit hazardunit(
        .Rs1D(Rs1D_hu),
        .Rs2D(Rs2D_hu),
        .Rs1E(Rs1E),
        .Rs2E(Rs2E),
        .RdE(RdE),
        .ResultSrcE(ResultSrcE),
        .PCSrcE(PCSrcE),
        .RdM(RdM),
        .RegWriteM(RegWriteM),
        .RdW(RdW),
        .RegWriteW(RegWriteW),
        .ForwardAE(ForwardAE),
        .ForwardBE(ForwardBE),
        .StallF(StallF),
        .StallD(StallD),
        .FlushD(FlushD),
        .FlushE(FlushE),
        .muldiv_busy(muldiv_busy),
        .StallE(StallE),
        .FlushM(FlushM));

    //Debug outputs,used to check simulation
    assign debug_pc=PCF;
    assign debug_instr=InstrF;
    assign debug_alu_res=ALUResultE;
    assign debug_wb_data=ResultW;

endmodule
