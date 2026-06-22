module memory #(
    parameter DATA_WIDTH = 32,
    parameter NUM_WORDS  = 1024
) (
    input wire clk,
    //input wire reset,     // FPGAs cant do synchronous reset too 
    input wire [31:0] adr,
    input wire [2:0] funct3,
    input wire w_en,
    input wire [DATA_WIDTH-1:0] wdata,

    output reg [DATA_WIDTH-1:0] rdata
);
  reg [DATA_WIDTH-1:0] mem[NUM_WORDS-1:0];
  integer i;

  wire [29:0] word_addr;
  wire [1:0] byte_offset;

  assign {word_addr, byte_offset} = adr;

  reg [31:0] read_word;
  reg [ 1:0] old_byte_offset;
  reg [ 2:0] old_funct3;

  initial begin
    for (i = 0; i < NUM_WORDS; i = i + 1) begin
      mem[i] <= 32'd0;
    end
  end

  always @(posedge clk) begin

    if (w_en) begin
      case (funct3)
        3'b000: begin
          case (byte_offset)
            2'b00: mem[word_addr][7:0] <= wdata[7:0];
            2'b01: mem[word_addr][15:8] <= wdata[7:0];
            2'b10: mem[word_addr][23:16] <= wdata[7:0];
            2'b11: mem[word_addr][31:24] <= wdata[7:0];
          endcase
          //$display("%x,%x", wdata, adr);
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

    read_word <= mem[word_addr];
    old_byte_offset <= byte_offset;  // sync read 
    old_funct3 <= funct3;
  end


  always @(*) begin
    case (old_funct3)
      3'b000: begin
        case (old_byte_offset)
          2'b00: rdata = {{24{read_word[7]}}, read_word[7:0]};
          2'b01: rdata = {{24{read_word[15]}}, read_word[15:8]};
          2'b10: rdata = {{24{read_word[23]}}, read_word[23:16]};
          2'b11: rdata = {{24{read_word[31]}}, read_word[31:24]};
        endcase

      end
      3'b001: begin
        if (old_byte_offset[1])
          rdata = {{16{read_word[31]}}, read_word[31:16]};  // was a mistake in the previous commit
        else rdata = {{16{read_word[15]}}, read_word[15:0]};
      end
      3'b010: begin
        rdata = read_word;
      end
      3'b100: begin
        case (old_byte_offset)
          2'b00: rdata = {{24{1'b0}}, read_word[7:0]};
          2'b01: rdata = {{24{1'b0}}, read_word[15:8]};
          2'b10: rdata = {{24{1'b0}}, read_word[23:16]};
          2'b11: rdata = {{24{1'b0}}, read_word[31:24]};
        endcase
      end
      3'b101: begin
        if (old_byte_offset[1]) rdata = {{16{1'b0}}, read_word[31:16]};
        else rdata = {{16{1'b0}}, read_word[15:0]};

      end
      default: rdata = 32'd0;

    endcase
  end

endmodule
