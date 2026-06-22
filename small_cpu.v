`include "alu.v"
`include "control_unit.v"
`include "register_file.v"
`include "pc_and_branch.v"
`include "memory.v"

module risc_core (
    input wire [31:0] instruction,
    input wire clk,
    input wire reset,
    output wire [31:0] result,
    output wire [31:0] current_pc
    //output wire zero 
);

  wire pc_write, fsm_reg_write, fsm_mem_write, enable_write_back;


  reg [31:0] IR;
  wire ir_write;

  reg [31:0] REGA, REGB, REGM;
  wire [4:0] rs1, rs2, rd;
  wire [3:0] alu_ctrl;
  wire reg_write, alu_src;
  wire zero;
  wire is_jmp, is_jalr;
  wire is_branch, take_branch;
  wire is_mem, mem_write;
  wire is_lui, is_auipc;
  wire [31:0] imm;
  wire [31:0] rs1_val, rs2_val;

  reg  [31:0] REGY;
  reg  [31:0] next_pc;
  wire [31:0] alu_out;
  wire [31:0] target_pc;
  wire [31:0] pc;
  wire [31:0] pc_plus4;

  reg  [31:0] REGZ;
  wire [31:0] mem_out;
  wire [31:0] write_back;

  // FSM 
  fsm CTRL_FSM (
      .clk(clk),
      .reset(reset),
      .pc_write(pc_write),
      .reg_write(fsm_reg_write),
      .mem_write(fsm_mem_write),
      .ir_write(ir_write)
  );

  // FETCH
  program_counter PC (
      .clk(clk),
      .reset(reset),
      .next_pc(next_pc),
      .pc_write(pc_write),
      .pc(pc)
  );

  always @(posedge clk) begin
    if (ir_write) IR <= instruction;
    //$display("%d,%b", target_pc, is_jmp);
  end

  // DECODE
  control_unit CU (
      .instruction(IR),
      .rs1(rs1),
      .rs2(rs2),
      .rd(rd),
      .alu_ctrl(alu_ctrl),
      .alu_src(alu_src),
      .imm(imm),
      .is_jmp(is_jmp),
      .is_branch(is_branch),
      .is_jalr(is_jalr),
      .reg_write(reg_write),
      .is_mem(is_mem),
      .is_lui(is_lui),
      .is_auipc(is_auipc)
  );

  always @(posedge clk) begin
    REGA <= is_auipc ? pc : rs1_val;
    REGB <= (alu_src) ? imm : rs2_val;
    REGM <= rs2_val;
    //$display("%d", rs2_val);
  end

  // ALU_ops or BRANCH_ops

  alu ALU (
      .alu_ctrl(alu_ctrl),
      .rs1(REGA),
      .rs2(REGB),
      .rd(alu_out),
      .zero(zero)
  );

  branch_unit BU (
      .a(REGA),
      .b(REGB),
      .funct3(IR[14:12]),
      .take_branch(take_branch)
  );

  assign pc_plus4 = pc + 32'h00000004;
  assign target_pc = is_jalr ? ((rs1_val+imm) & ~32'd1) : pc+imm; // for byte alignment we are forcing it to be 0 (LSB)


  always @(posedge clk) begin
    REGY <= alu_out;
  end


  // MEMORY_ops 

  assign mem_write = (is_mem & ~reg_write & fsm_mem_write);

  memory MEM (
      .clk(clk),
      .funct3(IR[14:12]),
      .adr(REGY),
      .w_en(mem_write),
      .wdata(REGM),
      .rdata(mem_out)
  );


  always @(posedge clk) begin
    if (is_jmp) REGZ <= pc_plus4;
    else if (is_lui) REGZ <= imm;
    else REGZ <= alu_out;
    next_pc <= ((is_branch & take_branch) || is_jmp) ? target_pc : pc_plus4;
  end

  assign write_back = (is_mem & reg_write) ? mem_out : REGZ;
  assign enable_write_back = reg_write & fsm_reg_write;

  // WRITEBACK 
  register_file RF (
      .clk(clk),
      .reset(reset),
      .w_en(enable_write_back),  // should be 1 only at the write_back stage
      .wadr(rd),
      .wdata(write_back),
      .radr1(rs1),
      .radr2(rs2),
      .rdata1(rs1_val),
      .rdata2(rs2_val)
  );

  //assign zero   = zero;  // let it be there for now
  assign current_pc = pc;
  assign result = write_back;

endmodule

