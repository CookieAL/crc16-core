import binascii


CRC_INIT = 0xFFFF
PAYLOAD_WIDTH = 8
CRC_WIDTH = 16
FRAME_WIDTH = 24


def crc16(data: bytes) -> int:
    """Calculate CRC-16/IBM-3740."""
    return binascii.crc_hqx(data, CRC_INIT)


def build_frame(payload: int) -> int:
    """Construct a 24-bit frame."""
    if not 0 <= payload < (1 << PAYLOAD_WIDTH):
        raise ValueError("Payload must be an 8-bit value")

    crc = crc16(bytes([payload]))

    return (payload << CRC_WIDTH) | crc


def inject_error(frame: int, error_mask: int) -> int:
    """Inject errors into the payload or CRC."""
    if not 0 <= frame < (1 << FRAME_WIDTH):
        raise ValueError("Frame must be a 24-bit value")

    if not 0 <= error_mask < (1 << FRAME_WIDTH):
        raise ValueError("Error mask must be a 24-bit value")

    return frame ^ error_mask


def verify_frame(frame: int) -> bool:
    """Return True when the received CRC is valid."""
    if not 0 <= frame < (1 << FRAME_WIDTH):
        raise ValueError("Frame must be a 24-bit value")

    received_payload = frame >> CRC_WIDTH
    received_crc = frame & 0xFFFF

    calculated_crc = crc16(bytes([received_payload]))

    return calculated_crc == received_crc


def run_transaction(payload: int, error_mask: int) -> dict:
    """Execute the complete CRC core operation."""
    tx_frame = build_frame(payload)
    rx_frame = inject_error(tx_frame, error_mask)

    rx_payload = rx_frame >> CRC_WIDTH
    rx_crc = rx_frame & 0xFFFF
    calculated_crc = crc16(bytes([rx_payload]))

    return {
        "payload": payload,
        "error_mask": error_mask,
        "tx_crc": tx_frame & 0xFFFF,
        "tx_frame": tx_frame,
        "rx_frame": rx_frame,
        "rx_payload": rx_payload,
        "rx_crc": rx_crc,
        "calculated_crc": calculated_crc,
        "error": int(not verify_frame(rx_frame)),
    }


def self_test():
    """Validate the golden model against known values."""
    assert crc16(b"123456789") == 0x29B1

    assert crc16(bytes([0x00])) == 0xE1F0
    assert crc16(bytes([0xFF])) == 0xFF00
    assert crc16(bytes([0xA5])) == 0x04BF
    assert crc16(bytes([0xA4])) == 0x149E

    assert build_frame(0xA5) == 0xA504BF

    assert run_transaction(0xA5, 0x000000)["error"] == 0
    assert run_transaction(0xA5, 0x010000)["error"] == 1
    assert run_transaction(0xA5, 0x000001)["error"] == 1
    assert run_transaction(0xA5, 0x010001)["error"] == 1
    assert run_transaction(0xA5, 0x00FFFF)["error"] == 1

    # Known undetectable multi-bit error pattern
    assert run_transaction(0xA5, 0x011021)["error"] == 0

    print("PASS: Golden model self-test")


def main():
    self_test()

    test_cases = [
        ("No error", 0xA5, 0x000000),
        ("Payload bit error", 0xA5, 0x010000),
        ("CRC bit error", 0xA5, 0x000001),
        ("Double-bit error", 0xA5, 0x010001),
        ("16-bit burst error", 0xA5, 0x00FFFF),
        ("Undetectable error", 0xA5, 0x011021),
    ]

    for name, payload, mask in test_cases:
        result = run_transaction(payload, mask)

        print()
        print(f"Test           : {name}")
        print(f"Payload        : 0x{payload:02X}")
        print(f"Error mask     : 0x{mask:06X}")
        print(f"TX CRC         : 0x{result['tx_crc']:04X}")
        print(f"TX frame       : 0x{result['tx_frame']:06X}")
        print(f"RX frame       : 0x{result['rx_frame']:06X}")
        print(f"RX CRC         : 0x{result['rx_crc']:04X}")
        print(f"Calculated CRC : 0x{result['calculated_crc']:04X}")
        print(f"Error flag     : {result['error']}")


if __name__ == "__main__":
    main()
