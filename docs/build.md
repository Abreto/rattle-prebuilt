# Build record · 构建记录

[English guide](../README.en.md) · [中文说明](../README.md) · [Release](https://github.com/Abreto/rattle-prebuilt/releases/tag/build-3237c1496) · [SHA256SUMS](../SHA256SUMS)

## First bootstrap · 首次自举

The build used a clean checkout of [anthropics/rattle at `3237c1496`](https://github.com/anthropics/rattle/tree/3237c1496bb7566637d2bacf51c67d8c984d4e56), its original [bootstrap.sh](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/bootstrap.sh) and no prebuilt Rattle compiler. Debian 12, Linux 6.1.0-31-amd64, 24 logical CPUs available, Rust nightly-2026-08-15 (`d453bdd8f`), target `x86_64-unknown-linux-musl`. Bazel 9.3.1 was used for the examples and tests.

从上游源码和 AnTT 启动，未使用预编译的 Rattle。下表按各阶段输出文件的修改时间估算，时间从启动 `bootstrap.sh` 起累计。下载预编译包后可跳过这几小时，程序和库的证明仍在本地检查。

Cumulative times are approximate, measured from the start of `bootstrap.sh` to each output file's timestamp. They include Stage 0 (building AnTT).

| [Stage](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/bootstrap/README.md#stages) | Output · 产物 | Elapsed · 累计用时 |
| --- | --- | ---: |
| 1 | First compiler without the prover · 首个编译器，尚无证明器 | 2 h 32 min |
| 2 | Compiler with the prover · 带证明器的编译器 | 3 h 33 min |
| 3 | Development build · 开发版 | 3 h 45 min |
| 4 | First O3 build · 首轮 O3 优化 | 3 h 49 min |
| 5 | Second O3 build · 再次以 O3 优化 | 3 h 51 min |

Stage 4, Stage 5 and the extracted release executable matched byte for byte. The compiler is 111,869,920 bytes. Its SHA-256 is

```text
f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0  rattle
```

## Check the downloads · 核对下载

Both release archives and the checksum file were downloaded anonymously and compared with the originals. Both formats installed successfully. [Installer tests](../tests/installer.sh) also checked that a truncated archive, an existing destination and a dangling symlink were rejected.

两个压缩包和校验文件均已从发布页匿名回下载，逐字节核对一致。要同时复核两种格式，把两个压缩包下载到同一目录，回到本仓库根目录执行以下命令。需要 GNU 工具、gzip 和 zstd。

With both archives in one directory, run these commands from the root of this checkout on x86-64 Linux with AVX2, GNU tools, gzip and zstd.

```bash
downloads=/path/to/downloads
(cd "$downloads" && sha256sum --check -) < SHA256SUMS
./tests/installer.sh "$downloads"
```

## Rebuild · 从源码复现

Use a machine with at least 32 GiB RAM, Git, rustup with its normal Cargo and rustc proxies, GCC, Bash 4.4+, GNU tools, gzip, zstd and network access. The scripts require new output directories. The release used GNU tar 1.34, gzip 1.12 and zstd 1.5.4. Compression tool versions can affect archive bytes.

两个输出目录都应尚不存在。复建脚本会在目标目录里单独安装 Rust 工具链。原始包用 GNU tar 1.34、gzip 1.12 和 zstd 1.5.4 生成。换用其他版本的压缩工具，归档文件的字节可能变化，编译器和压缩包要分开核对。

```bash
./scripts/reproduce.sh ./rebuild
./scripts/package.sh ./rebuild/source ./dist
(cd dist && sha256sum --check -) < SHA256SUMS
```

The [notice collector](../scripts/notices.sh) reuses the pinned AnTT lockfile for license lookup because `serde_core 1.0.229` was yanked. This step happens after the compiler hash check. The [packager](../scripts/package.sh) checks the license tree, adds the upstream root LICENSE and NOTICE, and normalizes ownership, permissions, order and timestamps.

上游收集许可证时从空锁文件解析依赖，会遇到被撤回的 `serde_core 1.0.229`。这里仅在收集声明时复用 AnTT 的锁文件，保留原版编译器源码。请随编译器保留完整的 `notices/` 目录。

### Second bootstrap

On 2026-12-20 a second bootstrap from `3237c1496` on the same workstation produced the same compiler. It used a new checkout and separate Rust and Cargo directories. Five Rust toolchain downloads were preseeded. Cargo fetched its dependencies again. No compiled AnTT or Rattle artifacts were reused. The compiler took about 5 h 23 min to bootstrap while the workstation also ran the tests below.

This run started with an earlier version of the script. After the compiler comparisons passed, the original upstream notice collector exited with code 1 on the yanked crate described above. We ran [the current notice collector](../scripts/notices.sh) separately on the unchanged checkout, then [packaged](../scripts/package.sh) the results. The license tree passed the packager’s content check. We compared the files using `cmp` and checked both archive hashes against the published [SHA256SUMS](../SHA256SUMS).

2026-12-20 在同一台工作站的新目录从相同上游提交复建。独立的 Rust 和 Cargo 目录中预置了五份 Rust 工具链下载文件。Cargo 重新下载依赖，未复用上次编译的 AnTT 或 Rattle 产物。同期工作站还在跑下文的两组检查，第二次自举约 5 小时 23 分。

这次复建启动时用的是较早的脚本。编译器比对通过后，上游许可收集步骤因上文所述的依赖撤回而退出，退出码为 1。随后在同一份未改动的上游源码上单独运行仓库现有的许可收集脚本，通过许可目录校验后重新打包。下表记录与首发文件逐字节比较的结果。跨机器复建仍待验证。

| Compared with release · 与首发对比 | Bytes · 字节 | Result · 结果 |
| --- | ---: | --- |
| Stage 4, stage 5 and final `rattle` | 111,869,920 each | Identical · 一致 |
| `rattle-3237c1496-x86_64-linux.tar.gz` | 46,033,643 | Identical · 一致 |
| `rattle-3237c1496-x86_64-linux.tar.zst` | 34,289,672 | Identical · 一致 |
| `SHA256SUMS` | 207 | Identical · 一致 |

## First run · 首次运行示例

We measured two runs on the same host with separate, empty Bazel caches. Both fetched dependencies and checked proofs locally. A bootstrap and the upstream tests were running at the same time. Differences in network throughput and host load make these timings unsuitable for comparing download methods.

同一台工作站，两次分别使用空的 Bazel 缓存。同期还有源码复建和上游测试，网络和可用资源会变。下表区分脚本总用时和 Bazel 自报时间。

| Starting point · 起点 | Bazel | Total · 总用时 |
| --- | ---: | ---: |
| Local archive and Bazel already available · 预置压缩包与 Bazel | 1,921 s | Not measured · 未计时 |
| Fresh `./demo.sh` including compiler and Bazel downloads · 全新目录联网下载 | 624 s | 11 min 52 s |
| Same command again in the second directory · 第二个目录立即重跑 | 19 s | 22 s |

Both cold runs completed 59 actions. The two builds of Hello matched byte for byte, as did the two builds of the original [contract example](hoare.md). With the second cache, all three builds in `./tests/contract.sh` took 79 seconds together, including the expected proof failure.

两次冷启动均完成 59 项操作。分别比较两套环境生成的 Hello 和原版契约示例，两个程序各自逐字节一致。复用第二套缓存，三次契约实验共用 79 秒，含一次预期的证明失败。

## Upstream tests

We ran the first [upstream test command](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/README.md#testing) with the published compiler on Debian 12, Linux 6.1.0-31-amd64. Dependencies were fetched beforehand. The run used ten Bazel jobs in a network-isolated environment, with a separate compiler bootstrap running on the same host.

在 Debian 12、Linux 6.1.0-31-amd64 上，用发布的编译器按上游说明跑第一组检查，包含测试以及逻辑、库和示例的证明。预取依赖后断网运行，Bazel 并发数为 10。同期同一台工作站还在从源码重新自举。

```bash
bazel test --define checked=off //...
```

| Test results · 测试结果 | Count · 数量 |
| --- | ---: |
| Passed in this run · 本次执行通过 | 4,090 |
| Passed from the earlier local smoke test · 复用本地 `cat_test` 结果 | 1 |
| Failed · 失败 | 1 |
| Total · 总计 | 4,092 |

Bazel reported 4,091 passes, one failure and exit code 3 in 12,831 seconds. The only failure was [`//tests/alignment:standalone_8_mib_test`](#kernel-comparison) with process exit code 2. The separate compiler proof checks are outside this count.

Bazel 共报告 4,091 项通过、1 项失败，退出码 3，约 3 小时 34 分。唯一失败的是下方对照过的 8 MiB 对齐测试，测试程序退出码为 2。单独运行的编译器证明检查不计入这 4,092 项。

### Compiler checks · 编译器检查

```bash
bazel test //compiler:proved //compiler:verdicts
```

In a separate run under the same offline setup, all 307 test targets passed. Bazel executed 304 and reused three local results (`//compiler:lemmas_test`, `//tools/tracer:tracer_verdict_test`, `//tools/tracer/trace:trace_test`). The run took 4,140 seconds and exited with code 0. The checks cover the upstream proof and verdict targets. The compiler executable remains part of the [trusted computing base](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/THREAT_MODEL.md).

同一断网环境下单独运行上游编译器检查，307 项全部通过。其中 304 项本轮执行，3 项复用上面列出的本地结果。耗时约 69 分钟，退出码为 0。检查对象是这两个上游目标涉及的证明和测试。使用编译器时，仍需信任手里的可执行文件。

## Kernel comparison

The upstream [`//tests/alignment:standalone_8_mib_test`](https://github.com/anthropics/rattle/tree/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/tests/alignment) returned 2 on the build host. It links a stand-alone program with deliberately over-aligned data. We linked that test program once more and launched the **same file** 100 times per environment, passing `8388608` each time. Each row counts process exits for this one program. The guest runs used QEMU 7.2.22 TCG, one virtual CPU, the same initramfs, no network and no disk.

上游测试特意要求 8 MiB 对齐。表中数字是同一个测试程序在三个环境里分别启动 100 次的结果。两台模拟机使用相同的虚拟硬件和初始化文件系统，只换了来宾内核。Hello 和契约示例在三个环境里都输出了预期的 42。来宾中运行的是编译好的程序，完整 Bazel 测试在工作站上进行。

| Environment · 环境 | Kernel · 内核 | Exit 0 · 通过 | Exit 2 · 失败 |
| --- | --- | ---: | ---: |
| Debian 12 host | 6.1.0-31-amd64 | 28 | 72 |
| Debian kernel in QEMU | 6.1.0-31-amd64 | 1 | 99 |
| Alpine kernel in QEMU | 6.18.60-0-virt | 100 | 0 |

The test program's SHA-256 was `13ce94b07e3bad9a61fb792393991a61c6c055dfb6d64f5e83c995b15c5b136c`. It is a static PIE with a `PT_LOAD` segment requesting `0x800000` alignment. The released compiler's own load segments request `0x1000`. Linux [changed static PIE alignment handling](https://github.com/torvalds/linux/commit/3545deff0ec7a37de7ed9632e262598582b140e9) in the [6.11 cycle](https://github.com/torvalds/linux/commit/72fda6c8e553699f6ba8d3ddc34f0bbe7a5898df). These observations are consistent with that change. Kernel configurations and distribution patches also differ, so the experiment does not isolate a specific commit.

这一现象与 Linux 6.11 合入的静态 PIE 装载对齐改动吻合。内核配置和发行版补丁也存在差异，无法将差异单独归因于某次提交。该结果仅覆盖这个测试程序。

## Scope · 验证范围

Hello, the three contract experiments and `//tests/programs/cat:cat_test` behaved as expected on the build host. See the [contract walkthrough](hoare.md) and [boundary cases](first-proof.md).

工作站上实测通过了 Hello 和 `cat_test`，三次契约实验和两个边界反例符合预期。

Matching bytes establish agreement between those files. The [upstream threat model](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/THREAT_MODEL.md) still applies. The executable itself is unverified. Use trusted inputs only.

字节一致只能确认文件相同。编译器本身未经形式化验证，建议只用可信输入做实验。上游对机器和内核的假设见[机器模型](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/THREAT_MODEL.md#the-machine)。
