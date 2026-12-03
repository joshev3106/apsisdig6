`timescale 1ns/1ps

// ===== Monitor FSM: coverage transisi + cek transisi legal + cek reset =====
module fsm_mon #(parameter NAME = "dut") (
  input clk, rst, input [1:0] state
);
  reg [1:0] prev;
  reg       prev_ok = 1'b0;
  integer   cov [0:3][0:3];       // cov[dari][ke], tanpa reset
  integer   rst_from [0:3];       // reset dari state mana
  integer   errors = 0;
  integer   x, y;
  initial begin
    for (x = 0; x < 4; x = x + 1) begin
      rst_from[x] = 0;
      for (y = 0; y < 4; y = y + 1) cov[x][y] = 0;
    end
  end

  always @(posedge clk) begin
    #1;                            // sampel setelah register stabil
    if (prev_ok) begin
      if (rst) begin
        rst_from[prev] = rst_from[prev] + 1;
        if (state !== 2'd0) begin errors = errors + 1; $display("[%0s] reset tidak membawa ke IDLE", NAME); end
      end else begin
        cov[prev][state] = cov[prev][state] + 1;
        if (!((prev==0 && (state==0 || state==1)) ||
              (prev==1 && state==2) || (prev==2 && state==3) || (prev==3 && state==0))) begin
          errors = errors + 1; $display("[%0s] transisi ilegal %0d -> %0d", NAME, prev, state);
        end
      end
    end
    if (^state !== 1'bx) begin prev = state; prev_ok = 1'b1; end
  end

  task report;
    integer covered;
    begin
      covered = 0;
      if (cov[0][0]>0) covered=covered+1;  if (cov[0][1]>0) covered=covered+1;
      if (cov[1][2]>0) covered=covered+1;  if (cov[2][3]>0) covered=covered+1;
      if (cov[3][0]>0) covered=covered+1;
      $display("[%0s] coverage transisi: %0d/5 (IDLE->IDLE, IDLE->LOAD, LOAD->COMPUTE, COMPUTE->DONE, DONE->IDLE)", NAME, covered);
      $display("[%0s]   hit: I>I=%0d I>L=%0d L>C=%0d C>D=%0d D>I=%0d", NAME, cov[0][0], cov[0][1], cov[1][2], cov[2][3], cov[3][0]);
      $display("[%0s]   reset dari state: IDLE=%0d LOAD=%0d COMPUTE=%0d DONE=%0d", NAME, rst_from[0], rst_from[1], rst_from[2], rst_from[3]);
      $display("[%0s]   error monitor: %0d", NAME, errors);
    end
  endtask
endmodule

module tb;
  parameter N = 12;                     // lebar bit (genap untuk Booth)
  parameter NRAND = 20000;              // jumlah vektor acak (N > 8)
  localparam W = 2*N;

  reg clk = 0, rst = 1, start = 0;
  reg signed [N-1:0] a, b;
  wire done_a, done_b;
  wire signed [W-1:0] p_a, p_b;

  mult_array  #(.N(N)) dut_a (.clk(clk), .rst(rst), .start(start), .a(a), .b(b), .done(done_a), .p(p_a));
  mult_booth4 #(.N(N)) dut_b (.clk(clk), .rst(rst), .start(start), .a(a), .b(b), .done(done_b), .p(p_b));

  wire [1:0] st_a = dut_a.u.state;
  wire [1:0] st_b = dut_b.u.state;
  fsm_mon #(.NAME("ARRAY"))  mon_a (.clk(clk), .rst(rst), .state(st_a));
  fsm_mon #(.NAME("BOOTH4")) mon_b (.clk(clk), .rst(rst), .state(st_b));

  always #5 clk = ~clk;

  localparam signed [N-1:0] MAXP = {1'b0, {(N-1){1'b1}}};
  localparam signed [N-1:0] MINN = {1'b1, {(N-1){1'b0}}};
  localparam signed [N-1:0] ONEM = {N{1'b1}};

  integer i, j, cnt, total = 0, err_a = 0, err_b = 0, err_pulse = 0, err_rst = 0;
  integer lat = -1, err_lat = 0;
  reg signed [W-1:0] expected;
  reg signed [N-1:0] rx, ry;

  task run_one(input signed [N-1:0] x, input signed [N-1:0] y);
    begin
      a = x; b = y;
      @(negedge clk); start = 1;
      @(negedge clk); start = 0;
      cnt = 0;
      while (!(done_a && done_b) && cnt < 50) begin
        @(negedge clk); cnt = cnt + 1;
      end
      expected = x * y;                 // referensi perilaku (tidak disintesis)
      total = total + 1;
      if (cnt >= 50) begin
        $display("TIMEOUT a=%0d b=%0d", x, y);
        err_a = err_a + 1; err_b = err_b + 1;
      end else begin
        if (lat < 0) lat = cnt + 1;
        else if (cnt + 1 != lat) err_lat = err_lat + 1;
        if (p_a !== expected) begin err_a = err_a + 1; $display("ARRAY  FAIL %0d*%0d got %0d exp %0d", x, y, p_a, expected); end
        if (p_b !== expected) begin err_b = err_b + 1; $display("BOOTH4 FAIL %0d*%0d got %0d exp %0d", x, y, p_b, expected); end
      end
      @(negedge clk);                   // done harus hanya satu siklus
      if (done_a !== 1'b0 || done_b !== 1'b0) err_pulse = err_pulse + 1;
      @(negedge clk);
    end
  endtask

  // Reset di tengah operasi: d = jumlah siklus setelah start sebelum reset
  task reset_test(input integer d);
    begin
      a = 3; b = -5;
      @(negedge clk); start = 1;
      @(negedge clk); start = 0;
      repeat (d) @(negedge clk);
      rst = 1;
      @(negedge clk);                   // satu tepi clock berlalu saat rst=1
      if (st_a !== 2'd0 || st_b !== 2'd0 || done_a !== 1'b0 || done_b !== 1'b0 ||
          p_a !== {W{1'b0}} || p_b !== {W{1'b0}}) begin
        err_rst = err_rst + 1; $display("RESET FAIL d=%0d", d);
      end
      rst = 0;
      repeat (2) @(negedge clk);
      run_one(7, 6);                    // operasi sesudah reset harus tetap benar
    end
  endtask

  initial begin
    $dumpfile("dump.vcd");
    $dumpvars(0, tb);
    repeat (3) @(negedge clk); rst = 0;

    // Corner case
    run_one(0, 0);      run_one(MAXP, MAXP);  run_one(MINN, MAXP);
    run_one(MINN, MINN); run_one(ONEM, ONEM); run_one(-5, 7);
    run_one(3, 4);

    // Reset di tiap titik FSM (d=0: LOAD, 1: COMPUTE, 2: DONE, 3: sudah kembali IDLE)
    for (i = 0; i < 4; i = i + 1) reset_test(i);

    $dumpoff;
    if (N <= 8) begin
      for (i = -(1<<(N-1)); i < (1<<(N-1)); i = i + 1)
        for (j = -(1<<(N-1)); j < (1<<(N-1)); j = j + 1) begin
          rx = i; ry = j; run_one(rx, ry);
        end
    end else begin
      for (i = 0; i < NRAND; i = i + 1) begin
        rx = $random; ry = $random; run_one(rx, ry);
      end
    end

    $display("---------------- RINGKASAN (N=%0d) ----------------", N);
    $display("Total=%0d  ARRAY errors=%0d  BOOTH4 errors=%0d", total, err_a, err_b);
    $display("Latensi start->done = %0d siklus (konsisten: %0s)", lat, (err_lat == 0) ? "ya" : "TIDAK");
    $display("Done satu siklus: %0s | Reset test: %0s", (err_pulse == 0) ? "OK" : "GAGAL", (err_rst == 0) ? "OK" : "GAGAL");
    mon_a.report;
    mon_b.report;
    if (err_a == 0 && err_b == 0 && err_lat == 0 && err_pulse == 0 && err_rst == 0 &&
        mon_a.errors == 0 && mon_b.errors == 0) $display("PASS"); else $display("FAIL");
    $finish;
  end
endmodule
