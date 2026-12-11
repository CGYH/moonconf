# 当前版本能力矩阵（Conformance）

`moonconf` 是 NETCONF/YANG 离线编解码与确定性验收工具。本矩阵只描述当前版本的实际实现，
不构成 IETF 认证、RFC 全量实现或与真实设备互操作的声明。

状态定义：

- **Supported**：已实现，且有自动化测试 / 验收 fixture 覆盖。
- **Partial**：已有部分实现和证据，但声明范围内仍有未完成行为。
- **Not implemented**：本版本不包含该能力。

证据基线（2026-12-11）：四目标（wasm / wasm-gc / js / native）各 **280/280** 测试通过；
离线验收 **245** 个唯一案例 **0 失败**（187 项确定判定 + 58 项有书面理由的 NA），报告见
[`docs/acceptance-report.json`](docs/acceptance-report.json)，口径见
[`docs/acceptance.md`](docs/acceptance.md)。所有案例可经
`moon run cmd/moonconf --target native -- fixture <case_id>` 复现。

## RFC 7950（YANG 1.1）

### 语言结构与 schema（§4–§7）

| RFC 章节 | 内容 | 状态 | 证据 / 当前边界 |
|---|---|---|---|
| §4.2.2 / §7.3 | module、namespace、prefix、yang-version | Supported | `parse_yang` / `build_schema`；`custom-yang-module-all-p0` |
| §4.2.4 / §7.2 / §7.1.6 | submodule、belongs-to、include、revision-date、循环检测 | Supported | `custom-yang-include-missing` 等 |
| §7.1.9 / §7.1.5.1 | revision 与 import revision-date 校验 | Supported | `parse_yang` 依赖校验与循环检测 |
| §7.3 | typedef、循环检测与约束合并 | Supported | `parse_yang_value`、多层限制链与路径诊断 |
| §7.12 / §7.13 | grouping / uses 展开 | Supported | `custom-yang-grouping-missing` |
| §7.5 / §7.6 / §7.7 / §7.8 | container、leaf、leaf-list、list（key、presence） | Supported | YANG/XML 映射与往返 fixture |
| §7.9 | choice / case | Supported | `rfc7950-4-2-7-choice-empty`、`rfc7950-7-9-6-choice-empty` |
| §7.8.3.1 | unique 约束求值 | Not implemented | 本版本不做同级 list entry 的 XPath 冲突求值 |
| §7.5.3 / §7.6.5 | must / when 语句 | Partial | 语句可建模；when 在数据树上显式失败，不静默当作 true；must 未求值 |
| §7.10 | anydata | Not implemented | 未建模任意内容节点 |
| §7.11 | anyxml | Not implemented | 未实现任意 XML 节点映射 |
| §7.14 / §7.15 | rpc / action 的 YANG 建模 | Not implemented | 本版本仅覆盖独立 NETCONF 报文层 |
| §7.16 | notification 建模 | Not implemented | 不包含通知数据模型或事件流 |
| §7.17 | augment | Not implemented | 不包含 schema 树扩展改写 |
| §7.18 | identity 声明与 identityref 解析 | Partial | identity/base、命名空间和基本派生校验；跨模块 identity 全集一致性未覆盖 |
| §7.19 | extension / argument | Not implemented | 本版本不包含扩展定义与使用处理 |
| §7.20 | feature / if-feature / deviation | Not implemented | 不包含条件节点集或 deviation/refine 改写 |

### 约束与类型系统（§8–§9）

| RFC 章节 | 内容 | 状态 | 证据 / 当前边界 |
|---|---|---|---|
| §9.1–§9.13 | 全部 19 种内置类型 | Supported | `rfc7950-9-11-4-empty`、`rfc7950-9-12-4-union-fragment`、`rfc7950-9-13-4-instance-identifier-user`、`custom-type-*` |
| §9.2.4 / §9.3.3 | range 多段区间、边界与 typedef 限制合并 | Supported | `custom-stage-a-range-typedef-*`、decimal64 与 uint64 单测 |
| §9.4.4 / §9.8.1 | length 字符数、二进制八位组数与 typedef 限制合并 | Supported | `custom-stage-a-length-*`、多层 length 单测 |
| §9.4.5–§9.4.7 | pattern、多模式 AND、invert-match、error-message/error-app-tag | Partial | 支持已测 XSD 分支、字符类、分组、量词与显式错误；全部 Unicode 类别/区块未逐项覆盖，未识别类别显式失败 |
| §9.9 | leafref 实例求值 | Not implemented | 仅解析 path/require-instance 与目标类型；不做 XPath 实例存在性求值 |
| §9.13 | instance-identifier 实例求值 | Partial | 路径词法、限定名/谓词、namespace 与 schema 校验已实现；目标实例存在性未实现 |
| §6.4 | XPath 上下文与 accessible tree | Not implemented | 本版本不包含通用 XPath 求值器 |

## RFC 6241（NETCONF 1.1）

| RFC 章节 | 内容 | 状态 | 证据 / 当前边界 |
|---|---|---|---|
| §2 | SSH/TLS 传输 | Not implemented | 不做真实会话或凭据管理 |
| §4.1 | 经典 `]]>]]>` 分帧 | Supported | `custom-netconf-consecutive-frames`、`rfc6241-hello` |
| §4.2 | chunked framing | Not implemented | 本版本不包含 RFC 6242 chunked 编解码 |
| §4.3 | rpc-error 全字段模型 | Supported | `rfc6241-edit-config-error`、`custom-rpc-error-*` |
| §6.1 | hello / capability 协商 | Supported | `rfc6241-hello`、`custom-netconf-reordered-capabilities` |
| §7.1–§7.9 中八类操作 | get、get-config、edit-config、copy-config、delete-config、lock、unlock、close-session | Supported | `custom-operation-*`、`rfc6241-get-config` |
| §7.9 | kill-session | Not implemented | 无真实会话生命周期执行 |
| §8.3 / §8.4 / §8.6 | candidate、commit、discard-changes、validate、confirmed-commit | Not implemented | 本版本无 datastore 事务执行 |
| —（RFC 5277） | notification / event 流 | Not implemented | 本版本不包含 |
| 附录 B/C | netconf.xsd / ietf-netconf 完整模块 | Not implemented | 本版本仅提供已声明的报文与 YANG 子集 |

## 统计口径与验收

- 六类实测：normal 91 / bounds 69 / NA 58 / truncation 3 / round-trip 22 / reference 2，合计 245。
- 确定判定 187，失败 0，合理 NA 58；NA 不计入通过。
- NA 均有书面理由（见 `fixtures/*/na-inventory.json` 与 `docs/acceptance.md`），例如原文片段不自足、依赖本版本未提供的能力或属于传输/执行层。
- 使用 `python tools/render_acceptance_evidence.py --check` 验证证据无漂移。
