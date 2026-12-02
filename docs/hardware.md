# VCK190 setup and hardware evidence

Both on-board designs use an external bidirectional cable between the two ports on J287. The internal GTY loopback is disabled. The reference clock entering GTY105 REFCLK0 is 156.25 MHz. Verify the zSFP reference clock is set to that frequency before running the design. [AMD VCK190 transceiver mapping](https://docs.amd.com/r/en-US/ug1366-vck190-eval-bd/GTY-Transceivers)

| Endpoint | J287 port | GTY channel | Aurora TX tag | Aurora expected RX tag |
| --- | --- | --- | --- | --- |
| 0 | SFP0 | GTY105 channel 2 | `A55A` | `B55B` |
| 1 | SFP1 | GTY105 channel 3 | `B55B` | `A55A` |

After creating a project, open it in Vivado, run synthesis and implementation, then select **Generate Device Image**. In Hardware Manager, program the VCK190 with the generated PDI and its matching debug probes. Use VIO to control reset and the ILA cores to capture the Aurora traffic. Follow the board procedure for switching the external cable. The XDCs select the GTY Quad, the reference clock buffer, and the two transmitter enable pins.

## RAW PRBS

With the cable in place, the RAW PRBS checker reports `INTF0_link_status_out = 1`. Removing the cable clears the link status even though GT power-good and both reset-done bits remain asserted. Reconnecting and resetting restored the checker lock. The original board test also included a qualitative eye scan.

| Cable connected | Cable disconnected |
| --- | --- |
| ![RAW PRBS VIO status with the cable connected](raw-prbs-locked.png) | ![RAW PRBS VIO status after disconnecting the cable](raw-prbs-cable-out.png) |

## Aurora

Each direction carries a tagged counter. The generator advances only on a TX handshake. The checker aligns to the first correctly tagged RX word, then checks the sequence. Each endpoint has a separate ILA clocked from its own Aurora user clock.

| Endpoint | Samples | TX handshakes | RX valid pulses | RX tag | Checker errors | Captures |
| --- | ---: | ---: | ---: | --- | ---: | --- |
| 0 | 1,024 | 984 | 987 | `B55B` | 0 | [CSV](aurora-endpoint-0.csv), [ILA screenshot](aurora-endpoint-0-ila.png) |
| 1 | 1,024 | 992 | 994 | `A55A` | 0 | [CSV](aurora-endpoint-1.csv), [ILA screenshot](aurora-endpoint-1-ila.png) |

Both windows show `lane_up`, `channel_up`, and `rx_synced` high, with `soft_err` and `hard_err` low. The windows are separate observations. The stored TX and RX counts in each row reflect the prior clock edge. A pulse in the final row counts as observed activity, and its resulting counter update falls outside the saved window.

The CSVs preserve the original samples and shorten the Vivado probe names. The screenshots come from the original project report. The line rate is a transceiver setting, and the observed error count covers the application checker in these windows. End-to-end payload throughput and statistical BER were outside the scope of the original tests.
