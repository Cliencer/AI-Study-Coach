// SPDX-License-Identifier: AGPL-3.0-only
import Foundation

enum ServiceGroup: String, CaseIterable {
    case mainland, international, platforms
}

// A preset owns its destination and model. Connections never guess a vendor from a key
// or retry that key at another service, including another region of the same vendor.
enum AIService: String, Codable, CaseIterable, Identifiable {
    case deepseek, qwen, kimi, doubao, glm, hunyuan, baidu, minimax
    case openai, claude, gemini, grok, mistral, cohere, zai, qwenGlobal, minimaxGlobal
    case openrouter, poe, silicon, groq, huggingface, together

    var id: String { rawValue }

    struct Preset {
        let group: ServiceGroup
        let name: String
        let model: String
        let endpoint: String
        let console: URL
        let chinese: String
        let traditional: String
        init(
            _ group: ServiceGroup, _ name: String, _ model: String, _ endpoint: String, _ console: String,
            _ chinese: String = "", _ traditional: String = ""
        ) {
            self.group = group
            self.name = name
            self.model = model
            self.endpoint = "https://" + endpoint
            self.console = URL(string: "https://" + console)!
            self.chinese = chinese
            self.traditional = traditional.isEmpty ? chinese : traditional
        }
    }

    var preset: Preset {
        switch self {
        case .deepseek:
            return Preset(
                .mainland, "DeepSeek", "deepseek-flash", "api.deepseek.com/chat/completions",
                "platform.deepseek.com/api_keys", "DeepSeek 深度求索")
        case .qwen:
            return Preset(
                .mainland, "Alibaba Qwen", "qwen-plus",
                "dashscope.aliyuncs.com/compatible-mode/v1/chat/completions",
                "bailian.console.aliyun.com/?tab=model#/api-key", "阿里云百炼 · 通义千问", "阿里雲百煉 · 通義千問")
        case .kimi:
            return Preset(
                .mainland, "Moonshot Kimi", "kimi-k3.1-pro", "api.moonshot.cn/v1/chat/completions",
                "platform.kimi.com/console/api-keys", "Kimi 月之暗面")
        case .doubao:
            return Preset(
                .mainland, "Volcengine Doubao", "doubao-seed-2-1-lite-260915",
                "ark.cn-beijing.volces.com/api/v3/chat/completions",
                "console.volcengine.com/ark/region:ark+cn-beijing/apiKey", "火山方舟 · 豆包")
        case .glm:
            return Preset(
                .mainland, "Zhipu GLM", "glm-5.3-flash", "open.bigmodel.cn/api/paas/v4/chat/completions",
                "bigmodel.cn/usercenter/proj-mgmt/apikeys", "智谱 GLM", "智譜 GLM")
        case .hunyuan:
            return Preset(
                .mainland, "Tencent Hunyuan", "hunyuan-turbos-latest",
                "api.hunyuan.cloud.tencent.com/v1/chat/completions", "console.cloud.tencent.com/hunyuan",
                "腾讯混元", "騰訊混元")
        case .baidu:
            return Preset(
                .mainland, "Baidu Qianfan", "deepseek-v4.1-flash", "qianfan.baidubce.com/v2/chat/completions",
                "console.bce.baidu.com/qianfan/ais/console/apiKey", "百度智能云千帆", "百度智能雲千帆")
        case .minimax:
            return Preset(
                .mainland, "MiniMax", "MiniMax-M3.1-Flash", "api.minimax.cn/v1/chat/completions",
                "platform.minimax.cn/user-center/basic-information/interface-key")
        case .openai:
            return Preset(
                .international, "OpenAI", "gpt-5.4-mini", "api.openai.com/v1/chat/completions",
                "platform.openai.com/api-keys")
        case .claude:
            return Preset(
                .international, "Anthropic Claude", "claude-haiku-4-5", "api.anthropic.com/v1/messages",
                "platform.claude.com/settings/keys")
        case .gemini:
            return Preset(
                .international, "Google Gemini", "gemini-4-hydrogen",
                "generativelanguage.googleapis.com/v1beta/openai/chat/completions", "aistudio.google.com/apikey")
        case .grok:
            return Preset(
                .international, "xAI Grok", "grok-4.7", "api.x.ai/v1/chat/completions",
                "console.x.ai/")
        case .mistral:
            return Preset(
                .international, "Mistral AI", "mistral-small-latest", "api.mistral.ai/v1/chat/completions",
                "console.mistral.ai/api-keys")
        case .cohere:
            return Preset(
                .international, "Cohere", "command-a-plus-05-2026",
                "api.cohere.ai/compatibility/v1/chat/completions", "dashboard.cohere.com/api-keys")
        case .zai:
            return Preset(
                .international, "Z.ai GLM", "glm-5.3-flash", "api.z.ai/api/paas/v4/chat/completions",
                "z.ai/manage-apikey/apikey-list")
        case .qwenGlobal:
            return Preset(
                .international, "Alibaba Qwen · Singapore", "qwen-plus",
                "dashscope-intl.aliyuncs.com/compatible-mode/v1/chat/completions",
                "modelstudio.console.alibabacloud.com/", "通义千问 · 新加坡", "通義千問 · 新加坡")
        case .minimaxGlobal:
            return Preset(
                .international, "MiniMax Global", "MiniMax-M3.1-Flash", "api.minimax.io/v1/chat/completions",
                "platform.minimax.io/user-center/basic-information/interface-key", "MiniMax 国际版", "MiniMax 國際版")
        case .openrouter:
            return Preset(
                .platforms, "OpenRouter", "openai/gpt-5.4-mini", "openrouter.ai/api/v1/chat/completions",
                "openrouter.ai/settings/keys")
        case .poe:
            return Preset(.platforms, "Poe", "gpt-5.4-mini", "api.poe.com/v1/chat/completions", "poe.com/api/keys")
        case .silicon:
            return Preset(
                .platforms, "SiliconFlow", "deepseek-ai/DeepSeek-V4.1-Flash",
                "api.siliconflow.cn/v1/chat/completions", "cloud.siliconflow.cn/account/ak", "硅基流动", "矽基流動")
        case .groq:
            return Preset(
                .platforms, "Groq", "llama-3.3-70b-versatile", "api.groq.com/openai/v1/chat/completions",
                "console.groq.com/keys")
        case .huggingface:
            return Preset(
                .platforms, "Hugging Face", "openai/gpt-oss-20b", "router.huggingface.co/v1/chat/completions",
                "huggingface.co/settings/tokens")
        case .together:
            return Preset(
                .platforms, "Together AI", "MiniMaxAI/MiniMax-M3.1-Flash", "api.together.ai/v1/chat/completions",
                "api.together.ai/settings/api-keys")
        }
    }

    func name(_ language: String) -> String {
        let p = preset
        if language == "zh-Hans", !p.chinese.isEmpty { return p.chinese }
        if language == "zh-Hant", !p.traditional.isEmpty { return p.traditional }
        return p.name
    }

    func matches(_ query: String) -> Bool {
        let p = preset
        return query.clean.isEmpty
            || [
                p.name, p.model, p.chinese, p.traditional, rawValue,
                self == .openai ? "ChatGPT" : "",
            ]
            .contains { $0.localizedCaseInsensitiveContains(query.clean) }
    }

    func connection(key: String) -> Provider {
        Provider(endpoint: preset.endpoint, model: preset.model, key: key.clean, service: self)
    }
}
