import { copy } from "./copy.js";

export function listen(page, onText, onEnd = () => {}) {
  if (page.recognition) return;
  try {
    const sr = new SpeechRecognition();
    sr.lang = "zh-CN";
    // Shown live on the glasses while the wearer speaks; hosts without provisional results show the final one.
    sr.interimResults = true;
    let text = "";
    page.recognition = sr;
    page.setData({ listening: true, heard: "", voiceNote: "" });
    sr.onresult = ({ results }) => {
      let final = "";
      let heard = "";
      for (let i = 0; i < results.length; i++) {
        const result = results[i];
        heard += result[0].transcript;
        if (result.isFinal) final += result[0].transcript;
      }
      text = final.trim();
      if (page.recognition === sr) page.setData({ heard: heard.trim() });
    };
    sr.onerror = (event) => {
      // Show the host's error code: it is the only clue when recognition fails on a device.
      if (page.recognition === sr)
        page.setData({ voiceNote: copy.voiceFailed + "：" + (event.error || event.message) });
    };
    sr.onend = () => {
      if (page.recognition !== sr) return;
      page.recognition = null;
      page.setData({ listening: false, heard: "" });
      if (text) onText(text);
      onEnd();
    };
    sr.start();
  } catch (error) {
    cancelSpeech(page);
    page.setData({ voiceNote: copy.voiceFailed + "：" + error.message });
  }
}

export function cancelSpeech(page) {
  const recognition = page.recognition;
  page.recognition = null;
  recognition?.abort();
  page.setData({ listening: false, heard: "" });
}

// shortcut: fixed ASR spellings of provider names; add aliases seen in device logs.
const providerAliases = {
  claude: ["claude", "cloud", "clod", "克劳德", "克劳迪"],
  codex: ["codex", "codecs", "扣德克斯", "科德克斯", "寇德克斯"],
  antigravity: ["antigravity", "反重力"],
};
const plain = (text) => text.replace(/[。！？，、：,.!?:\s]/g, "").toLowerCase();

/** What a spoken phrase asks for: a home section, or a session (by provider or title) with an optional draft. */
export function parseCommand(words, sessions) {
  const said = plain(words);
  if (!said) return null;
  const spoken = words.replace(/^[\s，,。]*(给|让|问|跟|对|和|打开)?\s*/, "");
  for (const [provider, aliases] of Object.entries(providerAliases)) {
    const alias = aliases.find((name) => spoken.toLowerCase().startsWith(name));
    if (!alias) continue;
    // Everything after the name is the message, minus a connector such as "发消息" or "的会话".
    const rest = spoken
      .slice(alias.length)
      .replace(/^[\s，,：:]*(发消息|发送|说|发|的?会话)?[\s，,：:]*/, "")
      .trim();
    return { provider, draft: plain(rest) ? rest : "" };
  }
  if (said.includes(copy.collapse)) return { action: "collapse" };
  if (said.includes(copy.quota)) return { action: "quota" };
  if (said.includes("请求")) return { action: "requests" };
  if (said.includes(copy.sessions)) return { action: "sessions" };
  const session = sessions.find((row) => plain(row.title) && said.includes(plain(row.title)));
  return session ? { provider: session.provider, id: session.id, draft: "" } : null;
}
