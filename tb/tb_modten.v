`timescale 1ns / 1ps

module tb_modten;

    localparam CLK_PERIOD   = 10; // 10 ns period (100 MHz)
    localparam SAMPLE_DELAY = 2;  // Wait 2 ns after negedge (> UNIT_DELAY=#1, < 5 ns half-period)

    reg        clk;
    reg        nrst;
    wire [3:0] count;

    integer    pass_count;
    integer    fail_count;
    integer    i;
    integer    seed;
    reg  [3:0] exp_count;

    // Instantiate Device Under Test (DUT)
    modten dut (
        .clk   (clk),
        .nrst  (nrst),
        .count (count)
    );

    // Free-running clock generator
    initial clk = 1'b0;
    always #(CLK_PERIOD / 2) clk = ~clk;

    // VCD waveform dump for GTKWave
    initial begin
        $dumpfile("tb_modten.vcd");
        $dumpvars(0, tb_modten);
    end

    // Watchdog timeout to prevent runaway simulation
    initial begin
        #5000;
        $display("[FAIL] Simulation timed out at t=%0t", $time);
        $finish;
    end

    // Self-checking helper task using case equality (===) to catch X/Z
    task check_count;
        input [3:0]   expected;
        input [319:0] test_name; // Up to 40 ASCII characters
        begin
            if (count === expected) begin
                pass_count = pass_count + 1;
            end else begin
                fail_count = fail_count + 1;
                $display("[FAIL] t=%0t | %0s | expected=%b (%0d), got=%b (%0d)",
                         $time, test_name, expected, expected, count, count);
            end
        end
    endtask

    // Main stimulus sequence
    initial begin
        pass_count = 0;
        fail_count = 0;
        seed       = 32'h1234_5678;
        nrst       = 1'b1;

        // -----------------------------------------------------------------
        // TEST 1: Initial synchronous active-low reset & edge polarity
        // -----------------------------------------------------------------
        $display("[TEST 1] Initial synchronous reset and negedge polarity");
        #2;
        nrst = 1'b0; // Assert reset while clk is low (before first edge)
        #2;
        check_count(4'bxxxx, "Sync reset ignored pre-negedge");

        @(posedge clk);
        #1;
        check_count(4'bxxxx, "No reset on posedge clk");

        @(negedge clk);
        #(SAMPLE_DELAY);
        check_count(4'b0000, "Initial reset on negedge");

        repeat (3) begin
            @(negedge clk);
            #(SAMPLE_DELAY);
            check_count(4'b0000, "Hold reset low");
        end

        // Release reset cleanly at posedge (away from negedge)
        @(posedge clk);
        nrst = 1'b1;
        #1;
        check_count(4'b0000, "Stay 0 on posedge after rst");

        // -----------------------------------------------------------------
        // TEST 2: Full counting sequence, wrap-around, & posedge stability
        // -----------------------------------------------------------------
        $display("[TEST 2] 35-cycle count & wrap-around check (0..9 -> 0)");
        for (i = 1; i <= 35; i = i + 1) begin
            exp_count = i % 10;

            @(negedge clk);
            #(SAMPLE_DELAY);
            check_count(exp_count, "Count and wrap sequence");

            @(posedge clk);
            #1;
            check_count(exp_count, "Hold stability on posedge");
        end
        // count is now 5

        // -----------------------------------------------------------------
        // TEST 3: Synchronous reset glitch rejection between falling edges
        // -----------------------------------------------------------------
        $display("[TEST 3] Mid-cycle reset glitch rejection");
        nrst = 1'b0; // Assert just after posedge (clk = 1)
        #2;          // Still 2 ns before the upcoming negedge
        check_count(4'd5, "Glitch nrst no async clear");

        nrst = 1'b1; // Deassert before negedge arrives
        @(negedge clk);
        #(SAMPLE_DELAY);
        check_count(4'd6, "Ignore glitch pulse on negedge");

        // -----------------------------------------------------------------
        // TEST 4: Mid-count reset (at 6) and wrap-boundary reset (at 9)
        // -----------------------------------------------------------------
        $display("[TEST 4] Mid-count reset and boundary reset at 9");
        @(posedge clk);
        nrst = 1'b0;
        #1;
        check_count(4'd6, "Mid-count nrst waits negedge");

        @(negedge clk);
        #(SAMPLE_DELAY);
        check_count(4'd0, "Mid-count reset at 6");

        @(posedge clk);
        nrst = 1'b1;
        for (i = 1; i <= 9; i = i + 1) begin
            @(negedge clk);
            #(SAMPLE_DELAY);
            check_count(i[3:0], "Count up to 9");
        end
        // count is now 9

        @(posedge clk);
        nrst = 1'b0;
        @(negedge clk);
        #(SAMPLE_DELAY);
        check_count(4'd0, "Reset at boundary 9");

        @(negedge clk);
        #(SAMPLE_DELAY);
        check_count(4'd0, "Hold 0 at boundary rst");

        @(posedge clk);
        nrst = 1'b1;
        @(negedge clk);
        #(SAMPLE_DELAY);
        check_count(4'd1, "Resume to 1 after rst");

        // -----------------------------------------------------------------
        // TEST 5: Reset asserted just before negedge (1 ns margin)
        // -----------------------------------------------------------------
        $display("[TEST 5] Tight reset timing before negedge");
        @(posedge clk);
        #(CLK_PERIOD / 2 - 1);
        nrst = 1'b0;
        @(negedge clk);
        #(SAMPLE_DELAY);
        check_count(4'd0, "Setup nrst 1ns before negedge");

        @(posedge clk);
        nrst = 1'b1;

        // -----------------------------------------------------------------
        // TEST 6: Unused-state recovery (10..15 -> 0) [RTL simulation only]
        // -----------------------------------------------------------------
`ifndef GATE_LEVEL
        $display("[TEST 6] Unused-state recovery (10..15 -> 0)");
        for (i = 10; i <= 15; i = i + 1) begin
            @(posedge clk);
            dut.count = i[3:0];
            #1;
            check_count(i[3:0], "Inject unused state");

            @(negedge clk);
            #(SAMPLE_DELAY);
            check_count(4'd0, "Recover from unused state");
        end
`else
        $display("[TEST 6] Skipped in GATE_LEVEL mode");
`endif

        // -----------------------------------------------------------------
        // TEST 7: Deterministic pseudo-random reset stress + golden model
        // -----------------------------------------------------------------
        $display("[TEST 7] 60-cycle pseudo-random reset stress test");
        @(posedge clk);
        nrst = 1'b0;
        @(negedge clk);
        #(SAMPLE_DELAY);
        exp_count = 4'd0;
        check_count(exp_count, "Pre-random reset");

        for (i = 0; i < 60; i = i + 1) begin
            @(posedge clk);
            if (({$random(seed)} % 8) == 0)
                nrst = 1'b0;
            else
                nrst = 1'b1;

            @(negedge clk);
            if (!nrst)
                exp_count = 4'd0;
            else if (exp_count >= 4'd9)
                exp_count = 4'd0;
            else
                exp_count = exp_count + 4'd1;

            #(SAMPLE_DELAY);
            check_count(exp_count, "Random stress");
        end

        // -----------------------------------------------------------------
        // Final Summary
        // -----------------------------------------------------------------
        $display("--------------------------------------------------");
        $display("Checks Passed : %0d", pass_count);
        $display("Checks Failed : %0d", fail_count);
        if (fail_count == 0)
            $display("RESULT        : ALL TESTS PASSED");
        else
            $display("RESULT        : TESTBENCH FAILED");
        $display("--------------------------------------------------");

        $finish;
    end

endmodule
