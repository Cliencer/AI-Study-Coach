# AI 导师连接

2026-12-15，版本 0.3.0。首次启动可选择服务商，使用已有账号额度，或先离线学习。支持设备端模型时会额外显示 Apple 本机选项。已有项目或已保存连接的用户可从「设置 → AI 导师」切换。已有项目、笔记和免费名额不受切换影响。

## 使用 API Key

1. 选择「使用 API Key」，按服务商或模型名搜索。按签发密钥的地区选择同名平台。
2. 粘贴已有密钥，或从服务商官网获取。页面显示要调用的模型和主机。密钥仅发往所选服务。自定义入口需要完整的 HTTPS Chat Completions 地址和模型 ID。
3. 点击「验证并连接」。应用只发一条要求回复 OK 的测试消息，模型可能计费。收到可解析的回复后才将凭据存入本机钥匙串。取消、失败或返回均不覆盖已有配置。
4. 新建学习项目，在空白学习路径中点击「AI 规划课程」。教学请求会另行确认发送内容和目的地。切换到另一家服务时需要新密钥。

## 使用已有账号额度

| 入口 | 当前连接方式 | 使用的额度 |
| --- | --- | --- |
| [OpenRouter](https://openrouter.ai/docs/guides/overview/auth/oauth) | 点击登录，在系统浏览器选择授权上限、授权后复制一次性授权码，10 分钟内返回应用粘贴并验证。应用通过 PKCE 换取专用密钥 | OpenRouter 余额 |
| [Poe](https://creator.poe.com/docs/external-applications/openai-compatible-api) | 登录 [Poe 密钥页](https://poe.com/api/keys)，创建并粘贴专用密钥。注册应用后可切换为浏览器授权 | Poe 订阅积分或额外积分，受模型可用性限制 |
| [Hugging Face](https://huggingface.co/docs/inference-providers/main/pricing) | 登录 [HF 令牌页](https://huggingface.co/settings/tokens)，创建允许调用 Inference Providers 的令牌。注册应用后可切换为浏览器授权 | 可用的推理额度和余额 |

应用内 Plus 只增加项目数量。厂商账号、订阅、可用区域、模型调用权限与费用由对应服务商决定。授权成功后可能仍需为账号开通模型。遇到无权限或模型不可用时，可在错误提示旁指定该账号可用的模型。移除连接会删除本机凭据，需要彻底撤销时还应在厂商端删除密钥或撤销许可。

[OpenAI 对商用和开源应用的说明](https://developers.openai.com/siwc/token-sharing-open-source)将收费应用的套餐授权指向[商用接入申请](https://openai.com/form/sign-in-with-chatgpt-interest/)。当前版本通过 OpenAI API Key 连接。没有使用其他客户端的凭据或声称共享 ChatGPT 会员额度。[Claude 的账户关联规则](https://support.claude.com/en/articles/18467148-use-your-claude-platform-account-in-a-third-party-app)排除了聊天订阅。Claude 入口使用开发平台 API Key。

## 开发者配置

OpenRouter 默认采用官方无回调流程，无需注册应用或部署中转服务。授权码只保留在当前页面，返回上一级会结束本次授权。重新开始登录后，请使用新网页显示的授权码。若配置了下述自有 HTTPS 回调，iOS 17.4 和 macOS 14.4 及以上会请求自动返回，回调路径的最后一段为 `openrouter`。

对 [Poe](https://creator.poe.com/docs/external-applications/sign-in-with-poe) 和 [Hugging Face](https://huggingface.co/docs/hub/oauth)，默认安装包包含官网取钥入口。要启用自动回跳，需在相应开发者账号中注册自己的公开 OAuth 客户端。

- 在 [Poe 客户端管理](https://poe.com/api/clients) 为应用注册回调并允许 `apikey:create`。在 [Hugging Face 开发者设置](https://huggingface.co/settings/applications/new) 创建支持 PKCE 的公开客户端，申请 `inference-api` 权限。
- 把取得的公开 Client ID 分别填入 `Tideleaf/Resources/AIAccounts.plist` 的 `poe` 和 `huggingface` 字段。未完成注册的一方保留空值。不可填用户密钥或 OAuth 客户端密钥。此文件将跟随对应源码包分发。
- 如服务商接受原生应用 URI，默认回调分别为 `app.tideleaf.study://oauth/poe`、`app.tideleaf.study://oauth/huggingface`。正式发行时可将 `callbackBase` 换成自有 HTTPS 域名下的固定路径，追加相应服务名称后逐一注册，例如 `https://example.org/oauth/poe`。该 HTTPS 回调需在 Xcode 和网站上配置 [Associated Domains](https://developer.apple.com/documentation/xcode/supporting-associated-domains)，包括 webcredentials 等相应关联，验证域名和签名 Team。iOS 17.4 之前在 HTTPS 配置下保留官网取钥方式。
- 授权使用 [Apple 系统认证会话](https://developer.apple.com/documentation/authenticationservices/aswebauthenticationsession/)，每次生成随机状态和 PKCE S256 校验值。拒绝错配的回调、重复参数、错误状态和跨域重定向。凭据过期后重新授权。应用不接收账号密码，不读取剪贴板，不替用户创建付费订阅。
- 上架前按实际平台条款与地区复核用户自带密钥、外部登录和密钥管理链接。仅使用用户自己创建的独立凭据，建议为其设置额度上限。不要在应用或公开源码内放置运营方付费密钥。

## 服务预设与官方接口资料

以下 23 个预设包括分地区入口，目录定义在 `Tideleaf/Core/AIServices.swift`。表格记录开发时选用的默认模型，未用真实用户密钥逐项计费验证。服务商调整模型或区域后应复核并更新预设。

| 服务 | 模型 |
| --- | --- |
| [DeepSeek](https://api-docs.deepseek.com/) | `deepseek-flash` |
| [通义千问 · 北京](https://help.aliyun.com/zh/model-studio/compatibility-of-openai-with-dashscope) | `qwen-plus` |
| [Kimi](https://platform.kimi.com/docs/get-api-key) | `kimi-k3.1-pro` |
| [火山方舟 · 豆包](https://www.volcengine.com/docs/82379/1330310) | `doubao-seed-2-1-lite-260915` |
| [智谱 GLM](https://docs.bigmodel.cn/cn/guide/start/model-overview) | `glm-5.3-flash` |
| [腾讯混元](https://cloud.tencent.com/document/product/1729/111007) | `hunyuan-turbos-latest` |
| [百度千帆](https://cloud.baidu.com/doc/qianfan-api/s/wmwbl48n4) | `deepseek-v4.1-flash` |
| [MiniMax · 中国大陆](https://platform.minimax.cn/docs/api-reference/text-openai-api) | `MiniMax-M3.1-Flash` |
| [OpenAI](https://developers.openai.com/api/docs/models/gpt-5.4-mini) | `gpt-5.4-mini` |
| [Anthropic Claude](https://platform.claude.com/docs/en/api/messages/create) | `claude-haiku-4-5`，使用 Messages 接口 |
| [Google Gemini](https://ai.google.dev/gemini-api/docs/openai) | `gemini-4-hydrogen` |
| [xAI Grok](https://docs.grok.com/developers/model-capabilities/legacy/chat-completions) | `grok-4.7` |
| [Mistral AI](https://docs.mistral.ai/getting-started/quickstarts/studio/activate-and-generate-api-key) | `mistral-small-latest` |
| [Cohere](https://docs.cohere.com/docs/compatibility-api) | `command-a-plus-05-2026` |
| [Z.ai GLM](https://docs.z.ai/guides/overview/quick-start) | `glm-5.3-flash` |
| [通义千问 · 新加坡](https://help.aliyun.com/en/model-studio/compatibility-of-openai-with-dashscope) | `qwen-plus` |
| [MiniMax Global](https://platform.minimax.io/docs/api-reference/text-openai-api) | `MiniMax-M3.1-Flash` |
| [OpenRouter](https://openrouter.ai/api/v1/models) | `openai/gpt-5.4-mini` |
| [Poe](https://api.poe.com/v1/models) | `gpt-5.4-mini` |
| [硅基流动](https://docs.siliconflow.cn/docs/api/chat-completions-post) | `deepseek-ai/DeepSeek-V4.1-Flash` |
| [Groq](https://console.groq.com/docs/models) | `llama-3.3-70b-versatile` |
| [Hugging Face](https://huggingface.co/docs/inference-providers/tasks/chat-completion) | `openai/gpt-oss-20b` |
| [Together AI](https://docs.together.ai/docs/inference/openai-compatibility) | `MiniMaxAI/MiniMax-M3.1-Flash` |
