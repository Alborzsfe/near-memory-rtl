"""Deterministic input and golden output generator, dependency free."""
import random
import csv
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]


def reduce_words(memory, base, count, stride, threshold):
    addresses = [base + i * stride for i in range(count)]
    if any(not 0 <= a < len(memory) for a in addresses):
        return 1, 0, 0, 0
    selected = [memory[a] for a in addresses if memory[a] >= threshold]
    # Interleaving permits 4/2/1 issue for strides odd/2 mod 4/0 mod 4.
    # This independent closed form is only valid for a regular stride.
    width = 4 if stride % 2 else (2 if stride % 4 == 2 else 1)
    return 0, sum(selected), len(selected), (count + width - 1) // width


def main():
    rng = random.Random(4127)
    memory = [rng.randrange(65536) for _ in range(1024)]
    memory[0], memory[1], memory[1023] = 0, 65535, 65535
    cases = [(0, 0, 0, 0), (1024,1,1,0), (1023,2,1,0),
             (1023,16,0,65535), (0,1024,1,0), (1,511,2,32768),
             (0,256,4,0), (0,1,1,65535), (1,1,1,65535),
             (65535,65535,65535,0), (0,65535,0,0)]
    for _ in range(300):
        stride = rng.randint(0, 10)
        base = rng.randrange(1024)
        max_count = (1023 - base) // stride + 1 if stride else 200
        cases.append((base, rng.randint(0,max_count),stride,rng.randrange(65536)))
    tests = ROOT / "tests"
    tests.mkdir(exist_ok=True)
    with (tests / "memory.hex").open("w") as f:
        for word in memory:
            f.write(f"{word:04x}\n")
    with (tests / "cases.txt").open("w") as f:
        for case in cases:
            expected = reduce_words(memory,*case)
            f.write(" ".join(map(str, (*case,*expected)))+"\n")
    with (ROOT/"results"/"model.csv").open("w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["stride","count","selected","scalar_scan_cycles","banked_scan_cycles","cpu_payload_words_16bit","near_memory_result_words_16bit"])
        for stride in (0,1,2,3,4,8):
            count = 128
            error,total,selected,cycles = reduce_words(memory,0,count,stride,32768)
            assert not error
            w.writerow([stride,count,selected,count,cycles,count,5])
    print(f"Generated {len(cases)} deterministic reference cases and model.csv")

if __name__ == "__main__":
    main()
