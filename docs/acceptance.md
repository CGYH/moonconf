# moonconf 验收记录

> 记录日期：2026-12-06。本文只登记真实执行结果；未执行项不标记通过。

## 工具链原始版本证据

执行环境：Windows 11，仓库根目录 `moonconf/`。

```text
$ moon version --all
moon 0.1.20261126 (ccd306a 2026-11-26) ~\.moon\bin\moon.exe
moonc v1.0.0-rc1+3c0520448 (2026-11-26) ~\.moon\bin\moonc.exe
moonrun 0.1.20261126 (ccd306a 2026-11-26) ~\.moon\bin\moonrun.exe

$ moonc -v
v1.0.0-rc1+3c0520448 (2026-11-26)
```

`moon`/`moonrun` 的 `0.1` 日期化工具版本与 MoonBit 编译器/核心库的
`1.0.0-rc1` 语言版本分开记录，不将其误写为 1.0.0 正式版。

## 工程探针与门控

阶段 1 的实际源码覆盖了 `struct`、`enum`、泛型数组、`for…in`、
`suberror`、`raise` 和 `test`。2026-12-06 已执行：

| 命令 | 结果 |
|---|---|
| `moon fmt --check` | 通过；23 个任务完成 |
| `moon check --target all --deny-warn` | 通过；23 个任务完成，0 警告/错误 |
| `moon test --target all` | 通过；wasm、wasm-gc、js、native 各 4/4 测试通过 |

初次检查发现空占位包的未使用 import 会被 `--deny-warn` 拒绝；已移除尚未
使用的 import，后续任务将在首次真实使用时恢复对应依赖，没有隐藏警告。

新增代码不使用已确认弃用的 `#derive(Show)`。性能时延、吞吐量和资源占用
指标仍待用户确认；本阶段只提供处理上限，不作性能达标声明。

## 阶段 2：XML 依赖选型与安全适配

选型结果：`thy1016/moonxml@0.3.2` 的 `base` 包。其公开 API 实测覆盖
namespace URI/local name、属性与混合内容、CDATA、非法 XML 行列位置；外部实体
resolver 缺省为 `None`。适配器在调用依赖前额外拒绝 DTD/ENTITY，不提供文件或
网络 resolver。直接依赖和传递基座的许可证证据见 `THIRD_PARTY.md`。

2026-12-06 实测：

- `moon check --target all --deny-warn`：通过，无警告或错误。
- `moon test --target all`：wasm、wasm-gc、js、native 均为 10/10 通过。
- XML 用例覆盖同名不同 URI、空前缀属性、非法 XML、DTD/外部实体、深度与节点
  上限、属性/文本转义、CDATA `]]>` 切分和解析—编码—解析语义往返。
- CDATA 初版回归曾暴露分隔顺序错误；已修复并由上述四目标测试复核，未删除或
  放宽原断言。

## 阶段 3：fixture 与来源证据

2026-12-06 已执行 `python tools/validate_fixtures.py`：

```text
JSON files: 82
Cases: 220; unique IDs: 220
Categories: {'NA': 62, 'bounds': 57, 'normal': 83, 'reference': 2, 'round-trip': 13, 'truncation': 3}
Representative/reference XML validation: PASS
Fixture structure, sizes and secret exclusions: PASS
```

- RFC 6241：48 个原文 P0 fixture、21 个 NA，另有 1 个明确标记的编辑组合案例。
- RFC 7950：20 个 normal（含 5 个保留原文的多根片段）、41 个 NA。
- 自造：87 项；参考：2 项。三个代表案例 ID 和参考 commit 均经独立断言复核。
- libnetconf2/sysrepo HEAD 再次通过 `git ls-remote` 核实，与 THIRD_PARTY.md
  固定值一致。完整 libnetconf2 配置中的私钥字段未入库。
- 现有工程门控复验通过，四目标仍各 10/10；本阶段尚未运行 MoonBit fixture
  执行器，不能据此宣称 220 项语义验收已通过。

## 阶段 4：YANG 模型、显式引用与精确值校验

2026-12-06 实测：

- `moon fmt --check`：通过，33 个任务完成。
- `moon check --target all --deny-warn`：通过，无警告或错误。
- `moon test --target all`：wasm、wasm-gc、js、native 均为 28/28 通过。
- YANG 回归覆盖 module/submodule、全部 P0 语句、来源位置、多 revision、显式
  import/include、typedef、grouping/uses、list key、choice/case、依赖/复用循环、
  重复节点、截断和 container 深度上限。
- 16 种内置类型均有界内或词法合法用例；整数逐位宽验证上下界和越界诊断，
  uint64 最大值与 decimal64 的 18 位小数边界不经过 `Double` 或 JSON number。
  enumeration、bits、decimal64、leafref、identityref 的必需声明约束均有失败回归。
- RFC 7950 的 typedef、grouping/uses、bits、identityref 入库片段已建立同名包内
  语义回归；grouping 所需 `inet` 类型由显式 import 文档提供。自造
  `custom-yang-module-all-p0` 用于 AST/schema、来源链及重复构建一致性断言。
- 上述结果是任务 4 的包内解析/schema/值回归，不是任务 8 的完整 fixture 执行器
  结果；220 项全量语义验收仍待后续阶段执行。length/pattern 完整求值不在 P0，
  对应声明明确返回不支持，而非静默忽略。

## 阶段 5：YANG/XML 实例映射与语义往返

2026-12-06 实测：

- `moon fmt --check`、`moon check --target all --deny-warn` 通过；wasm、
  wasm-gc、js、native 各 97/97 测试通过。
- 62 个已入库 YANG/XML fixture（47 个自造、15 个 RFC）均建立同名包内回归；
  34 个正向与 28 个负向案例按审核预期通过。正向逐例执行解析—编码—再解析，
  以带路径、预期值和实际值的结构化语义差异比较，不要求格式化 XML 字符串相等。
- 映射覆盖 namespace URI + 本地名、list key 缺失/重复/类型/身份冲突、
  choice/case、空容器、全部 P0 值类型、leafref 兄弟叶目标类型和 identityref
  XML prefix。另有 XML 截断、深度/节点/输出上限与编码前二次校验专项。
- RFC 原文未提供完整 module 的片段由测试显式补充 schema/import；仅清除数据节点
  的测试命名空间以匹配原始 XML，定义命名空间仍供 identityref 使用，不做隐式 I/O。
- P0 边界保持明确：复杂 leafref 路径、引用目标存在性和完整 identity 派生求值
  未宣称支持。上述 62 项不是任务 8 的 220 项完整六类 fixture 验收；全量运行器、
  状态/判定分轨与 JSON envelope 仍待后续任务完成。

## 阶段 6：八类基础操作离线编解码

2026-12-06 实测：

- `moon fmt --check`、`moon check --target all --deny-warn` 通过；wasm、
  wasm-gc、js、native 各 156/156 测试通过。
- 51 个操作 fixture（12 个自造，含 1 个非法枚举；其余为 RFC 请求）均实际执行
  解析—编码—再解析，覆盖 get、get-config、edit-config、copy-config、delete-config、
  lock、unlock、close-session 及 merge、replace、create、delete。
- 保留 filter/config、URL/命名 datastore、default/error/test option；根操作缺省为
  merge，嵌套显式操作单独可查询。补测缺字段、重复 filter、错误 namespace、未知
  操作、嵌套非法值、空 URL 和输出上限。
- 离线执行请求返回 `OFFLINE_EXECUTION_UNAVAILABLE`，编解码成功不代表设备执行。
  完整 RPC、分帧、能力协商和 rpc-error 验收仍属于后续任务。
## 阶段 7：经典分帧、消息协商与 rpc-error

2026-12-06 实测：

- `moon fmt --check`、`moon check --target all --deny-warn` 通过；wasm、
  wasm-gc、js、native 各 232/232 测试通过。
- 73 个 NETCONF fixture 全部执行：57 个 success、6 个 protocol_error、10 个
  local_failure。合法协议错误作为结构化数据返回，不与本地诊断混计。
- 覆盖经典单帧/连续帧、缺尾/垃圾尾部/chunked 拒绝、帧数/错误数上限、hello
  原顺序与共同能力排序去重、rpc/rpc-reply/message-id 关联及八类操作负载。
- rpc-error 保留 error-type/tag/severity、app-tag、path、带语言 message 和结构化
  error-info，多错误原序保留。另测空 message-id、缺失字段和非法枚举。
- 5 个 filter 片段走 XML 过滤器语义往返；裸 RFC XML 与带分界符的经典帧分轨。
  不建立网络会话；220 项完整六类 fixture 验收仍属于任务 8。
## 阶段 8：六类验收运行器、差异报告与 JSON envelope

2026-12-06 实测：

- `moon fmt`、`moon check --target all --deny-warn` 通过；wasm、wasm-gc、js、
  native 各 241/241 测试通过，其中新增 9 个验收包契约测试。
- `fixture_descriptors()` 注册 220 个唯一案例，固定包含 normal、bounds、NA、
  truncation、round-trip、reference 六类。每项含真实相对路径、复现命令及适用的
  标准/参考证据；`render_fixture_manifest` 直接从该唯一注册表生成机器可读清单。
- `run_fixture` 分离 CaseStatus 与 Verdict：预期截断实际为 `local_failure/pass`，
  合法 rpc-error 为 `protocol_error/pass`，并同时保留结果和有序协议错误。负向案例
  还核对稳定错误码及指定上下文；无依据 NA、缺失参考证据和语义字段缺失均判失败。
- `run_suite` 在注入失败后继续执行后续案例，六类统计总数守恒；重复 case_id 或
  模糊工具链会使报告失败，不能伪造整体通过。
- JSON envelope/report 集中转义并固定键顺序，包含完整输入、标准/参考证据、诊断、
  差异、复现命令、工具链与 P0 scope。64 位整数按字符串渲染，未知位置保留
  `location:null`，不加入墙钟、随机 ID 或机器绝对路径。
- 本阶段证据是核心契约测试与注册表检查。CLI 显式文件/预期 JSON 装载、独立进程
  解析 stdout 以及真实 220 项 acceptance 执行仍属于任务 9，不在此提前宣称通过。
## 阶段 9：CLI 与三个代表案例复现入口

2026-12-06 实测：

- `moon fmt --check`、`moon check --target all --deny-warn` 通过；wasm、wasm-gc、
  js、native 各 242/242 测试通过。CLI 使用 async/fs 与 JSON 宿主 API，仅支持 native；
  核心包仍保持无 I/O 并覆盖全部目标。
- `fixture <case-id>` 与 `acceptance` 均按描述符显式读取真实文件。对象数组按
  case_id 精确选择，预期 JSON 保留数字词法并转换为强类型语义字段。YANG 辅助
  文档、RFC 片段和多根 XML 都显式装载，无网络、设备或凭据处理。
- stdout 仅 JSON，stderr 仅宿主日志/用法。成功与合理 NA 返回 0，案例或套件失败
  返回 3，宿主错误返回 2。未知案例、缺失文件、非法预期状态和参数错误均实测为
  退出 2 且 stdout 为空。
- 三个代表案例由独立 Python JSON 解析器验证通过：`hello` 与 `get-config` 为
  `success/pass`，`edit-config-error` 为 `protocol_error/pass` 且 diagnostics 为空。
  原始输出分别入库至 `docs/examples/rfc6241-hello.json`、
  `docs/examples/rfc6241-get-config.json`、
  `docs/examples/rfc6241-edit-config-error.json`。
- 完整 acceptance 实际输出 220 项，退出码 3，`passed=false`。六类统计为：
  normal 43 通过/40 失败，bounds 40/17，NA 0/0/62 不适用，truncation 1/2，
  round-trip 6/7，reference 0/2。合计 90 项通过、68 项失败、62 项合理 NA，
  总计 220 项；各案例结果完整保留，失败未阻断后续执行。
- 当前 68 项差异包括尚未实现的 YANG/YANGXML 投影、部分诊断上下文、filter/reply
  字段及 reference 叶值。这些是任务 10 的明确剩余工作；本阶段不声称 P0 零失败。
- `docs/toolchain-evidence.json` 的 moon/moonrun `0.1.20261126 (ccd306a)` 与
  moonc/core `v1.0.0-rc1+3c0520448` 已和本次版本命令原始输出逐项解析核对一致。

## 阶段 10：跨层诊断、安全与四目标回归

2026-12-07 实测；本阶段实现与证据尚未提交，未执行 push：

- `moon info && moon fmt` 成功；`moon fmt --check` 成功。
- `moon check --target all --deny-warn` 成功，无警告或错误。
- `moon test --target all`：wasm、wasm-gc、js、native 各 **244/244** 通过。
- native `acceptance` 退出码 **0**，`passed=true`，220 个唯一案例全部输出；
  六类固定顺序和分类计数守恒：normal 83/83，bounds 57/57，
  NA 62 项合理不适用，truncation 3/3，round-trip 13/13，reference 2/2；
  合计失败 0，未把 NA 计作通过。
- 此前 9 项诊断差异均已消除：XML 截断根节点保留原 cause/位置并新增
  `reason=missing_end_tag`、`element=root`；YANG 缺失引用补齐 import/include/
  typedef/uses 类型；四类循环均保留原依赖顺序并输出首尾一致的节点链。
  对应 fixture 和原有断言未删改，另补 XML 与 typedef/grouping 定向测试。
- 三个代表案例均通过独立 Python JSON 校验：hello、get-config 为
  `success/pass`；edit-config-error 为 `protocol_error/pass` 且保留协议错误。
  原始 stdout 分别保存于 `_build/task10_hello.json`、
  `_build/task10_get_config.json`、`_build/task10_edit_error.json`。
- 两次独立完整 acceptance 的 stdout 与 stderr 均逐字节一致；报告无机器绝对
  Windows 路径、墙钟字段、随机 ID 或凭据形态内容。`tools/validate_fixtures.py`
  实测通过：82 个 JSON 文件、220 个唯一 ID，输入规模与秘密排除校验通过。
- 安全与失败隔离由包内契约测试覆盖：DTD/ENTITY 在依赖解析前拒绝；XML/YANG
  深度、节点、文本、帧数、错误数上限返回明确失败；注入错误案例后后续案例仍
  执行，无依据 NA 与缺失参考证据均判失败。
- 核心 `src/` 包只依赖内部模块、`moonbitlang/core` 及唯一 XML 适配依赖；
  源码未使用文件、环境、进程、socket、墙钟或随机 API。显式文件装载仅位于
  native CLI 宿主，核心没有网络、隐式文件、凭据或设备执行能力。
- 处理上限只用于防失控，不声称性能 SLA；leafref 仅解析目标 schema 类型，
  不求值 XPath/current() 或实例存在性。P0 范围外能力仍按原清单排除。
- 原始日志/报告保存在 `_build/task10_fmt_check.log`、
  `_build/task10_check_all.log`、`_build/task10_test_all.log`、
  `_build/task10_acceptance.json`、`_build/task10_acceptance_repeat.json` 等；
  `_build/` 按仓库规则不进入提交。

## 阶段 11：使用、合规与可追溯证据

2026-12-07 实测：

- 新增 `README.md` 的真实范围、核心 API、构建与三个代表案例入口；
  `README.mbt.md` 保持包清单入口并链接到完整说明。
- `tools/render_acceptance_evidence.py` 实际运行 native acceptance 两次及三个
  代表案例，检查 220 个唯一 ID、固定六类、计数守恒、NA 理由、工具链与确定性；
  `docs/acceptance-report.json`、`docs/fixture-scales.json`、`docs/compliance.md`
  均由实际输出生成，可用 `--check` 复核漂移。
- `docs/fixture-scales.json` 为每个已发布 fixture 计算实际文本长度，保留已声明的
  深度/帧数等字段；无声明时为 null，不编造规模。`tools/validate_fixtures.py`
  继续检查全部 82 个 JSON、220 个唯一 ID 与已有声明规模，结果通过。
- `THIRD_PARTY.md` 补齐 XML 传递基座来源，并通过固定 commit 原始 LICENSE URL
  实测复核 libnetconf2/sysrepo 的 BSD-3-Clause 文本；标准与参考版本继续分离。
- `moon fmt --check`、`moon check --target all --deny-warn` 通过；四目标测试
  仍各 244/244。README 与合规文档的本地链接均通过存在性检查。

## 阶段 12：最终独立构建与一致性审查

2026-12-07 实测：

- 完整版本命令与 `docs/toolchain-evidence.json` 一致；原始输出在
  `_build/task12_versions.log`。
- 使用独立目标目录 `_build/task12-clean-build` 重新编译并执行检查/测试，不复用
  默认构建目录结果；`moon check --target all --deny-warn` 通过，四目标各
  244/244。native acceptance 退出 0，220 项零失败。
- `python tools/render_acceptance_evidence.py --check` 通过；已入库报告、规模与
  合规矩阵和真实 CLI 一致。fixture 校验再次通过。
- `docs/final-review.md` 记录规格追溯、证据位置、安全/确定性和范围边界。
- 全量 158 个入库文件的凭据/私钥模式扫描通过；未发现真实设备凭据。
- `PROJECT.md` 已更新实际工程验收状态。未执行 mooncakes 发布。

## 阶段 13：RFC 7950 §9 全部 19 种内置类型

2026-12-10 实测：

- 新增 empty、union、instance-identifier 的类型名解析、schema 约束、值解析、XML 映射、编码与语义往返；RFC 原文依据为 §9.11～§9.13 及 §14 instance-identifier ABNF。
- empty 覆盖无值/空元素、非法文本与子元素、禁止 default；union 保留成员顺序与实际匹配成员，支持 typedef/empty/instance-identifier 等组合及完整上下文失败回退。
- instance-identifier 覆盖显式限定名、key/leaf-list/位置谓词、XML namespace URI 绑定、路径/schema 校验与不同前缀的语义往返。目标实例存在性、require-instance 数据树求值及通用 XPath 仍是 P1；when/must/unique 完整求值与 leafref 实例存在性也未扩张为已完成。
- `fixtures/custom/yang-rfc7950-types.json` 与 RFC fixture 提供正常、边界、非法值和往返用例；RFC 原文、编辑组合及 XML/schema 包装均在 `derivation` 中区分。
- 本阶段 native 包内测试 272/272；`moon run cmd/moonconf --target native -- acceptance` 退出 0，`passed=true`。
- 236 个唯一案例：178 通过、0 失败、58 合理 NA。normal 90 通过/0 失败/0 NA；bounds 64 通过/0 失败/0 NA；NA 0 通过/0 失败/58 NA；truncation 3 通过/0 失败/0 NA；round-trip 19 通过/0 失败/0 NA；reference 2 通过/0 失败/0 NA；六类计数守恒，NA 均有书面理由。
- 真实报告由 `tools/render_acceptance_evidence.py` 重跑两次验收及三个代表案例生成；`docs/acceptance-report.json`、`docs/fixture-scales.json`、`docs/compliance.md` 使用同一份结果。

### 阶段 13 最终门控复核

- `moon update`、`moon fmt`、`moon fmt --check` 通过。
- `moon check --target all --deny-warn` 通过，无警告或错误。
- `moon test --target all`：wasm、wasm-gc、js、native 各 **272/272** 通过。
- native acceptance 退出 **0**，236 个唯一案例，178 通过、58 个有理由 NA、0 失败，六类计数守恒。
- `python tools/validate_fixtures.py`：88 个 JSON 文件、236 个唯一 ID；结构、规模和秘密排除通过。
- `python tools/render_acceptance_evidence.py` 与 `--check` 均通过；重复验收语义一致，三个代表案例 JSON 契约通过。
- `python tools/sync_rfc7950_types.py --check` 通过，生成式注册表/回归与 fixture 无漂移。
- `moon package --list` 成功；发布清单不含内部交接文件、密钥或临时调试文件。`moon.mod` 仍为 0.1.1，未执行 moon publish。


## 当前版本：约束、节点属性与 XSD pattern（2026-12-11）

- 本版本仍定位为 NETCONF/YANG 离线编解码与确定性验收工具；本记录的当前实测不代表 RFC 全量实现。
- 新增多层 range/length/pattern 限制合并、Unicode 字符与 binary 八位组长度、XSD 整串匹配、invert-match、pattern 错误字段、mandatory/default/min/max-elements/ordered-by/config/status 校验。
- 修复 typedef 派生 `length` 的边界检查：合法 `2..max` 在父长度值域内裁剪，越出父值域的 `0..max` 返回语法错误；未删除失败测试或改为 NA。
- 本版本不包含 XPath、augment、rpc/action YANG 建模、notification 数据模型或真实 datastore 事务；未求值的 when 条件显式失败。
- `moon check --target all --deny-warn` 通过；wasm、wasm-gc、js、native 各 **280/280** 测试通过。
- native acceptance：245 个唯一案例，187 项确定判定、0 失败、58 有理由 NA。分类为 normal 91、bounds 69、NA 58、truncation 3、round-trip 22、reference 2。
- `python tools/validate_fixtures.py`：89 个 JSON 文件、245 个唯一 ID，结构、文本规模与秘密排除通过。
- `python tools/render_acceptance_evidence.py` 与 `--check` 重新生成并复核真实报告；`moon package --list` 用于发布前检查。
