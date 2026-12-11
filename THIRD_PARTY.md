# 第三方依赖与参考证据

## XML 解析依赖

- 包：`thy1016/moonxml@0.3.2`，实际仅导入 `thy1016/moonxml/base`。
- 来源：包清单记录为 `https://www.gitlink.org.cn/thy7/mbt.xml`。
- 许可证：Apache-2.0；依据随包 `LICENSE` 与 `moon.mod`。
- 传递基座：`Milky2018/xml@0.6.1`，来源为包清单记录的
  `https://github.com/moonbit-community/xml-mbt.git`；许可证 Apache-2.0，
  依据随包 `LICENSE` 与 `moon.mod`。
- 用途：命名空间感知 XML 解析、DOM 输入和带位置的解析错误。
- 传递基座：`Milky2018/xml@0.6.1`，Apache-2.0；moonconf 不直接导入该包。
- 安全边界：moonxml 的外部实体 resolver 缺省为 `None`；moonconf 仍在解析前
  拒绝 DTD/ENTITY，并且不提供 resolver、文件或网络回调。

## NETCONF/YANG 参考项目

### libnetconf2

- 项目/来源：`CESNET/libnetconf2`，`https://github.com/CESNET/libnetconf2`。
- 固定 commit：`f191449dd20f792479fe95dbc10db41b4845efbf`（2026-12-06
  通过 `git ls-remote ... HEAD` 核实）。
- 样例：`tests/data/config.xml`；只入库根元素、listen、idle-timeout 的删节片段。
  原文件中的密钥、私钥及其余配置均未入库。
- 许可证：BSD-3-Clause；2026-12-07 读取固定 commit 的原始 LICENSE：
  `https://raw.githubusercontent.com/CESNET/libnetconf2/f191449dd20f792479fe95dbc10db41b4845efbf/LICENSE`；
  已核对再分发条款、免责声明及不背书条款。
- 随附文本：版权声明、许可条件与免责声明的逐字副本随仓库分发，见
  [`fixtures/licenses/libnetconf2-LICENSE`](fixtures/licenses/libnetconf2-LICENSE)
  （固定 commit 上游原文）与 [`fixtures/NOTICE.md`](fixtures/NOTICE.md) 第 1 节；
  fixture JSON 的 `reference.license_text` / `reference.license_notice` 字段
  指向同一随附文本。
- 用途：通用 XML 结构和命名空间的参考输入，未复制实现代码。

### sysrepo

- 项目/来源：`sysrepo/sysrepo`，`https://github.com/sysrepo/sysrepo`。
- 固定 commit：`fe58e2b46f617bd4e13ce986cd54db6e418f3bcf`（同一日期通过
  `git ls-remote ... HEAD` 核实）。
- 样例：`examples/notifd/example_sn_data.xml`，仅用于 XML 解析交叉验证，不实现
  notification/event 流语义。
- 许可证：BSD-3-Clause；2026-12-07 读取固定 commit 的原始 LICENSE：
  `https://raw.githubusercontent.com/sysrepo/sysrepo/fe58e2b46f617bd4e13ce986cd54db6e418f3bcf/LICENSE`；
  已核对再分发、免责声明与不背书条款。
- 随附文本：版权声明、许可条件与免责声明的逐字副本随仓库分发，见
  [`fixtures/licenses/sysrepo-LICENSE`](fixtures/licenses/sysrepo-LICENSE)
  （固定 commit 上游原文）与 [`fixtures/NOTICE.md`](fixtures/NOTICE.md) 第 2 节；
  fixture JSON 的 `reference.license_text` / `reference.license_notice` 字段
  指向同一随附文本。
- 用途：固定版本公开数据样例，未复制实现代码。

### RFC 6241 / RFC 7950 摘录

- `fixtures/rfc6241/` 与 `fixtures/rfc7950/` 内的示例输入/输出片段摘自 IETF
  标准文本；IETF Trust 的版权声明与 Simplified BSD License 引用作为随附文本
  见 [`fixtures/NOTICE.md`](fixtures/NOTICE.md) 第 3 节。

RFC 6241/7950 是标准文本；上述 commit 是参考基线，二者不得互相替代。