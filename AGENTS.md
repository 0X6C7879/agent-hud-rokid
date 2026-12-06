# Agent HUD for Rokid Glasses

An immersive Agent HUD client for a paired bridge on the same private LAN.
Open the home page for quota, sessions and pending requests. Only the person
using the glasses can confirm a dictated message; never send from recognition
results alone or answer a permission request automatically.

## When to open Agent HUD

Route here when the wearer asks about their AI coding agents — Claude (Claude
Code, 克劳德), Codex (扣德克斯) or Antigravity — for example:

- "看看 Claude 还剩多少额度" / "我的额度" → home page, `show: "quota"`
- "我的会话" / "Codex 在干嘛" → home page, `show: "sessions"`, or `provider` to open that agent's latest session
- "有什么要我处理的" / "交互请求" → home page, `show: "requests"`
- "让 Claude 帮我跑一下测试" / "给 Codex 发消息：修一下 lint" → home page, `provider` plus `message` with the words to send
- Replying after an agent finished or asked something — "回复 Codex：可以，继续" /
  "告诉 Claude 用方案二" / "跟扣德克斯说先别提交" / "回一下 Claude，说好的" → home page,
  `provider` plus `message`. The latest session of that agent is the one that
  just replied, so it gets the words.
- "回复 Codex" / "我要回 Claude" with no words yet → home page, `provider` only;
  the wearer dictates in the session.

`message` is the wearer's words only, without the lead-in (回复 / 告诉 / 跟…说 /
发消息) or the agent's name; keep their language and wording. It only fills a
draft in that session; Agent HUD sends it after the wearer taps to confirm. Do
not tell the wearer it was sent.
