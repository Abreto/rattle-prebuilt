# 27 字节和 28 字节，哪个对？ · Two valid zlib streams

[中文安装](../README.md#快速体验) · [English setup](../README.en.md#quick-start) · [Upstream example](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/examples/zlib/README.md#the-top-level-theorem)

同样是 4,096 个字母 A，同样是默认压缩级别 6。上游 `faster` 写出 27 字节，`lean-zip` 写出 28 字节。两份都能交给同一个解压器逐字节还原。

At the default compression level of 6, two upstream implementations encode the same 4,096 copies of the letter A into different byte streams. The same independent decoder can recover the original bytes from either stream.

## Try it · 复现

在 Linux x86-64 AVX2 机器上按上面的说明跑通 `./demo.sh`。在同一个仓库根目录执行下列命令，需要 Python 3.8 或更高版本和标准库的 `zlib`。首次运行还要构建两个上游示例并检查相应的证明。

Start with the [quick start](../README.en.md#quick-start) on x86-64 Linux with AVX2. Run this block from the repository root with Python 3.8+ and its standard `zlib` module. The first run builds the two upstream variants and checks their proofs. Only run the toolchain on trusted inputs.

```bash
python3 - <<'PY'
from pathlib import Path
import subprocess
import zlib

folder = Path("toolchain/source/rattle/bazel-bin/examples/zlib")
original = b"A" * 4096
for variant in ("faster", "lean-zip"):
    subprocess.run(
        ["./demo.sh", "build", "--define=variant=" + variant,
         "//examples/zlib/compress"], check=True)
    data = subprocess.check_output(
        [folder / "compress" / "compress"], input=original)
    back = zlib.decompress(data)
    if back != original:
        raise SystemExit("content mismatch")
    print(f"{variant}: {len(original)} -> {len(data)} -> {len(back)}", flush=True)
PY
```

```text
faster: 4096 -> 27 -> 4096
lean-zip: 4096 -> 28 -> 4096
```

中间是压缩后的字节数。脚本打印数字前还会核对还原后的内容。我们另外把两种编码分别交给上游的两套解压器和参考解码器，三条路径都还原了全部 4,096 个 A。

The middle column counts compressed bytes. The script compares every recovered byte before printing. In a separate cross-check, both Rattle decompressors and the upstream reference decoder also recovered the input from each stream.

## The contract · 契约

[上游压缩函数](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/examples/zlib/zip/src/lib.rt#L28-L32)的两条关键契约如下。These two clauses come from the upstream compressor.

```rattle
requires { twin.stored_size (length data.now) ≤ length out.old }
ensures decodes { twin.decode (take result out.new) ≡ Some data.now }
```

用霍尔三元组来读，调用者先留够输出空间，程序执行压缩，正常返回时按约定解码有效的输出字节就能取回原文。函数还约束输出长度上界和首字节。两种算法能选择不同的编码。更小的输入甚至可能变大，例如七个字节的 `Rattle!` 用这两种实现都得到十五个字节。

In Hoare-triple terms, the caller supplies sufficient output space. The compressor writes a stream. On normal return, the [reference decoder's specification](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/examples/zlib/README.md#connecting-rattle-to-antt) must recover the original input from the written prefix. Other clauses bound the length and constrain the first byte. Different encodings can satisfy the same contract. Small inputs can grow. Both variants encode the seven bytes of `Rattle!` in fifteen bytes.

脚本只测一个输入。验证构建另外检查覆盖所有满足前提的输入的证明。参考解码器和现实格式的符合程度依赖人工审阅和测试，详见[上游给出的边界](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/examples/zlib/README.md#what-is-trusted)。

The script exercises one case. The verified build separately checks a proof for all inputs meeting the preconditions. The match between the reference and real encoders and decoders relies on review and tests. See the [format limits](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/examples/zlib/README.md#what-is-trusted) and the [trust assumptions](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/THREAT_MODEL.md).
