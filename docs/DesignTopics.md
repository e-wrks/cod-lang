# CoD 远期后备讨论主题

这里记录留待具体用例检验的远期设计问题。各项列出已有契约、待决定的行为，以及可以区分候选方案的例子。

## 讨论依据

- 以本仓发布版本及相应规范为准。首版准备期间以现有规范作为工作底稿。本索引中的候选写法和验收问题属于待讨论的设计。
- 推进具体议题时，沿用已有 Issue，或者先向人类用户确认再新建 Issue。记录出现的问题、具体程序、前提、可观察结果和讨论过程。涉及仓库修改时关联 PR，在相应规范中写清结论，并在发布版本中汇总。 [设计协作流程](../AGENTS.md#design-issues-pull-requests-and-releases)
- Idiomatic CoD 沿用[写作与验收规范](IdiomaticsGuideline.md)。示例遵循已确认的语言与源码风格。

## 1. 通用 collections API

[容器接口和随 CoD 分发的集合库的初版设计](../design/CollectionsAndBuiltinContainers.md#first-edition-scope)以装箱单、按键计数、首次出现的清单、双端队列和绘图列为用例。类型族的元素模式已敲定。遍历时允许就地修改已有的 map 值，键保持只读。遍历期间通过任何路径对同一集合做冲突性结构修改，责任归程序作者，行为未定义。编辑已发布清单时可以读取旧版，另建并发布新版，待有权退役时才复用旧存储。用户决定与范围

### 已敲定的范围

集合层面需要区分观察、取走成员与消费遍历。消费遍历每成功交接一次才移除一个成员；提前退出时，未交接的成员按原顺序留在集合中。循环头持有的旧对象在下次交接覆盖赋值时释放，循环整体退出时释放仍持有的最后一个对象。

`UnhandledDeferError.exceptions` 这一具体实例已经有独立成员所有权、
只读枚举及单成员转移契约。该实例的确认不自动批准完整的通用容器接口。

### 留待具体业务用例

首版使用普通可见方法和明确的 nominal conformance。装箱单保留重复项，map/set 保留首次插入顺序，有序数值列可以实现 `series`。已发布版本的编辑采用所属版本内的位置。待出现必须跨编辑追踪同一出现项、在已知内部节点拼接，或真正需要通用独立 owner 集合的调用者，再讨论额外接口。[首版操作和提供者](../design/CollectionsAndBuiltinContainers.md#first-edition-scope) · [取出成员和提前退出](../design/CollectionsAndBuiltinContainers.md#removal-order-and-failure)

<a id="named-signatures-and-pipelines"></a>

## 2. 命名的类型签名与 producer、consumer、transformer

先在 CoD 语言层面支持**可带类型参数的命名签名**。设想库作者可以定义一次 `Producer<A>`，使用者在另一处写 `Producer<Invoice>` 来引用提供 `Invoice` 的签名。同类例子有 `Consumer<B>` 和 `Transformer<A, B>`。这里的尖括号只作示意，声明写法和类型规则留待设计。

已有的 `proc emit(x:T) yields T -> bool ∀[T]` 给操作 `emit` 命名。这里需要的是给签名本身命名，使多种实现和调用者可以引用它。等语言支持这种声明和引用后，再讨论 producer、consumer、transformer 的通用接口、绑定与组合。[现有 generator 签名](../design/RangedForAndGenerators.md#independent-protocol-establishment)

### 已敲定的范围

当前 composite 契约已经覆盖操作数角色、三种初始化后的 lexical partial、
有效生命周期内的重复调用，以及库重载返回普通 data-only regional functor。

这些既定形式可以直接作为惯用法依据，不应整体重新置为待定。

`chan` 两端是这套类型语言的具体用例。发送端和接收端已经确定可以独立建模。等 CoD 支持 higher-kinded type synonym 后，再正式表达发送侧的 consumer、接收侧的 producer，以及各自可组合的 transformer。[高阶类型别名议题](#higher-kinded-type-synonyms) · [端点设计](../design/ActorChannels.md#independent-chan-endpoints)

### 命名的类型签名就绪后再讨论

1. 用命名签名分别表达 producer 提供的数据、consumer 的反馈，以及 transformer 的上下游要求。用带借用的输入检验签名如何表达实际 owner 和访问权限。
2. 比较 `invoice_ids(select_day()) !> cap` 与候选写法 `cap(invoice_ids(select_day()))`。当处理器 `cap` 配置为取零项时，显式管道只求值一次 `select_day()`，不会打开游标。普通调用能否根据参数签名获得同样的行为，届时再定。
3. 检查命名实参、默认参数和 overload 对绑定的影响，以及何时需要调用者显式消歧义。

### 相关的独立问题：可变 here 绑定

1. 是否允许替换已有 `here` 绑定？若允许，源代码形式是什么？
2. 分支产生不同候选绑定时，如何保留各自的 owner 与生命周期要求？
3. 替换对已经准备的参数、活动调用和已登记的延期调用有什么影响？

### 完成标准

- 给出“普通调用／producer 绑定／应拒绝歧义”的明确对照。
- 对可变 here 绑定形成明确的准入或排除决定。
- 若允许替换，给出分支替换、旧依赖失效、重复调用及延期调用的行为示例。
- 保留参数准备一次、书写顺序、反馈和受保护控制转移等既定契约。

参考：

- [设计依据与已确认范围](../design/ProducersAndTransformers.md)
- [未闭合管道的词法绑定](../design/ProducersAndTransformers.md#lexical-variables-for-open-pipelines)
- [待决项与验收](../design/ProducersAndTransformers.md#open-decisions-and-acceptance)

## 3. pure 的调用准入、输出边界与 knot-tying

状态：远期后备；先明确调用与输出边界，再讨论递归构造

### 已敲定的范围

`pure` 声明拼写、外层调用期间外部状态只读、允许私有可变构造，
以及即时返回的观察边界已有决定。

支持 Haskell-like knot-tying 是已经确认的研究目标；
它尚未确定具体的递归绑定与求值语言。

### 待决策问题 A：helper/callback 准入

1. 普通 helper、here callback、选中的 overload 和 native service，
   如何被准入 pure 调用树？
2. 采用显式 pure callable 类型、调用上下文约束，还是两者组合？
3. 对调用期间外部输入稳定性的要求，如何成为可检查的契约？

### 待决策问题 B：私有构造的输出

1. 私有构造结果允许通过哪些输出与 owner 路径离开调用？
2. 在 caller-owned region 中分配是否允许？若允许，需要什么明确权限？
3. 如何防止把对调用者分配状态的修改直接当作“私有写”？

### 待决策问题 C：knot-tying

1. 首批范围覆盖有限循环图、依赖自身结果的递归计算，还是也包括延迟结果？
2. 分别采用什么递归绑定、求值、共享、完成与 publication 规则？
3. 若引入延迟求值，后续计算的 owner、失败与观察边界如何定义？

### 完成标准

- 形成 pure 调用准入表与明确的输出边界。
- 给出外部只读、私有可写、非法外部修改和非法悬垂输出的对照示例。
- 分别用有限双向环和 tree-minimum 重建说明所选 knot-tying 能力。
- 不将有限引用环等同于递归计算，也不从 pure 自动推出一般 lazy semantics。
- 明确本次决定与后续扩展的边界。

参考：

- [pure 的调用边界](../design/ConstFunctionsAndTailCalls.md#boundary-of-a-const-function)
- [私有构造与结果输出](../design/ConstFunctionsAndTailCalls.md#private-construction-and-escape)
- [knot-tying 目标](../design/ConstFunctionsAndTailCalls.md#knot-tying-as-a-pure-design-goal)

## 4. 用户定义中缀操作符的优先级与结合性

假定词汇表模块 `digits` 定义 `a <+> b` 的结果为 `10 * a + b`，并将 `(<+>)` 放进
`default { (<+>) }`。使用方写 `using "digits"` 即可写出 `1 <+> 2 <+> 3`。左结合时得 123，右结合时得 33，不可结合时必须写明括号。
对于 `1 <+> 2 * 3`，当词汇表给 `<+>` 的数值优先级低于乘法时得 16，高于乘法时得 36。
[优先级与结合性规格](../spec/Source.md#user-defined-infix-fixity)

如果另一个包也独立定义了 `<+>`，使用方可以将第二个操作符改名为 `<*>`，在同一文件里分别使用。
两个操作符即使数值优先级和结合性都相同，也不能显式引入到同一个本地拼写。只引入一个类型也不会顺带启用它所在模块的中缀语法。
[模块选择规格](../spec/Modules.md#selecting-user-defined-infix-operators)

正式编译器 `e-wrks/cod` 随工具链分发自己的操作符词汇表模块，各优先级取 100 的整数倍。举例来说，加法是 1500、乘法是 1600，社区模块 `digits` 就可以用 `infix left 1550 (<+>)` 声明位于两者之间的档位。单独的使用模块引入它们后，`1 + 2 <+> 3 * 4` 应分组为 `1 + (2 <+> (3 * 4))`，结果为 33。[标准档位与定义模块](../spec/Source.md#standard-operator-vocabulary)

booter 读到自定义中缀声明时静默跳过，继续处理下一条模块内容。可用一份含声明和普通算术表达式的源码检查引导路径。再加入 booter 不支持的 `<+>` 用法时，诊断应落在使用处的完整符号上。`pcl.cod` 的运行时内存文法仍可装入自定义词汇表，独立检验上述分组。
[中缀声明](../spec/Source.md#user-defined-infix-fixity)给出声明写法和数字优先级规则。Edh 的声明表和表达式产生式可用于对照声明如何决定后续分组。
[Edh 声明处理](https://github.com/e-wrks/edh/blob/a2e9b95ef1f84cc5677499512c69d4b03a12cbdc/elr/src/Language/Edh/Parser.hs#L1046-L1138)
[Edh 中缀分组](https://github.com/e-wrks/edh/blob/a2e9b95ef1f84cc5677499512c69d4b03a12cbdc/elr/src/Language/Edh/Parser.hs#L2216-L2276)
[Haskell 2010 §4.4.2](https://www.haskell.org/onlinereport/haskell2010/haskellch4.html) · [CoD 的模块解释](../design/ModuleWorlds.md)

<a id="body-mixin-templates"></a>

## 5. `mixin` 代码模板

`mixin` 按 C++ template 的心智模型理解：把选中的代码体当作在接收模块现场重新写了一遍，按该处的绑定检查。booter 源码不使用 `mixin` 或类型级编程，seed 无须支持两者。后续语法和求值设计面向 `e-wrks/cod`。[接收环境中的定义](../design/SymbolicDynamicScope.md#import-time-alias-translation)

[CoD 类型级编程设计](../design/TypeLevelProgramming.md) 说明普通模块检查与分析形成的 DCG 怎样为求值提供环境，以及类型级程序怎样参与最终 fused world 的形成。模块参数和名义类型身份、`elem` 投影例子与候选的函数方程集中在该文档。待具体用例检验的包括映射的发布与冲突、块中名字的可见性和重叠方程的处理。

另一个待讨论的例子是，模板原本声明两个独立的 symbol，先向 `@output` 写入 9，再读取 `@input`。若接收方显式写 `with { @cell as @output; @cell as @input; }`，是否应接受并读到 9，还是要求这两个角色在接收方也保持独立？这个选择留待用例检验。

<a id="higher-kinded-type-synonyms"></a>

## 6. Higher-kinded type synonym

已确定的用途是用形式化的 producer、transformer、consumer 类型语言分别描述 `chan` 的发送端和接收端。这个议题讨论类型构造器如何进入别名的参数和结果，以及编译器怎样检查每次应用。通用管道的绑定与组合另有讨论入口。[命名签名与管道](#named-signatures-and-pipelines) · [chan 端点契约](../design/ActorChannels.md#independent-chan-endpoints)

### 用一个例子区分两种能力

在 `Producer<Invoice>` 中，库作者写定了 `Producer`，传入的是完整的消息类型 `Invoice`。现在反过来固定消息类型，让使用者选择签名族本身。下面只用数学记法描述候选行为，`≔` 表示示例定义，`≡` 表示预期展开结果。

```text
ForInvoice<F>        ≔ F<Invoice>
ForInvoice<Producer> ≡ Producer<Invoice>
ForInvoice<Consumer> ≡ Consumer<Invoice>
```

要使这三行成立，`F` 必须能接受一个消息类型，并产生可用于该位置的签名。若传入完整类型 `Invoice`，展开会要求 `Invoice<Invoice>`，应在类型应用处指出 kind 不匹配。两个合法实参仍会产生方向不同的签名。持有发送端的 worker 可以向其提交发票，持有接收端的 collector 可以从中取得发票。两端分别做静态检查。

### 用论文中的程序检验候选规则

| 研究用例 | 展开别名后应当能够观察到什么 |
| --- | --- |
| 闭合遍历。票价依次为 120、80、80，筛选器跳过 120，调用方取首个可接受票价。 | 拒绝 120 时，筛选器仍须向要求布尔反馈的上游回答是否继续。在第一个 80 向外层返回时，已进入的遍历依次清理。比较命名签名与显式签名时，应对照反馈归属、退出目标和清理顺序。[枚举选择论文](https://github.com/e-wrks/eps/blob/main/papers/ClosedEventPipelines.md#what-an-equivalence-must-preserve) |
| 开放管道。传感器提交读数后退出，worker 在稍后的调用中处理已入队事件。 | 签名要保留读取或转移载荷所需的 owner。把借用了 ingress 栈帧的 `here` 或局部引用排队应被拒绝。worker 的反馈只属于其本地调用。以回放 sink 和队列 sink 检验同一签名可采用的不同实现。[开放事件论文](https://github.com/e-wrks/eps/blob/main/papers/EventEffectPropagation.md#a-dynamically-scoped-event-sink) |
| 函数响应式编程（FRP）。提枪与改价同帧发生，挂枪与最后一升计量也在同一帧。 | 尝试固定一条本地时间线，再把事件、可采样值和带更新的状态用作不同的类型构造器。旧价启动、新量结账应得到 510 分。若换一个采样规则会收到 540 或 340 分，别名展开和库操作各自需要说明什么？[加油销售与 Reflex 风格的网络](https://github.com/e-wrks/eps/blob/main/papers/EventEffectPropagation.md#a-reflex-style-network-for-a-fuel-sale) |

仓储分配策略编辑器提供了一个管道以外的对照。论文以 `Program<Orders → Decisions>` 描述可编辑的程序图。给这个完整类型起简称时，普通别名就够用。若要让同一个编辑签名在多种程序表示之间复用，再给出必须把 `Program` 所在位置参数化的实际用例，并检查编辑程序图和执行它各自需要的权限。[HLVM 论文中的图编辑案例](https://github.com/e-wrks/cod-effects/blob/main/papers/AlgebraicEffectsIsAllYouNeed.md#1-a-program-that-takes-a-program-as-its-input)

### 待决定的问题与验收

1. **允许传入什么。** 首批是否接受未填入参数的具名别名？例如用 `FromReading<B> ≔ Transformer<Reading, B>` 固定输入，`ForInvoice<FromReading>` 能否展开为 `Transformer<Reading, Invoice>`？再决定是否还需要直接传入部分应用的二元构造器。
2. **怎样表达和检查 kind。** 哪些参数位置接受完整类型、哪些接受构造器，结果位置能否接收签名？哪些信息可由使用推断，哪些须在声明处写出？要求错误能定位到传错构造器或实参的那一处。
3. **展开后保留什么。** 确定别名与展开式在类型匹配和模块重导出时的相等规则。用一对带 owner 的输入检查访问权限、目标身份及生命周期，用发送端和接收端互换检查错误方向。[owner 与目标身份](https://github.com/e-wrks/cod-mem-mgmt/blob/main/papers/CoarseGrainedOwnership.md#owner-identity-target-identity-and-representation)

形成可评审提案时，给出示例的完整声明、两种合法实例化和 kind 不匹配诊断，再用上述同步与异步用例列出应接受和应拒绝的调用。声明拼写、kind 推断、部分应用及展开规则都在本议题中待定。

<a id="production-parser-combinators"></a>

## 7. 生产编译器的 CoD 解析组合子

[生产编译器路线图](../design/ProductionCompilerRoadmap.md#first-production-milestone)把首版 pcl 解析器列入 `e-wrks/cod` 的第一个里程碑。讨论和开展代码提取前，要确认 C++ seed 能编译用 CoD 编写的 booter，还要确认 booter 已实现足够的 CoD 0.6.0 特性，能编译生产编译器。booter 的自检验证的是它能否检查自身源码并构建下一代 booter。

首版生产编译器需要能解析自己的源码，并独立检查和运行一组真实的多模块程序。生产编译器自举到能编译自身是另一项验收。

**编译器分工。** `pcl.cod` 先在 `e-wrks/cod-seed` 中通过运行时构建的内存文法打磨。生产编译器 `e-wrks/cod` 在自己的 lexer 和 parser 中使用该库，并参照 Edh 组织产生式。booter 自身继续用递归下降处理 bootstrap 子集和固定优先级。生产实现完成后，另行决定是否将其中一部分回移到 booter。[Edh 解析器](https://github.com/e-wrks/edh/blob/a2e9b95ef1f84cc5677499512c69d4b03a12cbdc/elr/src/Language/Edh/Parser.hs)

**生产规划。** booter 编译 CoD 文法构建程序和通过顶层命名空间 `pcl` 使用捆绑解析组合子库（pcl.cod）的 `e-wrks/cod` 前端。构建程序发布独立的 DBMR 文件 `cod.grammar`，安装后的前端只读打开它，交给解析 HLVM 执行。已有 reader 可执行之后用受支持操作构成的新文法，在开始解析前诊断不兼容的操作和类型连接。每次解析分别提供输入、检查点、四条同步续延及可写的 AST owner。其它库使用者仍可在一个 lexical scope 中组合规则并消费结果。编译器分工 (planned `e-wrks/cod-seed`) · [安装版用例](../design/ParserCombinatorLibSupport.md#packaged-production-parser)

[Parser combinator lib support 预研 WIP](../design/ParserCombinatorLibSupport.md) 保留了一组独立生命周期用例：复用同一文法，释放第一棵 AST 后仍能使用第二棵。首选研究接口用四个同步 `here` 回调区分消费与否、成功与失败，以 Megaparsec 9.8.3 对照分支路由、状态恢复、诊断和整文件恢复。区域 action 字段保存同一 owner 中的接收者；异构子规则还需要验证每条连接的结果类型和本次调用的输出 owner。

### 怎样检验 CoD 的表达力

选一条右操作数依赖已读运算符的真实产生式。目标是让作者按文法顺序写出读取左侧、查询结合强度、再解析右侧的过程。检验命名 `proc`、有类型的动态作用域 effects 和同步 `here` 正文怎样承担 Edh 中 monadic sequencing 的作用，让读者能从产生式看出值依赖、局部语法环境和失败处理位置。操作符的可见性与结合规则见[模块选择](../spec/Modules.md#selecting-user-defined-infix-operators)与[中缀分组](../spec/Source.md#user-defined-infix-fixity)。库接口、解析状态的表示和失败的传递方式留给原型比较。[动态调用与绑定](../design/SymbolicDynamicScope.md#lexical-selection-installation-and-invocation) · [同步正文的控制语义](../design/CallableStorageAndHereAccess.md#an-effect-in-a-here-callback)

- **分支试探。** 让两个候选共享一个前缀。左支无论是否已消费输入，普通拒绝都由[选择操作自动回溯](../spec/libraries/Parser.md#backtracking-at-choice)。交换分支顺序，再对比成功后在选择外失败的情形。观察右支从哪里开始、失败位置是否保留、左支暂建的 AST 节点或候选诊断能否泄漏。恢复动态绑定与撤销对其引用目标的写入需要分别说明。[Megaparsec 的回溯与前瞻](https://github.com/mrkkrp/megaparsec/blob/0cae4396a870b7fa5058e957efbec188a224dda5/Text/Megaparsec/Internal.hs#L428-L449)
- **整文件恢复。** 用同一过程体中两条缺初始化器的声明及后续合法 `return`，区分尚待选择的分支错误与已经发布的独立报告。核对两个零宽源码范围、错误节点的角色、保留下来的返回语句，以及物理资源耗尽时的未完成结果。整文件恢复契约和样例 (planned `e-wrks/cod-seed`)

### 何时考虑回移

生产 parser 完成并在正常编译入口使用后，选一条双方都支持且带局部恢复的产生式作对照，例如 `val` 初始化器。用相同输入比较 token 与源码范围、AST 分组、坏输入后的有效语法和诊断次序，同时记录源码可读性、对 seed 能力的要求、运行时间及峰值工作空间。这些结果用于决定保留现有实现，或回移有独立收益的词法、恢复或文法组件。

<a id="effect-composition-and-focused-contexts"></a>

## 8. Symbolic effects 的可组合性与带焦点的上下文计算

[组合的边际成本论文](https://github.com/e-wrks/cod-effects/blob/main/papers/MarginalCostOfComposition.md)以质检候选模型的影子上线为例，研究独立扩展时应用作者需要改动哪些代码、掌握哪些上下文。下列路由成本与局部采样问题为这一研究提供可分别检验的条件。普通动态绑定、`perform` 与 `behave` 的选择以及实际 owner 的存活条件沿用[已有契约](../design/SymbolicDynamicScope.md#captured-values-and-call-behavior)。下列问题留给语言与库的后续设计。

论文中的标量阈值和坐标遵循已确认的[值符号声明规则](../design/SymbolicDynamicScope.md#declaring-a-bits-value-symbol)。当 `T` 解析为 bits 类型时，`symbol @x:T` 是 `val symbol @x:T` 的简写。两种写法使用同一套安装、读取和作用域恢复语义。

| 待讨论问题 | 用什么程序区分候选设计 |
| --- | --- |
| 新能力穿过无关作用域时，哪些配对可共用查找或转发，哪些需要单独的解释？ | 让两位库作者分别增加阈值标记和图块层。把兼容性检查、需要修改的声明与必须定制的行为分别列出。图块验证失败时，尝试审计与正式缺陷报告应有各自可检查的结果。 |
| 能否把透明组合中作者需要提供的实现规模从逐对适配降为 M + N，并保住已承诺的行为？ | 用[三个 State、五个 Writer 的源码对照](https://github.com/e-wrks/cod-effects/blob/main/papers/examples/ComposedTileReport.md)检验同型实例的身份、两个暂存输出的联合提交及三份状态在拒绝后的更新。交换重试和发布作用域，再独立加入第九个日志。[调用模式对照](https://github.com/e-wrks/cod-effects/blob/main/papers/examples/ScopedTileAudit.md)单独检查回放与恢复。单列交互策略、中央分发器和生成器输入的成本；与已有模块化效果系统比较，并用 owner 替换检验拒绝条件。[命题与适用前提](https://github.com/e-wrks/cod-effects/blob/main/papers/MarginalCostOfComposition.md#additive-source-extension) |
| 在既有 callable 和 owner 规则下，能否给任意合格的只读局部计算提供可复用的重新聚焦接口？ | 固定输入图像和边界策略，比较按需北移、物化中间栅格、错误回放中心坐标。中心得分应分别为 15、15、0；换实际 owner 后旧视图的使用必须拒绝。 |
| 读取能力、空间依赖范围和可见副作用应怎样分别表达？ | 改东北像素会改变中心结果，改西南像素不会。请求同一位置两次时，缓存与重算可以得到相同分数，但可能发出不同数量的标记。分别规定预取、诊断及提交所需的承诺。 |

<a id="julia-package-portability"></a>

## 9. 用 julia.cod 降低 Julia 包的移植成本

Julia 兼容模块归独立的 `julia.cod` 仓库维护，使用者按需引入。具体数组接口与步进列视图的移植讨论，等 `e-wrks/cod` 仓库建立后再展开。

用一个单样本 t 检验打通 CoD 调用 Rmath 的浮点结果，再让另一个智能体移植按列计算的距离矩阵，观察数组 API 还需要多少适配和人工纠正。对于 Julia 和 CoD 都用得上的操作，优先研究在 CoD 本身采用一致语义。首例用显式 `x : Float64` 转换不可精确表示的整数。结果直接向二进制 64 位浮点舍入，中点取偶。精度建议可按需启用。矩阵按列遍历、视图写回和底层存储的实际 owner 则决定数组包能复用到什么程度。预研 WIP 与对照用例 (planned julia.cod repository) · [现有数值转换契约](../design/ScalarUnitsAndIndexTypes.md#explicit-numeric-conversion-and-loss-warnings)

`julia.cod` 数组实现绘图库使用的同一个抽象 `series`。一个向量或明确选取的矩阵切片都能作为类型化的一列交给绘图包。具体数组操作的拼写沿用原讨论安排。Julia 数组作为绘图列 (planned julia.cod repository)

<a id="bui-bokeh-portability"></a>

## 10. 将 BUI 和 Bokeh 的 WebGL 绘制能力移植到 CoD

以 BokehJS WebGL 的可见效果为绘图目标。BUI.cod 可以调整或替换原 BUI 的绘制操作，纯 CoD 的 Bokeh.cod 可按 CoD 的 DCG 组织数据与交互。`series` 是 CoD 通用 container interface 中的 abstract type，不是绘图包专属协议；`ColumnarDataSource` 则是绘图层按名提供列并描述它们对应数据行的抽象。普通 CoD collections 和 `julia.cod` 数组/视图在满足语义时显式实现同一个 `series`。CoD builtin array 仍只有一维，Matrix/Tensor 留给 `julia.cod`。预研与接口边界 (planned BUI library repository)

两张图可以共享同一列，各自在自己的 `own region` 中物化所需的 GPU 数组。用步长为 2 的 Julia 行视图画两张图，选中值 21，再关闭左图。左图的 GPU 数组随图释放，右图仍能重绘，原矩阵仍能读出 21。半透明折线接头的对照用于检验视觉效果，具体混合算法由实现选择。两图用例与资源归属 (planned BUI library repository)

## 从绘图应用到交互式 CoD

先用同一个科学数据分析应用依次检验 [`julia.cod`](../design/ProductionCompilerRoadmap.md#basic-juliacod)、[`BUI.cod`](../design/ProductionCompilerRoadmap.md#buicod) 和 [`Bokeh.cod`](../design/ProductionCompilerRoadmap.md#bokehcod)。等两张图能联动选择同一行，再推进[交互式 CoD](../design/ProductionCompilerRoadmap.md#interactive-cod)。REPL 主进程按需启动和重启两个独立的操作系统进程。数据准备进程发布不可变的 DBMR 版本，UI 渲染进程只读打开选定版本。重启 UI 时应能恢复绘图而无需重算数据，重启数据准备进程时旧图仍可用。后续按真实移植需求拓展到更多 Julia 社区包。

## 生产阶段的包管理

生产包中的 C、C++ 和目标汇编（`.s`、`.S`）由 `cod` 或 `cfe` 使用 `codup` 安装的配套工具链构建。计划中的 `e-wrks/cod-mate` 负责 `codup`、语言服务器和编辑器集成。宿主工具随版本安装，交叉目标可另装对应的 sysroot 和运行库。计划中的 `e-wrks/cod` 负责包管理器 `codp`。重启讨论时，从一个需要获取、选择版本和复现依赖的实际项目出发。旧 `codp` 的命令和 YAML 格式仅作历史参考。当前 seed 与 booter 使用[手工准备的项目目录](../design/CodProjectStructureAndPkgMgmt.md#directory-layout)。

## 按实际用例重启的小议题

| 议题 | 何时值得讨论、需要确定什么 |
| --- | --- |
| overload 中的 `default` | 有更具体的方法需要调用本族更通用的实现时，比较显式调用与委托的选取规则，涵盖多个候选及递归。模块的 `default { ... }` 与默认导出已经有独立决定。[模块选择](../design/ModuleWorlds.md#default-and-complete-public-selections) |
| 初始化与分支结果 | 用真实调用检验非 bits 或产生所有权的分支如何合流。另有无 owner 的纯 bits 构造表达式候选；目前新建实例写 `make`。[构造与分配](../design/ConstructionAndAcquisition.md) · [owner 和初始化](../design/RegionalOwnership.md) |
| 结构化结果与 generator 的扩展 | 当现有 receiving spec、`yields`、反馈和同步 `here` 无法表达某个调用时，以该调用界定需增加的行为。[generator 与循环](../design/RangedForAndGenerators.md) |
| 尾调用、分数和单位 | 工作规格已规定 [`effect return` 的显式尾调用](../spec/ResultsAndCleanup.md#explicit-tail-transfer)。研究 `pure` 函数的隐式优化时，先验证提前清理是否保留普通返回的语义，再复用显式尾调用机制。固定宽度分数依已有草案保留兼容性；更广的单位与索引运算需要各自的用例及取舍。[尾调用](../design/ConstFunctionsAndTailCalls.md#tco-and-the-callable-abi) · [分数](../design/FixedWidthFractions.md) · [单位与索引](../design/ScalarUnitsAndIndexTypes.md) |

## 开放式异步管道

用两路传感器共同报告一台泵的状态比较不同写法。让两路以不同速率到达，并加入迟到事件：谁负责缓冲，何时关闭窗口，消费者跟不上时生产者观察到什么？以同一输入的可观察结果对照已有复杂事件处理系统。[异步管道研究](https://github.com/e-wrks/eps/blob/main/papers/EventEffectPropagation.md)

## Actor 与 chan

状态：已启动预研；基础执行与消息语义已确定，具体接口和生命周期继续讨论。

CoD 面向一项任务调动多个线程、进程或集群机器的重任务场景。每次 `go` 都必须有目标资源池，即使入口不带参数。不指定目标池的启动不成立。swarm 的实现形式包括线程池、本机进程池和动态招募的跨机进程池。每个运行中的 go process 占用 worker 上的专属 OS 线程。两种入口都能移交所有权：以候选拼法 `go on(p) entry_proc(...)` 为例，按入口过程签名中的 `own region`、`own handle` 形参接收实参的所有权；双花括号正文则用显式列表接收。两种写法都从新的初始 TLS 开始，调用者已安装的动态绑定不会传入。Actor 间通过静态强类型的 `chan` 通信。[设计原则](../design/Manifesto.md#核心原则) · [启动写法](../design/SymbolicDynamicScope.md#go-process-launch)

基础发送采用 UDP 式语义，不保证接收、不提供回执。应用按需建立可靠流、重试和业务结算协议。
当系统有依据判断后续发送大概率失败时，应向发送者报系统故障；
其余情况提供“发后不管”的发送语义。
[已确认边界](../design/SymbolicDynamicScope.md#actor-concurrency-direction)

业务预研参考 [nedh 的网络通信](https://github.com/complyue/nedh) 和
[sedh 的集群调度](https://github.com/complyue/sedh)，重点检验请求携带回信端点、
多个 worker 汇流、资源征召、任务结算与取消。
[预研与源码依据](../design/ActorChannels.md)

跨网络的 Actor 通过 UDP 上的 AKCP 流传输任意长度的 packet region。packet region 始终不关联资源池，经类型化 `chan` 传递，两端可以属于不同的池。流中允许有缺口，传输以整个 region 为单位原子地成功或失败。接收 Actor 只能看到完整且通过校验的 region。传输支持队列和背压，容量恢复时可以继续推进。[区域传输](../design/ActorChannels.md#regional-transport-over-akcp)

普通 region 在 `make` 时无须指定 swarm，可作为本地工作空间，也可在满足消息契约时作为 packet 经 `chan` 发送。主进程持有 `own swarm s <- ...`。child go process 持有借用的 `swarm s`。声明 `own region within(s) r <- ...` 后，region 的绑定可在同一 swarm 内随启动参数移交。始终由原来那个仍然 live 的 `s` 释放 `r`。即使同一 swarm 的两个线程共享地址空间，向 `chan` 发送 swarm region 也不合法。同机进程可用共享内存支持启动时的移交。待检验的选择包括成员身份怎样进入静态签名、如何验证动态招募的 worker，以及队列何时接下释放责任。[资源池与共享内存示例](../design/ActorChannels.md#resource-pools-and-ownership-handoff)

声明 `handle type H within(s)` 可要求某种 handle 只能在指定类型的 live swarm 中构造。假如同类型的两个 swarm 分别为 `a`、`b`，在 `a` 中创建的 handle 只由 `a` 释放；即使移交给子 go process，释放责任仍属于 `a`。未声明该限定的 handle 继续按原有规则构造、借用和释放。[handle 的 swarm 限定](../design/ActorChannels.md#swarm-bound-handle-types)

CoD 程序指定目标 swarm 和入口。物理 worker 由 provider 内部管理，没有可指称的 CoD worker 对象或 handle。provider 通过公开接口声明可移交的资源与放置条件。拟用 `swarm type XXX` 上的 transfer method specialization 表达这项能力。找不到匹配 handler 的 owning 实参在编译期报错。同一类型的两个 swarm 可以复用方法，但各自拥有独立身份。一次启动携带的所有 owning 实参必须能交给同一个子 go process。应用用任务标识和类型化回复端点关联结果。provider 的准入与故障处理仍待设计。[provider 声明示例](../design/ActorChannels.md#declaring-a-swarm-providers-handoff-operations)

发送端和接收端可独立建模。其正式类型表达等待 higher-kinded type synonym，再用 producer、transformer、consumer 描述。[高阶类型别名议题](#higher-kinded-type-synonyms) · [管道类型语言讨论](#named-signatures-and-pipelines)

| 待讨论问题 | 区分方案的用例 |
| --- | --- |
| 如何跨记录划分 region、识别缺口并回收残片？ | A 的首块、中间块或末块分别永久丢失，B 完整到达。A 的根不可见，B 可独立交付，A 的迟到片不能复活它。 |
| 如何对组装和就绪队列计量、施加及解除背压？ | 接收 Actor 暂停后恢复。一个远大于传输窗口的 region 在资源充足时仍可完成。明确等待期间的 owner 及关闭后的释放责任。 |
| 两端各有哪些权限，如何建连、关闭和传递回信端点？ | worker 只持发送端，collector 只持接收端。检验不相容的消息、方向和多接收者情形。 |
| 系统故障如何报告，消息 owner 在哪里？ | 比较入队前、入队后和交接后发生故障。区分已消耗的发送者名字、接收端丢弃与应用结算。 |

若启动失败，需确定错误如何报告，以及如何处理尚未完成的移交。释放 swarm region 时仍须由原来的 swarm 执行，handle 则按其自身契约清理。Actor 退出、模块生命周期及外部表示的兼容性也有待细化。[讨论清单与验收场景](../design/ActorChannels.md#decisions-to-discuss-next)
