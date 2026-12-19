# Rattle prebuilt

[简体中文](README.md) · [Download](https://github.com/Abreto/rattle-prebuilt/releases/tag/build-3237c1496) · [Checksums](SHA256SUMS) · [Upstream guide](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/GUIDE.md)

An unofficial build of [Anthropic's Rattle compiler](https://github.com/anthropics/rattle/commit/3237c1496bb7566637d2bacf51c67d8c984d4e56) for **x86-64 Linux with AVX2**. Skip the hours-long bootstrap and check the proofs for your program and its dependencies locally. Both archives contain the same compiler, build information and license notices.

> Research preview, independent of Anthropic. The compiler executable itself is unverified. Use trusted inputs only. See the [upstream threat model](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/THREAT_MODEL.md).

**Compatibility** · Hello and `cat_test` passed on Debian 12 (Linux 6.1.0-31-amd64). The upstream `//tests/alignment:standalone_8_mib_test` failed intermittently on that host. The [upstream machine model](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/THREAT_MODEL.md#the-machine) assumes x86-64-v3 and Linux 6.18 behavior. The cause of the failure is still open.

## Install the compiler

You need Bash, Git, curl, GNU tar, coreutils and either zstd (33 MiB) or gzip (44 MiB).

```bash
git clone https://github.com/Abreto/rattle-prebuilt.git
cd rattle-prebuilt
./install.sh
```

The installer verifies the archive before extracting it, checks the compiler's SHA-256 and writes to a new `rattle-linux/` directory. It does not require sudo or edit your shell profile. For a local archive, run `./install.sh --archive path/to/file.tar.gz NEW_DIRECTORY`.

## Run your first proof

The following commands start in this repository. They need GCC, Bazel 9.3.1 (or Bazelisk as `bazel`), network access and about 16 GiB of RAM. Allow several minutes for the first build. Use a fresh checkout.

```bash
git clone https://github.com/anthropics/rattle.git upstream
git -C upstream checkout --detach 3237c1496bb7566637d2bacf51c67d8c984d4e56
cp -R rattle-linux upstream/rattle/build
cp -R examples upstream/rattle/learn
cd upstream/rattle
bazel run //learn/hello
```

Expected output

```text
Hello, Rattle!
41 + 1 = 42
```

Open [main.rt](examples/hello/src/main.rt). The caller must establish `x < 255` for an 8-bit unsigned integer. The function must return exactly `x + 1`. A [one-line AnTT file](examples/hello/proofs/Lib.antt) selects the standard proof tactic.

Try replacing the body of `increment` in `learn/hello/src/main.rt` with these two lines.

```rattle
let next = x + 1;
if next < 255 { next } else { x }
```

Run `bazel build //learn/hello` again. The example call at 41 would still return 42, but the build fails. Rattle shows the counterexample **x = 254**. The function computes 255, then returns 254. Restore the original body and try calling `increment(255)` instead. Now the caller fails its precondition.

## Reproduce the build

From the root of this repository, with rustup, GCC, GNU tools, network access and at least 32 GiB of RAM, choose two unused directories.

```bash
./scripts/reproduce.sh ./rebuild
./scripts/package.sh ./rebuild/source ./dist
```

The first command runs the original upstream bootstrap. The second requires gzip and zstd. On Debian 12 the bootstrap took about 3 h 51 min. Stages 4 and 5 matched byte for byte. The upstream `//tests/programs/cat:cat_test` passed. The extracted compiler has this SHA-256.

```text
f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0
```

The [notice collector](scripts/notices.sh) uses AnTT's lockfile for license lookup because a fresh Cargo resolution rejects the yanked `serde_core 1.0.229`. This affects only license collection. The compiler source is unchanged.

Repository scripts and examples use [Apache-2.0](LICENSE). Keep the entire `notices/` tree with redistributions. The included components retain their own licenses.
