# moonconf

纯 MoonBit 的 NETCONF/YANG 离线编解码与确定性验收工具。

[![CI](https://github.com/CGYH/moonconf/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/CGYH/moonconf/actions/workflows/ci.yml)

## 范围与边界

本版本提供：

- YANG 1.1 核心语句与 RFC 7950 §9 的全部 **19 种内置类型**，显式
  import/include、typedef、grouping/uses、revision、来源位置、稳定诊断与处理上限。
- range、length、pattern 及 typedef 限制合并；mandatory、default、min/max-elements、
  ordered-by、config、status 的声明与数据树校验。
- YANG/XML 实例映射、list key、空容器、choice/case、精确 64 位值及语义往返。
- NETCONF hello、rpc/rpc-reply、message-id 关联、八类基础操作、rpc-error 和经典
  `]]>]]>` 分帧；保留扩展属性及结构化错误内容。
- 245 个唯一 fixture 的 normal、bounds、NA、truncation、round-trip、reference
  六类离线验收，以及稳定、可由独立 JSON 解析器读取的 envelope。

本版本不包含 SSH/TLS、真实设备连接或凭据管理、RESTCONF、notification/event 流、真实
datastore 执行/事务、通用 XPath 求值、augment、rpc/action YANG 建模或 chunked framing。
when/must/unique 的 XPath 实例求值和 leafref/instance-identifier 的目标实例存在性求值
不在本版本范围内；遇到尚未求值的 when 条件会显式失败，不静默当作 true。

**编解码成功不等于设备执行成功**。本项目不声称 IETF 认证、RFC 全量实现或真实设备互操作。
详见 [当前能力矩阵](CONFORMANCE.md) 和 [验收矩阵](docs/compliance.md)。

## 环境与构建

当前实测基线：MoonBit moonc/core `v1.0.0-rc1+3c0520448`，moon/moonrun
`0.1.20261126 (ccd306a)`。不要把这些候选/日期化版本写成未经实测的正式版。

```bash
moon info && moon fmt
moon fmt --check
moon check --target all --deny-warn
moon test --target all
```

核心包 `src/profile`、`src/diagnostic`、`src/xml`、`src/yang`、`src/yangxml`、
`src/operation`、`src/netconf`、`src/acceptance` 不读取文件、不访问网络；CLI
宿主仅支持 native，负责显式装载仓库 fixture 和参数处理。

## 三个代表案例

在仓库根目录执行；stdout 仅为 JSON，宿主诊断在 stderr：

```bash
moon run cmd/moonconf --target native -- fixture rfc6241-hello
moon run cmd/moonconf --target native -- fixture rfc6241-get-config
moon run cmd/moonconf --target native -- fixture rfc6241-edit-config-error
```

hello 与 get-config 为 `success/pass`；edit-config-error 为 `protocol_error/pass`，
合法协议错误不是本地解析失败。完整输入、RFC 出处、结构化结果、复现命令和工具链
均包含在 envelope 中。已入库样例位于 `docs/examples/`。

## 验收与文档证据

```bash
moon run cmd/moonconf --target native -- acceptance
python tools/validate_fixtures.py
python tools/render_acceptance_evidence.py --check
```

`acceptance` 对每个案例独立执行，失败不会阻断后续案例；失败或证据不完整返回
非零。`tools/render_acceptance_evidence.py` 实际运行验收和三个代表案例，验证 245
项、固定六类、计数守恒、NA 理由、工具链与确定性，并生成可入库的确定性报告及
合规矩阵。`--check` 用实际结果复核已入库文件，发现漂移即失败。

详细环境、处理上限与执行证据见 [验收记录](docs/acceptance.md)、
[工具链证据](docs/toolchain-evidence.json) 和 [第三方/参考来源](THIRD_PARTY.md)。

## 核心 API 入口

- `@yang.parse_yang` / `@yang.build_schema`：显式 YANG 来源和原子 schema 构建。
- `@yang.parse_yang_value` / `@yang.parse_instance_identifier`：19 种内置类型值解析，
  以及 instance-identifier 的路径/谓词结构解析。
- `@yangxml.parse_instance` / `create_instance` / `encode_instance`：强类型实例与
  确定性 XML 编码。
- `@netconf.decode_frame` / `decode_frames` / `encode_frame` / `encode_message`：
  离线 NETCONF 消息与经典帧；`associate_reply` 原样核对 message-id。
- `@acceptance.run_fixture` / `run_suite`：核心验收 API；调用方显式提供案例和
  工具链证据，无隐式 I/O。

各包完整公开签名由 `moon info` 生成在对应 `pkg.generated.mbti` 中。`README.mbt.md`
保留 MoonBit 包清单入口并指向本说明。

## License

Apache-2.0。第三方依赖与参考来源见 THIRD_PARTY.md；libnetconf2/sysrepo 样例仅作数据参考，未复制实现代码。
