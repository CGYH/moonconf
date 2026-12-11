# moonconf P0 验收审查

> 历史阶段记录保留原文。2026-12-10 的 19 种内置类型扩展与最新数据见 `acceptance.md` 阶段 13、`acceptance-report.json` 和 `compliance.md`；下表阶段 12 数字是历史基线，不是本阶段结果。

2026-12-07；本文件只记录实际执行和仓库证据。

## 工程门控

| 检查 | 实测结果 | 原始输出 |
|---|---|---|
| `moon version --all`、`moonc -v` | 与 `toolchain-evidence.json` 精确一致 | `_build/task12_versions.log` |
| `moon fmt --check` | 通过 | `_build/task12_fmt_check.log` |
| 独立目标目录 `moon check --target all --deny-warn --target-dir _build/task12-clean-build` | 通过，无警告/错误 | `_build/task12_check_all.log` |
| 独立目标目录 `moon test --target all --target-dir _build/task12-clean-build` | wasm、wasm-gc、js、native 各 244/244 | `_build/task12_test_all.log` |
| 独立目标目录 native acceptance | 退出 0，`passed=true`，220 项，失败 0 | `_build/task12_acceptance.json` / `.stderr` |
| `python tools/render_acceptance_evidence.py --check` | 已入库报告、规模与合规矩阵和真实 CLI 一致 | `_build/task12_evidence_check.log` |
| `python tools/validate_fixtures.py` | 82 个 JSON、220 个唯一 ID、结构/规模/秘密排除通过 | `_build/task12_fixture_validation.log` |
| `git diff --check` | 通过 | 最终提交审查 |

独立目标目录不复用默认 `_build` 的编译结果；`_build` 及其临时证据不入库。
可入库且可直接复核的报告在 `acceptance-report.json`、`fixture-scales.json` 和
`compliance.md`。

## 需求与公共接口追溯

- 规格 4.1～4.5：`src/profile` 的固定范围、处理上限与工具链证据；`src/diagnostic`
  的稳定错误码和来源位置；四目标门控、确定性 envelope、显式 fixture 和安全拒绝。
- 规格 5.1：`parse_yang`、`build_schema`、`parse_yang_value` 与 `src/yang` 包内
  AST/schema/值回归；import/include/typedef/grouping/uses、revision 与精确类型均有
  正向、负向和循环诊断。
- 规格 5.2：`parse_instance`、`create_instance`、`encode_instance`；命名空间、
  list key、choice/case、空容器、全部 P0 类型与语义往返。
- 规格 5.3：`decode_frame`、`decode_frames`、`encode_message`、`encode_frame`、
  `common_capabilities`、`associate_reply`；经典分帧、能力顺序和 message-id 原样保留。
- 规格 5.4：`parse_operation`、`encode_operation`、`operation_to_xml` 和消息整合；
  八操作与 merge/replace/create/delete，缺字段、未知操作、离线执行拒绝。
- 规格 5.5：`RpcError` 全字段、枚举、多错误顺序、结构化 error-info 和协议/本地错误
  分轨；三个代表案例输出见 `docs/examples/` 与实际报告。
- 规格 5.6：220 个唯一 fixture 和六类固定统计；P0 示例、NA 理由、reference commit/
  许可证、复现命令与输入规模可反查。`compliance.md` 给出逐条映射和结果。

## 实测统计与证据边界

- normal 83/83，bounds 57/57，truncation 3/3，round-trip 13/13，reference 2/2；
  NA 62 项有理由且不计入通过；合计 158 项通过、62 项合理 NA、0 失败。
- 两次独立完整 acceptance 语义一致；任务 10 另验证 stdout/stderr 逐字节一致。
- 三个代表案例为 hello/get-config=`success/pass`、edit-config-error=
  `protocol_error/pass`，均有真实 XML 输入、RFC 出处和工具链证据。
- 所有已发布 fixture 都有实际文本长度；未声明的节点、深度或帧数字段保留 null，
  不补造数字。处理上限是防失控边界，不构成性能 SLA。
- 核心源码无网络、隐式文件、环境、进程、墙钟或随机 API；显式 I/O 仅在 native CLI。
- 全量入库文件的凭据/私钥模式扫描通过；参考样例不包含真实设备秘密。
- RFC 6241/7950 与 libnetconf2/sysrepo 固定 commit 分开记录；固定版本原始 LICENSE
  已核对。未复制参考实现代码。

## 最终边界

仅声明本项目 P0 Profile 内的工程符合性。不声称 IETF 认证、RFC 全量实现或真实
设备互操作。SSH/TLS、RESTCONF、notification/event、真实 datastore、chunked framing
与完整 YANG 语义求值仍排除。leafref 不求值 XPath、current() 或实例存在性。

外层 `.codeartsdoer/specs/moonconf/tasks.md` 不属于 moonconf Git 仓库，其勾选不能
替代仓库内证据。本次授权包含正常 commit/push，不包含 mooncakes 发布。

## 2026-12-10 类型扩展审查

- RFC 7950 §9 的全部 19 种内置类型已纳入公共类型模型和 YANG/XML 映射；新类型测试见 `src/yang/builtin_extensions_wbtest.mbt`、`src/yangxml/builtin_extensions_wbtest.mbt` 与 `builtin_fixtures_wbtest.mbt`。
- 当前真实 native acceptance：236 项，178 通过、0 失败、58 合理 NA；不是沿用阶段 12 的 220 项基线。
- 由 Git 基线与当前 fixture 比较：新增 16 个唯一 ID，4 个 RFC 原 NA 项转为可执行；fixture 结构、文本规模、秘密排除由 `tools/validate_fixtures.py` 复核。
- instance-identifier 的目标存在性、通用 XPath、when/must/unique 和 leafref 实例求值仍属 P1；不声称 IETF 认证或 RFC 全量实现。

### 阶段 13 门控闭环

四目标各 272/272；native 236 项验收零失败；证据生成、`--check`、fixture 校验和发布清单检查通过。详见 `acceptance.md` 阶段 13。


## 2026-12-11 当前版本审查

- 本文保留历史 P0 记录作审计参考；当前对外能力以 `../CONFORMANCE.md` 与 `compliance.md` 为准。
- 当前实测四目标各 280/280，245 个验收案例，187 项确定判定、0 失败、58 有理由 NA。
- range/length/pattern 与节点属性已加入当前实现和 fixture；失败用例保留并验证具体错误原因。
- 本版本仍不包含 XPath 实例求值、augment、rpc/action YANG 建模、notification、chunked framing、真实设备连接或 datastore 事务。
- 未求值的 when 条件显式失败；pattern 未识别的 Unicode 类别也显式失败，不静默当作匹配成功。
- 临时调试文件不纳入提交；内部交接文件、密钥与竞赛材料不纳入发布包。
