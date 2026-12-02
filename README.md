# GTY and Aurora 64B/66B on Versal VCK190

I brought up a bidirectional link between the two zSFP/SFP28 ports on a single AMD Versal VCK190. An external cable connects GTY105 channels 2 and 3. Each lane runs at a configured line rate of **10.3125 Gb/s** with a **156.25 MHz** reference clock.

## What I built

| Design | Implementation |
| --- | --- |
| RAW PRBS | I used the AMD Transceivers Wizard example as a starting point and recreated the link in Vivado IP Integrator. A PRBS generator and checker exercise the two physical channels without a link protocol. |
| Aurora | I integrated two independent single-lane AMD Aurora 64B/66B cores and wrote the [reset controller](rtl/aurora_reset_ctrl.v) and [64-bit AXI4-Stream generator and checker](rtl/aurora_stream_test.v). Each endpoint sends a 16-bit tag and a 48-bit counter. |

## Hardware results

- **RAW PRBS.** The checker locked with the cable connected and lost lock when I disconnected it. The [connected and disconnected VIO screenshots](docs/hardware.md#raw-prbs) show the status change while the transceiver remains powered and out of reset.
- **Aurora.** Both endpoint captures show the expected remote tag and advancing RX counters. Endpoint 0 sampled 987 RX valid pulses, and endpoint 1 sampled 994. The checker recorded zero errors in each 1,024-sample window. The [ILA captures and CSVs](docs/hardware.md#aurora) document the observed transfers. A formal bit error rate was outside the scope of the test.

## Recreate the projects

Use **Vivado 2024.1** with Versal device support, the VCK190 revision 3.3 board definition, and the AMD IP catalog. From the repository root, run either command:

```bash
vivado -mode batch -nojournal -nolog -source tcl/create_project.tcl -tclargs raw-prbs
vivado -mode batch -nojournal -nolog -source tcl/create_project.tcl -tclargs aurora
```

Open the generated `.xpr` under `build/<variant>/`. Both projects were recreated and validated from a clean directory in Vivado 2024.1, with the original block-design connections and newly generated HDL wrappers. See the [board setup and evidence](docs/hardware.md) for the port mapping and Vivado Hardware Manager checks.

## Reproduce the local checks

```bash
bash sim/run.sh
python3 sim/check_captures.py
```

The self-checking XSim test exercises the authored RTL, including power-up and manual reset sequencing, TX backpressure, RX counter wraparound and error detection. The Python check reads the saved board captures. Running these checks requires no board.

An academic project developed by **Gianluca Siena and Riccardo Danei** under the supervision of **Christian Valenti and Riccardo La Cesa**.
