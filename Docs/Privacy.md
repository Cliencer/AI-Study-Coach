# AI Study Coach · Data and privacy

Version 0.3.0 · Development build · 15 December 2026

[简体中文](#中文说明) · [Project overview](../README.md)

## What stays on your device

The app stores your projects, lessons, answers, confidence ratings, notes and review schedule in its local library. You can use the sample course and manual study features offline. The app has no operator-run account service, cloud sync, advertising SDK or analytics SDK. Device backups may contain copies of local data.

## When the app contacts another service

| Action you choose | Information involved |
| --- | --- |
| Verify an API key | The chosen provider receives the credential, model identifier and a short fixed test asking for an OK reply. The connection check can use provider credits. |
| Authorize a provider account | The provider handles sign-in in the browser. The app exchanges the authorization code for a key or token. It stores verified credentials in the device Keychain. |
| Generate a course | After your confirmation, the selected remote provider receives the project title, goal, prior knowledge, language and lesson instructions. |
| Request a different explanation | After your confirmation, the selected remote provider receives the goal, prior knowledge, lesson concept, question, solution, answer choices you selected, correct answers, confidence, reasoning and language. |
| Purchase or restore access | Apple processes purchases. StoreKit supplies transaction and entitlement information to the app. |

Apple's on-device model runs locally on supported devices. For remote AI, the service you choose may process requests through other model providers. Its privacy, retention and billing terms apply. Avoid entering personal details you do not want shared in a request.

## Your controls

- Delete a project from its menu to remove that project and its study history from the local library.
- Remove a connection in Settings → AI tutor to delete the saved local credential. Revoke the provider-side authorization in the provider's own account settings.
- Local deletion cannot delete records already held by a provider. Use the provider's controls for those records.
- The source archive contains an explicit set of build files, code, documentation and project assets. It excludes your study library and Keychain. Never send passwords, API keys or personal learning data in a public issue.

## 中文说明

项目、课程、答题记录、把握程度、笔记和复习安排保存在本机。示例课程和手动学习支持离线使用，系统备份可能保留副本。应用未集成广告或分析 SDK，没有自营账号服务或云端同步。

- 验证连接会向所选厂商发送凭据、模型标识和要求回复 OK 的固定测试消息，可能消耗额度。网页登录由厂商处理，应用在本机钥匙串保存验证通过的密钥或令牌。
- 使用远程 AI 规划课程时，经你确认后发送项目标题、学习目标、已有基础、语言和课程要求。请求其他讲解时，另会使用本课概念、题目、解析、正确答案、所选答案、把握程度与思路。聚合平台可能把请求转给实际模型服务商。费用、数据处理和留存按对应服务商条款执行。
- 使用受支持的 Apple 设备端模型时，学习请求在本机处理。内购由 Apple 处理，应用通过 StoreKit 判断权益。
- 在项目菜单删除本机记录。在「设置 → AI 导师」移除本机凭据。如需撤销厂商授权或删除厂商已持有的数据，请使用对应服务商的账号设置。
- 应用内的源码包按文件清单生成，不读取你的学习资料库或钥匙串。请勿在公开问题中附上密钥、密码或私人学习资料。
