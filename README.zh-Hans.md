# AI 自学教练 · AI Study Coach

[English](README.md) · [数据与隐私](Docs/Privacy.md#中文说明) · [AI 导师连接](Docs/Providers.md)

iPhone 和 iPad 原生学习应用，开发版本 0.3.0，支持 iOS / iPadOS 17 及以上。输入目标和已有基础，可由 AI 规划课程。每节课用自测检验理解，并按答题结果与把握程度安排复习。项目采用 AGPL-3.0-only，完整条款见 [LICENSE](LICENSE)，原作者、修改日期和移植范围见 [NOTICE](NOTICE)。

<p align="center">
  <img src="Docs/Previews/Connect.png" width="30%" alt="选择 AI 导师或离线学习">
  <img src="Docs/Previews/Phone.png" width="30%" alt="学习路径">
  <img src="Docs/Previews/Lesson.png" width="30%" alt="练习题与把握程度">
</p>

以上由 macOS 共享界面渲染。当前 OpenAI 连接使用开发者 API Key。计划在获得平台许可后支持使用 ChatGPT 登录和套餐授权。

## 名称与界面

原创图标用翻开的书、星芒与勾选表达学习、AI 辅导和练习反馈。资源目录提供标准、深色和供系统着色使用的单色图。五种语言的桌面名称、应用内标题与内购名称已同步，名称和副标题见[发布清单](Docs/Release.md)。工程、Scheme、存储目录与商品标识沿用内部代号 Tideleaf，以保持数据和构建配置兼容。

- iPhone 用系统标签栏在学习、复习、笔记之间切换。打开课程后用系统返回按钮或手势返回，连续学习多节课后仍可一次返回列表。
- iPad 宽屏用系统侧栏切换项目和页面。详情区足够宽时，教材和答题区可以独立滚动。分屏或使用辅助功能字号时可切换为单栏，保留未提交的答案、思路和实验设置。
- 使用 SwiftUI 的导航栈、侧栏、分组表单、工具栏、确认对话框和系统字体，跟随系统外观和动态字体大小。参见 Apple 的[侧栏设计指南](https://developer.apple.com/design/human-interface-guidelines/sidebars)和[系统控件说明](https://developer.apple.com/documentation/technologyoverviews/liquid-glass)。

## 试用

使用 Xcode 26 或更新版本打开 `Tideleaf.xcodeproj`，选 iPhone 或 iPad 模拟器。工程和两套共享 Scheme 已生成，无需安装第三方运行库。

- `Tideleaf` 用于常规构建和 App Store 沙盒验证。真机运行前，在 Signing & Capabilities 选择自己的 Team，并确认 Bundle ID。
- `Tideleaf-StoreKit` 用于本地交易测试。测试商店为美国，测试金额为每月 3.99 美元和永久买断 39.99 美元，实际销售价格由 App Store Connect 设置。应用读取 StoreKit 返回的本地价格。
- 仅有 macOS 命令行工具时，使用下列脚本生成本机可运行的窗口预览。预览版使用独立的 Bundle ID，不发起交易。缩窄、放宽窗口即可切换交互方式。

```sh
scripts/mac-preview.sh
open ".build/AI Study Coach 0.3.app"
```

首次启动先连接 AI 导师。选择「使用 API Key」后按服务商或模型搜索，粘贴密钥并点「验证并连接」。选择「登录并使用账号额度」可使用 OpenRouter 浏览器授权码，或从 Poe、Hugging Face 官网获取账号密钥。后两家启用自动回跳还需注册公开客户端。支持的设备可选 Apple 端侧模型，也可先离线学习。具体方法、计费范围和接口资料见[AI 导师连接说明](Docs/Providers.md)。

已配置过服务或已有项目时会直接恢复，在「设置 → AI 导师」可切换。测试首次使用时可运行以下命令，在新窗口打开临时资料库。该窗口不会读写日常资料库和钥匙串，但手动验证远程服务仍会发起真实请求。

```sh
scripts/First-Use.command
```

从「光为什么会拐弯？」开始可直接试学四节离线课。答对后会解锁有依赖的课程，第二和第三节有折射角滑块。选择「还不确定」可以查看解析并加入复习。进入「笔记」可回看思路、答案、把握程度及手记。示例也计入免费名额，项目菜单支持编辑、删除，删除需要确认。

也可以新建自选项目，填写名称、目标、已有基础。创建后从学习路径添加课程和自测题，或在空路径上用 AI 规划。答题后可选择通过 AI 再讲一个例子。

## 功能边界

- 免费额度按本机资料库同时保留一个项目执行，删除后可重建。月订阅有效期间或永久购买可建多个。到期或退款后保留已有资料的访问和编辑权限，项目数降至零前不能免费新增。授权依据为当前已验证的 StoreKit 权益。没有账号系统、云端同步或跨设备合并项目名额。
- 复习按每课历次尝试调度。错答或跳过可立即复习。把握程度低于 60% 的正确答案在 6 小时后复习，其他按连续答对次数间隔 1、3、7、14、30 天。已学课程复习答错不重新锁住后续课程。
- 支持简体中文、繁体中文、英语、日语、韩语。跟随系统或在设置中切换，既有课程和笔记保留原文。桌面名称由系统按应用语言选择。
- 本地数据保存在应用支持目录的 `Tideleaf/library-v1.json`，原子写入，文件损坏时阻止覆盖并提供原始文件导出。Mac 预览版数据位于当前用户的 Application Support 目录。iOS 采用应用沙盒。
- AI 导师支持 23 个服务和地区预设，包含国内外服务商和多模型平台。普通预设只需 API Key。自定义服务需完整的 Chat Completions HTTPS 地址、模型名和密钥。验证连接会调用选中模型，可能消耗少量额度。凭据保存在本机钥匙串。每次远程教学请求均需确认。AI 费用由用户自行承担。未预置任何用户或运营方密钥。
- 这是对 LearnHarness 核心学习流程的独立移动版改编。保留计划的有向无环依赖、选项校验、种子打乱、精确集合判分和把握程度。课程关联取自课程依赖，未迁移桌面插件、多代理任务、全局知识图谱抽取、文件分析或语音输入。

## 建立和检查

```sh
scripts/test.sh
scripts/render.sh
scripts/package-source.sh
scripts/ios-check.sh
```

前三个脚本可在配有 Swift 6.3、macOS 26 SDK 和 Python 3 的 Mac 上执行。第一个对共享代码进行 macOS 类型检查并运行 Swift 断言、资源和商品配置检查。第二个从 SwiftUI 重新生成无透明通道的 1024 像素图标和 `Docs/Previews` 布局预览。预览由 macOS 离屏渲染，展示页面内容，未包含系统标签栏和侧栏。第三个把对应源码导出至 `.build/AIStudyCoach-Source.zip`。

最后一个脚本需要完整 Xcode、iOS SDK，以及至少各一台可用的 iPhone、iPad 模拟器，在隔离的测试数据目录运行 UI 测试。模拟器列表过旧时应先准备 iOS 17 及以上的运行时。

源文件或构建配置发生增删时，可用 XcodeGen 2.49.1 运行 `xcodegen generate` 按 `project.yml` 重新生成工程。构建后脚本会打包对应源码，添加文件时同步检查 `scripts/package-source.sh` 的文件清单。若只改动已有 Swift 文件，无需重新生成工程。

## 代码目录

| 位置 | 作用 |
| --- | --- |
| `Tideleaf/Core` | 计划和答题规则、权限判断、资料库和本地化 |
| `Tideleaf/Services` | StoreKit 2、磁盘提交、钥匙串和可选模型请求 |
| `Tideleaf/UI` | 多尺寸界面、答题复习、内购页、设置及原创图形 |
| `Tideleaf/Resources` | 五套原生本地化字符串及示例课 |
| `Tests` 和 `UITests` | 命令行回归测试及 iOS 界面测试 |
| `StoreKit` | 本地测试商品 |

发布前请阅读[商业分发与验收清单](Docs/Release.md)。当前版本尚未配置生产商店和发行签名。正式发布前需补充运营主体、联系信息和适用的隐私政策。
