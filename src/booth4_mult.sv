`timescale 1ns/1ps
module booth4_mult #(parameter N = 12) (
  input  signed [N-1:0]   a, b,
  output        [2*N-1:0] p
);
  localparam W = 2*N;
  localparam G = N/2;                 // jumlah partial product
  wire [N:0] b_ext = {b, 1'b0};
  reg [W-1:0] acc, pp, a1, a2;
  integer k;
  always_comb begin
    a1  = {{N{a[N-1]}}, a};
    a2  = a1 << 1;
    acc = {W{1'b0}};
    for (k = 0; k < G; k = k + 1) begin
      case ({b_ext[2*k+2], b_ext[2*k+1], b_ext[2*k]})
        3'b000, 3'b111: pp = {W{1'b0}};
        3'b001, 3'b010: pp = a1;
        3'b011:         pp = a2;
        3'b100:         pp = -a2;
        3'b101, 3'b110: pp = -a1;
        default:        pp = {W{1'b0}};
      endcase
      acc = acc + (pp << (2*k));
    end
  end
  assign p = acc;
endmodule
