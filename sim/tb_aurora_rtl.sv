`timescale 1ns / 1ps

module tb_aurora_rtl;
    reg clk = 0;
    always #5 clk = ~clk;

    reg rst_n = 0;
    reg manual_restart = 0;
    wire pma_init, reset_pb, ready;

    // Scale only the delay parameters. The pre-PMA interval stays at 256 clocks.
    aurora_reset_ctrl #(.CLK_FREQ_HZ(1000)) reset_ctrl (
        .clk(clk), .rst_n(rst_n), .manual_restart(manual_restart),
        .pma_init(pma_init), .reset_pb(reset_pb), .ready(ready)
    );

    reg sys_reset = 1;
    reg channel_up = 0;
    reg tx_ready = 0;
    reg [63:0] rx_data = 0;
    reg rx_valid = 0;
    wire [63:0] tx_data, last_rx_data;
    wire [31:0] tx_word_count, rx_word_count, error_count;
    wire tx_valid, data_error, rx_synced, tx_transfer, rx_valid_probe;

    aurora_stream_test stream (
        .user_clk(clk), .sys_reset(sys_reset), .channel_up(channel_up),
        .s_axi_tx_tdata(tx_data), .s_axi_tx_tvalid(tx_valid),
        .s_axi_tx_tready(tx_ready), .m_axi_rx_tdata(rx_data),
        .m_axi_rx_tvalid(rx_valid), .tx_word_count(tx_word_count),
        .rx_word_count(rx_word_count), .error_count(error_count),
        .last_rx_data(last_rx_data), .data_error(data_error), .rx_synced(rx_synced),
        .tx_transfer_pulse(tx_transfer), .rx_valid_pulse(rx_valid_probe)
    );

    task automatic tick;
        @(posedge clk);
        #1;
    endtask

    task automatic check_reset(input [2:0] expected);
        if ({pma_init, reset_pb, ready} !== expected)
            $fatal(1, "reset state: got %b, expected %b",
                   {pma_init, reset_pb, ready}, expected);
    endtask

    task automatic receive(
        input [63:0] word,
        input [31:0] words,
        input [31:0] errors,
        input synced,
        input pulse
    );
        rx_data = word;
        rx_valid = 1;
        tick();
        if ({last_rx_data, rx_word_count, error_count, rx_synced,
             data_error, rx_valid_probe} !== {word, words, errors, synced, pulse, 1'b1})
            $fatal(1, "RX mismatch for %h, words=%0d errors=%0d synced=%b pulse=%b",
                   word, rx_word_count, error_count, rx_synced, data_error);
        rx_valid = 0;
        tick();
        if (data_error !== 0 || rx_word_count !== words)
            $fatal(1, "RX state changed on an idle cycle");
    endtask

    initial begin
        tick();
        check_reset(3'b110);
        if (tx_valid !== 0 || tx_word_count !== 0 || rx_word_count !== 0)
            $fatal(1, "stream should be idle at reset");

        rst_n = 1;
        repeat (10) begin
            tick();
            check_reset(3'b110);
        end
        tick();
        check_reset(3'b010);
        tick();
        check_reset(3'b001);

        manual_restart = 1;
        tick();
        check_reset(3'b000);
        repeat (256) begin
            tick();
            check_reset(3'b010);
        end
        repeat (1000) begin
            tick();
            check_reset(3'b110);
        end
        tick();
        check_reset(3'b010);
        repeat (4) begin
            tick();
            check_reset(3'b001);
        end
        manual_restart = 0;

        sys_reset = 0;
        channel_up = 1;
        repeat (3) begin
            tick();
            if (tx_valid !== 1 || tx_transfer !== 0 || tx_word_count !== 0 ||
                tx_data !== 64'ha55a_000000000000)
                $fatal(1, "TX changed while backpressured");
        end
        tx_ready = 1;
        tick();
        if (tx_transfer !== 1 || tx_word_count !== 1 ||
            tx_data !== 64'ha55a_000000000001)
            $fatal(1, "TX did not count the first accepted word");
        tx_ready = 0;
        tick();
        if (tx_word_count !== 1 || tx_data !== 64'ha55a_000000000001)
            $fatal(1, "TX advanced after tready was withdrawn");

        // Sync on an arbitrary initial counter, then verify wraparound.
        receive(64'hb55b_fffffffffffe, 1, 0, 1, 0);
        receive(64'hb55b_ffffffffffff, 2, 0, 1, 0);
        receive(64'hb55b_000000000000, 3, 0, 1, 0);
        receive(64'hb55b_000000000002, 4, 1, 1, 1);
        receive(64'hb55b_000000000003, 5, 1, 1, 0);
        receive(64'hcafe_000000000004, 6, 2, 0, 1);
        receive(64'hb55b_000000000010, 7, 2, 1, 0);

        channel_up = 0;
        tick();
        if (tx_valid !== 0 || tx_word_count !== 0 || rx_word_count !== 0 ||
            error_count !== 0 || rx_synced !== 0)
            $fatal(1, "channel loss did not clear stream state");

        $display("PASS: Aurora reset sequence and AXI4-Stream generator/checker");
        $finish;
    end
endmodule
