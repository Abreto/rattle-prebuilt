# 我只传了 41，Rattle 怎么找出了 254？

我给 Anthropic 刚公开的编程语言 Rattle 出了一道加法题。

写一个函数，给一个八位无符号整数加一。主程序只调用一次，传进去 41。我故意把函数写错了，又特意挑了一个**算 41 的时候看不出来**的错。

```rattle
let next = x + 1;
if next < 255 { next } else { x }
```

把 41 代进去，得到 42。要是只测这个例子，测试就过了。

Rattle 在编译时停了下来。下面是它给出的三个值，我把长变量名缩短了一下。

```text
x       = 254
next    = 255
返回值  = 254
```

**这段程序里，连 254 这个数都没写。**

## 一个小于号漏掉了谁

`u8` 能表示 0 到 255。为了让加一有意义，我和这个函数做了两个约定。

- 调用者保证传进来的数小于 255。
- 函数保证返回的数等于传进来的数加一。

在 Rattle 里，可以直接把这两个约定写在函数签名下面。

```rattle
#[total]
pub fn increment(x: u8) -> u8
    requires { x < 255 }
    ensures { result ≡ x + 1 }
{
    let next = x + 1;
    if next < 255 { next } else { x }
}
```

`requires` 限制输入，`ensures` 约束返回值。这里的 `≡` 表示相等。加上 `#[total]`，这个纯计算函数还得证明自己会结束，并且不会 panic。

先看最后一行。要让它走到 `else`，就得有 `next ≥ 255`。把 `next = x + 1` 代回去，得到 `x ≥ 254`。

再看调用者的承诺，`x < 255`。

两个条件合起来，正好只剩一个整数，**254**。

此时 255 仍然装得进一个字节。我的判断却把它挡住了，返回了原来的 254。编译器指出的恰好就是这个分支。下面这行是实际诊断里的原文。

```text
-- at `known.args.x` = `254`, `known.if-next-lt255.value` = `254`, `known.next.result` = `255`
```

这里按条件推了一遍，方便我们理解这个反例。Rattle 实际做的工作是先把代码转成中间表示，再生成一组需要证明的命题。证明助手 AnTT 会尝试解决这些命题。**只调用一次，也得对约定范围内的所有输入负责。**

## 把多余的判断删掉

调用者已经保证了 `x < 255`，加一最多得到 255，直接返回就行。这是仓库里的[完整程序](../examples/hello/src/main.rt)。

```rattle
#[total]
pub fn increment(x: u8) -> u8
    requires { x < 255 }
    ensures { result ≡ x + 1 }
{
    x + 1
}

#[unconfined]
fn main() {
    println!("Hello, Rattle!");
    println!("41 + 1 = {}", increment(41));
}
```

证明文件 [proofs/Lib.antt](../examples/hello/proofs/Lib.antt) 只有一行，指定用标准库的自动证明策略来处理剩下的目标。

```text
pub from Rattle.core.specs.Lemmas.Auto use auto as default_tactic
```

这次构建通过了。运行后，终端里出现两行字。

```text
Hello, Rattle!
41 + 1 = 42
```

我还试了一次。这回函数体保持正确，只把调用改成 `increment(255)`。编译又失败了，报错的位置换到了调用处。

```text
goal println!increment-requires, line 12 : ⟦x < 255⟧ where x = 255
```

这两次失败正好是一对。第一次，调用者遵守了约定，函数却在输入 254 时原样返回了 254。第二次，函数实现没问题，调用者却传了一个约定之外的值。

## 为什么编译器要编将近四小时

Rattle 的编译器本身就是用 Rattle 写的。手里一个编译器都没有，第一份可执行文件从哪儿来？

上游给了一个[从源码自举的办法](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/bootstrap/README.md)。先用 Rust 编出 AnTT，再由 AnTT 运行一个小编译器，编出能继续干活的第一版 Rattle。接下来让它一轮轮编译自己，最后两轮都开 O3 优化。

我让 Codex 在一台 Debian 12 工作站上从源码构建，给它分了 24 个逻辑核。从启动自举到拿到最终产物，大约 3 小时 51 分钟。最后两轮的输出逐字节相同。拿编译器文件算 SHA-256，结果也和 [rattleup](https://github.com/mikamika06/rattleup/releases/tag/rattle-3237c1496)、[rattle-automata](https://github.com/aarondcarr/rattle-automata/releases/tag/build-3237c1496) 和 [rattle-builds](https://github.com/suryarajendhran/rattle-builds/releases/tag/rattle-3237c1496) 公布的值一致。

我把这份编译器打成了[约 33 MiB 的压缩包](https://github.com/Abreto/rattle-prebuilt/releases/tag/build-3237c1496)，也提供 gzip 版。你可以跳过编译器自举，在自己的机器上检查示例和它用到的库。

## 自己试一次

在有 AVX2 的 x86-64 Linux 上，按[中文说明](../README.md)准备好依赖，在仓库根目录运行正确的版本。

```bash
./demo.sh
```

把 [examples/hello/src/main.rt](../examples/hello/src/main.rt) 里单独一行的 `x + 1` 换成开头的两行代码，再跑一次 `./demo.sh`，就能看见那个反例。也可以保留原文件，直接运行 `./tests/proof.sh`，让脚本在临时副本里试这两种错误。

这个实验有个很具体的边界。把打印的前半句从 `41 + 1 =` 改成 `99 + 1 =`，`increment` 的契约依然成立。它约束的是函数返回值，没人要求证明屏幕上的那句话。

同样，文件哈希相同只说明我们得到了相同的字节。Rattle 仍是研究预览版，编译器可执行文件本身未经形式化验证，前端也有[已知问题](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/THREAT_MODEL.md)。只用可信代码做实验。

回到开头那个问题。只测 41，我就得自己想起来再测一次 254。写下“对每个合法输入，返回值都要比它大一”，这次轮到工具告诉我漏了哪个数。
