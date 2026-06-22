`define DATA_WIDTH 32


module alu (
    input [3:0] alu_ctrl,
    input wire [`DATA_WIDTH-1:0] rs1,
    input wire [`DATA_WIDTH-1:0] rs2,
    output reg [`DATA_WIDTH-1:0] rd,
    output wire zero
);

  localparam ADD = 4'b0000;
  localparam SUB = 4'b0001;
  localparam SLL = 4'b0010;
  localparam SLT = 4'b0011;
  localparam SLTU = 4'b0100;
  localparam XOR = 4'b0101;
  localparam SRL = 4'b0110;
  localparam SRA = 4'b0111;
  localparam OR = 4'b1000;
  localparam AND = 4'b1001;

  always @(*) begin
    case (alu_ctrl)
      ADD: rd = rs1 + rs2;
      SUB: rd = rs1 - rs2;
      OR: rd = rs1 | rs2;
      AND: rd = rs1 & rs2;
      XOR: rd = rs1 ^ rs2;
      SLL: rd = rs1 << rs2[4:0];
      SRL: rd = $signed(rs1) >> rs2[4:0];
      SRA: rd = $signed(rs1) >>> rs2[4:0];
      SLT: rd = $signed(rs1) < $signed(rs2) ? `DATA_WIDTH'd1 : `DATA_WIDTH'd0;
      SLTU: rd = rs1 < rs2 ? `DATA_WIDTH'd1 : `DATA_WIDTH'd0;
      default: rd = `DATA_WIDTH'd0;
    endcase
  end

  assign zero = (rd == `DATA_WIDTH'd0);
endmodule




