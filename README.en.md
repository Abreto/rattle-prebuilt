# Rattle prebuilt

[简体中文](README.md) · [Download](https://github.com/Abreto/rattle-prebuilt/releases/tag/build-3237c1496) · [Checksums](SHA256SUMS) · [Build record](docs/build.md) · [Upstream guide](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/GUIDE.md)

An unofficial build of [Anthropic's Rattle compiler](https://github.com/anthropics/rattle/commit/3237c1496bb7566637d2bacf51c67d8c984d4e56) for **x86-64 Linux with AVX2**. Skip the hours-long bootstrap and check the proofs for your program and its dependencies locally. Both archives contain the same compiler, build information and license notices.

> Research preview, independent of Anthropic. The compiler executable itself is unverified. Use trusted inputs only. See the [upstream threat model](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/THREAT_MODEL.md).

**Compatibility** · On Debian 12 (Linux 6.1.0-31-amd64), [4,091 of 4,092 upstream tests passed](docs/build.md#upstream-tests). The sole failure was `//tests/alignment:standalone_8_mib_test`. We reproduced it intermittently on the same host. The [upstream machine model](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/THREAT_MODEL.md#the-machine) assumes x86-64-v3 and Linux 6.18 behavior. The same alignment program passed 100/100 launches in a Linux 6.18 guest. [See the kernel comparison](docs/build.md#kernel-comparison).

All 307 [compiler checks](docs/build.md#compiler-checks--编译器检查) passed in a separate run. The compiler binary itself is still unverified.

**Compression experiment** · [How can 27 bytes and 28 bytes both be right?](docs/zlib.md) Run two upstream Rattle compressors and compare the decoded bytes using Python zlib.

## Quick start

Use a path without spaces on x86-64 Linux with AVX2. You need Bash, Git, curl, GNU tar, coreutils, gzip or zstd, GCC and G++. Allow about 16 GiB of RAM and 10 GB of disk space.

```bash
git clone https://github.com/Abreto/rattle-prebuilt.git
cd rattle-prebuilt
./demo.sh
```

```text
Hello, Rattle!
41 + 1 = 42
```

[demo.sh](demo.sh) checks the SHA-256 of the compiler and Bazel 9.3.1, fetches the pinned upstream commit and runs `//learn/hello`. The first run downloads dependencies and checks the standard library proofs locally. Our Bazel repository cache reached about 1.5 GiB. One fresh run took 11 min 52 s including downloads. The next run took 22 s. On another cold run, Bazel alone took 32 min. [See both measurements](docs/build.md#first-run--首次运行示例). Network speed and available CPU time matter. The compiler, checkout and cache live under `rattle-linux/` and `toolchain/`. To use a local copy of the official Bazel binary, start with `RATTLE_BAZEL=/path/to/bazel-9.3.1 ./demo.sh`.

From an unmodified example, run `./tests/proof.sh` to reproduce both errors below in a temporary copy. To run an upstream test, try `./demo.sh test //tests/programs/cat:cat_test`.

## What a caller can prove

Does `increment(41)` return 42? In [this example](examples/contract/src/main.rt), the body is always `x + 1`. Only the specifications change. Run `./tests/contract.sh` to reproduce all three builds.

| Guarantee of `increment` | Claim in `answer` | Observed result |
| --- | --- | --- |
| `result ≡ x + 1` | `result ≡ 42` | Prints `answer = 42` |
| `x < result` | `result ≡ 42` | Proof fails with the counterexample 43 |
| `x < result` | `41 < result` | Prints `answer = 42` |

Think of a Hoare triple `{P} C {Q}`. The caller establishes the precondition P. The function body C must establish Q on normal return. When Rattle proves a caller, it uses the callee's contract. The weaker guarantee allows 43, so the second build fails before execution. In all three builds the computation is identical. See the [program logic](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/logic/README.md#big-ideas).

## Download problems

- Check `uname -sm` and `grep -w avx2 /proc/cpuinfo`. This binary runs on x86-64 Linux with AVX2. There is no native macOS or ARM build here.
- With a slow connection, download one compiler archive from [Releases](https://github.com/Abreto/rattle-prebuilt/releases/tag/build-3237c1496). Run `./install.sh --archive /path/to/file.tar.gz`, then `./demo.sh`. The automatic source archives contain only this repository.
- Within one run, interrupted compiler and Bazel downloads retry from the last byte if the server accepts ranges. Temporary partial files are discarded when the script exits.
- If Bazel loses its connection, rerun `./demo.sh` to reuse completed downloads. First use still needs network access for upstream sources and dependencies.
- On a hash mismatch, download a fresh copy and compare it against [SHA256SUMS](SHA256SUMS).

## Install only the compiler

Run `./install.sh` in the cloned repository for a 33 MiB zstd download or a 44 MiB gzip download.

The installer verifies the archive before extracting it, checks the compiler's SHA-256 and writes to a new `rattle-linux/` directory. It does not require sudo or edit your shell profile. For a local archive, run `./install.sh --archive path/to/file.tar.gz NEW_DIRECTORY`.

## Manual setup

Skip this section if you used `./demo.sh`. To manage your own upstream checkout, run `./install.sh` first. Then use Bazel 9.3.1 (or Bazelisk as `bazel`) from the root of this repository.

```bash
git clone https://github.com/anthropics/rattle.git upstream
git -C upstream checkout --detach 3237c1496bb7566637d2bacf51c67d8c984d4e56
cp -R rattle-linux upstream/rattle/build
cp -R examples upstream/rattle/learn
cd upstream/rattle
bazel run //learn/hello
```

## Break a proof

Open [main.rt](examples/hello/src/main.rt). The caller must establish `x < 255` for an 8-bit unsigned integer. The function must return exactly `x + 1`. A [one-line AnTT file](examples/hello/proofs/Lib.antt) selects the standard proof tactic.

Try replacing the body of `increment` in `examples/hello/src/main.rt` with these two lines. For the manual setup, edit `learn/hello/src/main.rt` in your upstream workspace.

```rattle
let next = x + 1;
if next < 255 { next } else { x }
```

Run `./demo.sh` again (or `bazel build //learn/hello` for the manual setup). The example call at 41 would still return 42, but the build fails. Rattle shows the counterexample **x = 254**. The function computes 255, then returns 254. Restore the original body and try calling `increment(255)` instead. Now the caller fails its precondition.

## Reproduce the build

From the root of this repository, with rustup, GCC, GNU tools, network access and at least 32 GiB of RAM, choose two unused directories.

```bash
./scripts/reproduce.sh ./rebuild
./scripts/package.sh ./rebuild/source ./dist
```

The first command runs the original upstream bootstrap. The second requires gzip and zstd. The first bootstrap on Debian 12 took about 3 h 51 min. Stages 4 and 5 matched byte for byte. A [second bootstrap in a fresh directory on the same machine](docs/build.md#second-bootstrap) reproduced the compiler, both release archives and the checksum file exactly. The license collector ran separately on that rebuild. The extracted compiler has this SHA-256.

```text
f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0
```

The [notice collector](scripts/notices.sh) uses AnTT's lockfile for license lookup because a fresh Cargo resolution rejects the yanked `serde_core 1.0.229`. This affects only license collection. The compiler source is unchanged.

Repository scripts and examples use [Apache-2.0](LICENSE). Keep the entire `notices/` tree with redistributions. The included components retain their own licenses.
