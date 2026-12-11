# RFC 6241 XML 示例审查清单

## 1. 范围、来源与处理方法

本清单只覆盖 RFC 6241 正文及附录中的 XML 示例，不声称 RFC 6241 全量符合。P0 仅包括 `hello`、`rpc`、`rpc-reply`、`rpc-error`，`get`、`get-config`、`edit-config`、`copy-config`、`delete-config`、`lock`、`unlock`、`close-session`，以及这些操作的 `filter`、`config`、`data` 和必要操作参数。范围外项不能用 NA 掩盖 P0 缺陷。

权威来源为用户提供的本地文本：

`C:\Users\35144\.codeartsdoer\codearts-data\tool-output\tool_24abc7c30001voJ7fIjff4MZ4A`

下表“源行”均指该文件解码前的原始行号。提取时解码 HTML 实体（如 `&lt;`、`&gt;`、`&amp;`），删除跨页处的 `Enns, et al. ... [Page N]` 与 `RFC 6241 ... June 2011` 页眉页脚，只规范化排版空白。请求/响应之间的 `]]>]]>` 是为离线经典帧输入添加的报文边界，不冒充 RFC 原文内容。每个不同示例单独成案；同一示例的请求/响应可组成一个经典帧输入，没有按节把不同示例合并。

### 1.1 节号纠偏

- **hello 的正确出处是 RFC 6241 §8.1 “Capabilities Exchange”，原始行 2833–2846。** `fixtures/rfc6241/rfc6241-hello.json` 已使用 §8.1，不沿用 `PROJECT.md` 或旧设计材料中的 §8.3。
- **代表案例 get-config 的正确出处是 RFC 6241 §7.1 “<get-config>”，原始行 1951–1990。** `fixtures/rfc6241/rfc6241-get-config.json` 已使用 §7.1，不沿用 `PROJECT.md` 或旧设计材料中的 §7.7；§7.7 实际是 `<get>`。
- `rfc6241-edit-config-error` 组合文件**有意不在本次交付中创建**，由主代理组合 §7.2 的 edit-config 请求与 §4.3 的错误响应，避免并发冲突。

### 1.2 判定约定

- `expected.status=success` 只表示预期的离线 XML/报文编解码结果，不表示设备已读取、修改、复制、删除、加锁或关闭任何资源。
- 含合法 `rpc-error` 的响应使用 `protocol_error`，不与本地 XML 解析失败混淆。§4.3 缺失 message-id 的请求与错误响应拆成两个独立文件：请求预期 `local_failure/NETCONF_MESSAGE_ID_ERROR`，响应仍可独立解析为协议错误。
- candidate、startup、URL、XPath、rollback-on-error 出现在 **P0 操作自身** 的完整示例中时，只登记离线结构保留预期：不访问 URL/文件，不求值 XPath，不执行 rollback，不宣称相应设备能力可用。
- §4.1 的 `some-method`、`my-own-method`、`rock-the-house` 虽有 `rpc` 外壳，但方法不在 P0 八种操作内，因此严格归为 NA。
- RFC §7.2 没有独立完整的 create 操作 XML 示例；本清单不臆造一个。create 的文字定义及附录 schema/module 不能代替报文示例。
- `na-inventory.json` 是 NA 对象数组。非报文主题（传输、通知、chunked、remove 语义、XSD/YANG 完整模块）的 `input` 有意为空，并在每项 `na_reason` 中解释；完整范围外 XML 报文仍保留原文输入。

## 2. P0 fixture 逐项清单（48 项）

| # | fixture（均位于 `fixtures/rfc6241/`） | RFC 章节 | 示例内容与源行 |
|---:|---|---|---|
| 1 | `rfc6241-s4-1-get-no-parameters.json` | §4.1 | 无参数 get 请求；774–777 |
| 2 | `rfc6241-s4-2-get-user-id-exchange.json` | §4.2 | 带扩展 user-id 属性的 get 请求/响应；801–815 |
| 3 | `rfc6241-s4-3-missing-message-id-request.json` | §4.3 | 缺 message-id 的 get-config 请求；941–947 |
| 4 | `rfc6241-s4-3-missing-message-id-reply.json` | §4.3 | missing-attribute rpc-error 响应；949–959 |
| 5 | `rfc6241-s4-3-multiple-errors.json` | §4.3 | 两个有序 rpc-error；968–1000，删除 987–988 分页行 |
| 6 | `rfc6241-s4-4-ok.json` | §4.4 | ok rpc-reply；1008–1011 |
| 7 | `rfc6241-s6-2-1-namespace-filter.json` | §6.2.1 | 命名空间选择 filter；1168–1170 |
| 8 | `rfc6241-s6-2-2-attribute-filter.json` | §6.2.2 | 属性匹配 filter；1189–1195 |
| 9 | `rfc6241-s6-2-3-containment-filter.json` | §6.2.3 | containment node filter；1222–1226 |
| 10 | `rfc6241-s6-2-4-selection-filter.json` | §6.2.4 | selection node filter；1244–1248 |
| 11 | `rfc6241-s6-2-5-content-match-filter.json` | §6.2.5 | content match filter；1333–1341 |
| 12 | `rfc6241-s6-4-1-no-filter-exchange.json` | §6.4.1 | 无 filter 的 get 请求/响应；1397–1407 |
| 13 | `rfc6241-s6-4-2-empty-filter-exchange.json` | §6.4.2 | 空 filter 请求/空 data 响应；1416–1435，删除 1427–1428 分页行 |
| 14 | `rfc6241-s6-4-3-users-subtree-exchange.json` | §6.4.3 | 整个 users 子树请求/响应；1451–1507，删除 1482–1483 分页行 |
| 15 | `rfc6241-s6-4-3-users-user-request.json` | §6.4.3 | 同结果的另一独立 user 选择请求；1513–1527 |
| 16 | `rfc6241-s6-4-4-names-exchange.json` | §6.4.4 | 选择所有 name 的请求/响应；1550–1585 |
| 17 | `rfc6241-s6-4-5-one-user-exchange.json` | §6.4.5 | 选择 fred 单一项的请求/响应；1603–1638 |
| 18 | `rfc6241-s6-4-6-user-elements-exchange.json` | §6.4.6 | 选择 fred 的指定元素；1661–1694 |
| 19 | `rfc6241-s6-4-7-multiple-subtrees-exchange.json` | §6.4.7 | 多子树 filter 请求/响应；1728–1788，删除 1757–1758 分页行 |
| 20 | `rfc6241-s6-4-8-attribute-name-exchange.json` | §6.4.8 | ifName 属性命名请求/响应；1816–1841 |
| 21 | `rfc6241-s6-4-8-child-name-request.json` | §6.4.8 | ifName 子节点的另一独立请求；1846–1859 |
| 22 | `rfc6241-get-config.json` | **§7.1** | 代表案例：running get-config 请求/响应；1951–1990，删除 1977–1978 分页行 |
| 23 | `rfc6241-s7-2-edit-config-set-mtu-exchange.json` | §7.2 | 默认 merge 设置 MTU；2175–2204，删除 2197–2198 分页行 |
| 24 | `rfc6241-s7-2-edit-config-replace-interface-exchange.json` | §7.2 | replace interface；2209–2233 |
| 25 | `rfc6241-s7-2-edit-config-delete-interface-exchange.json` | §7.2 | delete interface；2238–2265，删除 2252–2253 分页行 |
| 26 | `rfc6241-s7-2-edit-config-delete-ospf-interface-exchange.json` | §7.2 | 删除 OSPF area 内 interface；2270–2299 |
| 27 | `rfc6241-s7-3-copy-config-url-exchange.json` | §7.3 | URL source 到 running 的 copy-config；2347–2369，删除 2362–2363 分页行 |
| 28 | `rfc6241-s7-4-delete-config-startup-exchange.json` | §7.4 | 删除 startup 的请求/响应；2391–2403 |
| 29 | `rfc6241-s7-5-lock-success-exchange.json` | §7.5 | running lock 成功响应；2500–2512 |
| 30 | `rfc6241-s7-5-lock-denied-exchange.json` | §7.5 | lock-denied rpc-error 请求/响应；2531–2554 |
| 31 | `rfc6241-s7-6-unlock-exchange.json` | §7.6 | running unlock 请求/响应；2594–2606 |
| 32 | `rfc6241-s7-7-get-stats-exchange.json` | §7.7 | get 状态数据请求/响应；2650–2678 |
| 33 | `rfc6241-s7-8-close-session-exchange.json` | §7.8 | close-session 请求/响应；2704–2712 |
| 34 | `rfc6241-hello.json` | **§8.1** | 代表案例：hello capabilities 与 session-id；2833–2846 |
| 35 | `rfc6241-s8-3-5-1-get-config-candidate.json` | §8.3.5.1 | candidate source 的 get-config；3044–3051 |
| 36 | `rfc6241-s8-3-5-2-lock-candidate.json` | §8.3.5.2 | candidate lock；3058–3065 |
| 37 | `rfc6241-s8-3-5-2-unlock-candidate.json` | §8.3.5.2 | candidate unlock；3081–3088 |
| 38 | `rfc6241-s8-5-5-1-edit-config-rollback-exchange.json` | §8.5.5.1 | 带 rollback-on-error 的 edit-config；3378–3399 |
| 39 | `rfc6241-s8-7-5-1-copy-config-startup.json` | §8.7.5.1 | running 到 startup 的 copy-config；3576–3586 |
| 40 | `rfc6241-s8-9-5-1-get-config-xpath-exchange.json` | §8.9.5.1 | XPath filter 的 get-config 请求/响应；3747–3774 |
| 41 | `rfc6241-e-1-1-lock-running.json` | 附录 E.1.1 | running lock；5831–5838 |
| 42 | `rfc6241-e-1-1-lock-candidate.json` | 附录 E.1.1 | candidate lock；5843–5850 |
| 43 | `rfc6241-e-1-2-copy-config-checkpoint.json` | 附录 E.1.2 | running 到 file URL 的 checkpoint copy-config；5861–5871 |
| 44 | `rfc6241-e-1-3-edit-config-candidate.json` | 附录 E.1.3 | candidate edit-config；5891–5901 |
| 45 | `rfc6241-e-1-4-edit-config-running.json` | 附录 E.1.4 | running edit-config；5952–5962 |
| 46 | `rfc6241-e-1-6-copy-config-startup.json` | 附录 E.1.6 | running 到 startup 的 copy-config；5996–6006 |
| 47 | `rfc6241-e-1-7-unlock-running.json` | 附录 E.1.7 | running unlock；6024–6031 |
| 48 | `rfc6241-e-1-7-unlock-candidate.json` | 附录 E.1.7 | candidate unlock；6036–6043 |

## 3. NA 逐项清单（21 项）

所有条目集中在 `fixtures/rfc6241/na-inventory.json`；下表理由与其中 `na_reason` 对应。

| # | case_id | RFC 章节与源行 | 不适用理由 |
|---:|---|---|---|
| 1 | `rfc6241-na-notification` | §1.1、§1.2；364–365、441–462 | notification/event 流及 RFC 5277 不在 P0；此处只有术语和分层图，没有完整 notification XML，故空 input。 |
| 2 | `rfc6241-na-transport` | §2；567–658 | 连接、认证、完整性、机密性及 SSH 传输不在离线 P0；无完整 XML 报文，故空 input。 |
| 3 | `rfc6241-na-chunked-framing` | §4 及全文检索；694–1018 | P0 仅经典 `]]>]]>`，不支持其他分帧；RFC 全文无 chunked XML 示例，不能臆造，故空 input。 |
| 4 | `rfc6241-na-s4-1-rpc-skeleton` | §4.1；726–731 | some-method 不在 P0 八种操作内，不能因 rpc 外壳而收为 normal。 |
| 5 | `rfc6241-na-s4-1-my-own-method` | §4.1；745–751 | my-own-method 是自定义 RPC 方法，不属于 P0 操作。 |
| 6 | `rfc6241-na-s4-1-rock-the-house` | §4.1；756–761 | rock-the-house 是自定义 RPC 方法，不属于 P0 操作。 |
| 7 | `rfc6241-na-s7-2-edit-operation-remove` | §7.2；2067–2072 | P0 只覆盖 merge/replace/create/delete，remove 为第五种标准值；原文无独立完整 XML，故空 input。 |
| 8 | `rfc6241-na-s7-9-kill-session-exchange` | §7.9；2753–2763 | kill-session 及强制终止会话语义明确超出 P0。 |
| 9 | `rfc6241-na-s8-3-4-1-commit-exchange` | §8.3.4.1；3001–3009 | commit 是 candidate capability 新操作，且涉及候选配置发布，超出 P0。 |
| 10 | `rfc6241-na-s8-3-4-2-discard-changes` | §8.3.4.2；3026–3029 | discard-changes 不在八种操作内，并涉及真实候选配置回退。 |
| 11 | `rfc6241-na-s8-4-4-1-confirmed-commit-exchange` | §8.4.4.1；3222–3232 | 独立 confirmed commit 请求/响应；commit 与 confirmed-commit 均超出 P0。 |
| 12 | `rfc6241-na-s8-4-4-1-cancel-commit-exchange` | §8.4.4.1；3234–3249，跨 3242–3243 分页 | cancel-commit 及取消持久/确认提交语义明确超出 P0，单独登记不与上一对合并。 |
| 13 | `rfc6241-na-s8-4-5-1-confirmed-commit-timeout-exchange` | §8.4.5.1；3282–3293 | commit 的 confirm-timeout 与超时回滚超出 P0。 |
| 14 | `rfc6241-na-s8-4-5-1-persistent-commit-start-exchange` | §8.4.5.1；3303–3315 | persistent confirmed commit 的启动对；commit、persist 和跨会话令牌超出 P0。 |
| 15 | `rfc6241-na-s8-4-5-1-persistent-commit-confirm-exchange` | §8.4.5.1；3317–3329 | 通过 persist-id 确认提交的独立请求/响应；commit 及跨会话确认超出 P0。 |
| 16 | `rfc6241-na-s8-6-4-1-validate-exchange` | §8.6.4.1；3483–3495 | validate 及完整配置语法/语义验证明确超出 P0。 |
| 17 | `rfc6241-na-appendix-b-netconf-xsd` | 附录 B；4361–4626 | 完整 netconf.xsd 不是 NETCONF 报文实例，P0 不实现 XSD 验证器；按范围要求登记 NA，空 input。 |
| 18 | `rfc6241-na-appendix-c-ietf-netconf-yang` | 附录 C；4634–5697 | 完整 ietf-netconf YANG 模块不是 XML 报文，且含 P0 外操作和语句；按范围要求登记 NA，空 input。 |
| 19 | `rfc6241-na-e-1-3-validate-candidate` | 附录 E.1.3；5909–5916 | 该附录请求仍是范围外 validate，candidate/source 不改变操作类别。 |
| 20 | `rfc6241-na-e-1-4-confirmed-commit` | 附录 E.1.4；5941–5947 | 带 confirmed/confirm-timeout 的 commit，属于范围外能力和设备回滚语义。 |
| 21 | `rfc6241-na-e-1-6-confirming-commit` | 附录 E.1.6；6012–6015 | 用于确认此前提交的独立 commit 请求，操作本身仍超出 P0。 |

## 4. 完整性与未形成独立 fixture 的文本

- 附录 A（原始行 4126–4355）是 error-tag/error-info 的字段清单，只有行内元素片段，没有独立完整 XML 报文；其 P0 错误语义由 §4.3、§7.5 的完整 fixture 覆盖，不额外制造 NA 或 XML。
- 附录 D（5721–5774）是 capability 模板，`<op-name>` 只是占位标题，不是完整 XML 示例，故无 fixture。
- 附录 F（6106–6158）是变更列表，只有行内元素引用，没有完整 XML 示例，故无 fixture。
- §8.8 只描述 URL 参数，没有新的完整 XML 报文；URL 的实际完整报文已在 §7.3、附录 E.1.2 分别登记，且只要求离线保留、不读取资源。
- 图 1、表格、XSD/YANG 代码以及行内 `<foo/>` 等说明性片段不作为“完整 XML 报文示例”重复拆分；完整、可解析且属于 P0 的独立 `<filter>` 文档则已全部纳入。
- 本次没有创建 `rfc6241-edit-config-error.json`，也没有创建 RFC 7950 fixture、自造向量或 MoonBit 代码。