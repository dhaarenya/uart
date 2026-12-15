
module uart_rx #(
    parameter CLKS_PER_BIT = 8
)(
    input clk,
    input rst_n,
    input rx,

    output reg [7:0] data_out,
    output reg data_valid
);

localparam IDLE  = 2'b00;
localparam START = 2'b01;
localparam DATA  = 2'b10;
localparam STOP  = 2'b11;

reg [1:0] state;
reg [7:0] shift_reg;
reg [2:0] bit_index;
reg [15:0] clk_count;

// Synchronize asynchronous RX input
reg rx_sync1, rx_sync2;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        rx_sync1 <= 1'b1;
        rx_sync2 <= 1'b1;
    end
    else begin
        rx_sync1 <= rx;
        rx_sync2 <= rx_sync1;
    end
end

always @(posedge clk or negedge rst_n) begin

    if (!rst_n) begin
        state      <= IDLE;
        data_out   <= 8'b0;
        data_valid <= 1'b0;
        shift_reg  <= 8'b0;
        bit_index  <= 0;
        clk_count  <= 0;
    end

    else begin

        data_valid <= 1'b0;

        case (state)

            IDLE: begin
                clk_count <= 0;
                bit_index <= 0;

                if (rx_sync2 == 1'b0) begin
                    state <= START;
                end
            end

            START: begin
                if (clk_count == (CLKS_PER_BIT - 1)/2) begin

                    if (rx_sync2 == 1'b0) begin
                        clk_count <= 0;
                        bit_index <= 0;
                        state <= DATA;
                    end
                    else begin
                        state <= IDLE;
                        clk_count <= 0;
                    end

                end
                else begin
                    clk_count <= clk_count + 1;
                end
            end

            DATA: begin
                if (clk_count < CLKS_PER_BIT - 1) begin
                    clk_count <= clk_count + 1;
                end
                else begin
                    clk_count <= 0;
                    shift_reg[bit_index] <= rx_sync2;

                    if (bit_index < 7) begin
                        bit_index <= bit_index + 1;
                    end
                    else begin
                        state <= STOP;
                    end
                end
            end

            STOP: begin
                if (clk_count < CLKS_PER_BIT - 1) begin
                    clk_count <= clk_count + 1;
                end
                else begin
                    clk_count <= 0;

                    if (rx_sync2 == 1'b1) begin
                        data_out <= shift_reg;
                        data_valid <= 1'b1;
                    end

                    state <= IDLE;
                end
            end

            default: begin
                state <= IDLE;
            end

        endcase
    end
end

endmodule

