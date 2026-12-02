`timescale 1ns / 1ps

module aurora_reset_ctrl #(
    parameter integer CLK_FREQ_HZ = 99_999_001
)(
    /*
     * Clock realmente prodotto dal CIPS:
     * 99.999001 MHz = 99 999 001 Hz.
     */
    (* X_INTERFACE_INFO =
        "xilinx.com:signal:clock:1.0 clk CLK" *)
    (* X_INTERFACE_PARAMETER =
        "XIL_INTERFACENAME clk, FREQ_HZ 99999001, ASSOCIATED_RESET rst_n" *)
    input wire clk,

    /*
     * Reset generale proveniente dal CIPS:
     * pl0_resetn è attivo basso.
     */
    (* X_INTERFACE_INFO =
        "xilinx.com:signal:reset:1.0 rst_n RST" *)
    (* X_INTERFACE_PARAMETER =
        "XIL_INTERFACENAME rst_n, POLARITY ACTIVE_LOW" *)
    input wire rst_n,

    input wire manual_restart,

    output reg pma_init,

    /*
     * reset_pb di Aurora è attivo alto.
     */
    (* X_INTERFACE_INFO =
        "xilinx.com:signal:reset:1.0 reset_pb RST" *)
    (* X_INTERFACE_PARAMETER =
        "XIL_INTERFACENAME reset_pb, POLARITY ACTIVE_HIGH" *)
    output reg reset_pb,

    output reg ready
);

    /*
     * Sequenza iniziale:
     *
     * 1) pma_init = 1, reset_pb = 1 per 10 ms
     * 2) pma_init = 0, reset_pb = 1 per 1 ms
     * 3) pma_init = 0, reset_pb = 0
     *
     * Sequenza di restart manuale:
     *
     * 1) reset_pb = 1 per almeno 128 periodi di user_clk
     * 2) pma_init = 1 e reset_pb = 1 per 1 secondo
     * 3) pma_init = 0
     * 4) dopo 1 ms reset_pb = 0
     */

    localparam integer BOOT_HOLD_CYCLES =
        CLK_FREQ_HZ / 100;       // 10 ms

    localparam integer RELEASE_WAIT_CYCLES =
        CLK_FREQ_HZ / 1000;      // 1 ms

    localparam integer PRE_PMA_CYCLES =
        256;                     // 2,56 us a 100 MHz

    localparam integer FULL_RESET_CYCLES =
        CLK_FREQ_HZ;             // 1 secondo

    localparam [2:0] ST_BOOT_HOLD   = 3'd0;
    localparam [2:0] ST_BOOT_RELEASE = 3'd1;
    localparam [2:0] ST_RUN         = 3'd2;
    localparam [2:0] ST_PRE_PMA     = 3'd3;
    localparam [2:0] ST_FULL_RESET  = 3'd4;
    localparam [2:0] ST_RELEASE_PMA = 3'd5;

    reg [2:0]  state;
    reg [31:0] counter;

    // Rilevazione del fronte di salita del comando manuale.
    reg manual_restart_d;

    wire restart_pulse =
        manual_restart & ~manual_restart_d;

    always @(posedge clk) begin
        if (!rst_n)
            manual_restart_d <= 1'b0;
        else
            manual_restart_d <= manual_restart;
    end

    always @(posedge clk) begin
        if (!rst_n) begin
            state     <= ST_BOOT_HOLD;
            counter   <= 32'd0;
            pma_init  <= 1'b1;
            reset_pb  <= 1'b1;
            ready     <= 1'b0;
        end
        else begin
            case (state)

                // Entrambi i reset rimangono attivi all'avvio.
                ST_BOOT_HOLD: begin
                    pma_init <= 1'b1;
                    reset_pb <= 1'b1;
                    ready    <= 1'b0;

                    if (counter >= BOOT_HOLD_CYCLES - 1) begin
                        counter <= 32'd0;
                        state   <= ST_BOOT_RELEASE;
                    end
                    else begin
                        counter <= counter + 1'b1;
                    end
                end

                // Viene rilasciato prima pma_init.
                ST_BOOT_RELEASE: begin
                    pma_init <= 1'b0;
                    reset_pb <= 1'b1;
                    ready    <= 1'b0;

                    if (counter >= RELEASE_WAIT_CYCLES - 1) begin
                        counter <= 32'd0;
                        state   <= ST_RUN;
                    end
                    else begin
                        counter <= counter + 1'b1;
                    end
                end

                // Funzionamento normale.
                ST_RUN: begin
                    pma_init <= 1'b0;
                    reset_pb <= 1'b0;
                    ready    <= 1'b1;
                    counter  <= 32'd0;

                    if (restart_pulse) begin
                        state <= ST_PRE_PMA;
                        ready <= 1'b0;
                    end
                end

                /*
                 * Prima di asserire pma_init viene asserito
                 * solamente reset_pb.
                 */
                ST_PRE_PMA: begin
                    pma_init <= 1'b0;
                    reset_pb <= 1'b1;
                    ready    <= 1'b0;

                    if (counter >= PRE_PMA_CYCLES - 1) begin
                        counter <= 32'd0;
                        state   <= ST_FULL_RESET;
                    end
                    else begin
                        counter <= counter + 1'b1;
                    end
                end

                // Reset completo del GT e del core Aurora.
                ST_FULL_RESET: begin
                    pma_init <= 1'b1;
                    reset_pb <= 1'b1;
                    ready    <= 1'b0;

                    if (counter >= FULL_RESET_CYCLES - 1) begin
                        counter <= 32'd0;
                        state   <= ST_RELEASE_PMA;
                    end
                    else begin
                        counter <= counter + 1'b1;
                    end
                end

                // Rilascia prima pma_init e successivamente reset_pb.
                ST_RELEASE_PMA: begin
                    pma_init <= 1'b0;
                    reset_pb <= 1'b1;
                    ready    <= 1'b0;

                    if (counter >= RELEASE_WAIT_CYCLES - 1) begin
                        counter <= 32'd0;
                        state   <= ST_RUN;
                    end
                    else begin
                        counter <= counter + 1'b1;
                    end
                end

                default: begin
                    state     <= ST_BOOT_HOLD;
                    counter   <= 32'd0;
                    pma_init  <= 1'b1;
                    reset_pb  <= 1'b1;
                    ready     <= 1'b0;
                end

            endcase
        end
    end

endmodule