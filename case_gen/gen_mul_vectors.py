import random
import sys
from fractions import Fraction
from gen_addsub_vectors import unpack,encode

QNAN, MAX_FINITE, INF = 0x7E00, 0x7BFF, 0x7C00

# operands worth hitting on purpose
SPECIAL = [
    0x0000, 0x8000,          # +0, -0
    0x0001, 0x8001,          # smallest subnormal
    0x03FF, 0x0200,          # largest and a mid subnormal
    0x0400,                  # smallest normal
    0x3800, 0x3C00, 0x4000,  # 0.5, 1.0, 2.0
    0x7BFF, 0xFBFF,          # +-largest finite
    0x7C00, 0xFC00,          # +-inf
    0x7E00, 0x7C01,          # nan, nan with a payload
]


def fp_mul(a, b):
    ka, sa, ma = unpack(a)
    kb, sb, mb = unpack(b)
    s = sa ^ sb
    if ka == 'nan' or kb == 'nan':
        return QNAN
    if ka == 'inf' or kb == 'inf':
        if (ka == 'inf' and mb == 0) or (kb == 'inf' and ma == 0):
            return QNAN                                        # inf * 0
        return (s << 15) | INF
    return encode(s, ma * mb)


def main():
    n_random = int(sys.argv[1]) if len(sys.argv) > 1 else 1_000_000
    rng = random.Random(1)
    pairs = []

    # 1) special x special
    pairs += [(a, b) for a in SPECIAL for b in SPECIAL]

    # 2) every a against every special b
    pairs += [(a, b) for a in range(1 << 16) for b in SPECIAL]

    # 3) random pairs, every second one with exponents kept near the bias
    #    so that most results are normal numbers
    for i in range(n_random):
        a, b = rng.getrandbits(16), rng.getrandbits(16)
        if i & 1:
            a = (a & 0x83FF) | (10 + ((a >> 10) & 0x1F) % 11) << 10
            b = (b & 0x83FF) | (10 + ((b >> 10) & 0x1F) % 11) << 10
        pairs.append((a, b))

    with open("../sim/txts/fp16_mul_vectors.txt", "w") as f:
        for a, b in pairs:
            f.write(f"{a:04x} {b:04x} {fp_mul(a, b):04x}\n")
    print(f"wrote {len(pairs)} vectors to fp16_mul_vectors.txt")


if __name__ == "__main__":
    main()
