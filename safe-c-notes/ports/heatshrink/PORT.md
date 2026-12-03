# heatshrink in Safe C

[heatshrink](https://github.com/atomicobject/heatshrink) (7d419e1, ISC) is LZSS compression for microcontrollers. Its decoder reads
whatever a device is sent. Ported in static mode (`HEATSHRINK_DYNAMIC_ALLOC 0`), as it is used on devices: buffers inside the struct,
no `malloc`. `original/` is the code as it was, with the same setting.

| | |
|---|---|
| Unchanged code under `-fsafe-c` | 4 errors in 971 lines, all one thing: the output buffer's length is not tied to its pointer |
| Port | `__counted_by` on the four buffer parameters and on the output struct, which became a `_View`; one local for a count that was reused. No `__unsafe` |
| Against the original (`run.sh`) | 400 rounds: compress, decompress, and decompress damaged and random bytes, in random chunk sizes: 1,600 of 1,600 the same, every round trip gives the data back |
| Original under ASan and UBSan | no errors on the same input |
| Speed (1 MB, `-O2`) | compress 37 ms against 33; decompress 9 against 10 |

## Static bounds (2026-12-03)

The decoder builds with static bounds: every access is proven at compile time and no check runs. The encoder still
builds with `-fsafe-c-bounds=runtime` (17 unproven sites: the match search follows `index[]` chains whose entries the
prover cannot bound, and copies at a computed offset).

| | |
|---|---|
| Unproven sites, decoder | 5 before; 4 with the same prover and no source changes; 0 after |
| Contracts | `_Invariant(input_index <= input_size && input_size <= 32)` on `heatshrink_decoder` (static allocation only), `_Invariant(output_size <= buf_size)` on `output_info` |
| Other changes | `output_info` holds the output count itself, copied to `*output_size` after each step; `get_bits` tests `input_index == input_size` (the same test as `input_size == 0`, since both reset together); `sink` copies byte by byte, checking room at each byte (`input_size + n <= 32` relates three values); `reset` clears the index before the size; `push_byte` checks room (its callers checked before calls the prover does not see through) |
| Against the original (`run.sh`) | the same 1,600 of 1,600 |
