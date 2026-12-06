import { savedPair, followView } from "./bridge.js";
import { copy } from "./copy.js";
import { quotaMarks, drawProviderRings } from "./marks.js";

/** Shared lifecycle for the home-screen Widgets: live while displayed, disconnected when hidden. */
function liveWidget(show) {
  return {
    onAttach() {
      const pair = savedPair();
      if (!pair) return this.setData({ ready: false, hint: copy.pair });
      this.setData({ hint: copy.loading });
      this.stop = followView(
        pair,
        (view) => show(this, view),
        (error) => this.setData({ ready: false, hint: "△ " + (error.status === 401 ? copy.pair : copy.disconnected) }),
      );
    },
    onDetach() {
      this.stop?.();
    },
  };
}

/** Quota rings drawn `ringSize` px square into each `ring-<provider>` canvas. */
export function quotaWidget(ringSize) {
  return {
    data: { ready: false, markBy: {}, hint: "" },
    ...liveWidget((widget, view) => {
      const markBy = Object.fromEntries(quotaMarks(view).map((mark) => [mark.provider, mark]));
      const ready = Object.keys(markBy).length > 0;
      widget.setData({ ready, markBy, hint: ready ? "" : copy.unavailable }, () => drawProviderRings(markBy, ringSize));
    }),
  };
}

/** The `limit` sessions most in need of the wearer: waiting, then running, then the last 24 hours. */
export function sessionsWidget(limit) {
  return {
    data: { ready: false, copy, sessions: [], total: 0, attention: 0, hint: "" },
    ...liveWidget((widget, view) => {
      const waiting = view.sessions.filter((row) => row.waiting);
      const rank = (row) => (row.waiting ? 0 : row.active ? 1 : 2);
      widget.setData({
        ready: true,
        sessions: [...view.sessions].sort((a, b) => rank(a) - rank(b)).slice(0, limit),
        total: view.sessions.length,
        attention: view.approvals.length + waiting.length,
        hint: view.sessions.length ? "" : copy.emptySessions,
      });
    }),
  };
}
