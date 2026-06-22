module control_unit (
    input wire [31:0] instruction,
    output reg [3:0] alu_ctrl,
    output reg alu_src,
    output wire [4:0] rs1,
    output wire [4:0] rs2,
    output wire [4:0] rd,
    output reg [31:0] imm,
    output reg reg_write,
    output reg is_jmp,
    output reg is_jalr,
    output reg is_branch,
    output reg is_mem,
    output reg is_lui,
    output reg is_auipc
);

  wire [2:0] funct3;
  wire [6:0] funct7;
  wire [6:0] opcode;

  localparam OP_RR_TYPE = 7'b0110011;
  localparam OP_RI_TYPE = 7'b0010011;
  localparam OP_JAL = 7'b1101111;
  localparam OP_JALR = 7'b1100111;
  localparam OP_B_TYPE = 7'b1100011;
  localparam OP_LOAD = 7'b0000011;
  localparam OP_STR = 7'b0100011;
  localparam OP_LUI = 7'b0110111;
  localparam OP_AUIPC = 7'b0010111;

  assign rs1 = instruction[19:15];
  assign rs2 = instruction[24:20];
  assign rd = instruction[11:7];
  assign opcode = instruction[6:0];
  assign funct3 = instruction[14:12];
  assign funct7 = instruction[31:25];

  always @(*) begin
    alu_ctrl = 4'b1111;
    alu_src = 1'b0;
    reg_write = 1'b0;
    is_jalr = 1'b0;
    is_jmp = 1'b0;
    imm = 32'h00000000;
    is_branch = 1'b0;
    is_mem = 1'b0;
    is_lui = 1'b0;
    is_auipc = 1'b0;
    case (opcode)
      OP_RR_TYPE: begin
        alu_src   = 1'b0;
        reg_write = 1'b1;
        case (funct3)
          3'b000: alu_ctrl = (funct7 == 7'b0000000) ? 4'b0000 : 4'b0001;
          3'b001: alu_ctrl = 4'b0010;
          3'b010: alu_ctrl = 4'b0011;
          3'b011: alu_ctrl = 4'b0100;
          3'b100: alu_ctrl = 4'b0101;
          3'b101: alu_ctrl = (funct7 == 7'b0000000) ? 4'b0110 : 4'b0111;
          3'b110: alu_ctrl = 4'b1000;
          3'b111: alu_ctrl = 4'b1001;
        endcase
      end
      OP_RI_TYPE: begin
        alu_src = 1'b1;
        reg_write = 1'b1;
        imm = {{20{instruction[31]}}, instruction[31:20]};
        case (funct3)
          3'b000: alu_ctrl = 4'b0000;
          3'b001: alu_ctrl = 4'b0010;
          3'b010: alu_ctrl = 4'b0011;
          3'b011: alu_ctrl = 4'b0100;
          3'b100: alu_ctrl = 4'b0101;
          3'b101: alu_ctrl = (funct7 == 7'b0000000) ? 4'b0110 : 4'b0111;
          3'b110: alu_ctrl = 4'b1000;
          3'b111: alu_ctrl = 4'b1001;
        endcase
      end
      OP_JAL: begin
        imm = {
          {12{instruction[31]}}, instruction[19:12], instruction[20], instruction[30:21], 1'b0
        };  // it is always in multiples of two bytes
        reg_write = 1'b1;
        is_jmp = 1'b1;
      end
      OP_JALR: begin
        imm = {{20{instruction[31]}}, instruction[31:20]};
        reg_write = 1'b1;
        is_jmp = 1'b1;
        is_jalr = 1'b1;
      end
      OP_B_TYPE: begin
        imm = {{20{instruction[31]}}, instruction[7], instruction[30:25], instruction[11:8], 1'b0};
        is_branch = 1'b1;
      end
      OP_LOAD: begin
        imm = {{20{instruction[31]}}, instruction[31:20]};
        reg_write = 1'b1;
        is_mem = 1'b1;
        alu_ctrl = 4'b0000;
        alu_src = 1'b1;
      end
      OP_STR: begin
        imm = {{20{instruction[31]}}, instruction[31:25], instruction[11:7]};
        is_mem = 1'b1;
        alu_ctrl = 4'b0000;
        alu_src = 1'b1;
      end
      OP_LUI: begin
        reg_write = 1'b1;
        imm = {instruction[31:12], {12{1'b0}}};
        is_lui = 1'b1;
      end
      OP_AUIPC: begin
        reg_write = 1'b1;
        imm = {instruction[31:12], {12{1'b0}}};
        alu_ctrl = 4'b0000;
        is_auipc = 1'b1;
      end
      default: alu_ctrl = 4'b1111;
    endcase
  end

endmodule

module fsm (
    input wire clk,
    input reset,
    output reg ir_write,
    output reg pc_write,
    output reg mem_write,
    output reg reg_write
);

  localparam BOOT = 3'd5;
  localparam FETCH = 3'd0;
  localparam DECODE = 3'd1;
  localparam EXECUTE = 3'd2;
  localparam MEMORY = 3'd3;
  localparam WRITEBACK = 3'd4;

  reg [2:0] state, next_state;

  always @(*) begin
    pc_write  = 1'b0;
    mem_write = 1'b0;
    ir_write  = 1'b0;
    reg_write = 1'b0;
    case (state)
      BOOT: next_state = FETCH;
      FETCH: begin
        next_state = DECODE;
        //pc_write   = 1'b1;
        ir_write   = 1'b1;
      end
      DECODE: next_state = EXECUTE;
      EXECUTE: next_state = MEMORY;
      MEMORY: begin
        next_state = WRITEBACK;
        mem_write  = 1'b1;
      end
      WRITEBACK: begin
        next_state = FETCH;
        reg_write  = 1'b1;
        pc_write   = 1'b1;
      end
    endcase
  end

  always @(posedge clk) begin
    if (reset) begin
      state <= BOOT;
      pc_write  = 1'b0;
      mem_write = 1'b0;
      ir_write  = 1'b0;
      reg_write = 1'b0;
    end else begin
      state <= next_state;
    end
  end

endmodule







