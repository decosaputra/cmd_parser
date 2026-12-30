// Self-checking testbench Command Parser
// Nama : Deco Zahraan Saputra | NIM : 101032400150 | Kelas : TK4805
`timescale 1ns/1ps

module tb_cmd_parser;
    reg        clk = 0, rst_n = 0, rx_valid = 0, frame_err = 0;
    reg  [7:0] rx_data = 0;
    wire       en, cmd_ok, cmd_err;
    wire [7:0] period;
    wire [8:0] duty;

    integer checks = 0, errors = 0, before = 0, n_ok = 0, n_err = 0;
    integer i, ok0, err0, v, kind;
    reg [7:0] exp_period;  reg [8:0] exp_duty;  reg exp_en;

    cmd_parser dut (.clk(clk), .rst_n(rst_n), .rx_data(rx_data), .rx_valid(rx_valid),
        .frame_err(frame_err), .en(en), .period(period), .duty(duty),
        .cmd_ok(cmd_ok), .cmd_err(cmd_err));

    always #10 clk = ~clk;
    always @(negedge clk) begin
        if (cmd_ok)  n_ok  = n_ok + 1;
        if (cmd_err) n_err = n_err + 1;
    end

    task check(input cond, input [8*40-1:0] name);
        begin
            checks = checks + 1;
            if (cond !== 1'b1) begin
                errors = errors + 1;
                $display("[FAIL] %0s (t=%0t)", name, $time);
            end
        end
    endtask

    task report(input [8*48-1:0] name);
        begin
            $display("[%0s] %0s", (errors == before) ? "PASS" : "FAIL", name);
            before = errors;
        end
    endtask

    task send(input [7:0] c);
        begin
            @(negedge clk); rx_data = c; rx_valid = 1;
            @(negedge clk); rx_valid = 0;
            repeat (2) @(negedge clk);
        end
    endtask

    function [7:0] hex(input [3:0] n);
        hex = (n < 10) ? "0" + n : "A" + (n - 10);
    endfunction

    task mark; begin ok0 = n_ok; err0 = n_err; end endtask

    task expect_state(input integer dok, input integer derr, input [8*40-1:0] name);
        begin
            check(n_ok == ok0 + dok && n_err == err0 + derr, name);
            check(period === exp_period && duty === exp_duty && en === exp_en, name);
        end
    endtask

    initial begin
        $dumpfile("cmd_parser.vcd");
        $dumpvars(0, tb_cmd_parser);
        $display("==============================================");
        $display(" TB Command Parser");
        $display(" Deco Zahraan Saputra - 101032400150 - TK4805");
        $display("==============================================");

        exp_period = 8'hFF; exp_duty = 0; exp_en = 0;
        repeat (4) @(negedge clk);
        check(period === 8'hFF && duty === 0 && en === 0, "nilai saat reset");
        rst_n = 1; @(negedge clk);
        report("Nilai awal setelah reset");

        mark; send("P"); send("6"); send("3"); send(8'h0D);
        exp_period = 8'h63; expect_state(1, 0, "P63");
        mark; send("D"); send("0"); send("3"); send("2"); send(8'h0A);
        exp_duty = 9'h032; expect_state(1, 0, "D032");
        mark; send("E"); send("1"); send(8'h0D);
        exp_en = 1; expect_state(1, 0, "E1");
        report("Perintah P, D, E");

        mark; send("p"); send("a"); send("f"); send(8'h0D); send(8'h0A);
        exp_period = 8'hAF; expect_state(1, 0, "huruf kecil + CRLF");
        report("Huruf kecil dan akhiran CRLF");

        mark; send("D"); send("1"); send("0"); send("0"); send(8'h0D);
        exp_duty = 9'h100; expect_state(1, 0, "D100");
        mark; send("D"); send("1"); send("0"); send("1"); send(8'h0D);
        expect_state(0, 1, "D101 ditolak");
        mark; send("P"); send("0"); send("0"); send(8'h0D);
        exp_period = 0; expect_state(1, 0, "P00");
        mark; send("E"); send("2"); send(8'h0D);
        expect_state(0, 1, "E2 ditolak");
        report("Edge: batas nilai");

        mark; send("X"); send("1"); send("2"); send(8'h0D);
        expect_state(0, 1, "perintah tak dikenal");
        mark; send("P"); send("G"); send("1"); send(8'h0D);
        expect_state(0, 1, "digit bukan hex");
        mark; send("P"); send("1"); send(8'h0D);
        expect_state(0, 1, "argumen kurang");
        mark; send("P"); send("1"); send("2"); send("3"); send(8'h0D);
        expect_state(0, 1, "argumen berlebih");
        mark; send(8'h0D); send(8'h0A);
        expect_state(0, 0, "baris kosong");
        report("Edge: perintah salah ditolak");

        mark; send("P"); send("1");
        expect_state(0, 0, "belum ada terminator");
        @(negedge clk); frame_err = 1; @(negedge clk); frame_err = 0;
        send("2"); send(8'h0D);
        expect_state(0, 1, "frame error membatalkan");
        mark; send("P"); send("1"); send("2"); send(8'h0D);
        exp_period = 8'h12; expect_state(1, 0, "pulih");
        report("Edge: frame error lalu pulih");

        send("D"); send("0");
        rst_n = 0; repeat (2) @(negedge clk); rst_n = 1;
        exp_period = 8'hFF; exp_duty = 0; exp_en = 0;
        mark; send("E"); send("1"); send(8'h0D);
        exp_en = 1; expect_state(1, 0, "setelah reset");
        report("Reset di tengah perintah");

        for (i = 0; i < 300; i = i + 1) begin
            kind = {$random} % 3;
            v    = {$random} % 512;
            mark;
            if (kind == 0) begin
                send("P"); send(hex(v[7:4])); send(hex(v[3:0])); send(8'h0D);
                exp_period = v[7:0]; expect_state(1, 0, "acak P");
            end else if (kind == 1) begin
                send("D"); send(hex({3'b0, v[8]})); send(hex(v[7:4])); send(hex(v[3:0])); send(8'h0A);
                if (v <= 256) begin exp_duty = v[8:0]; expect_state(1, 0, "acak D"); end
                else expect_state(0, 1, "acak D di luar batas");
            end else begin
                send("E"); send(v[0] ? "1" : "0"); send(8'h0D);
                exp_en = v[0]; expect_state(1, 0, "acak E");
            end
        end
        report("300 perintah acak");

        $display("----------------------------------------------");
        $display(" Total pengecekan: %0d, gagal: %0d", checks, errors);
        if (errors == 0) $display(" HASIL AKHIR: ALL TESTS PASS");
        else             $display(" HASIL AKHIR: FAIL");
        $display(" Deco Zahraan Saputra - 101032400150");
        $display("----------------------------------------------");
        $finish;
    end
endmodule
