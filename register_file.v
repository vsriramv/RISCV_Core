module register_file #(
    parameter WIDTH = 32,
    parameter ADDR_WIDTH = 5
) (
    input wire clk,
    input wire reset,

    input wire w_en,
    input wire [ADDR_WIDTH-1:0] wadr,
    input wire [WIDTH-1:0] wdata,

    input wire [ADDR_WIDTH-1:0] radr1,
    input wire [ADDR_WIDTH-1:0] radr2,

    output wire [WIDTH-1:0] rdata1,
    output wire [WIDTH-1:0] rdata2
);

  localparam NUM_REGS = 1 << ADDR_WIDTH;

  reg [WIDTH-1:0] registers[NUM_REGS-1:0];
  reg [WIDTH-1:0] reg0 = {WIDTH{1'b0}};
  integer i;

  always @(posedge clk) begin
    if (reset) begin
      for (i = 0; i < NUM_REGS; i = i + 1) begin
        registers[i] <= reg0;
      end
    end else begin
      if (w_en && wadr) begin
        registers[wadr] <= wdata;
      end
    end
  end

  assign rdata1 = (radr1=={ADDR_WIDTH{1'b0}}) ? reg0 : (w_en && wadr==radr1) ? wdata : registers[radr1];
  assign rdata2 = (radr2=={ADDR_WIDTH{1'b0}}) ? reg0 : (w_en && wadr==radr2) ? wdata : registers[radr2];

  // for single cycle cpu combinational loop happens 
  //assign rdata1 = (radr1 == {ADDR_WIDTH{1'b0}}) ? reg0 : registers[radr1];
  //assign rdata2 = (radr2 == {ADDR_WIDTH{1'b0}}) ? reg0 : registers[radr2];

  // zero should be checked first
endmodule
