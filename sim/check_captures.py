"""Verify the stored Aurora ILA capture summaries using Python 3."""
import csv
from pathlib import Path


CAPTURES = Path(__file__).resolve().parents[1] / "docs"
COUNTER_MASK = (1 << 32) - 1
PAYLOAD_MASK = (1 << 48) - 1


def check_capture(endpoint, expected_tag):
    with (CAPTURES / f"aurora-endpoint-{endpoint}.csv").open(newline="") as file:
        rows = list(csv.DictReader(file))

    high = ("channel_up", "lane_up", "rx_synced")
    low = ("soft_err", "hard_err", "data_error")
    if len(rows) != 1024:
        raise ValueError(f"Endpoint {endpoint}: expected 1024 samples")

    for sample, row in enumerate(rows):
        if (
            int(row["window_sample"]) != sample
            or any(row[signal] != "1" for signal in high)
            or any(row[signal] != "0" for signal in low)
            or int(row["error_count_hex"], 16) != 0
            or int(row["last_rx_data_hex"], 16) >> 48 != expected_tag
        ):
            raise ValueError(f"Endpoint {endpoint}: unexpected status at sample {sample}")

    for sample, (previous, current) in enumerate(zip(rows, rows[1:]), start=1):
        tx = int(previous["tx_transfer_pulse"])
        rx = int(previous["rx_valid_pulse"])
        tx_step = int(current["tx_word_count_hex"], 16) - int(previous["tx_word_count_hex"], 16)
        rx_step = int(current["rx_word_count_hex"], 16) - int(previous["rx_word_count_hex"], 16)
        payload_step = int(current["last_rx_data_hex"], 16) - int(previous["last_rx_data_hex"], 16)
        if (tx_step & COUNTER_MASK, rx_step & COUNTER_MASK, payload_step & PAYLOAD_MASK) != (
            tx, rx, rx
        ):
            raise ValueError(f"Endpoint {endpoint}: unexpected counter step at sample {sample}")

    tx_count = sum(int(row["tx_transfer_pulse"]) for row in rows)
    rx_count = sum(int(row["rx_valid_pulse"]) for row in rows)
    print(
        f"PASS endpoint {endpoint}: {len(rows)} samples, {tx_count} TX handshakes, "
        f"{rx_count} RX valid pulses, tag {expected_tag:04X}, zero checker errors"
    )


if __name__ == "__main__":
    check_capture(0, 0xB55B)
    check_capture(1, 0xA55A)
