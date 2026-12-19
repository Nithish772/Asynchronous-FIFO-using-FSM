`timescale 1ns / 1ps

module read_ctrl (
    input clkB,
    input reset,
    input empty,
    input [7:0] rd_data,

    output rd_en,
    output reg [7:0] received_data,
    output reg [7:0] expected_data,
    output reg error
);

    localparam WAIT = 1'b0;
    localparam READ = 1'b1;

    reg state;

    assign rd_en = (state == READ) && !empty && !reset;

    always @(posedge clkB or posedge reset) begin
        if (reset) begin
            state         <= WAIT;
            received_data <= 8'd0;
            expected_data <= 8'd0;
            error         <= 1'b0;
        end
        else begin
            case (state)

                WAIT: begin
                    if (!empty)
                        state <= READ;
                end

                READ: begin
                    if (empty)
                        state <= WAIT;
                end

                default: state <= WAIT;

            endcase

            // Capture and verify the data
            if (rd_en) begin
                received_data <= rd_data;

                if (rd_data != expected_data)
                    error <= 1'b1;

                // Repeat the pattern from 0 to 3
                if (expected_data == 8'd3)
                    expected_data <= 8'd0;
                else
                    expected_data <= expected_data + 1'b1;
            end
        end
    end

endmodule
