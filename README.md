# Checking the checkers of zeta23

[zeta23](https://github.com/anthropics/formal-math/tree/main/zeta23) is a 102,000-line Lean proof published by Anthropic in August 2026. Programs check it, since no person could reread it line by line. I looked at those programs and found two problems, both still present on 30 December 2026.

1. The second proof checker is out of date. It accepts 4 invalid files out of 19, and 3 of them are proofs of `False`.
2. The script for repeating the check at home uses a wrapper that rejects the arguments it receives. The wrapper's own test still passes.

The theorem is not in question. Both problems are in the tools around it.

The full report, written for readers who have never used Lean, is in Italian: [RELAZIONE.md](RELAZIONE.md).

## Run it yourself

You need Linux, git, a C compiler and [Rust](https://rustup.rs). Lean is not needed.

```bash
bash run.sh
```

The script downloads pinned versions, repeats both checks and compares the results with `expected/`. It uses about 100 MB in `work/`, plus about 600 MB for Rust if you don't have it.

## 1. An old checker accepts proofs of False

A zeta23 proof counts as verified when two independent programs accept it: Lean's own kernel and [NanoDa](https://github.com/ammkrn/nanoda_lib). The formal-math CI uses NanoDa `68d5ca9` (4 March 2026) by default, for zeta23 and for three other projects: 3sum-apsp, eth and vp-vnp.

I ran it on the 19 ready-made invalid files in the [Lean Kernel Arena](https://github.com/leanprover/lean-kernel-arena), a public test suite for proof checkers.

| NanoDa version | Rejected | Wrongly accepted |
| --- | --- | --- |
| `68d5ca9`, 4 March 2026 | 15 | 4 |
| `0da9f98`, 7 November 2026 | 19 | 0 |

The bugs were already known and fixed upstream. This repository shows that the version still in use has them. The two newest projects in formal-math already use `0da9f98`.

## 2. The wrapper and its test have drifted

`zeta23/scripts/landrun-wrapper.sh` adds a `--` separator to the commands sent by Comparator, the program that runs the verification. Since [30 July 2026](https://github.com/leanprover/comparator/commit/9badaf4) Comparator adds that separator itself, and the version zeta23 uses already does. The wrapper stops:

```
error: unrecognized Landrun option --; update scripts/landrun-wrapper.sh
```

Its test passes because the sample arguments were never updated. The template zeta23 was copied from had the same bug and [fixed it on 21 September](https://github.com/PalomarRegistry/PalomarTemplate/commit/d06eea17a234d0936798a78fa23f8a69e80374a7).

## Limits

- The 4 accepted files are hand-made or bypass Lean's kernel. They are not a way to get a false theorem through the whole pipeline.
- I tested the two parts separately. I did not run the full zeta23 verification, which takes hours and a lot of memory.
- The official CI does not use the wrapper, so the second problem does not affect it.
- This is not about the proof of the Riemann hypothesis announced in November 2026. One of its [independent checks](https://mrubinst.github.io/grh-lean-verification/) used NanoDa `0da9f98`.

## Files

- `run.sh`: repeats both checks
- `expected/`: the results you should get
- `screenshots/`: my runs on Debian 12, 30 December 2026
- `RELAZIONE.md`: the full report, in Italian


