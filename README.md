# Rattle prebuilt

[English](README.en.md) · [下载 Linux x86-64 编译器](https://github.com/Abreto/rattle-prebuilt/releases/tag/build-3237c1496) · [校验值](SHA256SUMS) · [上游指南](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/GUIDE.md)

社区构建，适用于有 AVX2 的 x86-64 Linux。取自 [Anthropic Rattle `3237c1496`](https://github.com/anthropics/rattle/commit/3237c1496bb7566637d2bacf51c67d8c984d4e56)，编译器源码未经修改。每个压缩包包含同一个静态编译器、许可声明和构建信息。保留上游源码和 Bazel 的工作方式，首次构建在自己的机器上检查所需证明。

**Unofficial research build.** This distribution is independent of Anthropic. The compiler executable itself is unverified. Use it only for experiments with trusted inputs. Read the [upstream threat model](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/THREAT_MODEL.md).

**兼容性提醒**　在 Debian 12（Linux 6.1.0-31-amd64）上，Hello 和 `cat_test` 通过，但上游 `//tests/alignment:standalone_8_mib_test` 间歇失败。上游的[机器模型](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/THREAT_MODEL.md#the-machine)假设 x86-64-v3 和 Linux 6.18 的行为。此处尚未确认失败原因。

**实测文章**　[我只传了 41，Rattle 怎么找出了 254？](docs/first-proof.md)

## 安装

需要 Bash、Git、curl、GNU tar 和 coreutils。有 zstd 时下载约 33 MiB，只有 gzip 时下载约 44 MiB。安装器先校验压缩包，再核对编译器，不修改系统目录和 shell 配置。

```bash
git clone https://github.com/Abreto/rattle-prebuilt.git
cd rattle-prebuilt
./install.sh
```

默认写入新目录 `rattle-linux/`。已有压缩包时可运行 `./install.sh --archive path/to/file.tar.gz NEW_DIRECTORY`。目标目录已存在时会退出。

## 跑一个有证明的程序

需要 GCC、Bazel 9.3.1（或命名为 `bazel` 的 Bazelisk）、网络和约 16 GiB 内存。库与构建缓存另占磁盘。下面在本仓库根目录执行。

```bash
git clone https://github.com/anthropics/rattle.git upstream
git -C upstream checkout --detach 3237c1496bb7566637d2bacf51c67d8c984d4e56
cp -R rattle-linux upstream/rattle/build
cp -R examples upstream/rattle/learn
cd upstream/rattle
bazel run //learn/hello
echo hello | bazel run //tests/programs/cat
```

首次构建可能要几分钟。[加一示例](examples/hello/src/main.rt) 会输出 `Hello, Rattle!` 和 `41 + 1 = 42`，证明由 [AnTT](examples/hello/proofs/Lib.antt) 检查。第二条命令运行官方示例，看到输出 `hello` 后，还可以用 `bazel test //tests/programs/cat:cat_test` 运行上游测试。

## 独立核对

在 Debian 12 上从 AnTT 自举约 3 小时 51 分钟。Stage 4 和 5 的 O3 结果逐字节一致，官方 `cat_test` 通过。编译器本身的 SHA-256 为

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
