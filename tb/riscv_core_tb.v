`timescale 1ns / 1ps

module riscv_core_tb;
    reg clk;
    reg rst;
    wire [31:0] debug_pc;
    wire [31:0] debug_inst;
    wire [31:0] debug_alu_res;
    wire [31:0] debug_wb_data;

    //Instantiate top level
    riscv_core dut(.clk(clk),
        .rst_n(rst),
        .debug_pc(debug_pc),
        .debug_instr(debug_inst),
        .debug_alu_res(debug_alu_res),
        .debug_wb_data(debug_wb_data));

    //100 mhz clock(10 ns period)
    initial clk=1'b0;
    always #5 clk=~clk;

    initial begin
        //preload test instructions into imem
       #1;
       
       //set 1 
      /*  dut.u_imem.rom[0] = 32'h0050_0093;//addi x1,x0,5
        dut.u_imem.rom[1] = 32'h0030_0113;//addi x2,x0, 3
        dut.u_imem.rom[2] = 32'h0020_81B3;//add x3,x1,x2(tests forwarding)
        dut.u_imem.rom[3] = 32'h0030_2023; //sw x3,0(x0)(dmem[0] = 8)
        dut.u_imem.rom[4] = 32'h0000_2203; //lw x4,0(x0)(x4=8,reads back from ram[0])
        dut.u_imem.rom[5] = 32'h0041_8463;//beq x3,x4,+8(taken also there is load use stall)
        dut.u_imem.rom[6] = 32'h0630_0293;//addi x5,x0,99(should be flushed :x5 = 0)
        dut.u_imem.rom[7] = 32'h0010_0313; // addi x6,x0,1(x6 = 1, branch target)
        dut.u_imem.rom[8] = 32'h0000_0013; // nop
        dut.u_imem.rom[9] = 32'h0000_0013; // nop*/
        
        
        //set 2
        /*dut.u_imem.rom[0]  = 32'h0000_1537; // lui x10,0x1(x10=0x00001000)
        dut.u_imem.rom[1]  = 32'h0000_0597; // auipc x11,0x0(x11=0x0000000)
        dut.u_imem.rom[2]  = 32'h00C0_00EF; // jal x1,+12(jump to rom[5],x1=0x0c)
        dut.u_imem.rom[3]  = 32'h0630_0293; // addi x5,x0,99(FLUSHED by jal:x5=0)
        dut.u_imem.rom[4]  = 32'h04D0_0313; // addi x6,x0,77(FLUSHED by jal:x6=0)
        dut.u_imem.rom[5]  = 32'h0240_0113; // addi x2,x0,0x24(x2=0x24 = 36)
        dut.u_imem.rom[6]  = 32'h0001_01E7; // jalr x3,0(x2)EX->EX fwd x2, jump to 0x24 / rom[9], x3 = 0x1c)
        dut.u_imem.rom[7]  = 32'h0370_0393; // addi x7,x0,55(FLUSHED by jalr:x7=0)
        dut.u_imem.rom[8]  = 32'h0420_0413; // addi x8,x0,66(FLUSHED by jalr:x8=0)
        dut.u_imem.rom[9]  = 32'h0030_2223; // sw x3,4(x0)(ram[1]=0x1c)
        dut.u_imem.rom[10] = 32'h0040_2203; // lw x4,4(x0)(x4 = 0x1c)
        dut.u_imem.rom[11] = 32'h0012_04B3; // add x9,x4,x1(LOAD USE STALL on x4->x9=0x28=40)*/
 
 
        //set 3
      /*  dut.u_imem.rom[0] = 32'h0190_0093; // addi x1,x0,25(x1=25)
        dut.u_imem.rom[1] = 32'h0040_0113; // addi x2,x0,4(x2=4)
        dut.u_imem.rom[2] = 32'h0220_81B3; // mul x3,x1,x2(x3=100/0x64)
        dut.u_imem.rom[3] = 32'h0220_C233; // div x4,x1,x2(x4=6)
        dut.u_imem.rom[4] = 32'h0220_E2B3; // rem x5,x1,x2(x5=1)
        dut.u_imem.rom[5] = 32'h0200_C333; // div x6,x1,x0(div by 0->x6= -1/0xFFFF_FFFF)
        dut.u_imem.rom[6] = 32'h0200_E3B3; //rem x7,x1,x0(rem by 0 -> x7=25/0x19)
        dut.u_imem.rom[7] = 32'h0000_0013; //nop
        dut.u_imem.rom[8] = 32'h0000_0013; //nop */


        // Reset pulse (hold rst low for 2 clock cycles)
        rst = 1'b0;
        #10;
        rst = 1'b1;

        // Run long enough for all instructions to finish
        #1500;
        $finish;
    end
endmodule
