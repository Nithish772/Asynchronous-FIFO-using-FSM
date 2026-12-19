`timescale 1ns / 1ps

module tb_fifo;

    reg clkA;
    reg clkB;
    reg reset;
    reg start;

    wire wr_en;
    wire rd_en;
    wire full;
    wire empty;
    wire error;

    wire [7:0] wr_data;
    wire [7:0] rd_data;
    wire [7:0] received_data;
    wire [7:0] expected_data;

    real half_A;
    real half_B;

    integer write_count;
    integer read_count;
    integer write_errors;
    integer read_errors;
    integer full_count;
    integer empty_count;

    reg [7:0] memory [0:2047];

    // Instantiate top module
    fifo_top DUT (
        .clkA(clkA),
        .clkB(clkB),
        .reset(reset),
        .start(start),
        .wr_en(wr_en),
        .rd_en(rd_en),
        .full(full),
        .empty(empty),
        .wr_data(wr_data),
        .rd_data(rd_data),
        .received_data(received_data),
        .expected_data(expected_data),
        .error(error)
    );

    // Write clock generation
    initial begin
        clkA = 0;
        forever #(half_A) clkA = ~clkA;
    end

    // Read clock generation
    initial begin
        clkB = 0;
        #2;
        forever #(half_B) clkB = ~clkB;
    end

    // Write operation verification
    always @(posedge clkA) begin
        if (reset) begin
            write_count  = 0;
            write_errors = 0;
            full_count   = 0;
        end
        else if (!DUT.resetA) begin

            if (full)
                full_count = full_count + 1;

            if (wr_en && full) begin
                write_errors = write_errors + 1;
                $display("ERROR: Write when FIFO FULL");
            end

            if (wr_en && !full) begin

                memory[write_count] = wr_data;

                if (wr_data !== (write_count % 4)) begin
                    write_errors = write_errors + 1;
                    $display("ERROR: Write pattern mismatch");
                end

                write_count = write_count + 1;
            end
        end
    end

    // Read operation verification
    always @(posedge clkB) begin
        if (reset) begin
            read_count  = 0;
            read_errors = 0;
            empty_count = 0;
        end
        else if (!DUT.resetB) begin

            if (empty)
                empty_count = empty_count + 1;

            if (rd_en && empty) begin
                read_errors = read_errors + 1;
                $display("ERROR: Read when FIFO EMPTY");
            end

            if (rd_en && !empty) begin

                if (read_count >= write_count) begin
                    read_errors = read_errors + 1;
                    $display("ERROR: Unexpected read");
                end
                else if (rd_data !== memory[read_count]) begin
                    read_errors = read_errors + 1;
                    $display("ERROR: Data mismatch");
                end

                if (rd_data !== (read_count % 4)) begin
                    read_errors = read_errors + 1;
                    $display("ERROR: Read pattern mismatch");
                end

                read_count = read_count + 1;
            end
        end
    end

    // Task for each clock configuration
    task run_case;

        input integer case_no;
        input real period_A;
        input real period_B;

        begin

            reset = 1;
            start = 0;

            half_A = period_A / 2.0;
            half_B = period_B / 2.0;

            #100;

            @(negedge clkA);
            reset = 0;

            repeat (5) @(negedge clkA);
            start = 1;

            // Continuous write and read
            #10000;

            // Stop writing
            @(negedge clkA);
            start = 0;

            // Allow remaining data to be read
            #2000;

            $display("---------------------------");
            $display("CASE %0d", case_no);
            $display("Total Writes = %0d", write_count);
            $display("Total Reads  = %0d", read_count);
            $display("FULL Cycles  = %0d", full_count);
            $display("EMPTY Cycles = %0d", empty_count);
            $display("Total Errors = %0d",
                      write_errors + read_errors);

            if (write_errors == 0 &&
                read_errors == 0 &&
                error === 1'b0 &&
                write_count == read_count &&
                write_count > 0 &&
                empty === 1'b1 &&
                (case_no != 2 || full_count > 0))

                $display("CASE %0d PASSED", case_no);

            else begin
                $display("CASE %0d FAILED", case_no);
                $finish;
            end

        end
    endtask

    // Main test sequence
    initial begin

        half_A = 5.0;
        half_B = 5.0;

        reset = 1;
        start = 0;

        $dumpfile("fifo_wave.vcd");
        $dumpvars(0, tb_fifo);

        // Case 1: 100 MHz and 100 MHz
        run_case(1, 10.0, 10.0);

        // Case 2: 100 MHz and 75 MHz
        run_case(2, 10.0, 1000.0/75.0);

        // Case 3: 75 MHz and 100 MHz
        run_case(3, 1000.0/75.0, 10.0);

        $display("---------------------------");
        $display("ALL THREE TEST CASES PASSED");

        $finish;

    end

endmodule
