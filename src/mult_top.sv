`timescale 1ns/1ps
module mult_top #(parameter N = 12, parameter ARCH = 0) (   // ARCH 0=array, 1=booth4
  input                   clk, rst, start,
  input  signed [N-1:0]   a, b,
  output                  done,
  output signed [2*N-1:0] p
);
  typedef enum logic [1:0] {IDLE = 2'd0, LOAD = 2'd1, COMPUTE = 2'd2, DONE = 2'd3} state_t;

  state_t state, next;
  logic signed [N-1:0]   a_r, b_r;
  logic signed [2*N-1:0] p_r;
  wire  [2*N-1:0]        prod;

  generate
    if (ARCH == 0) begin : g_arr
      array_mult  #(.N(N)) u_mult (.a(a_r), .b(b_r), .p(prod));
    end else begin : g_booth
      booth4_mult #(.N(N)) u_mult (.a(a_r), .b(b_r), .p(prod));
    end
  endgenerate

  always_ff @(posedge clk)
    if (rst) state <= IDLE; else state <= next;

  always_comb begin
    next = state;
    case (state)
      IDLE:    if (start) next = LOAD;
      LOAD:    next = COMPUTE;
      COMPUTE: next = DONE;
      DONE:    next = IDLE;
      default: next = IDLE;
    endcase
  end

  always_ff @(posedge clk) begin
    if (rst) begin
      a_r <= '0; b_r <= '0; p_r <= '0;
    end else begin
      if (state == LOAD)    begin a_r <= a; b_r <= b; end
      if (state == COMPUTE) p_r <= prod;
    end
  end

  assign done = (state == DONE);
  assign p    = p_r;
endmodule
