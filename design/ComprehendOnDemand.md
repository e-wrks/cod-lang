# *Comprehend on Demand, Compile on Demand*

**长期设计纲领 · 2026-12-12**

**人和智能体共同构成[领域作者](../docs/Glossary.md#domain-author)。** 从 CoD¹ 开始，他们一起编写、维护和执行解释领域操作的程序，以及制作和修改程序 DBMR 的程序。前者规定每项操作做什么，后者选取操作并连接成图。两类源码共同表达业务逻辑，有类型的程序图完整承载业务逻辑。智能体将这张图渲染成[可交互的二维界面](SemanticEditing.md#interactive-review)，人可以试算、追问、指出遗漏，和智能体一起修订后再确认。

到了 CoD²，我们还要回答：**凭什么相信这个实现达成了原意？** 到了 CoD³，这份理解还要能指导面向具体环境的原生编译。

[CoD](../docs/Glossary.md#project-and-tools) 要打通从业务意图到原生执行的双向路径。CoD¹、CoD² 和 CoD³ 标记实现[同一个目标的三个阶段](Manifesto.md#cod-stages)。每个阶段都建立在前一阶段的成果之上。贯穿其间的是同一个持续运转的业务系统，包括参与其中的人和智能体。支撑它的软件部署逐步演进，实例的版本和数量都可以改变。上标与语言版本、类型层级及编译趟数无关。

| 阶段 | 要回答的问题 | 这一阶段的成果 |
| --- | --- | --- |
| **CoD¹ · 当前的 CoD 设计与实现** | 怎样共同创作和审阅领域程序，让机器直接执行它？ | 有类型的程序图、供人审阅的界面，以及能解释图中指令和[效应（effects）](../docs/Glossary.md#effect-symbol)的原生执行机制。 |
| **CoD² · Comprehend on Demand，按需理解** | 怎样从业务意图得到合适的对象模型，又能解释每个关键选择？ | 人确认的形式化约定、据此构造的 CoD¹ 实现、可独立核验的证明和可执行的核验触发规则。 |
| **CoD³ · Compile on Demand，完整的按需编译** | 当具体需求出现时，怎样把已经理解的业务逻辑编译成适合目标环境的机器码？ | 从业务约定经面向对象（OO）的实现到原生执行的完整路径，以及每次执行前判断特化机器码是否适用的依据。 |

本文延伸[《CoD 设计纲领》](Manifesto.md#cod-manifesto)。CoD¹ 是当前的建设重点。下面从两个映射框架的真实问题谈起。CoD² 和 CoD³ 仍处于研究阶段。术语见 [CoD 词汇表](../docs/Glossary.md)，语言契约以[各发布版所附的规格](https://github.com/e-wrks/cod-lang/releases)为准。

三个阶段之间有一个刻意的张力。**CoD¹ 彻底排除[闭包（closure）](../docs/Glossary.md#closure)这一语言抽象。CoD² 把闭包放在业务创作的中心，并负责在实现中消解闭包。CoD³ 将由此得到的 CoD¹ 实现按需编译为机器码。**

## 一门语言面对三种工作

在 [2003 年的 Scheme 讨论](https://people.csail.mit.edu/gregs/ll1-discuss-archive-html/msg03277.html)里，Guy Steele 从只有一个 `apply` 方法的对象看闭包。Anton van Straaten 又从闭包出发，把[方法分派](../docs/Glossary.md#from-a-name-to-a-call)本身写成一段计算。那则禅宗公案值得留下的问题是，**在眼前这项工作中，我们希望哪些结构直接可见，哪些细节可以交给别人推导？**

机器要识别同一个对象，找到它的状态，判断谁可以读写、谁负责释放，选定可调用的方法，追踪一次修改影响的其他程序。CoD¹ 优先让这些事实显式存在于类型、[接收者（receiver）](../docs/Glossary.md#receiver)、[所有者（owner）](../docs/Glossary.md#owner)和图的边上。标准库以[具名 OO 成员](../spec/Storage.md#named-library-capabilities)表达由独立类型实现的能力。算法可以写成自由操作，跨类型的关系可以用 [`knowhow`](../docs/Glossary.md#knowhow) 表达。社区库可以选择自己的组织方式。

人类和智能体讨论业务时，往往先关心一件事如何做成。询价成功才订舱，订舱成功才归档。[`monad` 的组合式写法](../docs/Glossary.md#action-composition) `request >>= book >>= report` 让读者在一行里看见这个顺序。一个阶段内部如何保存状态，可以留到单独讨论该阶段时再展开。反过来，当工作转到追查一次错误、修改共享策略时，具名实体和显式关系又很适合人和智能体阅读。[发运与归档](../docs/IdiomaticCoD.md#effects-composition)

整体论（Holism）促使我们问整个业务必须成立的性质是什么。还原论（Reductionism）促使我们寻找能逐项实现和验证的构件。两种范式都能承担这两类工作。**组合性（Compositionality）的价值，在于说明根据各部分的哪些保证、按怎样的连接规则，可以推出整体的保证。** 这也是 CoD² 对形式系统的首要要求。

<a id="cod-1"></a>

## CoD¹ · 让程序图本身可以执行

应用程序里写的是“保存这份人员资料”或“查出这批编号对应的记录”。从这几行代码到数据库实际执行的操作，中间还有别的程序在替作者作决定。一次写入要追问哪些数据被改了，一次查询则要追问代价花在了哪里。

<a id="ogm-save"></a>

### 追加一条关系，保存时却要决定删掉哪些关系

[Spring Data Neo4j #3091](https://github.com/spring-projects/spring-data-neo4j/issues/3091) 的报告者读出一个节点，追加一条关系，再保存节点。为了消除弃用警告，他把 `@RelationshipId` 字段的类型从 `Long` 换成了 `String`。业务代码并不直接使用这个字段。保存后，他发现旧关系消失了。后来贴出的[实际查询和参数](https://github.com/spring-projects/spring-data-neo4j/issues/3091#issuecomment-4318829941)涉及从 `Person` 到 `JurPerson` 的 `PERSON_WORKS_AT` 关系。

维护者起初[没能复现](https://github.com/spring-projects/spring-data-neo4j/issues/3091#issuecomment-4214907314)。他的测试里同样有删除语句，保存后却能查到两条关系。原因在于对象与图之间的映射（OGM）在这条[保存路径](https://github.com/spring-projects/spring-data-neo4j/blob/5fc81aa25bada58a703d2528b7920d3426f835cd/src/main/java/org/springframework/data/neo4j/core/Neo4jTemplate.java#L924-L956)上要同步一组关系：先收集已知的关系标识，再删除指定范围内不在保留名单里的关系。只看日志里有没有删除语句，还不能判断哪些关系被误删。

差别出在生成查询时选用的方言。报告者[追到了一次能力判断](https://github.com/spring-projects/spring-data-neo4j/issues/3091#issuecomment-4319679053)：框架用一条试生成的语句判断能否使用字符串标识 `elementId`，并要求整句恰好等于 `RETURN elementId(n)`。报告者选用的 `NEO4J_5_26` 方言在前面加了 `CYPHER 5`。于是框架判定不支持，生成的删除条件拿数值型 `id` 去比保留名单上的字符串。即使旧关系仍在对象里，它也匹配不上自己的标识。

[修复提交](https://github.com/spring-projects/spring-data-neo4j/commit/68cbfe6c75676c6f7736ae6223f5a6d393889b2b)改为检查语句末尾，并[覆盖多种方言](https://github.com/spring-projects/spring-data-neo4j/blob/68cbfe6c75676c6f7736ae6223f5a6d393889b2b/src/test/java/org/springframework/data/neo4j/core/TemplateSupportTests.java#L110-L138)。修复确认了标识错配。旧关系消失是使用者报告的现象，公开材料没有给出生产数据损失的规模。

**在 CoD¹ 的设计中，要能分别审阅两张图。** 人、机构和任职关系属于数据图。“新增任职”要读什么、写什么、向哪个服务提出请求，属于程序图。若要求是追加，保存后就要重新读取，按约定的身份核对旧关系是否还在、新关系是否只增加了一条。只验总数，看不出一条旧关系被另一条替换。

<a id="orm-query"></a>

### 同一种查询，两种工作负载下的取舍

按一批编号筛选记录，是对象关系映射（ORM）常见的工作。2018 年，Nick Craver 在 [EF Core #13617](https://github.com/dotnet/efcore/issues/13617) 报告了 Stack Overflow 遇到的麻烦。框架把编号逐个写进 SQL，换一批编号，数据库就看到一条不同的语句。SQL Server 为此生成了数百万份只用一次的执行计划。编制计划消耗 CPU，还挤掉其他查询的缓存。想按语句找出开销最大的查询时，这一类工作的代价又被摊散在不同语句上。

EF Core 8 在 SQL Server 上改用一个参数传整批编号，数据库再用 `OPENJSON` 展开。语句稳定了，优化器却不容易看出这批编号有多少个。2023 年，[另一位用户报告](https://github.com/dotnet/efcore/issues/32394)，在他的一批查询中，99% 的时候只传一个编号。他给出的查询只传了 `923`，而据他分析，优化器估计展开后会有 50 行。升级后，有些原本耗时几毫秒的查询，120 秒也跑不完。他先调低框架使用的兼容级别，换回旧的翻译方式。这个开关还会[影响无关功能](https://github.com/dotnet/efcore/issues/32394#issuecomment-2266634632)。

排查也遇到了困难。同一讨论里，一位参与者[在本地构造了接近 28 GB 的数据](https://github.com/dotnet/efcore/issues/32394#issuecomment-1847890771)，仍未重现部署环境中的表现。微软记录了[部分查询可能超时](https://learn.microsoft.com/en-us/ef/core/what-is-new/ef-core-8.0/breaking-changes#possible-query-performance-regressions-around-contains-in-linq-queries)，随后提供按查询选择翻译方式的能力。[EF Core 10 的设计说明](https://learn.microsoft.com/en-us/ef/core/what-is-new/ef-core-10.0/whatsnew#improved-translation-for-parameterized-collection)解释了默认策略为何再次改变，以及为什么仍要让应用选择。两份报告来自不同工作负载，不能把后一份的超时算在 Stack Overflow 上。

**CoD¹ 要让人能从一项领域操作找到它发出的各式请求，也能从一次慢查询找回原来的操作。** 前一个方向让人看见分散在百万份计划里的总成本。后一个方向让人追查，为什么一次只传一个编号的请求会选到不合适的计划。两者都需要知道实际采用的实现和输入规模。

如果数据本来就存成可[直接访问的区域图](GraphGrainedMemoryManagement.md#dbmr-as-a-storage-technique)，兼容的执行器可以沿图工作，省去在应用对象和另一种存储模型之间往返翻译。若仍由外部数据库负责存取，映射和查询计划的取舍都还在。检查程序图不能替代核对外部写入结果，也不能替代用实际工作负载测量。

### 彻底排除闭包这一语言抽象

“OO 优先”还不足以概括 CoD¹ 的选择。**在 CoD¹ 中没有闭包值。** 一段行为需要什么状态、谁有权访问、可以用到何时，在 CoD¹ 中分别有答案。

| 作者要做的事 | CoD¹ 的表达 | 可以依赖的事实 |
| --- | --- | --- |
| 选定无须环境的计算 | [函数值（function value）](../docs/Glossary.md#function-value) | 选中无捕获的函数代码。 |
| 把一段控制结构交给库执行，保留从外层返回的能力 | [`here`](../docs/Glossary.md#here) 同步调用与转发 | 单花括号体可以访问[提供者那次调用](../docs/Glossary.md#lexical-scope)的活跃变量，并保留原来的[控制去向](../docs/Glossary.md#full-scope-and-return-destination)。跨层返回仍要完成沿途清理，回调不能逃逸。 |
| 保存一项带状态的计算或工作 | 显式构造数据 receiver，按契约使用 [functor value](../docs/Glossary.md#functor-value) 或 [`action`](../docs/Glossary.md#action) | 状态由有类型的字段和边承担。调用视图[借用](../docs/Glossary.md#loan) receiver，[区域](../docs/Glossary.md#region-and-root)中的相应字段保留指向同一 owner 内 receiver 的边。 |
| 调用时使用当前环境提供的能力 | 动态安装的[效应符号（effect symbol）](../docs/Glossary.md#effect-symbol) | 依赖受检查，调用使用当时有效的绑定，离开安装作用域时恢复。 |

允许编译器选择寄存器、栈或合法的作用域内后备存储。若程序企图让一次词法访问超出其有效期，编译器不能靠装箱共享变量、保留整个栈帧或延长 owner 寿命来接受它。社区库仍然可以用对象实现高阶组合，所有保存和调用都遵守同一组规则。即使从数学上可以把某个可调用对象看作闭包，也不能据此推导出任何额外的存储权限。[无闭包的语言模型](CallableViewsAndCaptures.md#language-model-no-closure-abstraction) · [显式生命周期](GlobalVariablesDoneRight.md#explicit-lifetimes-without-closures) · [可调用形式与存储](../spec/Calls.md#callable-selection-and-storage)

### 一对花括号决定谁在返回

把一段代码交给库，作者至少有两种意图。有时它要算出一个值，交还给库继续加工。有时它已经算出了外层问题的答案。读到 `return` 那一行，能分清这两件事吗？

Julia 的 [`do` 块](https://docs.julialang.org/en/v1/manual/functions/#Do-Block-Syntax-for-Function-Arguments)把匿名函数写在调用后面，作为第一个实参传入。下面的 `return 7` 从这个匿名函数返回。两次加法都会执行，`demo()` 得到 108。[Julia 对 `return` 的说明](https://docs.julialang.org/en/v1/base/base/#return)

```julia
plus_one(body) = body() + 1

function demo()
    n = plus_one() do
        return 7
    end
    return n + 100
end
```

CoD 也能把正文写在调用后面。作者还可以选择是否在这里建立一个新的返回边界。

```cod
func plus_one(here body() -> UInt64) -> UInt64 {
    body() + 1
}

proc demo() -> UInt64 {
    val n <- plus_one() { return 7 }
    return n + 100
}
```

| 只替换 `plus_one()` 后面的正文 | 谁拿到 7 | `demo()` 的结果 |
| --- | --- | --- |
| `{{ return 7 }}` | `body()` 返回给 `plus_one`，与上面 Julia 例子的返回去向相同。 | 108 |
| `{ continue 7 }` | 这一次 `body()` 调用得到反馈。 | 108 |
| `{ break 7 }` | 整个 `plus_one()` 调用直接交付 7，跳过加一。 | 107 |
| `{ return 7 }` | `demo` 的调用者直接得到 7，两次加法都跳过。 | 7 |

写一段独立计算时，Julia 的 `do … end` 和 CoD 的双花括号都很自然。单花括号的价值在于**让库定义的控制结构读起来像语言自带的控制结构**。把遍历交给库，原来循环体里的 `return` 仍然可以结束外层过程。中间加几层同步转发，业务作者也不必逐层约定特殊返回值。代价是增减一层花括号足以改变程序的答案，格式化和重构都须保留这层含义。

把加法换成[运费结算](../docs/IdiomaticCoD.md#preserve-the-intended-control-destination)，就能看出这个区别值多少钱。基础运费 100，附加费 7，客户获准全额免运费。若免单正文把 0 交还给计算附加费的步骤，后面仍要加上基础运费，客户就会被收取 100。若它从整次运费结算中[跨层返回](RangedForAndGenerators.md#returning-from-a-library-traversal) 0，才兑现了全额免单。

因此，Comprehension 在解释一份翻译时，要能回答业务方的追问。**“你证明了算出来的是零。凭什么说客户最后应付的运费也是零？”** 证据应当从免运费条件一直追到最终交付的运费总额，指出哪次加法被跳过、哪些清理仍须完成，以及清理失败会怎样影响交付。

<a id="program-execution"></a>

### 原生的领域机器，直接解释的业务图

“同一笔收款只计一次。”要追查某天的合计，既要找到当天的程序，也要弄清它收到了什么、采用哪套编号规则、由谁登记结果。把一次执行写成 `execute(P, S, I, H)`，就能分开看这四件事。

| 输入 | 核账时要问的问题 |
| --- | --- |
| 程序 P | 用的是哪一版归组规则？什么情况计入合计，什么情况转入待查？ |
| 执行状态 S | 正在核对哪个门店、哪个营业日？已收到哪些通知，哪些组还在等凭据？ |
| 集成上下文 I | 对这些机型，哪个字段标识一笔收款，哪个字段只标识一次发送？采用哪一版领域映射？ |
| 解释 H | 由谁响应登记请求？这次执行采用只记录请求的预演解释，还是获准更新正式账簿的实盘解释？ |

[高级虚拟机（HLVM）](../docs/Glossary.md#hlvm)直接解释[磁盘支持的内存区域（DBMR）](../docs/Glossary.md#dbmr)里的[有向图（DCG）](../docs/Glossary.md#dcg)。领域指令可以由可调用的区域数据对象承载。兼容的执行器已具备原生编译的调用方法和[效应处理程序（handler）](../docs/Glossary.md#handler)。一张用已有指令组成的新图，核对类型连接、依赖、解释和权限后即可运行。持久节点无须保存本进程的代码地址、栈帧或这次安装的 handler。[图边与重定位](../spec/Regions.md#graph-edges-and-backing-movement)

预演与实盘可以在同一进程并存。业务程序决定何时提出请求、收到回复后如何继续。每次执行都要明确选择解释，不能由加载顺序决定是否真的记账。更换 H 可以预演同一份 P，改动归组规则则产生新版 P。执行中断后，要分别处理[怎样继续计算和怎样核对外部操作](SymbolicDynamicScope.md#resuming-an-order)。

**一条共用的规则，每次执行仍有自己的状态。** 日结和月末复核可以指向同一个归组节点，各自处理不同的通知。完整保存和重开图要保留这项共享关系。把一个节点复制两份，今天算出的合计也许相同，以后修改其中一份就会看出区别。反过来，共用节点也不能成为沿用上次执行结果的理由。

预先编译好领域机器，就有了可运行、可观测的基准。再为具体图生成机器码，可以减少分派、内联节点或提前计算稳定条件。若主要耗时来自外部服务，收益可能很小。要把生成与编译成本、实际复用次数和每次运行所需的核验成本一并计入。

<a id="cod-2"></a>

## CoD² · 把理解工作做成可以验证的成果

人确认了一个业务决定，往往还有多种实现可选。CoD² 研究怎样让人和智能体把决定、允许的变化和适用条件写成约定，再从约定构造 CoD¹ 实现。作者应能沿着业务概念查到实现里的对象、操作和依赖，也能从实现中的选择反查它依据的前提。

<a id="cod-2-proofs"></a>

### 用证明解释业务决定

哪几项局部保证足以推出整体结论？哪些含义还要请人决定？条件改变时，哪些推导已经失效？我们希望把这些问题的答案连同定义、版本和未决事项留下来，让下一位审阅者能够有针对性地复查。

智能体可以提出候选实现、生成证明、寻找反例，也可以改进解释。**证明的接受由独立的检查规则决定。** 检查器应能在没有原智能体、没有对话记录的情况下，重查所依赖的定义、前提和推导。解释若超出了证明，审阅者应能定位到第一项缺失的前提。探索失败、检查超时、发现反例和证明成立要分别报告。

形式化也有边界。证明只能约束已经表达出来的意图。一个实现即使与一份错误的业务约定完全一致，仍可能给使用者造成损失。可读解释与机器核验应当指向同一主张，业务方仍须审阅主张本身。

<a id="verification-triggers"></a>

### 哪些条件触发核验

**CoD² 的 Comprehension 语言应当既能表达核验的触发条件，又能执行这些规则。** 写下一项主张时，要能说明它依赖哪些定义、事实和约束。使用这项主张时，触发规则要能依据本次条件，确定需要哪些检查和证明，已有证据还适用于哪些结论。

例如，某一版机器码按特定的编号规则做了特化。在同一家店、同一营业日、同一台收银机上，不同收款使用不同的收款号，同一笔收款重发时沿用原号。另一家店即使使用相同的程序图，也要核对它的设备和编号规则能否支持这项前提。若设备只提供发送编号，原有推导就不能支持按收款号归组。核验应指出缺少哪一项依据，让人能决定是否补充凭据或改用另一套规则。

适用性取决于推导和特化实际用过的前提。无关的报表标题改变，不会推翻收款号的唯一性。即使程序图完全没变，所用机型的编号契约改变，也可能使证明失效。哪些证据仍适用、哪些义务须重新证明，都要能从这些规则得到解释。

<a id="cod-3"></a>

## CoD³ · 从已理解的业务到机器码

完整的 Compile on Demand 从一项具体需求出发，复用仍然成立的理解成果。智能体要指出哪些选择依赖已经改变的条件，把影响业务的决定交还给人。选定并检查 OO 实现后，由编译器针对所选[模块世界（module world）](../docs/Glossary.md#module-world-and-tls-world)中的解释、类型、布局、能力契约和目标环境生成机器码。执行结果应能追溯到当时的程序版本、业务约定和构建条件。

**特化机器码每次执行前，都必须确认它在本次条件下符合业务表述和约束。** 首次运行和此后的每次运行都要执行[核验触发规则](#verification-triggers)，完成必要的检查和证明。依据不足就不允许执行。上次执行成功本身不能充当本次证明。

例如，若把只记录请求的预演处理程序内联进机器码，切到正式记账时，即使 P 完全相同，这份代码也不能兑现实盘的写入契约。可以另选相容的产物或重新生成，再核验它是否满足本次要求。

**CoD³ 研究的是从意图到原生执行的完整路径。** 为一张图生成机器码并不能解释图所承载的业务逻辑为何符合原意。反过来，智能体可以构造出能够独立编译的 CoD¹ 源程序，未必要为图解释器增加即时编译（JIT）。[原生执行与特化](AheadOfTimeExecutionPreparation.md#responsibilities-and-native-path)

同一业务既可由 HLVM 解释又可由生成的 OO 实现执行时，给它们相同输入和效应回复，比较请求轨迹、结果、失败、可观察的[清理](../docs/Glossary.md#cleanup-and-completion)和[图发布](../spec/Regions.md#publishing-a-private-graph)。另行检查必须保留的源图身份和编辑关系。两条路径若共同依赖同一个有误的翻译，就可能一起出错，因此还需要独立的业务约定和反例。CoD² 的业务证明本身也不证明编译器、原生处理程序或目标机器正确。

## 从业务表述到可复核的论证

### 先证明消解闭包保留了什么

CoD² 希望让作者先组合行为，再由智能体找出合适的 CoD¹ 对象模型。作者可以在定义一条规则时选定它所依赖的条件，等调用时再提供业务输入。翻译时，每个自由变量都要交代由哪个字段、对象关系或调用时的绑定承接，何时读取，在哪段时间内有效。

以价格上限为例。构造过滤器时上限为 100，随后调整为 70，再送来价格 80。复制 100 的实现会接受，读取同一项可变配置的实现会拒绝。两者都可能通过存储检查。作者须说明哪种行为符合约定，智能体才有依据证明转换保留了原意。[活绑定与快照](ParserCombinatorLibSupport.md#lexical-composition-or-an-independently-owned-plan)

组合时还要核对领域类型、分支覆盖、[效应需求](../docs/Glossary.md#family-wide-effect-requirement)、失败传播，以及下一步所需的值和权限。若两种实现对今天所有输入都给出相同的请求和结果，却在明天修改一条共享规则时产生不同的后果，作者还要说明哪些关系必须共同保留。

[《Algebraic Effects Is All You Need》中的局部修改](https://github.com/e-wrks/cod-effects/blob/9fd44b29ef74f49d4d81ed367882aeb04cb4f38f/papers/AlgebraicEffectsIsAllYouNeed.md#what-the-planner-can-check)给出可逐项复核的具体案例。比较抽象请求时，应说明允许观察的参数、次数和顺序。若要把结论推广到外部服务实际收到的参数，还要固定相关领域映射和单位换算，或证明它们对所比较的输入等价。验证共享则须另查[边的目标身份和所属区域](../spec/Regions.md#graph-edges-and-backing-movement)。

### 哪些改写可以交换次序

构造一条规则时，可以先展开一个纯定义再代入实参，也可以先代入再展开。能否对限定的纯表达式证明，从同一项出发的任意两条有限改写路径都能继续走到共同的项？

Masako Takahashi 在 [*Parallel Reductions in λ-Calculus*](https://doi.org/10.1006/inco.1995.1057)（1995）中给出了一种证明合流性的方法。对原项 `M` 做一次完全展开（complete development），同时收缩其中原有的全部 β 可约式，得到 `M*`。若一步平行归约得到 `M ⇒ N`，则还能走一步 `N ⇒ M*`。共同目标只取决于原项。这一步可以产生新的可约式，合流性本身也不保证计算终止。

可先让[独立检查器](#cod-2-proofs)核验两条推导中的绑定、代入和定义版本。若要把这种方法用于 CoD²，还须证明所选平行归约与逐步改写能到达相同的项，并为新增规则重新证明上述性质。[类型层的重叠方程](TypeLevelProgramming.md#when-type-reductions-disagree)给出了一个失去合流性的反例。

归约顺序的证明不能授权实际执行时提前发出外部请求。还要核对[实参求值次序](../spec/Calls.md#argument-binding-and-defaults)以及[请求时有效的绑定、失败与清理](../spec/Calls.md#incoming-bindings-and-checked-departures)。

### 给解释规定证据边界

| 说法 | 可以怎样复核 | 结论的范围 |
| --- | --- | --- |
| 日结和月末复核应共用一条规则 | 让业务方确认，改一处时是否应同时改变两处行为。 | 这是业务决定，无法从今天的合计倒推。 |
| 这一版程序确实共享规则 | 核对两处引用指向的节点身份和所属区域。 | 只对核对过的版本成立。 |
| 重发不会多算 | 核对编号的适用范围、重发约定、归组条件和每组计数。 | 若要证明没有漏算，还需要每笔收款都已上报的依据。 |
| 实盘登记符合约定 | 核对外部写入、并发、故障和恢复条件。 | 单凭处理程序签名和预演记录无法断定。 |
| 这个实现更快 | 在指定目标和工作负载下测量。 | 要交代输入规模、度量和执行条件。 |

读者应能从一句短答找到同一主张、前提、对象、推导和依赖版本。一次执行可以反驳全称主张，几个成功样例只能说明相应输入。循环还可能需要不变量、终止条件或可观察的有限执行前缀。

### 专项研究 · 以古汉语文法构造 Comprehension 的形式语言

能否让人类和智能体用同一套文法立约、发问、推理和作答？一种研究方向是选取古汉语句式，赋予它们精确的组合规则。下面试用核账中的一句话，检验两个推理方向。

| 试拟的约定 | 形式读法 | 单凭这句能推出什么 |
| --- | --- | --- |
| 号同而额异，则列其组待查。 | 同号异额 → 待查 | 发现同号异额，可以断定整组会列入待查。 |
| 惟号同而额异，乃列其组待查。 | 待查 → 同号异额 | 已经列入待查，可以断定出现了同号异额。 |

若缺少可靠收款号也须待查，第二句就把允许的原因说窄了。还可以问，“其组”以何为界？“号同”是否包括两台不同收银机用了同一个号？立约时选定的门店、营业日、机号和编号规则，怎样与这次处理的通知相接？这涉及闭包、指代、省略和绑定。上下文容许多种解释时，要能找出让答案不同的情形，请作者明言。

### 何时重新理解

一份可复用的理解成果应保留业务决定、仍可自由选择的部分、概念与实现的对应关系、证明及其依赖、未决的问题和核验触发规则。需求或环境变化时，先找出哪些前提受到了影响。

- 待查单改交另一组人复核，若认定重复收款的条件没有变化，可以单独核查分派和权限。
- 登记超时的解释变成“结果未知，须对账”，原来的回复分类可能已经不完整。需要重新讨论业务语义和恢复义务。
- 改变[图指针宽度](../docs/IdiomaticCoD.md#choose-the-graph-pointer-width-for-each-owner)或目标处理器，要核查布局、[原生接口](../docs/Glossary.md#native-provider-and-abi)和生成代码所依赖的条件。若业务推导依赖的身份和行为都没有改变，推导仍然适用。

[核验一项主张](#给解释规定证据边界)用的是它所依赖的前提。[审阅和发布修改](SemanticEditing.md#审阅与发布)还要核对基准版本、冲突和权限。
