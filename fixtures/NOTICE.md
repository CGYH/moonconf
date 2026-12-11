# Third-Party Fixtures — License Notices

本目录内的第三方来源 fixture 及其随附许可声明。每个来源的完整许可证原文
位于 [`fixtures/licenses/`](./licenses/)，以固定 commit 的上游文件逐字为准。

## 1. libnetconf2 配置样例（`reference/libnetconf2-config-excerpt.json`）

- 上游：`CESNET/libnetconf2`
  `https://github.com/CESNET/libnetconf2`
- 固定 commit：`f191449dd20f792479fe95dbc10db41b4845efbf`
- 上游文件：`tests/data/config.xml`（只删节入库根元素、listen、idle-timeout 片段）
- 许可证：BSD-3-Clause，随附原文：[`licenses/libnetconf2-LICENSE`](./licenses/libnetconf2-LICENSE)

版权声明（来自该随附原文）：

> Copyright (c) 2015-2020, CESNET. All rights reserved.

BSD-3-Clause 再分发要求（摘要，以随附原文为准）：再分发源代码或二进制时必须
保留上述版权声明、条件清单和下列免责声明；未经事先书面许可不得用
"CESNET" 或其贡献者名义为衍生产品背书。

免责声明（来自该随附原文）：

> THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
> AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
> IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
> DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE
> FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
> DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR
> SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
> CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
> OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
> OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.


## 2. sysrepo 通知数据样例（`reference/sysrepo-subscriptions-xml.json`）

- 上游：`sysrepo/sysrepo`
  `https://github.com/sysrepo/sysrepo`
- 固定 commit：`fe58e2b46f617bd4e13ce986cd54db6e418f3bcf`
- 上游文件：`examples/notifd/example_sn_data.xml`
- 许可证：BSD-3-Clause，随附原文：[`licenses/sysrepo-LICENSE`](./licenses/sysrepo-LICENSE)

版权声明（来自该随附原文）：

> Copyright (c) 2018 - 2021 CESNET, z.s.p.o.
> Copyright (c) 2018 - 2021 Deutsche Telekom AG.
> All rights reserved.

BSD-3-Clause 再分发要求（摘要，以随附原文为准）：再分发源代码或二进制时必须
保留上述版权声明、条件清单和下列免责声明；未经事先书面许可不得用版权持有者
或贡献者名义为衍生产品背书。

免责声明（来自该随附原文）：

> THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
> AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
> IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
> DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE
> FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
> DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR
> SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
> CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
> OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
> OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
> 


## 3. RFC 6241 / RFC 7950 摘录（`rfc6241/`、`rfc7950/`）

- 来源：IETF RFC 6241（`https://www.rfc-editor.org/rfc/rfc6241.txt`）与
  RFC 7950（`https://www.rfc-editor.org/rfc/rfc7950.txt`）。
- 用途：仅摘录标准文本中的代表性示例输入/输出片段用于符合性验证；
  未复制任何实现代码。
- 版权：下列声明适用于本仓库中引用的 RFC 内容：

> Copyright (c) 2011 IETF Trust and the persons identified as the
> document authors. All rights reserved. (RFC 6241)
>
> Copyright (c) 2016 IETF Trust and the persons identified as the
> document authors. All rights reserved. (RFC 7950)

依据 IETF Trust Legal Provisions (TLP) 第 4 条与 RFC 6241/RFC 7950 各自
第 9/10 节的简化 BSD 许可条款（Simplified BSD License）：

> Redistribution and use in source and binary forms, with or without
> modification, is permitted pursuant to, and subject to the license
> terms contained in, the Simplified BSD License set forth in Section
> 4.c of the IETF Trust's Legal Provisions Relating to IETF Documents
> (https://trustee.ietf.org/license-info), in effect on the date of
> publication of this document. Please review these documents carefully,
> as they describe your rights and restrictions with respect to this
> document.

上述 RFC 内容的再分发遵循 IETF Trust 对 IETF 文件的许可条款；这些条款
描述了您对此类内容的权利与限制。RFC 内容按"现状"提供，IETF Trust 与
文档作者不对任何明示或默示担保承担责任。

## 参考关系说明

RFC 6241/7950 是标准文本；libnetconf2 与 sysrepo 的固定 commit 仅是
XML 结构参考基线，二者不得互相替代。moonconf 未将 MoonXML
（`thy1016/moonxml`）以 vendoring 方式复制入库，仅通过
mooncakes 包管理器外部导入。
