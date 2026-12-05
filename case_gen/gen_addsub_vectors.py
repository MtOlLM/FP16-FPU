import random
import sys
from fractions import Fraction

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


def unpack(bits):
    s, e, f = bits >> 15, (bits >> 10) & 0x1F, bits & 0x3FF
    if e == 31:
        return ('inf' if f == 0 else 'nan'), s, None
    if e == 0:
        return 'fin', s, Fraction(f, 1024) / 2 ** 14           # subnormal or zero
    return 'fin', s, Fraction(1024 + f, 1024) * Fraction(2) ** (e - 15)


def encode(sign, mag):
    if mag == 0:
        return sign << 15
    e = mag.numerator.bit_length() - mag.denominator.bit_length()
    if Fraction(2) ** e > mag:
        e -= 1                                                 # 2^e <= mag < 2^(e+1)
    if e < -14:                                                # subnormal or underflow
        return (sign << 15) | int(mag * 2 ** 24)
    if e + 15 >= 31:                                           # overflow
        return (sign << 15) | MAX_FINITE
    return (sign << 15) | ((e + 15) << 10) | int((mag / Fraction(2) ** e - 1) * 1024)


def fp_add(a, b):
    ka, sa, ma = unpack(a)
    kb, sb, mb = unpack(b)
    if ka == 'nan' or kb == 'nan':
        return QNAN
    if ka == 'inf' and kb == 'inf':
        return ((sa << 15) | INF) if sa == sb else QNAN        # inf - inf
    if ka == 'inf':
        return (sa << 15) | INF
    if kb == 'inf':
        return (sb << 15) | INF
    total = (-ma if sa else ma) + (-mb if sb else mb)
    if total == 0:
        return encode(sa if sa == sb else 0, Fraction(0))      # x + (-x) = +0
    return encode(1 if total < 0 else 0, abs(total))


def fp_addsub(op, a, b):
    return fp_add(a, b ^ (op << 15))                           # a - b = a + (-b)


def make(sign, exp, frac):
    return (sign << 15) | (exp << 10) | frac


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 200_000
    rng = random.Random(1)
    tests = []                                                 # (op, a, b)

    # 1) special x special, both ops
    tests += [(op, a, b) for op in (0, 1) for a in SPECIAL for b in SPECIAL]

    # 2) every a against every special b, the op alternates so both get covered
    tests += [((a + j) & 1, a, b) for a in range(1 << 16) for j, b in enumerate(SPECIAL)]

    # 3) uniform random patterns
    for _ in range(n):
        tests.append((rng.getrandbits(1), rng.getrandbits(16), rng.getrandbits(16)))

    # 4) exponents close together (shifts of 0..12), the alignment cases
    for _ in range(n):
        ea = rng.randint(8, 22)
        eb = min(30, max(1, ea + rng.randint(-12, 12)))
        tests.append((rng.getrandbits(1),
                      make(rng.getrandbits(1), ea, rng.getrandbits(10)),
                      make(rng.getrandbits(1), eb, rng.getrandbits(10))))

    # 5) near cancellation: effective subtraction of almost equal numbers
    for _ in range(n):
        op = rng.getrandbits(1)
        sa, ea, fa = rng.getrandbits(1), rng.randint(1, 30), rng.getrandbits(10)
        eb = min(30, max(1, ea + rng.choice([-1, 0, 0, 0, 1])))
        fb = (fa + rng.randint(-8, 8)) & 0x3FF
        tests.append((op, make(sa, ea, fa), make(sa ^ op ^ 1, eb, fb)))

    # 6) subnormals and the smallest normals, including the crossing
    for _ in range(n):
        tests.append((rng.getrandbits(1),
                      make(rng.getrandbits(1), rng.randint(0, 2), rng.getrandbits(10)),
                      make(rng.getrandbits(1), rng.randint(0, 2), rng.getrandbits(10))))

    # 7) very different exponents (shift of 11 or more, sticky bit)
    for _ in range(n):
        ea = rng.randint(12, 30)
        eb = rng.randint(0, ea - 11)
        tests.append((rng.getrandbits(1),
                      make(rng.getrandbits(1), ea, rng.getrandbits(10)),
                      make(rng.getrandbits(1), eb, rng.getrandbits(10))))

    with open("../sim/txts/fp16_addsub_vectors.txt", "w") as f:
        for op, a, b in tests:
            f.write(f"{op:x} {a:04x} {b:04x} {fp_addsub(op, a, b):04x}\n")
    print(f"wrote {len(tests)} vectors to fp16_addsub_vectors.txt")


if __name__ == "__main__":
    main()
