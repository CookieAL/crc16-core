import binascii
import random
from itertools import combinations
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUTPUT = ROOT / "build/gls_vectors.txt"

rng = random.Random(2026)
vectors = []


def crc16(payload):
    return binascii.crc_hqx(bytes([payload]), 0xFFFF)


def frame(payload):
    return (payload << 16) | crc16(payload)


def add_vector(payload, mask):
    received = frame(payload) ^ mask

    received_payload = received >> 16
    received_crc = received & 0xFFFF

    expected = int(
        crc16(received_payload) != received_crc
    )

    vectors.append((payload, mask, expected))


# All clean payloads
for payload in range(256):
    add_vector(payload, 0)


# All single-bit errors for all payloads
for payload in range(256):
    for bit in range(24):
        add_vector(payload, 1 << bit)


# All double-bit errors for payload A5
for a, b in combinations(range(24), 2):
    add_vector(0xA5, (1 << a) | (1 << b))


# Contiguous all-ones burst errors
for length in range(3, 17):
    for position in range(25 - length):
        mask = ((1 << length) - 1) << position
        add_vector(0xA5, mask)


# Nonzero undetectable error masks
for payload in range(256):
    if payload != 0xA5:
        mask = frame(0xA5) ^ frame(payload)
        add_vector(0xA5, mask)


# Reproducible randomized transactions
for _ in range(1024):
    payload = rng.randrange(256)
    mask = rng.randrange(1 << 24)
    add_vector(payload, mask)


assert len(vectors) == 8172

OUTPUT.parent.mkdir(parents=True, exist_ok=True)

with OUTPUT.open("w") as f:
    for payload, mask, expected in vectors:
        f.write(
            f"{payload:02X} {mask:06X} {expected}\n"
        )

print(f"Output: {OUTPUT}")
print(f"Generated vectors: {len(vectors)}")
print("GLS VECTOR GENERATION: PASS")
