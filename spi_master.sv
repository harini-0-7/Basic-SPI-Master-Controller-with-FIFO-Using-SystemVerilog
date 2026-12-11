
module spi_master #(
    parameter CLK_FREQ = 100_000_000,
    parameter SPI_FREQ = 1_000_000
)(
    input  logic clk,
    input  logic rst_n,

    input  logic [7:0] tx_fifo_data,
    input  logic tx_fifo_empty,
    output logic tx_fifo_rd_en,

    output logic [7:0] rx_fifo_data,
    output logic rx_fifo_wr_en,

    input  logic miso,
    output logic mosi,
    output logic sclk,
    output logic cs_n,

    output logic busy
);

    typedef enum logic [2:0] {
        IDLE,
        POP,
        LOAD,
        TRANSFER,
        PUSH
    } state_t;

    state_t state;

    logic [7:0] tx_shift;
    logic [7:0] rx_shift;

    logic [2:0] bit_count;
    logic phase;

    logic tick;
    logic divider_enable;

    clock_divider #(
        .CLK_FREQ(CLK_FREQ),
        .SPI_FREQ(SPI_FREQ)
    ) u_divider (
        .clk(clk),
        .rst_n(rst_n),
        .enable(divider_enable),
        .tick(tick)
    );

    assign divider_enable = (state == TRANSFER);

    assign tx_fifo_rd_en = (state == POP);

    assign rx_fifo_wr_en = (state == PUSH);

    assign rx_fifo_data = rx_shift;

    assign busy = (state != IDLE);

    always_ff @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin
            state     <= IDLE;
            tx_shift  <= 8'b0;
            rx_shift  <= 8'b0;
            bit_count <= 3'd0;
            phase     <= 1'b0;

            mosi <= 1'b0;
            sclk <= 1'b0;
            cs_n <= 1'b1;
        end

        else begin

            case (state)

                IDLE: begin

                    sclk <= 1'b0;
                    cs_n <= 1'b1;
                    mosi <= 1'b0;

                    if (!tx_fifo_empty)
                        state <= POP;

                end

                POP: begin
                    state <= LOAD;
                end

                LOAD: begin

                    tx_shift  <= tx_fifo_data;
                    rx_shift  <= 8'b0;

                    bit_count <= 3'd7;
                    phase     <= 1'b0;

                    mosi <= tx_fifo_data[7];
                    sclk <= 1'b0;
                    cs_n <= 1'b0;

                    state <= TRANSFER;

                end

                TRANSFER: begin

                    if (tick) begin

                        if (phase == 1'b0) begin

                            // Rising edge: sample MISO
                            sclk <= 1'b1;

                            rx_shift <= {
                                rx_shift[6:0], miso
                            };

                            phase <= 1'b1;

                        end

                        else begin

                            // Falling edge
                            sclk <= 1'b0;
                            phase <= 1'b0;

                            if (bit_count == 0) begin

                                cs_n <= 1'b1;
                                mosi <= 1'b0;

                                state <= PUSH;

                            end

                            else begin

                                bit_count <= bit_count - 1'b1;

                                tx_shift <= {
                                    tx_shift[6:0], 1'b0
                                };

                                mosi <= tx_shift[6];

                            end

                        end

                    end

                end

                PUSH: begin
                    state <= IDLE;
                end

                default: begin
                    state <= IDLE;
                end

            endcase

        end

    end

endmodule
