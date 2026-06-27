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

);

  wire pc_write, fsm_reg_write, fsm_mem_write, enable_write_back;


  reg [31:0] IR;
  wire ir_write;
  reg [31:0] pc_buf;
  reg [31:0] decode_IR;
  reg [31:0] decode_pc;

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

  reg [3:0] alu_ctrl_buf;
  reg branch_take_branch_buf;
  reg [31:0] branch_IR;
  reg is_jalr_buf;
  reg [31:0] branch_rs1_val;
  reg [31:0] branch_imm_buf;
  reg [31:0] branch_pc;
  reg branch_is_mem_buf;
  reg branch_reg_write_buf;
  reg branch_is_jmp_buf;
  reg branch_is_lui_buf;
  reg branch_is_branch_buf;
  reg [4:0] branch_rd_buf;
  reg two_cycle_rs1_buf;
  reg two_cycle_rs2_buf;
  reg one_cycle_rs1_buf;
  reg one_cycle_rs2_buf;
  reg alu_src_buf;
  wire [31:0] forward;

  wire [31:0] alu_inpA;
  wire [31:0] alu_inpB;
  wire [31:0] regm;

  reg [31:0] REGY;
  wire [31:0] next_pc;
  wire [31:0] alu_out;
  wire [31:0] target_pc;
  wire [31:0] pc;
  wire [31:0] pc_plus4;

  reg mem_is_mem;
  reg mem_reg_write_buf;
  reg [31:0] mem_IR;
  reg [31:0] mem_pc_plus4;
  reg [31:0] mem_target_pc;
  reg mem_is_jmp_buf;
  reg [31:0] mem_imm_buf;
  reg mem_is_lui_buf;
  reg mem_take_branch_buf;
  reg mem_is_branch_buf;
  reg [4:0] mem_rd_buf;


  reg [31:0] REGM_BUF;

  reg [31:0] REGZ;
  wire [31:0] mem_out;
  wire [31:0] write_back;

  reg wb_enable_write_back;
  reg [4:0] wb_rd;
  reg wb_is_mem;
  reg wb_reg_write_buf;

  // HANDLING DEPENDENCIES
  wire one_cycle_rs1;
  wire one_cycle_rs2;
  wire two_cycle_rs1;
  wire two_cycle_rs2;
  wire stall;
  wire flush;  // three_cycle is handled by write_through in the register file


  assign pc_write = !stall;
  assign fsm_reg_write = 1'b1;
  assign fsm_mem_write = 1'b1;
  assign ir_write = !stall;

  // FETCH

  program_counter PC (
      .clk(clk),
      .reset(reset),
      .next_pc(next_pc),
      .pc_write(pc_write),
      .pc(pc)
  );

  always @(posedge clk) begin
    if (reset) begin
      IR <= 32'd0;
      pc_buf <= 32'd0;
    end else if (ir_write) begin
      IR <= instruction;
      pc_buf <= pc;
    end

  end

  // DECODE

  always @(posedge clk) begin
    if (flush || reset) begin
      decode_IR <= 32'd0;
      decode_pc <= 32'd0;

    end else if (!stall) begin
      decode_IR <= IR;
      decode_pc <= pc_buf;
    end

  end

  control_unit CU (
      .instruction(decode_IR),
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


  assign one_cycle_rs1 = branch_reg_write_buf && (branch_rd_buf != 5'd0) && (rs1 == branch_rd_buf);
  assign one_cycle_rs2 = branch_reg_write_buf && (branch_rd_buf != 5'd0) && (rs2 == branch_rd_buf);
  assign two_cycle_rs1 = mem_reg_write_buf && (mem_rd_buf != 5'd0) && (rs1 == mem_rd_buf);
  assign two_cycle_rs2 = mem_reg_write_buf && (mem_rd_buf != 5'd0) && (rs2 == mem_rd_buf);
  assign stall = branch_is_mem_buf && (one_cycle_rs1 || one_cycle_rs2);

  always @(posedge clk) begin
    if (reset) begin
      REGA <= 32'd0;
      REGB <= 32'd0;
      REGM <= 32'd0;
    end

    if (!stall) begin
      REGA <= is_auipc ? decode_pc : rs1_val;
      REGB <= (alu_src) ? imm : rs2_val;
      REGM <= rs2_val;
    end



  end

  // ALU_ops or BRANCH_ops


  always @(posedge clk) begin
    if (stall || flush || reset) begin
      alu_ctrl_buf <= 4'd0;
      branch_IR <= 32'd0;
      is_jalr_buf <= 1'd0;
      branch_rs1_val <= 32'd0;
      branch_imm_buf <= 32'd0;
      branch_pc <= 32'd0;
      branch_is_mem_buf <= 1'd0;
      branch_reg_write_buf <= 1'd0;
      branch_is_jmp_buf <= 1'd0;
      branch_is_lui_buf <= 1'd0;
      branch_rd_buf <= 5'd0;
      branch_is_branch_buf <= 1'd0;
      two_cycle_rs1_buf <= 1'd0;
      two_cycle_rs2_buf <= 1'd0;
      one_cycle_rs1_buf <= 1'd0;
      one_cycle_rs2_buf <= 1'd0;
      alu_src_buf <= 1'd0;

    end else begin
      alu_ctrl_buf <= alu_ctrl;
      branch_IR <= decode_IR;
      is_jalr_buf <= is_jalr;
      branch_rs1_val <= rs1_val;
      branch_imm_buf <= imm;
      branch_pc <= decode_pc;
      branch_is_mem_buf <= is_mem;
      branch_reg_write_buf <= reg_write;
      branch_is_jmp_buf <= is_jmp;
      branch_is_lui_buf <= is_lui;
      branch_rd_buf <= rd;
      branch_is_branch_buf <= is_branch;
      two_cycle_rs1_buf <= two_cycle_rs1;
      two_cycle_rs2_buf <= two_cycle_rs2;
      one_cycle_rs1_buf <= one_cycle_rs1;
      one_cycle_rs2_buf <= one_cycle_rs2;
      alu_src_buf <= alu_src;
    end

  end

  assign forward = mem_is_lui_buf ? mem_imm_buf : mem_is_jmp_buf ? mem_pc_plus4 : REGY;
  assign alu_inpA = one_cycle_rs1_buf ? forward : two_cycle_rs1_buf ? write_back : REGA;
  assign alu_inpB = alu_src_buf ? REGB : one_cycle_rs2_buf ? forward : two_cycle_rs2_buf ? write_back : REGB;
  assign regm = one_cycle_rs2_buf ? forward : two_cycle_rs2_buf ? write_back : REGM;

  alu ALU (
      .alu_ctrl(alu_ctrl_buf),
      .rs1(alu_inpA),
      .rs2(alu_inpB),
      .rd(alu_out),
      .zero(zero)
  );


  branch_unit BU (
      .a(alu_inpA),
      .b(alu_inpB),
      .funct3(branch_IR[14:12]),
      .take_branch(take_branch)
  );

  assign pc_plus4 = branch_pc + 32'd4;
  assign target_pc = is_jalr_buf ? ((alu_inpA + branch_imm_buf) & ~32'd1) : branch_pc + branch_imm_buf; // for byte alignment we are forcing it to be 0 (LSB);
  assign next_pc = ((branch_is_branch_buf & take_branch) || branch_is_jmp_buf) ? target_pc : pc+32'd4;
  assign flush = (branch_is_branch_buf & take_branch) || (branch_is_jmp_buf);

  always @(posedge clk) begin
    if (reset) begin
      REGY <= 32'd0;
      REGM_BUF <= 32'd0;
    end else begin
      REGY <= alu_out;
      REGM_BUF <= regm;
    end
  end


  // MEMORY_ops


  always @(posedge clk) begin
    if (reset) begin
      mem_is_mem <= 1'd0;
      mem_reg_write_buf <= 1'd0;
      mem_IR <= 32'd0;
      mem_pc_plus4 <= 32'd0;
      mem_target_pc <= 32'd0;
      mem_is_jmp_buf <= 1'd0;
      mem_imm_buf <= 32'd0;
      mem_is_lui_buf <= 1'd0;
      mem_take_branch_buf <= 1'd0;
      mem_is_branch_buf <= 1'd0;
      mem_rd_buf <= 5'd0;
    end else begin
      mem_is_mem <= branch_is_mem_buf;
      mem_reg_write_buf <= branch_reg_write_buf;
      mem_IR <= branch_IR;
      mem_pc_plus4 <= pc_plus4;
      mem_target_pc <= target_pc;
      mem_is_jmp_buf <= branch_is_jmp_buf;
      mem_imm_buf <= branch_imm_buf;
      mem_is_lui_buf <= branch_is_lui_buf;
      mem_take_branch_buf <= take_branch;
      mem_is_branch_buf <= branch_is_branch_buf;
      mem_rd_buf <= branch_rd_buf;
    end

  end


  assign mem_write = (mem_is_mem & ~mem_reg_write_buf & fsm_mem_write);

  memory MEM (
      .clk(clk),
      .funct3(mem_IR[14:12]),
      .adr(REGY),
      .w_en(mem_write),
      .wdata(REGM_BUF),
      .rdata(mem_out)
  );

  always @(posedge clk) begin
    if (reset) REGZ <= 32'd0;
    else if (mem_is_jmp_buf) REGZ <= mem_pc_plus4;
    else if (mem_is_lui_buf) REGZ <= mem_imm_buf;
    else REGZ <= REGY;
  end


  assign enable_write_back = mem_reg_write_buf & fsm_reg_write;

  always @(posedge clk) begin
    if (reset) begin
      wb_enable_write_back <= 1'd0;
      wb_rd <= 5'd0;
      wb_is_mem <= 1'd0;
      wb_reg_write_buf <= 1'd0;

    end else begin
      wb_enable_write_back <= enable_write_back;
      wb_rd <= mem_rd_buf;
      wb_is_mem <= mem_is_mem;
      wb_reg_write_buf <= mem_reg_write_buf;
    end

  end

  // WRITEBACK

  assign write_back = (wb_is_mem & wb_reg_write_buf) ? mem_out : REGZ;

  register_file RF (
      .clk(clk),
      .reset(reset),
      .w_en(wb_enable_write_back),  // should be 1 only at the write_back stage
      .wadr(wb_rd),
      .wdata(write_back),
      .radr1(rs1),
      .radr2(rs2),
      .rdata1(rs1_val),
      .rdata2(rs2_val)
  );


  assign current_pc = pc;
  assign result = write_back;

endmodule

