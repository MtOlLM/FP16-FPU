import random
import sys

from gen_addsub_vectors import fp_addsub
from gen_mul_vectors import fp_mul, SPECIAL
from gen_div_vectors import fp_div

REF = {
    0: lambda a, b: fp_addsub(0, a, b),
    1: lambda a, b: fp_addsub(1, a, b),
    2: fp_mul,
    3: fp_div,
}


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 1_000_000
    rng = random.Random(1)
    tests = []                                                 # (op, a, b)

    # 1) special x special, every op
    tests += [(op, a, b) for op in range(4) for a in SPECIAL for b in SPECIAL]

    # 2) random pairs for every op, every second one with exponents near the bias
    for op in range(4):
        for i in range(n):
            a, b = rng.getrandbits(16), rng.getrandbits(16)
            if i & 1:
                a = (a & 0x83FF) | (10 + ((a >> 10) & 0x1F) % 11) << 10
                b = (b & 0x83FF) | (10 + ((b >> 10) & 0x1F) % 11) << 10
            tests.append((op, a, b))

    # mix the ops so that consecutive operations differ
    rng.shuffle(tests)

    with open("../sim/txts/fp16_fpu_vectors.txt", "w") as f:
        for op, a, b in tests:
            f.write(f"{op:x} {a:04x} {b:04x} {REF[op](a, b):04x}\n")
    print(f"wrote {len(tests)} vectors to fp16_fpu_vectors.txt")


if __name__ == "__main__":
    main()
