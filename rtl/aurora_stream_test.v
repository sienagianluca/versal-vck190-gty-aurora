`timescale 1ns / 1ps

module aurora_stream_test #(
    /*
     * I 16 bit più significativi identificano l'endpoint.
     * I restanti 48 bit costituiscono un contatore progressivo.
     */
    parameter [15:0] TX_TAG = 16'hA55A,
    parameter [15:0] RX_TAG = 16'hB55B
)(

/*
 * Clock del datapath Aurora:
 * 10.3125 Gb/s / 64 bit = 161.1328125 MHz.
 *
 * ASSOCIATED_BUSIF informa IP Integrator che entrambe
 * le interfacce AXI4-Stream lavorano con user_clk.
 */
(* X_INTERFACE_INFO =
    "xilinx.com:signal:clock:1.0 user_clk CLK" *)
(* X_INTERFACE_PARAMETER =
    "XIL_INTERFACENAME user_clk, \
     ASSOCIATED_BUSIF s_axi_tx:m_axi_rx, \
     ASSOCIATED_RESET sys_reset, \
     FREQ_HZ 161133000" *)
input wire user_clk,

    /*
     * Reset attivo alto prodotto da Aurora nel dominio user_clk.
     */
    (* X_INTERFACE_INFO =
        "xilinx.com:signal:reset:1.0 sys_reset RST" *)
    (* X_INTERFACE_PARAMETER =
        "XIL_INTERFACENAME sys_reset, POLARITY ACTIVE_HIGH" *)
    input wire sys_reset,

    /*
     * Indica che il canale Aurora è operativo.
     */
    input wire channel_up,

    /*
     * Interfaccia TX verso Aurora.
     */
    output wire [63:0] s_axi_tx_tdata,
    output wire        s_axi_tx_tvalid,
    input  wire        s_axi_tx_tready,

    /*
     * Interfaccia RX proveniente da Aurora.
     */
    input wire [63:0] m_axi_rx_tdata,
    input wire        m_axi_rx_tvalid,

    /*
     * Segnali diagnostici.
     */
    output reg [31:0] tx_word_count,
    output reg [31:0] rx_word_count,
    output reg [31:0] error_count,
    output reg [63:0] last_rx_data,
    output reg        data_error,
    output reg        rx_synced,
    output wire tx_transfer_pulse,
    output wire rx_valid_pulse
);

    reg [47:0] tx_counter;
    reg [47:0] last_rx_counter;

    /*
     * La parola trasmessa è composta da:
     *
     * [63:48] = identificatore dell'endpoint
     * [47:0]  = contatore progressivo
     */
    assign s_axi_tx_tdata = {TX_TAG, tx_counter};

    /*
     * Il generatore trasmette soltanto quando il canale
     * Aurora ha completato l'inizializzazione.
     */
    assign s_axi_tx_tvalid = channel_up && !sys_reset;

    /*
     * Un dato AXI viene realmente trasferito soltanto
     * quando valid e ready sono entrambi a uno.
     */
    wire tx_transfer;

    assign tx_transfer =
        s_axi_tx_tvalid && s_axi_tx_tready;

assign tx_transfer_pulse = tx_transfer;
assign rx_valid_pulse    = m_axi_rx_tvalid;

    /*
     * Generatore TX.
     */
    always @(posedge user_clk) begin
        if (sys_reset || !channel_up) begin
            tx_counter    <= 48'd0;
            tx_word_count <= 32'd0;
        end
        else if (tx_transfer) begin
            tx_counter    <= tx_counter + 1'b1;
            tx_word_count <= tx_word_count + 1'b1;
        end
    end

    /*
     * Checker RX.
     *
     * Il primo dato valido ricevuto viene usato per
     * sincronizzare il checker. Non imponiamo che il primo
     * contatore ricevuto sia zero, perché l'altro endpoint
     * potrebbe avere già effettuato alcuni trasferimenti.
     *
     * Dai dati successivi viene verificato:
     *
     * 1. identificatore RX_TAG corretto;
     * 2. contatore incrementato di una unità.
     */
    always @(posedge user_clk) begin
        if (sys_reset || !channel_up) begin
            rx_word_count   <= 32'd0;
            error_count     <= 32'd0;
            last_rx_data    <= 64'd0;
            last_rx_counter <= 48'd0;
            data_error      <= 1'b0;
            rx_synced       <= 1'b0;
        end
        else begin
            /*
             * data_error è un impulso di un solo ciclo.
             */
            data_error <= 1'b0;

            if (m_axi_rx_tvalid) begin
                rx_word_count <= rx_word_count + 1'b1;
                last_rx_data  <= m_axi_rx_tdata;

                /*
                 * Controllo dell'identificatore remoto.
                 */
                if (m_axi_rx_tdata[63:48] != RX_TAG) begin
                    error_count <= error_count + 1'b1;
                    data_error  <= 1'b1;
                    rx_synced   <= 1'b0;
                end
                else if (!rx_synced) begin
                    /*
                     * Primo dato corretto:
                     * acquisizione del riferimento iniziale.
                     */
                    last_rx_counter <= m_axi_rx_tdata[47:0];
                    rx_synced       <= 1'b1;
                end
                else begin
                    /*
                     * Controllo della continuità del contatore.
                     */
                    if (m_axi_rx_tdata[47:0] !=
                        (last_rx_counter + 1'b1)) begin

                        error_count <= error_count + 1'b1;
                        data_error  <= 1'b1;
                    end

                    /*
                     * Aggiornamento del riferimento anche dopo
                     * un errore, per consentire la risincronizzazione.
                     */
                    last_rx_counter <= m_axi_rx_tdata[47:0];
                end
            end
        end
    end

endmodule