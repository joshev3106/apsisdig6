#!/usr/bin/env python3
"""Golden model multiplier signed N-bit (tema 05).

Tiga model dibandingkan:
  1. ref   : a * b (referensi matematis)
  2. bw    : Baugh-Wooley, mengikuti struktur array_mult.sv (bit-accurate)
  3. booth : radix-4 Booth, mengikuti struktur booth4_mult.sv (bit-accurate)

Pemakaian:
  python3 tb/golden_model.py            # N=12 (default RTL)
  python3 tb/golden_model.py 8          # N lain (genap)
Keluaran: ringkasan PASS/FAIL dan tb/golden_vectors.csv (corner case).
"""
import csv, os, random, sys

N = int(sys.argv[1]) if len(sys.argv) > 1 else 12
assert N % 2 == 0 and N >= 4, "N harus genap dan >= 4 (syarat Booth radix-4)"
W = 2 * N
MASK = (1 << W) - 1


def to_signed(x, bits):
    x &= (1 << bits) - 1
    return x - (1 << bits) if x >> (bits - 1) else x


def bit(v, i):
    return (v >> i) & 1


def ref(a, b):
    return a * b


def bw(a, b):
    """Baugh-Wooley: akumulasi N baris, suku MSB dibalik, koreksi 2^N + 2^(2N-1)."""
    acc = (1 << N) | (1 << (W - 1))
    for i in range(N):
        row = 0
        for j in range(N):
            t = bit(a, j) & bit(b, i)
            if (i == N - 1) ^ (j == N - 1):
                t ^= 1
            row |= t << (i + j)
        acc = (acc + row) & MASK
    return to_signed(acc, W)


def booth(a, b):
    """Radix-4 Booth: N/2 partial product dari tiga bit b (b[-1] = 0)."""
    a1 = to_signed(a, N) & MASK
    a2 = (a1 << 1) & MASK
    b_ext = (b & ((1 << N) - 1)) << 1
    acc = 0
    for k in range(N // 2):
        g = (bit(b_ext, 2 * k + 2), bit(b_ext, 2 * k + 1), bit(b_ext, 2 * k))
        if g in ((0, 0, 0), (1, 1, 1)):
            pp = 0
        elif g in ((0, 0, 1), (0, 1, 0)):
            pp = a1
        elif g == (0, 1, 1):
            pp = a2
        elif g == (1, 0, 0):
            pp = (-a2) & MASK
        else:
            pp = (-a1) & MASK
        acc = (acc + (pp << (2 * k))) & MASK
    return to_signed(acc, W)


lo, hi = -(1 << (N - 1)), (1 << (N - 1)) - 1
corner = [(0, 0), (hi, hi), (lo, hi), (lo, lo), (-1, -1), (-5, 7), (3, 4), (lo, -1), (hi, -1), (1, lo)]

if N <= 8:
    pairs = [(x, y) for x in range(lo, hi + 1) for y in range(lo, hi + 1)]
    mode = "eksaustif"
else:
    random.seed(1)
    pairs = [(random.randint(lo, hi), random.randint(lo, hi)) for _ in range(20000)]
    mode = "acak 20000 vektor (seed 1)"
pairs = corner + pairs

err = 0
for x, y in pairs:
    r = ref(x, y)
    if bw(x & ((1 << N) - 1), y & ((1 << N) - 1)) != r or booth(x, y) != r:
        err += 1
        if err <= 5:
            print("MISMATCH", x, y, r)

os.makedirs(os.path.dirname(os.path.abspath(__file__)) or ".", exist_ok=True)
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "golden_vectors.csv")
with open(out, "w", newline="") as f:
    w = csv.writer(f, lineterminator="\n")
    w.writerow(["a", "b", "expected"])
    for x, y in corner:
        w.writerow([x, y, ref(x, y)])

print(f"N={N}  mode={mode}  vektor={len(pairs)}  error={err}")
print("PASS" if err == 0 else "FAIL")
print("corner case ->", out)
sys.exit(1 if err else 0)
