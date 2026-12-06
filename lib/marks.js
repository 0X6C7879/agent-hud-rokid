import wx from "wx";
import { copy } from "./copy.js";

/** Each provider with what its ring and figure draw: one ring per window and
 * the tightest window's value, as Agent HUD's Simple mark does. */
export function quotaMarks(view) {
  return view.quotas.map((group) => {
    const remaining = group.display === copy.remaining;
    const tightest = group.windows
      .filter((w) => w.percent !== null)
      .reduce((a, b) => {
        if (!a) return b;
        return (remaining ? b.percent < a.percent : b.percent > a.percent) ? b : a;
      }, null);
    // As Agent HUD's marks do: the rings are the windows of the account holding the tightest one, at most four.
    const rings = group.windows
      .filter((w) => w.account === tightest?.account)
      .slice(0, 4)
      .map((w) => ({ percent: w.percent ?? 0, stale: w.level === "stale" }));
    return {
      ...group,
      rings,
      figure: tightest?.value ?? "--",
      reset: tightest?.reset ?? "",
      dim: !tightest || tightest.level === "stale",
    };
  });
}

/** Draws the rings into a Page canvas `size` px square, in a 100-unit space. */
export function drawRing(ctx, size, rings) {
  ctx.reset();
  ctx.scale(size / 100, size / 100);
  const count = Math.max(1, rings.length);
  const width = Math.min(11, 22.5 / (count + (count - 1) * 0.5));
  ctx.lineWidth = width;
  for (let i = 0; i < count; i++) {
    const radius = 50 - width / 2 - i * width * 1.5;
    const percent = rings[i]?.percent ?? 0;
    ctx.lineCap = "butt";
    ctx.strokeStyle = "rgba(64, 255, 94, 0.30)";
    ctx.beginPath();
    ctx.arc(50, 50, radius, 0, 2 * Math.PI);
    ctx.stroke();
    if (percent <= 0) continue;
    ctx.lineCap = percent < 100 ? "round" : "butt";
    ctx.strokeStyle = rings[i].stale ? "rgba(64, 255, 94, 0.48)" : "#40ff5e";
    ctx.beginPath();
    const top = -Math.PI / 2;
    ctx.arc(50, 50, radius, top, top + (2 * Math.PI * Math.min(percent, 100)) / 100);
    ctx.stroke();
  }
  ctx.flush();
}

/** Draws each provider's rings into its always-mounted `ring-<provider>` canvas. */
export function drawProviderRings(markBy, size) {
  for (const provider of ["claude", "codex", "antigravity"]) {
    const mark = markBy[provider];
    if (!mark) continue;
    const ctx = wx.createCanvasContext("ring-" + provider);
    if (!ctx) throw new Error("Missing quota ring canvas ring-" + provider);
    drawRing(ctx, size, mark.rings);
  }
}
