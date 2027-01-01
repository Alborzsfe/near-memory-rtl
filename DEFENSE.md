# Explain the project in an interview

1. Why is memory movement important? A CPU may need to move many values merely to calculate a small aggregate. If reduction happens near memory, the host could receive only the aggregate, provided data is already resident there.
2. What is a bank? A separate logical array capable of independent access. Here address modulo four selects it. Parallel bank accesses are modeled, not measured on DRAM.
3. What makes stride 4 slower than stride 1? Addresses 0,1,2,3 go to different banks; addresses 0,4,8,12 all go to bank 0. The first conflicting request waits.
4. How does the module avoid losing data? Every cycle it advances by the actual issued count, not a fixed four. It accumulates only the qualified values. It refuses new commands while scanning or holding a result.
5. Explain the FSM: IDLE -> SCAN -> RESULT -> IDLE. Zero-count and invalid commands bypass SCAN.
6. Why a wide accumulator? Summing many 16-bit elements can exceed 16 bits. A 64-bit output handles the full range.
7. How are the results verified? A software oracle directly filters the specified memory addresses. An explicit scheduler cross-checks the mathematical stride formula; RTL testbench compares results and elapsed SCAN cycles and tests output backpressure.
8. What is not demonstrated? Real DRAM bandwidth, power, area on a device, FPGA timing or general-purpose near-memory computing.
9. Practice: derive the bank sequence for base 1, stride 6, count 5. It visits banks 1,3,1,3,1; the modeled scan takes three cycles.
10. Extend one part yourself: add a minimum reduction operation or compare a reordered issue policy; add tests and explain the difference before discussing in an application.
