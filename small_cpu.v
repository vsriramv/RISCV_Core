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

  wire [4:0] rs1, rs2, rd;

  wire [3:0] alu_ctrl;
  wire [31:0] rs1_val, rs2_val, alu_out;
  wire reg_write, alu_src;
  wire zero;
  wire [31:0] operand_1;
  wire [31:0] operand_2;
  wire [31:0] imm;
  wire is_jmp, is_jalr;
  wire [31:0] target_pc;
  wire is_branch, take_branch;
  wire is_mem, mem_write;
  wire [31:0] mem_out;
  reg  [31:0] write_back;
  wire [31:0] next_pc;
  wire [31:0] pc;
  wire [31:0] pc_plus4;
  wire is_lui, is_auipc;

  assign operand_1 = is_auipc ? pc : rs1_val;
  assign operand_2 = (alu_src) ? imm : rs2_val;
  assign pc_plus4 = pc + 32'h00000004;
  assign target_pc = is_jalr ? ((rs1_val+imm) & ~32'd1) : pc+imm; // for byte alignment we are forcing it to be 0 (LSB)
  //assign write_back = is_jmp ? pc_plus4 : alu_out;
  assign next_pc = ((is_branch & take_branch) || is_jmp) ? target_pc : pc_plus4;
  assign mem_write = (is_mem & ~reg_write);


  always @(*) begin
    if (is_jmp) write_back = pc_plus4;
    else if (is_mem & reg_write) write_back = mem_out;
    else if (is_lui) write_back = imm;
    else write_back = alu_out;
  end

  assign current_pc = pc;

  memory MEM (
      .clk(clk),
      .funct3(instruction[14:12]),
      .reset(reset),
      .adr(alu_out),
      .w_en(mem_write),
      .wdata(rs2_val),
      .rdata(mem_out)
  );

  control_unit CU (
      .instruction(instruction),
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

  register_file RF (
      .clk(clk),
      .reset(reset),
      .w_en(reg_write),
      .wadr(rd),
      .wdata(write_back),
      .radr1(rs1),
      .radr2(rs2),
      .rdata1(rs1_val),
      .rdata2(rs2_val)
  );

  program_counter PC (
      .clk(clk),
      .reset(reset),
      .next_pc(next_pc),
      .pc(pc)
  );

  branch_unit BU (
      .a(rs1_val),
      .b(rs2_val),
      .funct3(instruction[14:12]),
      .take_branch(take_branch)
  );


  alu ALU (
      .alu_ctrl(alu_ctrl),
      .rs1(rs1_val),
      .rs2(operand_2),
      .rd(alu_out),
      .zero(zero)
  );

  //assign zero   = zero;  // let it be there for now
  assign result = write_back;

endmodule

