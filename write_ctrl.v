
`timescale 1ns / 1ps

module write_ctrl (
    input clkA,
    input reset,
    input full,
    input start,

    output wr_en,
    output reg [7:0] wr_data
);

    localparam WAIT  = 1'b0;
    localparam WRITE = 1'b1;

    reg state;

    // Write only when FIFO has free space
    assign wr_en = (state == WRITE) && !full
                   && start && !reset;

    always @(posedge clkA or posedge reset) begin
        if (reset) begin
            state   <= WAIT;
            wr_data <= 8'd0;
        end
        else begin
            case (state)

                WAIT: begin
                    if (!full && start)
                        state <= WRITE;
                end

                WRITE: begin
                    if (full || !start)
                        state <= WAIT;
                end

                default: state <= WAIT;

            endcase

            // Increment after a successful write
            if (wr_en) begin
                if (wr_data == 8'd3)
                    wr_data <= 8'd0;
                else
                    wr_data <= wr_data + 1'b1;
            end
        end
    end

endmodule
