# Rattle 把霍尔逻辑写进了函数吗？

[English walkthrough](../README.en.md#what-a-caller-can-prove) · [完整程序](../examples/contract/src/main.rt) · [复现实验](../tests/contract.sh)

我让一个函数给 41 加一。编译通过，运行结果是 42。接着我保留所有计算，只把函数的承诺从“恰好多一”改成“比输入大”。这次编译失败，证明器给了我一个数，**43**。

43 是从哪儿来的？

## 把三元组放回代码里

经典霍尔三元组写成 `{ P } C { Q }`。从满足 P 的状态执行 C，如果正常结束，结束时就满足 Q。这是部分正确性的读法。

```rattle
#[total]
pub fn increment(x: u8) -> u8
    requires { x < 255 }
    ensures { result ≡ x + 1 }
{
    x + 1
}
```

| 角色 | 在加一函数里 | 谁负责 |
| --- | --- | --- |
| 前置条件 P | `x < 255` | 调用者要证明传入的数够小 |
| 程序 C | `x + 1` | 函数实际执行的计算 |
| 后置条件 Q | `result ≡ x + 1` | 函数要证明正常返回时结果恰好多一 |

`u8` 表示 0 到 255。这里的 `x` 保持不变，`result` 表示返回值。`requires` 给受验证的调用者布置一道证明题，运行时没有这条检查。`#[total]` 还要求不发生 panic，并在上游规定的调度等假设下终止。栈和堆等资源仍可能耗尽。

## 只改一行契约

再写一个调用者。

```rattle
#[total]
pub fn answer() -> u8
    ensures { result ≡ 42 }
{
    increment(41)
}
```

证明 `answer` 时，可以把 `increment` 的函数体盖住。先证明 `41 < 255`，再把 41 代入它承诺的 `result ≡ x + 1`。于是 `answer` 就能保证结果等于 42。

现在把 `increment` 的后置条件改成下面这一行。

```rattle
    ensures { x < result }
```

加一的实现仍符合承诺。可调用者只知道返回值大于 41，并且装得进一个字节。42 和 43 都符合，甚至 255 也符合。只凭这一条，怎么证明结果一定等于 42？

上游工具在 `answer` 处留下了这个证明目标。

```text
goal returns, line 13 : ⟦result ≡ 42⟧ where result = increment.result
```

它在诊断中给出 `known.increment.result = 43`。**43 是弱契约允许的反例。** 这一步在编译时就停了，没有运行出 43。

最后，把 `answer` 的承诺也改成 `ensures { 41 < result }`，仍然保持所有计算不变。

| `increment` 保证什么 | `answer` 要证明什么 | 实测 |
| --- | --- | --- |
| 恰好多一 | 结果是 42 | 通过，输出 `answer = 42` |
| 比输入大 | 结果是 42 | 无法证明，反例为 43 |
| 比输入大 | 结果比 41 大 | 通过，输出 `answer = 42` |

所以，调用者能用到多少信息，取决于被调用函数把什么写进了契约。你也可以对比[另一个反例 254](first-proof.md)。那里有一个合法输入真的能让错误函数算错，这里的加一实现从头到尾都正确。

## 自己试

在[快速体验](../README.md#快速体验)列出的 Linux 环境中，从本仓库根目录执行。首次运行会准备工具链并检查依赖的证明。

```bash
./tests/contract.sh
```

脚本先运行原版，再在临时副本里分别改两次 `ensures`。第二次构建按预期失败，脚本检查失败原因后继续第三次。只跑原版可以用 `./demo.sh run //learn/contract`。

## 这个类比能走多远

在函数边界上，霍尔三元组很好用。到了借用、所有权和并发，Rattle 还使用分离逻辑。它把源码降到中间表示 MIR，生成证明目标，由证明助手 AnTT 检查证明。有些目标能自动处理，有些需要手写。

对不含外部代码、满足相关假设的程序，上游后端定理把 MIR 层面的保证延伸到可执行程序。源码到 MIR 的翻译仍需信任，编译器可执行文件本身未经形式化验证。这个例子只约束了两个函数的返回值。即使把打印的标签改错，这两条契约也发现不了。

- [Rattle 指南里的函数契约](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/GUIDE.md#contracts)
- [Rattle 的逻辑说明和模块化证明](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/logic/README.md#big-ideas)
- [后端定理](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/compiler/backend/refinement/README.md) · [信任边界](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/THREAT_MODEL.md)
