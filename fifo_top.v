`timescale 1ns / 1ps

module fifo_top (
    input clkA,
    input clkB,
    input reset,
    input start,

    output wr_en,
    output rd_en,
    output full,
    output empty,

    output [7:0] wr_data,
    output [7:0] rd_data,
    output [7:0] received_data,
    output [7:0] expected_data,
    output error
);

    reg [1:0] reset_sync_A;
    reg [1:0] reset_sync_B;

    wire resetA;
    wire resetB;

    // Write domain reset
    always @(posedge clkA or posedge reset) begin
        if (reset)
            reset_sync_A <= 2'b11;
        else
            reset_sync_A <= {reset_sync_A[0], 1'b0};
    end

    // Read domain reset
    always @(posedge clkB or posedge reset) begin
        if (reset)
            reset_sync_B <= 2'b11;
        else
            reset_sync_B <= {reset_sync_B[0], 1'b0};
    end

    assign resetA = reset_sync_A[1];
    assign resetB = reset_sync_B[1];

    // Write controller
    write_ctrl WR (
        .clkA(clkA),
        .reset(resetA),
        .start(start),
        .full(full),
        .wr_en(wr_en),
        .wr_data(wr_data)
    );

    // Asynchronous FIFO
    fifo_async #(
        .DataWidth(8),
        .DataDepth(64),
        .AddrWidth(6),
        .SyncStages(2)
    ) FIFO (
        .write_clk(clkA),
        .write_reset(resetA),
        .write_en(wr_en),
        .write_data(wr_data),
        .fifo_full(full),

        .read_clk(clkB),
        .read_reset(resetB),
        .read_en(rd_en),
        .read_data(rd_data),
        .fifo_empty(empty)
    );

    // Read controller
    read_ctrl RD (
        .clkB(clkB),
        .reset(resetB),
        .empty(empty),
        .rd_data(rd_data),
        .rd_en(rd_en),
        .received_data(received_data),
        .expected_data(expected_data),
        .error(error)
    );

endmodule
