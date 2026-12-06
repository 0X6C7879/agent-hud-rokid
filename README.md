<div align="center">

# Agent HUD for Rokid Glasses

**在 Rokid 眼镜上随时查看 AI 编程 Agent 的状态，用语音回复它们。**

![Platform](https://img.shields.io/badge/platform-Rokid%20Glasses-2ea44f)
![Runtime](https://img.shields.io/badge/runtime-AIUI-blue)
![Agents](https://img.shields.io/badge/agents-Claude%20%7C%20Codex%20%7C%20Antigravity-orange)
![License](https://img.shields.io/badge/license-MIT-green)
![Version](https://img.shields.io/badge/version-0.1.0-lightgrey)

</div>

Agent HUD 是一个运行在 Rokid 单色绿光眼镜上的 AIUI 智能体。它通过同一局域网内的 **Agent HUD Bridge** 读取 Claude Code、Codex、Antigravity 的额度、会话和待处理请求，让你不用回到电脑前，就能掌握 Agent 的进度并给它们回话。

## ✨ 功能

- **额度一览**：每个 provider 一个额度环，显示最紧张的窗口及重置时间
- **会话列表**：按「运行中」「最近 24 小时」分组，等你处理的会话排最前
- **语音回复**：在会话里听写，确认后才发送
- **乐奇直达**：对眼镜原生助手说「回复 Codex：可以，继续」，直接打开对应会话并填好草稿
- **主页 Widget**：额度年轮、会话两种 Widget，各有小（1x1）和大（1x2）两种尺寸
- **安全优先**：听写结果只作为草稿，**必须单击才会发送**；权限审批请求只展示，不自动应答

## 🧭 工作原理

```text
┌──────────────┐   HTTP + SSE (LAN)   ┌──────────────┐   POST /v1/prompt   ┌───────────────┐
│ Rokid Glasses │ ───────────────────▶ │ Agent HUD    │ ──────────────────▶ │ Agent HUD App │
│ (本仓库)       │ ◀─────────────────── │ Bridge (Mac) │ ◀────────────────── │ Claude / Codex │
└──────────────┘   Bearer token       └──────────────┘                     └───────────────┘
```

眼镜端只与 Bridge 通信。Bridge 不在本仓库内。

## 🚀 快速开始

### 前置条件

- Rokid Glasses 真机，以及 AIUI Studio
- 在 Mac 上运行的 Agent HUD Bridge，并与 Agent HUD App 完成配对（见 [Bridge 配置](#-bridge-配置)）
- 眼镜与 Bridge 连在同一个 Wi‑Fi 上

### 安装

本目录就是可直接上传的智能体包，**无需构建**：

1. 打开 AIUI Studio → **新建智能体** → **本地导入（系统目录）**
2. 选择本仓库根目录（包含 `app.json` 的那一层）
3. 连接 Rokid 眼镜真机调试

### 配对

1. 在 Mac 上启动 Bridge，它会打印配对二维码和 `agenthud://pair?…` 链接
2. 眼镜上打开 Agent HUD，单击进入配对页，扫描 **Rokid Bridge** 的二维码
3. 没有摄像头的环境（Studio 模拟器、网页预览）扫码失败后会出现输入框，粘贴链接后单击配对

> [!NOTE]
> 要扫的是 Bridge 的二维码，而不是 Agent HUD App 设置里的邀请码。邀请码走自签名 HTTPS，AIUI 网络 API 无法信任。

## 🕶️ 使用

### 镜腿手势

| 手势 | 作用 |
| --- | --- |
| 单击 | 确认 / 执行选中项 |
| 双击 | 返回 |
| 前后滑动 | 移动选中项或滚动 |

### 各页面操作

| 场景 | 操作 |
| --- | --- |
| 首页（收起） | 单击展开；双击退出智能体 |
| 首页（展开） | 滑动选择会话（没有会话时滚动面板），单击打开；双击收起。连接失败时会出现「刷新数据」和「配对设备」 |
| 首页语音 | 唤醒后说「额度 / 会话 / 交互请求 / 收起」或会话标题；说「Claude」「Codex」打开该 provider 最近的会话；说「给 Claude 发消息：帮我跑测试」会打开会话并填好草稿 |
| 会话详情 | 每 3 秒刷新。单击「说话」→ 单击结束 → 在「发送 / 重说 / 丢弃」中滑动选择，单击执行；双击返回首页 |

听写时，识别到的文字会实时显示在底部绿色框中（`◉ …`）。

### 用乐奇操作

不用先打开 Agent HUD，直接对眼镜原生助手乐奇说：

- 「乐奇，看看我的 Claude 额度」「乐奇，我的会话」「乐奇，有什么要我处理的」
- 「乐奇，让 Claude 帮我跑一下测试」「乐奇，给 Codex 发消息：修一下 lint」
- 「乐奇，回复 Codex：可以，继续」「乐奇，告诉 Claude 用方案二」

乐奇根据 [`AGENTS.md`](AGENTS.md) 和首页 `<script def>` 里的 `schema`（`show`、`provider`、`message`）打开 Agent HUD 并传入参数。首页收到首批数据后再执行：定位到对应区域，或打开该 provider 最近的会话并填好草稿。**草稿仍需单击才发送。** 已经在 Agent HUD 内时，「乐奇」唤醒词由 Agent HUD 自己接管。

### 主页 Widget

在眼镜主页的 Widget 管理中添加。AIUI 中一个 Widget 入口只对应一个固定尺寸，所以每种 Widget 声明了两个入口，逻辑共用 [`lib/widgets.js`](lib/widgets.js)。

| Widget | 小（1x1） | 大（1x2） |
| --- | --- | --- |
| 额度年轮 | 三个 44px 额度环 + 最紧张的额度数字 | 60px 额度环 + 数字 + 重置时间 |
| 会话 | 「会话 N」+ `△ 待处理数`，显示 2 个最需关注的会话 | 显示 3 个会话：图标 · 标题 · 项目 · 状态，等待中的反色高亮 |

Widget 复用智能体的配对信息，显示时实时更新，隐藏时断开。

## 🔌 Bridge 配置

眼镜端对 Bridge 有以下要求：

- **地址**：私有网段 IP（`10.*` / `172.16–31.*` / `192.168.*` / `127.*`），端口 `8787`，HTTP
- **鉴权**：所有请求带 `Authorization: Bearer <token>`
- **接口**：

  | 方法 | 路径 | 说明 |
  | --- | --- | --- |
  | `GET` | `/v1/view` | 额度、会话（运行中 + 最近 24 小时，每项带 `active`、`tokens`）、交互请求 |
  | `GET` | `/v1/events` | SSE 推送 |
  | `GET` | `/v1/session/:provider/:id` | 会话详情 |
  | `POST` | `/v1/reply` | 发送回复 |

- **配对链接**：`agenthud://pair?payload=<base64url JSON>`，JSON 格式为：

  ```json
  { "schemaVersion": 1, "endpoint": "http://192.168.x.x:8787", "token": "<43 位>" }
  ```

**发送消息**需要 Bridge 先与 Agent HUD App 配对一次。配对后，Bridge 通过 App 的局域网接口 `POST /v1/prompt` 以你本人的身份发送消息：

1. Agent HUD App → 设置 → 局域网 → 打开「与已配对手机共享」→ 配对设备 → 复制链接
2. 在 Bridge 目录运行：

   ```bash
   pnpm pair-app '<链接>'
   ```

凭据保存在 `~/.agent-hud-rokid/`（仅本人可读），Bridge 重启后眼镜无需重新配对。

> [!WARNING]
> 旧版 Bridge 的 `/v1/view` 只返回运行中的会话，眼镜端的会话列表会是空的。

## 📁 项目结构

```text
.
├── AGENTS.md          乐奇路由说明
├── app.json           页面与权限声明（CAMERA, RECORD_AUDIO）
├── app.js / app.wxss  入口与全局样式
├── pages/
│   ├── index/         首页：额度环 + 会话列表 + 交互请求
│   ├── detail/        会话详情 + 语音回复
│   └── pair/          扫码配对
├── widgets/           主页 Widget（quota / sessions × 1x1 / 1x2）
├── lib/               Bridge 通信、文案、额度环绘制、语音识别
└── assets/            provider 图标
```

## 🧪 真机测试清单

- [ ] 首次打开显示「配对设备」；扫码后回到首页（收起态）并加载出额度
- [ ] 断开 Bridge 后显示「还没连上」，单击「刷新数据」可恢复
- [ ] 会话详情显示最近回复；听写 → 发送 → 显示「完成」
- [ ] 拒绝相机 / 麦克风权限时显示错误提示，不会卡死
- [ ] 收起态语音说「额度」「会话」能展开并定位；「给 Claude 发消息……」进入会话并显示草稿
- [ ] 在眼镜主页对乐奇说「让 Claude 帮我跑一下测试」，打开 Claude 最近的会话并显示草稿
- [ ] 4 个 Widget 都能添加，额度环正常绘制，内容不溢出

## ⚠️ 已知限制

- 额度环固定画在首页顶部的 3 个 canvas 上（`ring-claude` / `ring-codex` / `ring-antigravity`）。新增 provider 需要在 [`pages/index/index.ink`](pages/index/index.ink) 中添加 canvas 和图标，否则新 provider 只出现在列表中，没有额度环。
- SSE 断开后不会自动重连，需要手动单击「刷新数据」。

## 🤝 贡献

欢迎提交 Issue 和 Pull Request。提交前请在真机上跑一遍[测试清单](#-真机测试清单)，并遵守安全约定：**听写结果不得自动发送，权限请求不得自动应答。**

## 📄 许可证

[MIT](LICENSE)
