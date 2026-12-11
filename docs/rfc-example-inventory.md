# RFC XML 示例总清单

## 来源与口径

- RFC 6241：官方文本 `https://www.rfc-editor.org/rfc/rfc6241.txt`。
- RFC 7950：官方文本 `https://www.rfc-editor.org/rfc/rfc7950.txt`，收割时 SHA-256
  为 `b71ae68e7aaff84a3321e1538a0cd788f549e4889ac375bf891f67cd8876908d`。
- 分页页眉页脚不属于报文；HTML 实体先解码为 XML 字符。
- P0 仅覆盖规格内报文和映射；范围外或只有片段的项记录 NA 理由，不用 NA
  掩盖 P0 失败。XSD、完整 YANG 模块和分层示意图不计作 XML 报文实例。

## 数量与索引

| 来源 | normal / P0 | NA | 详细清单 |
|---|---:|---:|---|
| RFC 6241 | 48 个原文 fixture + 1 个明确标记的编辑组合代表案例 | 21 | `rfc6241-inventory.md` |
| RFC 7950 | 25 个可执行案例（含显式派生包装） | 37 | `rfc7950-inventory.md` |

RFC 6241 的节号纠偏：hello 为 **§8.1**，get-config 为 **§7.1**；§8.3 是
Candidate Configuration Capability，§7.7 是 get。

`rfc6241-edit-config-error` 是 §7.2 请求与 §4.3 错误模型的编辑组合；额外字段
在 fixture 的 `derivation` 中逐项声明，不计入“48 个原文 fixture”。

## 其他向量

- `fixtures/custom/`：102 个自造向量，含 normal、bounds、truncation、round-trip。
- `fixtures/reference/`：2 个固定 commit 的参考 XML 案例；许可证和删节范围见
  `THIRD_PARTY.md` 与各 fixture。
- 六类中的 NA 来自上述 RFC 清单；reference 来自固定版本参考项目，不与 RFC
  标准版本混写。

每个 P0/normal 文件都有唯一 `case_id`、标准或参考出处、输入和结构化预期。实际
MoonBit 执行结果由后续验收任务填写；本清单本身不代表实现已经通过。
2026-12-06 运行 `python tools/validate_fixtures.py`，结果为 82 个 JSON 文件、
220 个唯一案例；normal 83、bounds 57、NA 62、truncation 3、round-trip 13、
reference 2。代表案例与参考 XML 均通过独立解析，字符规模、NA 理由和秘密排除
断言通过。该结果是 fixture 结构证据，不是 MoonBit 语义通过证据。
## 2026-12-10 实测更新

本阶段由 Git 基线与当前 fixture 比较：新增 16 个唯一 ID，并将 4 个原 RFC 7950 NA 项转为可执行案例。当前 88 个 JSON 文件、236 个唯一案例；分类由 `tools/validate_fixtures.py` 全量计算，实际 native 结果由 `acceptance-report.json` 生成。
