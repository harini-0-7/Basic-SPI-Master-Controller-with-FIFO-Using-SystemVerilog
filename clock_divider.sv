
module clock_divider #(
    parameter CLK_FREQ = 100_000_000,
    parameter SPI_FREQ = 1_000_000
)(
    input  logic clk,
    input  logic rst_n,
    input  logic enable,
    output logic tick
);

    localparam HALF_PERIOD = CLK_FREQ / (2 * SPI_FREQ);

    localparam COUNT_WIDTH =
        (HALF_PERIOD <= 1) ? 1 : $clog2(HALF_PERIOD);

    logic [COUNT_WIDTH-1:0] count;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            count <= '0;
            tick  <= 1'b0;
        end
        else begin
            tick <= 1'b0;

            if (!enable) begin
                count <= '0;
            end
            else if (count == HALF_PERIOD-1) begin
                count <= '0;
                tick  <= 1'b1;
            end
            else begin
                count <= count + 1'b1;
            end
        end
    end

endmodule
