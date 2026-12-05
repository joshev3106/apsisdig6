`timescale 1ns/1ps
module array_mult #(parameter N = 12) (
  input  signed [N-1:0]   a, b,
  output        [2*N-1:0] p
);
  localparam W = 2*N;
  reg [W-1:0] acc, row;
  integer i, j;
  always_comb begin
    acc = {W{1'b0}};
    acc[N]   = 1'b1;                  // koreksi Baugh-Wooley: 2^N + 2^(2N-1)
    acc[W-1] = 1'b1;
    for (i = 0; i < N; i = i + 1) begin
      row = {W{1'b0}};
      for (j = 0; j < N; j = j + 1) begin
        if ((i == N-1) ^ (j == N-1)) row[i+j] = ~(a[j] & b[i]);
        else                          row[i+j] =  (a[j] & b[i]);
      end
      acc = acc + row;
    end
  end
  assign p = acc;
endmodule
