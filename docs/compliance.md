# 当前版本合规与范围矩阵

本文件由 `python tools/render_acceptance_evidence.py` 根据真实 native CLI 结果生成。
结论仅限当前版本，不代表 RFC 全量实现、IETF 认证或真实设备互操作。

| 当前能力 | 规格条目 | 公共实现 | fixture / 结果 | 状态 |
|---|---|---|---|---|
| YANG 语句、revision、显式依赖 | spec 5.1.1.1～5.1.1.6 | `parse_yang` / `build_schema` | `custom-yang-module-all-p0`=success/pass<br>`custom-yang-import-missing`=local_failure/pass<br>`custom-yang-include-missing`=local_failure/pass<br>`custom-yang-grouping-missing`=local_failure/pass | 通过 |
| RFC 7950 §9 全部 19 种内置类型、精确值及非法值 | spec 5.1.1.2～5.1.1.3；RFC 7950 §9.1～§9.13 | `parse_yang_value` / `build_schema` | `custom-type-int64-overflow`=local_failure/pass<br>`custom-type-uint64-bounds`=success/pass<br>`custom-type-decimal64-precision-invalid`=local_failure/pass<br>`custom-type-identityref-invalid`=local_failure/pass<br>`rfc7950-9-11-4-empty`=success/pass<br>`rfc7950-9-12-4-union-fragment`=success/pass<br>`rfc7950-9-13-4-instance-identifier-user`=success/pass | 通过 |
| YANG/XML 命名空间、key、choice、空容器 | spec 5.2.1.1～5.2.1.6 | `parse_instance` / `create_instance` / `encode_instance` | `custom-yangxml-namespace-mismatch`=local_failure/pass<br>`custom-yangxml-list-key-conflict`=local_failure/pass<br>`custom-yangxml-choice-conflict`=local_failure/pass<br>`custom-yangxml-semantic-round-trip`=success/pass | 通过 |
| hello、rpc/reply、message-id、经典分帧 | spec 5.3.1.1～5.3.1.7 | `decode_frames` / `encode_message` / `associate_reply` | `rfc6241-hello`=success/pass<br>`custom-netconf-message-id-mismatch`=local_failure/pass<br>`custom-netconf-consecutive-frames`=success/pass | 通过 |
| get、get-config、edit-config 与 edit operation | spec 5.4.1.1～5.4.1.2 | operation codec / `encode_message` | `custom-operation-get-round-trip`=success/pass<br>`custom-operation-get-config-round-trip`=success/pass<br>`custom-operation-edit-merge-round-trip`=success/pass<br>`custom-operation-edit-replace-round-trip`=success/pass<br>`custom-operation-edit-create-round-trip`=success/pass<br>`custom-operation-edit-delete-round-trip`=success/pass | 通过 |
| copy/delete-config、lock/unlock、close-session | spec 5.4.1.3～5.4.1.6 | operation codec / `encode_message` | `custom-operation-copy-config-round-trip`=success/pass<br>`custom-operation-delete-config-round-trip`=success/pass<br>`custom-operation-lock-round-trip`=success/pass<br>`custom-operation-unlock-round-trip`=success/pass<br>`custom-operation-close-session-round-trip`=success/pass<br>`custom-operation-edit-invalid-enum`=local_failure/pass | 通过 |
| rpc-error 全字段、枚举、多错误与错误分轨 | spec 5.5.1.1～5.5.1.5 | `NetconfMessage` / `RpcError` / acceptance envelope | `rfc6241-edit-config-error`=protocol_error/pass<br>`custom-rpc-error-all-fields`=protocol_error/pass<br>`custom-rpc-error-multiple-order`=protocol_error/pass<br>`custom-rpc-error-type-invalid`=local_failure/pass<br>`custom-rpc-error-severity-invalid`=local_failure/pass | 通过 |
| 安全、限制、截断与确定性 | spec 4.1～4.3 | `ProcessingLimits` / XML adapter / `run_suite` | `custom-xml-truncated-root`=local_failure/pass<br>`custom-yang-truncated-body`=local_failure/pass<br>`custom-xml-depth-limit`=local_failure/pass<br>`custom-netconf-frame-count-limit`=local_failure/pass<br>`custom-netconf-error-count-limit`=local_failure/pass | 通过 |
| 参考样例与范围外 NA | spec 5.6.1 | `FixtureDescriptor` / 固定参考证据 | `reference-libnetconf2-config-excerpt`=success/pass<br>`reference-sysrepo-subscriptions-xml`=success/pass | 通过 |

## 六类实测统计

| 类别 | 通过 | 失败 | NA | 合计 |
|---|---:|---:|---:|---:|
| normal | 91 | 0 | 0 | 91 |
| bounds | 69 | 0 | 0 | 69 |
| NA | 0 | 0 | 58 | 58 |
| truncation | 3 | 0 | 0 | 3 |
| round-trip | 22 | 0 | 0 | 22 |
| reference | 2 | 0 | 0 | 2 |

全部 245 个案例的独立结果、差异、输入和复现命令见 `acceptance-report.json`。
RFC/NA 的逐例来源见 `rfc-example-inventory.md`、`rfc6241-inventory.md` 与
`rfc7950-inventory.md`。参考项目固定 commit 与许可证见 `../THIRD_PARTY.md`。

## 范围外与限制

- SSH/TLS、RESTCONF、notification/event、真实 datastore、网络会话与凭据管理。
- 本版本不包含 chunked framing、augment、rpc/action YANG 建模或通用 XPath 求值。
- leafref 仅解析目标 schema 类型，不求值 XPath、current() 或实例存在性。
- instance-identifier 已实现路径词法、限定名/谓词、namespace 绑定及路径/schema 校验；本版本不做目标实例存在性求值。
- when/must/unique 的 XPath 实例求值不在本版本范围内；未求值的 when 条件显式失败。
- 处理上限是防失控边界；未宣称延迟、吞吐量或资源占用 SLA。
- 合法 rpc-error 是协议错误数据；本地解析失败另行诊断，二者不混计。

## 包内契约补充证据

- DTD/ENTITY/XXE 预拒绝：`../src/xml/xml_wbtest.mbt`。
- 八操作缺字段、未知操作和离线执行拒绝：`../src/operation/operation_wbtest.mbt`。
- 单失败继续、无依据 NA 拒绝、重复 ID 与模糊工具链失败：
  `../src/acceptance/acceptance_wbtest.mbt`；六类固定统计与 JSON 确定性同处断言。
- 每个已发布 fixture 的文本规模与实际 native CLI 环境见 `fixture-scales.json`；
  声明的节点/深度/帧数等边界由对应 bounds 案例及包内测试覆盖，未声明字段保留 null。
- 四目标 `moon test --target all` 的原始结果见 `../docs/acceptance.md` 当前版本记录。
