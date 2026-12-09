import random
from itertools import combinations
from pathlib import Path
from collections import Counter

from golden_model import build_frame, run_transaction, self_test


OUTPUT = (
    Path(__file__).resolve().parent.parent
    / "build"
    / "crc_vectors.txt"
)

RANDOM_SEED = 2026

CATEGORIES = {
    0: "Clean payload",
    1: "Single-bit error",
    2: "Double-bit error",
    3: "Contiguous burst error",
    4: "Undetectable error",
    5: "Randomized error",
}


def generate_cases():

    # Category 0: All possible payloads without errors.
    for payload in range(256):
        yield 0, payload, 0

    # Category 1: Every single-bit error for every payload.
    for payload in range(256):
        for bit in range(24):
            yield 1, payload, 1 << bit

    # Category 2: Every pair of error positions.
    for bit_a, bit_b in combinations(range(24), 2):
        mask = (1 << bit_a) | (1 << bit_b)
        yield 2, 0xA5, mask

    # Category 3: Contiguous burst errors.
    for length in range(3, 17):
        for position in range(25 - length):
            mask = ((1 << length) - 1) << position
            yield 3, 0xA5, mask

    # Category 4: Transform the original valid frame
    # into another valid frame.
    original_payload = 0xA5
    original_frame = build_frame(original_payload)

    for target_payload in range(256):

        if target_payload == original_payload:
            continue

        target_frame = build_frame(target_payload)
        mask = original_frame ^ target_frame

        yield 4, original_payload, mask

    # Category 5: Reproducible randomized tests.
    rng = random.Random(RANDOM_SEED)

    for _ in range(1024):
        payload = rng.randrange(256)
        mask = rng.randrange(1, 1 << 24)

        yield 5, payload, mask


def main():

    self_test()

    OUTPUT.parent.mkdir(parents=True, exist_ok=True)

    counts = Counter()
    detected = Counter()

    with OUTPUT.open("w") as file:

        for category, payload, mask in generate_cases():

            result = run_transaction(payload, mask)

            # Validate the expected mathematical behavior.
            if category in (0, 4):
                assert result["error"] == 0

            if category in (1, 2, 3):
                assert result["error"] == 1

            file.write(
                f"{category} "
                f"{payload:02X} "
                f"{mask:06X} "
                f"{result['tx_crc']:04X} "
                f"{result['rx_frame']:06X} "
                f"{result['calculated_crc']:04X} "
                f"{result['error']}\n"
            )

            counts[category] += 1
            detected[category] += result["error"]

    print()
    print("CRC-16 TEST VECTOR GENERATION")
    print("-" * 64)

    for category, name in CATEGORIES.items():

        print(
            f"{name:<25}"
            f" Tests: {counts[category]:>5}"
            f" Detected: {detected[category]:>5}"
        )

    total = sum(counts.values())

    assert total == 8172

    print("-" * 64)
    print(f"Total test vectors : {total}")
    print(f"Random seed        : {RANDOM_SEED}")
    print(f"Output file        : {OUTPUT}")
    print("PASS: Test vector generation")


if __name__ == "__main__":
    main()
