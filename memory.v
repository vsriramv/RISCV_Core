module memory #(
    parameter DATA_WIDTH = 32,
    parameter NUM_WORDS  = 1024
) (
    input wire clk,
    input wire reset,
    input wire [31:0] adr,
    input wire [2:0] funct3,
    input wire w_en,
    input wire [DATA_WIDTH-1:0] wdata,

    output reg [DATA_WIDTH-1:0] rdata
);
  reg [DATA_WIDTH-1:0] mem[NUM_WORDS:0];
  integer i;

  wire [29:0] word_addr;
  wire [1:0] byte_offset;

  assign {word_addr, byte_offset} = adr;

  always @(posedge clk) begin
    if (reset) begin
      for (i = 0; i < NUM_WORDS; i = i + 1) begin
        mem[i] <= 32'd0;
      end
    end else begin
      if (w_en) begin
        case (funct3)
          3'b000: begin
            case (byte_offset)
              2'b00: mem[word_addr][7:0] <= wdata[7:0];
              2'b01: mem[word_addr][15:8] <= wdata[7:0];
              2'b10: mem[word_addr][23:16] <= wdata[7:0];
              2'b11: mem[word_addr][31:24] <= wdata[7:0];
            endcase
          end
          3'b001: begin
            case (byte_offset)
              2'b00, 2'b01: mem[word_addr][15:0] <= wdata[15:0];
              2'b10, 2'b11: mem[word_addr][31:16] <= wdata[15:0];
            endcase
          end
          3'b010: mem[word_addr] <= wdata;
        endcase
      end
    end
  end

  always @(*) begin
    case (funct3)
      3'b000: begin
        case (byte_offset)
          2'b00: rdata = {{24{mem[word_addr][7]}}, mem[word_addr][7:0]};
          2'b01: rdata = {{24{mem[word_addr][15]}}, mem[word_addr][15:8]};
          2'b10: rdata = {{24{mem[word_addr][23]}}, mem[word_addr][23:16]};
          2'b11: rdata = {{24{mem[word_addr][31]}}, mem[word_addr][31:24]};
        endcase
      end
      3'b001: begin
        if (byte_offset[1]) rdata = {{16{mem[word_addr][15]}}, mem[word_addr][15:0]};
        else rdata = {{16{mem[word_addr][31]}}, mem[word_addr][31:16]};
      end
      3'b010: begin
        rdata = mem[word_addr];
      end
      3'b011: begin
        case (byte_offset)
          2'b00: rdata = {{24{1'b0}}, mem[word_addr][7:0]};
          2'b01: rdata = {{24{1'b0}}, mem[word_addr][15:8]};
          2'b10: rdata = {{24{1'b0}}, mem[word_addr][23:16]};
          2'b11: rdata = {{24{1'b0}}, mem[word_addr][31:24]};
        endcase
      end
      3'b100: begin
        if (byte_offset[1]) rdata = {{16{1'b0}}, mem[word_addr][15:0]};
        else rdata = {{16{1'b0}}, mem[word_addr][31:16]};
      end
      default: rdata = 32'd0;

    endcase
  end

endmodule
