# RFC 7950 XML 实例示例审查清单

## 来源与范围

- 权威源：RFC 编辑器官方文本 <https://www.rfc-editor.org/rfc/rfc7950.txt>。
- 本次读取：393155 字节，SHA-256 `b71ae68e7aaff84a3321e1538a0cd788f549e4889ac375bf891f67cd8876908d`。
- 依据：`spec.md` 5.1、5.2、5.6，`design.md` 2.4.2，以及 `tasks.md` 任务 3.1。
- 本批只覆盖 RFC 7950 正文中的 XML 实例/编码示例，fixture 的 `kind` 为 `yangxml` 或 `yangxml-fragment`；未读取或修改 `fixtures/rfc6241/`。
- 当前 RFC 7950 集合包含 **25** 个可执行案例与 **37** 个有理由 NA。§9.11、§9.12 的 empty/union 原例及两个 choice/empty 原例已转为可执行案例；§9.13.4 的词法值使用明确声明的 XML/schema 包装。§9.13 的实例存在性仍不在本阶段求值范围。

## 判定口径

1. 原文是一个无省略占位的单根 XML 文档，且直接对应当前 P0 数据节点/类型时，记为 `normal`、`kind: "yangxml"`。`expected` 只审核文档根本地名和实际命名空间 URI，不冒称已运行完整 YANG 语义验证。
2. **多根本身不是 NA 理由。** 原文是多个并列顶层元素、且各节点能力属于 P0 时，仍记为 `normal`，使用 `kind: "yangxml-fragment"`、顶层 `fragment: true` 和 `expected.status: "success"`；`expected.fragment_roots` 按原文顺序记录每个根的 `root_name` 与 `namespace_uri`。
3. 多根 fixture 的 `input` 原样保留 RFC 片段，不增加包装根。验收时应按**有序根序列**解析和核对，而不是把片段伪装成单根 XML 文档；校验工具临时包装只是解析技术手段，不进入 fixture 数据。
4. 含文字省略号等未展开数据占位、或必须补写命名空间才能确定语义的片段仍可记 NA，但理由必须是占位或缺失上下文，不能写成“仅因多根”。没有自行增加 `<root>`、默认 `xmlns` 或其他上下文。
5. 原文未声明默认命名空间的元素，其 `namespace_uri` 记录为空字符串 `""`。这只是 XML 原文事实，不是对所属 YANG module namespace 的猜测。
6. `rpc`、`action`、`notification`、`augment`、`anydata`、`anyxml` 等示例记 NA。RFC 7950 中的 NETCONF `edit-config` 操作报文也对本批 YANG/XML 数据实例集记 NA；这不表示整个 moonconf 的 NETCONF 操作 P0 不适用，后续应由对应操作/NETCONF fixture 覆盖。
7. `choice/case` 与 `empty` 的 RFC 直接实例已转为可执行 normal/round-trip 项，保留原 XML 与 YANG 类型。
8. RFC 7950 §9 的全部 19 种内置类型均已实现核心类型解析、XML 映射与往返。`unique` 完整求值、instance-identifier/leafref 实例存在性和通用 XPath 求值仍为 P1；仅因这些未实现语义而不能独立执行的示例保留有理由 NA。
9. `yang` 字段只复制与该 XML 直接对应且自身属于 P0 的 YANG 原文片段。若模块混有范围外节点、外部模块定义未给出或没有直接对应原文，则省略该字段，不补造完整模块。

## 可执行 RFC 项（25）

| case_id | 章节 | 映射内容 | 根或有序根序列 / 命名空间 URI | fixture |
|---|---|---|---|---|
| `rfc7950-4-2-2-1-leaf` | 4.2.2.1 | leaf `host-name` | `host-name` / `""` | `fixtures/rfc7950/rfc7950-4-2-2-1-leaf.json` |
| `rfc7950-4-2-2-2-leaf-list-fragment` | 4.2.2.2 | P0 leaf-list 多根片段 | `domain-search ×3` / `""` | `fixtures/rfc7950/rfc7950-4-2-2-2-leaf-list-fragment.json` |
| `rfc7950-4-2-2-3-container` | 4.2.2.3 | container + leaf | `system` / `""` | `fixtures/rfc7950/rfc7950-4-2-2-3-container.json` |
| `rfc7950-4-2-2-4-list-fragment` | 4.2.2.4 | P0 list 多根片段 | `user ×3` / `""` | `fixtures/rfc7950/rfc7950-4-2-2-4-list-fragment.json` |
| `rfc7950-4-2-5-typedef` | 4.2.5 | typedef `percent` + leaf | `completed` / `""` | `fixtures/rfc7950/rfc7950-4-2-5-typedef.json` |
| `rfc7950-4-2-6-grouping-uses` | 4.2.6 | grouping/uses 展开为 `destination` 子叶 | `peer` / `""` | `fixtures/rfc7950/rfc7950-4-2-6-grouping-uses.json` |
| `rfc7950-5-6-5-yang-library` | 5.6.5 | YANG Library container/list/leaf/leaf-list 数据 | `modules-state` / `urn:ietf:params:xml:ns:yang:ietf-yang-library` | `fixtures/rfc7950/rfc7950-5-6-5-yang-library.json` |
| `rfc7950-6-4-1-1-data-tree` | 6.4.1.1 | 原始数据树中的 container/list/key leaf | `a` / `urn:example:a` | `fixtures/rfc7950/rfc7950-6-4-1-1-data-tree.json` |
| `rfc7950-7-5-9-container` | 7.5.9 | presence container 空元素 | `system` / `""` | `fixtures/rfc7950/rfc7950-7-5-9-container.json` |
| `rfc7950-7-6-8-leaf` | 7.6.8 | leaf `port` | `port` / `""` | `fixtures/rfc7950/rfc7950-7-6-8-leaf.json` |
| `rfc7950-7-7-10-leaf-list-fragment` | 7.7.10 | P0 leaf-list 多根片段 | `allow-user ×2` / `""` | `fixtures/rfc7950/rfc7950-7-7-10-leaf-list-fragment.json` |
| `rfc7950-7-8-7-list` | 7.8.7 | 单个 `user` list entry 及 key | `user` / `""` | `fixtures/rfc7950/rfc7950-7-8-7-list.json` |
| `rfc7950-7-13-4-grouping-uses` | 7.13.4（grouping 定义见 7.12.2） | 跨模块 grouping/uses | `http-server` / `""` | `fixtures/rfc7950/rfc7950-7-13-4-grouping-uses.json` |
| `rfc7950-9-6-5-enumeration` | 9.6.5 | enumeration leaf | `myenum` / `""` | `fixtures/rfc7950/rfc7950-9-6-5-enumeration.json` |
| `rfc7950-9-7-5-bits` | 9.7.5 | typedef bits + leaf | `mybits` / `""` | `fixtures/rfc7950/rfc7950-9-7-5-bits.json` |
| `rfc7950-9-9-6-leafref-interface-fragment` | 9.9.6 | P0 list + leafref 多根片段 | `interface, interface, mgmt-interface` / `""` | `fixtures/rfc7950/rfc7950-9-9-6-leafref-interface-fragment.json` |
| `rfc7950-9-9-6-leafref-default-address-fragment` | 9.9.6 | P0 list + 两个 leafref 的多根片段 | `interface, interface, default-address` / `""` | `fixtures/rfc7950/rfc7950-9-9-6-leafref-default-address-fragment.json` |
| `rfc7950-9-10-5-identityref-des` | 9.10.5 | identityref，前缀 `des` | `crypto` / `""` | `fixtures/rfc7950/rfc7950-9-10-5-identityref-des.json` |
| `rfc7950-9-10-5-identityref-x` | 9.10.5 | 同一 identityref 值改用前缀 `x` | `crypto` / `""` | `fixtures/rfc7950/rfc7950-9-10-5-identityref-x.json` |
| `rfc7950-9-10-5-identityref-mc` | 9.10.5 | 本模块 identity `mc:aes` | `crypto` / `""` | `fixtures/rfc7950/rfc7950-9-10-5-identityref-mc.json` |

## NA 项（37）

所有原文输入及逐例完整理由见 `fixtures/rfc7950/na-inventory.json`。

| case_id | 章节 | NA 的主要原因 |
|---|---|---|
| `rfc7950-4-2-8-augment` | 4.2.8 | augment/when 范围外，且 `other` 前缀未绑定 |
| `rfc7950-4-2-9-rpc-request` | 4.2.9 | YANG rpc 操作调用，不是独立数据节点映射 |
| `rfc7950-4-2-9-rpc-reply` | 4.2.9 | YANG rpc output 回复 |
| `rfc7950-4-2-9-action-request` | 4.2.9 | action 调用及 input 范围外 |
| `rfc7950-4-2-9-action-reply` | 4.2.9 | action output 回复范围外 |
| `rfc7950-4-2-10-notification` | 4.2.10 | notification/event 流范围外 |
| `rfc7950-5-1-2-1-edit-config` | 5.1.2.1 | NETCONF 操作封装且数据为注释占位，不是独立 YANG/XML 数据实例 |
| `rfc7950-6-4-1-1-notification-accessible-tree` | 6.4.1.1 | notification 的 accessible tree |
| `rfc7950-6-4-1-1-action-input-accessible-tree` | 6.4.1.1 | action input 的 accessible tree |
| `rfc7950-6-4-1-1-action-output-accessible-tree` | 6.4.1.1 | action output 的 accessible tree |
| `rfc7950-6-4-1-1-top-level-notification` | 6.4.1.1 | notification 范围外；多根形态不是 NA 理由 |
| `rfc7950-7-5-9-edit-config-delete-container` | 7.5.9 | 带 `nc:operation=delete` 的 NETCONF 操作报文 |
| `rfc7950-7-6-8-edit-config-set-leaf` | 7.6.8 | 设置 leaf 的 NETCONF 操作报文 |
| `rfc7950-7-7-10-edit-config-merge-leaf-list` | 7.7.10 | leaf-list 的 NETCONF merge 请求 |
| `rfc7950-7-7-10-edit-config-insert-leaf-list` | 7.7.10 | ordered-by user + YANG 插入属性的操作请求 |
| `rfc7950-7-8-3-1-unique-invalid-fragment` | 7.8.3.1 | unique 求值范围外；多根形态不是 NA 理由 |
| `rfc7950-7-8-3-1-unique-valid-fragment` | 7.8.3.1 | unique 求值范围外；多根形态不是 NA 理由 |
| `rfc7950-7-8-7-edit-config-create-list` | 7.8.7 | 创建 list entry 的 NETCONF 请求 |
| `rfc7950-7-8-7-edit-config-edit-list` | 7.8.7 | 修改 list entry 的 NETCONF 请求 |
| `rfc7950-7-8-7-edit-config-insert-list` | 7.8.7 | ordered-by user list 插入请求 |
| `rfc7950-7-8-7-edit-config-move-list` | 7.8.7 | ordered-by user list 移动请求 |
| `rfc7950-7-9-6-edit-config-choice-empty` | 7.9.6 | NETCONF 操作报文，且 choice 叶类型为 `empty` |
| `rfc7950-7-10-4-anydata` | 7.10.4 | anydata 范围外，并封装 notification |
| `rfc7950-7-11-4-anyxml-default-prefix` | 7.11.4 | anyxml 范围外 |
| `rfc7950-7-11-4-anyxml-explicit-prefix` | 7.11.4 | anyxml 的另一种前缀编码，范围外 |
| `rfc7950-7-14-5-rpc-request` | 7.14.5 | YANG rpc 请求 |
| `rfc7950-7-14-5-rpc-reply` | 7.14.5 | YANG rpc 回复 |
| `rfc7950-7-15-3-action-request` | 7.15.3 | action 请求及 input 范围外 |
| `rfc7950-7-15-3-action-reply` | 7.15.3 | action output 回复范围外 |
| `rfc7950-7-16-3-top-level-notification` | 7.16.3 | notification 范围外，且含 P0 外 instance-identifier |
| `rfc7950-7-16-3-nested-notification` | 7.16.3 | 嵌套 notification 范围外 |
| `rfc7950-7-17-3-augment-list` | 7.17.3 | 跨模块 augment + when 范围外 |
| `rfc7950-7-17-3-augment-choice-existing-case` | 7.17.3 | augment/empty 范围外，前缀未绑定 |
| `rfc7950-7-17-3-augment-choice-new-case` | 7.17.3 | augment/empty 范围外，两个前缀未绑定 |
| `rfc7950-9-9-6-leafref-key-fragment` | 9.9.6 | 原文含文字 `...` 数据占位；多根形态不是 NA 理由 |
| `rfc7950-9-9-6-leafref-notification` | 9.9.6 | leafref 所在的 notification 实例范围外 |
| `rfc7950-9-10-5-identityref-default-namespace` | 9.10.5 | 未给出默认 `xmlns`，`aes` 依赖外部命名空间上下文 |

## 非 XML 数据实例的审查记录

以下内容已审查，但不计入上述 61 个 XML 实例/片段：

- 各示例旁的 YANG 语句与完整 module（包括 4.2.2.5 `example-system`、7.14.5 `example-rock`、7.16.3 的 notification 模块等）是模型文本，不是 XML 实例；没有为其生成 XML 实例 fixture。含 `...` 的模块/语句同样只作上下文，未补写为完整模块。
- 7.1、7.2 中 `<module-name>`、`<namespace statement>` 等是 YANG 结构模板占位符，不是 XML 示例。
- 8.3.1 等正文行内的 `<error-tag>`、`<edit-config>` 只是协议元素名称引用，不是独立实例示例。
- 13.1.1 的 `<module>` 文档是 YIN（YANG 的 XML 序列化），不是 YANG 数据实例，因此不建 normal 或 NA 实例 fixture。
- 第 18 章尖括号中的 URL 是参考文献标记，不是 XML 实例。

## 边界与待后续确认项

1. **choice/case 与 empty 覆盖**：4.2.7、7.9.6 的直接数据实例已转为可执行；7.9.6 的操作例仍因 NETCONF 操作分类保持 NA，7.17.3 的 augment 例仍因 augment/未绑定前缀保持 NA。
2. **无命名空间的 normal 项**：若后续执行器要求完整 module namespace，需由调用方提供真实 schema 上下文；不得把 `namespace_uri:""` 改写成猜测的 URI。
3. **多根片段执行**：5 个 `yangxml-fragment` fixture 已明确有序根预期。后续验收器需支持片段输入序列，不能要求调用方或 fixture 添加虚构的包装根。
4. **leafref key 占位例**：9.9.6 的 `packet-filter` 示例含原文 `...`，保持 NA 是因为数据未展开，不是因为多根；若以后入库完整自造向量，应另设案例 ID。
5. **grouping/uses 外部引用**：4.2.6、7.6.8、7.13.4 的 YANG 原文含未随片段给出的外部类型或 grouping 定义。当前预期只覆盖 XML 根信息；完整引用解析需后续显式提供对应模块，不宣称这些片段单独构成完整 schema。
6. **NETCONF 报文**：本批 NA 仅表示“不适用于 RFC 7950 YANG/XML 数据实例集”，并不推翻 `spec.md` 对 NETCONF 框架和基础操作的 P0 要求。

## 校验入口

在 `moonconf/` 下执行，仅扫描本批文件：

```bash
python -c "import json,pathlib; fs=list(pathlib.Path('fixtures/rfc7950').glob('*.json')); assert len(fs)==21; docs=[json.loads(p.read_text(encoding='utf-8')) for p in fs]; normal=[d for d in docs if isinstance(d,dict)]; na=next(d for d in docs if isinstance(d,list)); fragments=[d for d in normal if d.get('fragment') is True]; assert len(normal)==20 and len(fragments)==5 and len(na)==41; print('normal:',len(normal),'fragments:',len(fragments),'NA:',len(na),'JSON files:',len(fs))"
```
## 2026-12-10 类型扩展记录

- `rfc7950-4-2-7-choice-empty`、`rfc7950-7-9-6-choice-empty`、`rfc7950-9-11-4-empty`、`rfc7950-9-12-4-union-fragment` 已从 NA 转为真实 native 执行。
- `rfc7950-9-13-4-instance-identifier-user` 保留 §9.13.4 原词法值，补充的 XML 包装、namespace 和最小 schema 均在 `derivation` 声明。
- 本阶段不要求所有旧 NA 都转为通过；notification、action、augment、when/must/unique 等仍有具体范围理由。
- 当前真实验收为 236 项：178 通过、58 合理 NA、0 失败；详见 `acceptance-report.json`。
