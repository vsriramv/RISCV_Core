module program_counter (
    input wire clk,
    input wire reset,
    input wire [31:0] next_pc,
    input wire pc_write,
    output reg [31:0] pc
);

  always @(posedge clk) begin
    if (reset) pc <= 32'h00000000;
    else if (pc_write) pc <= next_pc;
  end

endmodule

module branch_unit (
    input wire [31:0] a,
    input wire [31:0] b,
    input wire [2:0] funct3,
    output reg take_branch
);

  always @(*) begin
    case (funct3)
      3'b000:  take_branch = (a == b);
      3'b001:  take_branch = (a != b);
      3'b100:  take_branch = ($signed(a) < $signed(b));
      3'b101:  take_branch = ($signed(a) >= $signed(b));
      3'b110:  take_branch = (a < b);
      3'b111:  take_branch = (a >= b);
      default: take_branch = 1'b0;
    endcase
  end

endmodule



