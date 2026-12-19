# Rattle prebuilt

[English](README.en.md) · [下载 Linux x86-64 编译器](https://github.com/Abreto/rattle-prebuilt/releases/tag/build-3237c1496) · [校验值](SHA256SUMS) · [构建记录](docs/build.md) · [上游指南](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/GUIDE.md)

社区构建，适用于有 AVX2 的 x86-64 Linux。取自 [Anthropic Rattle `3237c1496`](https://github.com/anthropics/rattle/commit/3237c1496bb7566637d2bacf51c67d8c984d4e56)，编译器源码未经修改。每个压缩包包含同一个静态编译器、许可声明和构建信息。保留上游源码和 Bazel 的工作方式，首次构建在自己的机器上检查所需证明。

**Unofficial research build.** This distribution is independent of Anthropic. The compiler executable itself is unverified. Use it only for experiments with trusted inputs. Read the [upstream threat model](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/THREAT_MODEL.md).

**兼容性提醒**　在 Debian 12（Linux 6.1.0-31-amd64）上，[上游第一组检查](docs/build.md#upstream-tests)共 4,092 项，4,091 项通过。唯一未通过的是 `//tests/alignment:standalone_8_mib_test`，在这台主机上能间歇复现。上游的[机器模型](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/THREAT_MODEL.md#the-machine)假设 x86-64-v3 和 Linux 6.18 的行为。相同的对齐样例在 Linux 6.18 来宾中 100 次均通过。[查看对照测试](docs/build.md#kernel-comparison)

单独运行的[编译器检查](docs/build.md#compiler-checks--编译器检查)共 307 项，全部通过。构建出的编译器二进制仍需信任。

**压缩实验**　[4,096 个 A 压成了 27 和 28 字节，两个结果都对吗？](docs/zlib.md) 用两个官方编码器和 Python zlib 亲手核对。

**霍尔逻辑实验**　[只改后置条件，为什么就证明不了 41 加 1 等于 42？](docs/hoare.md)　运行 `./tests/contract.sh`，可复现三次构建。

**实测文章**　[我只传了 41，Rattle 怎么找出了 254？](docs/first-proof.md)

## 快速体验

在支持 AVX2 的 x86-64 Linux 上，准备 Bash、Git、curl、GNU tar、coreutils、gzip 或 zstd，以及 GCC 和 G++。选择不含空格的路径，预留约 16 GiB 内存和 10 GB 磁盘。

```bash
git clone https://github.com/Abreto/rattle-prebuilt.git
cd rattle-prebuilt
./demo.sh
```

```text
Hello, Rattle!
41 + 1 = 42
```

[demo.sh](demo.sh) 会校验编译器和 Bazel 9.3.1 的 SHA-256，取回指定版本的上游源码，然后运行 `//learn/hello`。首次运行会下载依赖并在本机检查标准库证明，实测依赖下载缓存约 1.5 GiB。在同一台机器上，一次从零下载到输出用了 11 分 52 秒，紧接着重跑只用 22 秒。另一次单是 Bazel 就跑了 32 分钟。[两次实测](docs/build.md#first-run--首次运行示例)的耗时受网络和机器负载影响。工具和缓存保存在 `rattle-linux/` 和 `toolchain/` 下。已有官方 Bazel 可在首次运行时指定 `RATTLE_BAZEL=/path/to/bazel-9.3.1 ./demo.sh`。

修改 [main.rt](examples/hello/src/main.rt) 后，再跑一次 `./demo.sh`。要重现实测文章的两个反例，先保留或恢复原版示例，再运行 `./tests/proof.sh`。它在临时副本中检查返回值错误（254）和调用者违约（255），保留原示例。也可用 `./demo.sh test //tests/programs/cat:cat_test` 跑官方测试。

## 下载慢或运行失败

- 先用 `uname -sm` 检查系统，再用 `grep -w avx2 /proc/cpuinfo` 检查 CPU。当前包只支持 x86-64 Linux，macOS 和 ARM 不能直接运行。没有合适的机器，也可以在[契约实验](docs/hoare.md)中对照源码和诊断。
- GitHub 下载慢时，从[发布页](https://github.com/Abreto/rattle-prebuilt/releases/tag/build-3237c1496)取一个带 `x86_64-linux` 的包，运行 `./install.sh --archive /path/to/file.tar.gz`，再运行 `./demo.sh`。GitHub 自动生成的 Source code 只含本仓库的文件。
- 同一次安装中，编译器压缩包和 Bazel 下载断线时会尝试续传。退出脚本后临时文件会清理，重跑从头下载未完成的文件。
- 如果卡在 Bazel 的依赖下载，网络恢复后直接重跑 `./demo.sh` 即可利用现有缓存。编译器压缩包不含标准库证明缓存，首次运行仍需联网。
- 若校验不符，请从发布页重新下载文件并对照 [SHA256SUMS](SHA256SUMS)。保留现有目录，换一个干净的克隆再试。

## 只安装编译器

在本仓库根目录运行 `./install.sh`。有 zstd 时下载约 33 MiB，只有 gzip 时下载约 44 MiB。安装器先校验压缩包，再核对编译器，不修改系统目录和 shell 配置。

默认写入新目录 `rattle-linux/`。已有压缩包时可运行 `./install.sh --archive path/to/file.tar.gz NEW_DIRECTORY`。目标目录已存在时会退出。

## 手动配置上游源码

运行过 `./demo.sh` 可跳过本节。要自己管理工作区，先执行 `./install.sh`，再用 Bazel 9.3.1（或命名为 `bazel` 的 Bazelisk）。下面从本仓库根目录开始。

```bash
git clone https://github.com/anthropics/rattle.git upstream
git -C upstream checkout --detach 3237c1496bb7566637d2bacf51c67d8c984d4e56
cp -R rattle-linux upstream/rattle/build
cp -R examples upstream/rattle/learn
cd upstream/rattle
bazel run //learn/hello
echo hello | bazel run //tests/programs/cat
```

首次构建也会检查标准库证明。[加一示例](examples/hello/src/main.rt) 会输出 `Hello, Rattle!` 和 `41 + 1 = 42`，证明由 [AnTT](examples/hello/proofs/Lib.antt) 检查。第二条命令运行官方示例，看到输出 `hello` 后，还可以用 `bazel test //tests/programs/cat:cat_test` 运行上游测试。

## 独立核对

首次在 Debian 12 上从 AnTT 自举约 3 小时 51 分钟。Stage 4 和 5 的 O3 结果逐字节一致。[同一台工作站另起目录复建](docs/build.md#second-bootstrap)，补收许可后，编译器、两种压缩包和校验清单均与首发文件逐字节一致。编译器本身的 SHA-256 为

```text
f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0
```

可在有 rustup 的 Linux 机器上重新构建，预留至少 32 GiB 内存。以下命令从本仓库根目录运行，两个输出目录都应尚不存在。

```bash
./scripts/reproduce.sh ./rebuild
./scripts/package.sh ./rebuild/source ./dist
```

编译器由原版 `bootstrap.sh` 生成。收集许可证时，上游脚本从空锁文件开始会遇到已被撤回的 `serde_core 1.0.229`。这里的 [notices.sh](scripts/notices.sh) 仅在收集声明时复用 AnTT 的原始锁文件。重新分发请保留完整的 `notices/` 目录。

本仓库脚本按 [Apache-2.0](LICENSE) 授权。上游各组件及依赖按各自许可分发，详见包内 `notices/README.md`。
