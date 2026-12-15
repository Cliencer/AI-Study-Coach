# 商业分发与验收清单

截至 2026-12-15 的开发记录。以下是工程措施和待核对事项，不构成对 App Store 审核结果或许可兼容性的保证。

## 许可和品牌

改编基线为 [LearnHarness v0.8.0](https://github.com/amosblomqvist/learnharness/tree/0aecb368fd47d4ad679949664c581cff74f9cce2)。[上游 package.json](https://github.com/amosblomqvist/learnharness/blob/0aecb368fd47d4ad679949664c581cff74f9cce2/package.json) 标明 AGPL-3.0-only。Swift 版本在 `Tideleaf/Core/Learning.swift` 移植了 [plan-tree.ts](https://github.com/amosblomqvist/learnharness/blob/0aecb368fd47d4ad679949664c581cff74f9cce2/src/core/plan-tree.ts) 和 [question-core.ts](https://github.com/amosblomqvist/learnharness/blob/0aecb368fd47d4ad679949664c581cff74f9cce2/src/core/question-core.ts) 的部分规则。未使用原版图标、品牌素材、桌面运行时或插件。

- 保留许可证全文、无担保声明、原作者、改动说明和日期。应用在「设置 → 开源与许可」及购买页提供免费源码导出。所有人均可依许可证研究、修改和再分发，包括修改本地额度逻辑。收费不能限制这些权利。[AGPLv3 第 4、5、10 条](https://opensource.org/license/agpl-3.0)
- 构建时生成 `AIStudyCoach-Source.zip`。正式交付时核对归档内的源码与实际二进制完全对应，包含必要的工程、构建脚本、资源和安装信息。不要把个人签名、用户资料和服务密钥带入源码包。按发行版本将相同源码放在无需购买或注册即可下载的服务器上，在分发位置给出清晰入口并保持可用。不要只提供上游地址。还需按实际分发方式审查安装信息义务。[AGPLv3 第 1、6 条](https://opensource.org/license/agpl-3.0)
- 如果未来部署修改版 AGPL 服务端，应向与它远程交互的用户显著提供免费取得对应版本源码的方式。当前项目没有自营服务端。[AGPLv3 第 13 条](https://opensource.org/license/agpl-3.0)
- **分发须先核实许可兼容性。** [Apple 标准 EULA](https://www.apple.com/legal/internet-services/itunes/dev/stdeula/) 存在转让和再分发限制，也有针对开源组件的例外。结合当时的开发者合同、使用规则、签名及技术措施，逐项对照 AGPLv3 第 6、10、12 条。应用内源码包或自定义条款本身无法证明冲突已消除。若不能同时满足义务，先解决冲突或向相关权利人取得足够的额外分发授权，再经该渠道发行。

## 商店名称与副标题草案

| 语言 | 本机显示名 | App Store 副标题建议 |
| --- | --- | --- |
| 简体中文 | AI 自学教练 | 按目标排课，随堂练习，按掌握程度复习 |
| 繁體中文 | AI 自學教練 | 依目標排課、隨堂練習、適時複習 |
| English | AI Study Coach | Plan, practice, review |
| 日本語 | AI 学習コーチ | 目標に合わせた学習計画・演習・復習 |
| 한국어 | AI 학습 코치 | 목표별 학습 계획과 연습, 맞춤 복습 |

以上为工作名，未提交至 App Store Connect，尚需核实目标市场的名称、商标与图标可用性。商店介绍须说明 AI 规划需要受支持的设备端模型或用户配置的模型服务。详见[AI 导师连接说明](Providers.md)。对外避免暗示原作者背书。

核对[图标外观](https://developer.apple.com/design/human-interface-guidelines/app-icons)时，在支持的系统上分别测试浅色、深色、着色和不同桌面图标尺寸，检查书页、勾选和星芒能否辨认。图标源文件为 `Tideleaf/UI/Art.swift`，运行 `scripts/render.sh` 可重新导出。

## 商品与审核

| 权益 | 商品标识 | App Store Connect 类型 |
| --- | --- | --- |
| 按月付费 | `app.tideleaf.plus.monthly` | 自动续期订阅，1 个月，单独的 Plus 订阅组 |
| 永久解锁 | `app.tideleaf.plus.lifetime` | 非消耗型内购 |

- 这两个标识和 `app.tideleaf.study` 尚未在开发者账户注册。配置开发者协议、税务、银行信息、签名及商品、当地价格、支持地址、隐私政策和本地化元数据。内购产品 ID 与 `Core/Library.swift`、StoreKit 文件保持一致。
- 购买只启用更多项目。月订阅与买断二选一，已生效时不再提供重复购买。月订阅用户可先取消并等待权益到期后买断。启用月费前审查持续价值，单纯解除静态数量限制有审核风险，需能证明持续提供的功能、内容或服务。若无法证明，优先仅提交永久买断并同步调整购买文案。参见 [Apple App Review Guidelines 3.1.1 和 3.1.2](https://developer.apple.com/app-store/review/guidelines/#subscriptions)。
- 权益读取使用 [Transaction.currentEntitlements](https://developer.apple.com/documentation/storekit/transaction/currententitlements)，配合签名验证、未完成交易、交易更新、到期重查、宽限期和手动恢复。按同一 Apple 账户跨设备验证权益。学习数据仍是本机保存。
- 自定义模型接口可能向第三方传输学习内容。对最终选定的服务商、留存规则、隐私标签、面向未成年人的要求和外部模型凭据使用方式进行审核。应用已声明偏好设置 API 用途。上架前需提供实际运营者、联系方式和可访问的隐私政策网页，并按真实业务完成[隐私披露](https://developer.apple.com/app-store/app-privacy-details/)和[隐私清单](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitypereasons)。

## 验收顺序

1. 用完整 Xcode 跑 `scripts/ios-check.sh`，同时覆盖 iPhone、iPad。手动检查横竖屏、分屏、键盘、辅助功能字号、VoiceOver、五种语言、深浅外观、长标题以及后台恢复。手机端确认侧滑返回、系统标签栏显隐。平板端确认侧栏收放、切换项目、分栏时答题草稿与实验角度的保留。编辑时检查保存、取消、下拉关闭和放弃更改提示。
2. 免费试用示例，核对首节答错、跳过、答对、下一课解锁、复习时间、编辑笔记、关闭重启。新建第二个项目应进入升级页。删除前检查警告，删除后可以重建。
3. 在 `Tideleaf-StoreKit` 下模拟月订阅、续订、宽限期、到期、退款、永久购买、恢复、取消、待批准、商品缺失和网络错误。付费时新建多个项目，到期后确认内容保留且不能再新增。清空本地测试交易后，再使用沙盒账号和 TestFlight 复测。请勿在生产环境试扣款。
4. 新安装时先显示连接引导。分别测试离线跳过、端侧模型、密钥验证和账号授权。使用测试账号逐一确认模型权限、套餐扣量、拒绝授权、过期码、取消、模型下线、无余额和重启后的恢复。用错密钥不能替换能用的原连接。核实已配置的 OAuth 回调域名、应用标识和客户端注册。
5. 确认未授权时不发送教学数据。测试本机模型支持与不支持的设备，验证远程模型失败、无效内容、取消和删除密钥。课程、答题与笔记不依赖互联网。
6. 从归档中导出源码包，独立解压重建，核对版本、授权入口、公开源码下载和商店文案。确认正式 Scheme 未挂载测试商店。
