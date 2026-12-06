<script type="application/json" def>
{
  "navigationBarTitleText": "Agent HUD",
  "description": "Agent HUD 首页：查看 Claude / Codex / Antigravity 的额度、会话和交互请求；或回复 / 给某个 Agent 发消息：打开它最近的会话（刚完成或在等你的那个），把要说的话填成草稿（佩戴者单击后才发送）。",
  "schema": {
    "data": {
      "type": "object",
      "properties": {
        "show": {
          "type": "string",
          "enum": ["quota", "sessions", "requests"],
          "description": "要查看的部分：quota 额度，sessions 会话，requests 交互请求。"
        },
        "provider": {
          "type": "string",
          "enum": ["claude", "codex", "antigravity"],
          "description": "要打开或回复哪个 Agent 最近的会话（克劳德=claude，扣德克斯=codex）。"
        },
        "message": {
          "type": "string",
          "description": "要回复 / 发给该会话的原话，去掉“回复”“告诉”“跟…说”和 Agent 名；只作为草稿显示，不会自动发送。需同时给出 provider。"
        }
      }
    }
  }
}
</script>

<script setup>
import wx from 'wx';
import { savedPair, followView } from '../../lib/bridge.js';
import { copy } from '../../lib/copy.js';
import { quotaMarks, drawProviderRings } from '../../lib/marks.js';
import { listen, cancelSpeech, parseCommand } from '../../lib/speech.js';

// One list the temple drives: swipe moves the highlight, single tap opens it.
// Once paired, the pair row only returns on failure; otherwise a tap while loading reopened pairing.
const rowsFor = ({ view, paired, error }) => {
  const sessions = view?.sessions ?? [];
  // Running sessions first, then the rest of the last 24 hours, each newest first as the bridge sends them.
  const ordered = [...sessions.filter((row) => row.active), ...sessions.filter((row) => !row.active)];
  return [
    ...(error && paired ? [{ id: 'refresh', label: copy.refresh }] : []),
    ...ordered.map((session, i) => ({
      id: 'session:' + session.provider + ':' + session.id,
      session,
      header: i === 0 || ordered[i - 1].active !== session.active ? (session.active ? copy.running : copy.last24h) : '',
    })),
    ...(!paired || error ? [{ id: 'pair', label: copy.pair }] : []),
  ];
};

export default {
  data: { copy, paired: false, view: null, marks: [], markBy: {}, attention: 0, hint: '', error: '', voiceNote: '', listening: false, heard: '', open: false, section: '', scrollTop: 0, rows: [], selected: 0 },
  // Native 乐奇 opens this page with the schema input; accept it as route query or as render data.
  onLoad(query) {
    const { show, provider, message } = { ...this.data, ...query };
    if (['claude', 'codex', 'antigravity'].includes(provider)) this.request = { provider, draft: message?.trim() ?? '' };
    else if (['quota', 'sessions', 'requests'].includes(show)) this.request = { action: show };
  },
  onShow() { this.refresh(); },
  onHide() {
    this.stop?.();
    cancelSpeech(this);
  },
  // Temple: single tap is Enter, double tap is Backspace, swipes are ArrowDown / ArrowUp.
  // Double tap on the resting dock keeps its default and leaves the agent.
  onKeyUp(event) {
    const { code } = event;
    if (!this.data.open) {
      if (code !== 'Enter') return;
      event.preventDefault();
      this.expand();
    } else if (code === 'Enter') {
      event.preventDefault();
      this.activate(this.data.selected);
    } else if (code === 'Backspace') {
      event.preventDefault();
      this.collapse();
    } else if (code === 'ArrowDown' || code === 'ArrowUp') {
      event.preventDefault();
      const { selected, section, rows } = this.data;
      // With no rows to move between, swipes scroll the panel instead.
      if (!rows.length) return this.scrollBy(code === 'ArrowDown' ? 80 : -80);
      // From the quota view (no row in view) swiping down returns to the highlighted first row.
      this.select(code === 'ArrowUp' ? selected - 1 : section ? selected + 1 : selected);
    }
  },
  // bindscroll reports the real position where the runtime emits it; otherwise step from the last value set.
  scrolled(event) { this.scrollTop = event.detail.scrollTop; },
  scrollBy(delta) {
    const current = this.scrollTop ?? this.data.scrollTop;
    this.setData({ section: '', scrollTop: Math.max(0, current + delta) });
  },
  expand() { this.setData({ open: true, section: 'row-' + this.data.selected }); },
  collapse() { this.setData({ open: false, section: '' }); },
  select(index) {
    const selected = Math.max(0, Math.min(this.data.rows.length - 1, index));
    if (index >= 0) return this.setData({ selected, section: 'row-' + selected });
    // Swiping up past the first row reveals the quota details. scroll-into-view did not scroll
    // upward to them in the 0.21 preview, so set scroll-top; 1 then 0 makes the bound value change.
    this.setData({ selected, section: '', scrollTop: 1 }, () => this.setData({ scrollTop: 0 }));
  },
  activate(index) {
    const row = this.data.rows[index];
    if (!row) return;
    if (row.session) this.navigateSession(row.session.provider, row.session.id);
    else if (row.id === 'pair') this.pair();
    else this.refresh();
  },
  tapRow(event) {
    const { index } = event.currentTarget.dataset;
    this.select(index);
    this.activate(index);
  },
  applyState(patch, callback = () => {}) {
    const rows = rowsFor({ ...this.data, ...patch });
    this.setData({ ...patch, rows, selected: Math.min(this.data.selected, rows.length - 1) }, callback);
  },
  refresh() {
    this.stop?.();
    const pair = savedPair();
    this.applyState({ paired: Boolean(pair), error: '', hint: pair ? copy.loading : copy.pair });
    if (!pair) {
      if (this.request) this.setData({ open: true });
      this.request = null;
      return;
    }
    this.stop = followView(
      pair,
      (view) => {
        const marks = quotaMarks(view);
        this.applyState({
          view,
          marks,
          markBy: Object.fromEntries(marks.map((mark) => [mark.provider, mark])),
          attention: view.approvals.length + view.sessions.filter((row) => row.waiting).length,
          hint: '',
        // One always-mounted canvas per provider: Ink can't address canvases inside ink:for,
        // and a canvas behind ink:if is not mounted yet when the setData callback runs.
        }, () => {
          drawProviderRings(this.data.markBy, 36);
          this.runRequest();
        });
      },
      (error) => {
        const message = error.status === 401 ? copy.pair : copy.disconnected;
        this.applyState({ view: null, marks: [], markBy: {}, attention: 0, error: message, hint: '△ ' + message, open: this.data.open || Boolean(this.request) });
        this.request = null;
      },
    );
  },
  // Come back to the resting dock so the next tap expands instead of reopening pairing.
  pair() { this.setData({ open: false, section: '', selected: 0 }, () => wx.navigateTo({ url: '/pages/pair/index' })); },
  // A draft only fills the detail page; the wearer's tap there is what sends it.
  navigateSession(provider, id, draft = '') {
    wx.navigateTo({ url: '/pages/detail/index?provider=' + provider + '&id=' + encodeURIComponent(id) + (draft ? '&draft=' + encodeURIComponent(draft) : '') });
  },
  runRequest() {
    const request = this.request;
    this.request = null;
    if (request) this.run(request, request.draft || request.provider || request.action);
  },
  // One path for what the wearer said after wakeup and what 乐奇 asked for; `words` explains a miss.
  run(command, words) {
    const sessions = this.data.view?.sessions ?? [];
    const firstSession = this.data.rows.findIndex((row) => row.session);
    if (!command) return this.setData({ open: true, voiceNote: copy.notUnderstood + '“' + words + '”，' + copy.voiceHelp });
    if (command.action === 'collapse') return this.collapse();
    if (command.action === 'quota') return this.setData({ open: true }, () => this.select(-1));
    if (command.action === 'sessions') return this.setData({ open: true }, () => this.select(Math.max(0, firstSession)));
    if (command.action === 'requests')
      return this.setData({ open: true }, () => this.setData({ section: this.data.view?.approvals.length ? 'requests' : 'sessions' }));
    // Sessions arrive most recent first, so a bare provider name picks its latest session.
    const session = command.id ? { provider: command.provider, id: command.id } : sessions.find((row) => row.provider === command.provider);
    if (!session) return this.setData({ open: true, voiceNote: (this.data.view ? copy.emptySessions : copy.disconnected) + '：' + words });
    this.navigateSession(session.provider, session.id, command.draft);
  },
  voice() {
    listen(this, (words) => this.run(parseCommand(words, this.data.view?.sessions ?? []), words));
  },
  onVoiceWakeup(event) {
    event.preventDefault();
    this.voice();
  },
};
</script>

<page>
  <view class="shell">
    <view class="rest">
      <view class="dock" bindtap="expand">
        <view class="dock-cell {{markBy.claude ? '' : 'gone'}}">
          <view class="ring">
            <canvas id="ring-claude" class="ring-image" width="36" height="36"></canvas>
            <image class="ring-logo" src="/assets/claude.png" mode="aspectFit"></image>
          </view>
          <text class="figure {{markBy.claude.dim ? 'dim' : ''}}">{{markBy.claude.figure}}</text>
        </view>
        <view class="dock-cell {{markBy.codex ? '' : 'gone'}}">
          <view class="ring">
            <canvas id="ring-codex" class="ring-image" width="36" height="36"></canvas>
            <image class="ring-logo" src="/assets/codex.png" mode="aspectFit"></image>
          </view>
          <text class="figure {{markBy.codex.dim ? 'dim' : ''}}">{{markBy.codex.figure}}</text>
        </view>
        <view class="dock-cell {{markBy.antigravity ? '' : 'gone'}}">
          <view class="ring">
            <canvas id="ring-antigravity" class="ring-image" width="36" height="36"></canvas>
            <image class="ring-logo" src="/assets/antigravity.png" mode="aspectFit"></image>
          </view>
          <text class="figure {{markBy.antigravity.dim ? 'dim' : ''}}">{{markBy.antigravity.figure}}</text>
        </view>
        <text ink:if="{{!marks.length && !listening}}" class="dim">{{hint}}</text>
        <text ink:if="{{attention}}" class="alert">△ {{attention}}</text>
      </view>
    </view>
    <text ink:if="{{voiceNote && !open}}" class="notice rest-note">△ {{voiceNote}}</text>
    <text ink:if="{{listening}}" class="heard">◉ {{heard || copy.listening}}</text>

    <view ink:if="{{open}}" class="panel">
      <text ink:if="{{error}}" class="notice">△ {{error}}</text>
      <text ink:if="{{voiceNote}}" class="notice">△ {{voiceNote}}</text>
      <text ink:if="{{paired && !view && !error}}" class="notice">{{copy.loading}}</text>

      <scroll-view class="body" scroll-y="true" scroll-into-view="{{section}}" scroll-top="{{scrollTop}}" bindscroll="scrolled">
        <view ink:if="{{view}}" class="section" id="quota">
          <text class="title">{{copy.quota}}</text>
          <view ink:for="{{marks}}" ink:key="provider" ink:for-item="group" class="quota-group">
            <image class="mark" src="/assets/{{group.provider}}.png" mode="aspectFit"></image>
            <view class="grow">
              <view class="line">
                <text class="title grow">{{group.title}}</text>
                <text ink:if="{{group.windows.length}}" class="dim">{{group.display}}</text>
              </view>
              <text ink:if="{{group.notice}}" class="dim notice">{{group.notice}}</text>
              <text ink:if="{{group.balance}}" class="number">{{group.balance}}</text>
              <view ink:for="{{group.windows}}" ink:key="id" class="quota-row">
                <view class="line">
                  <text class="grow">{{item.title}}{{item.account ? ' · ' + item.account : ''}}</text>
                  <text class="number">{{item.value}}</text>
                  <text class="dim">{{item.reset}}</text>
                </view>
                <text ink:if="{{item.status}}" class="{{item.level === 'stale' ? 'dim' : 'alert'}}">△ {{item.status}}</text>
              </view>
            </view>
          </view>
        </view>
        <view class="section" id="sessions">
          <text ink:if="{{view}}" class="title">{{copy.sessions}}</text>
          <text ink:if="{{view && !view.sessions.length}}" class="dim notice">{{copy.emptySessions}}</text>
          <view ink:for="{{rows}}" ink:key="id" id="row-{{index}}">
            <text ink:if="{{item.header}}" class="dim group">{{item.header}}</text>
            <view class="row {{index === selected ? 'selected' : ''}}" data-index="{{index}}" bindtap="tapRow">
              <image ink:if="{{item.session}}" class="mark" src="/assets/{{item.session.provider}}.png" mode="aspectFit"></image>
              <view ink:if="{{item.session}}" class="grow">
                <text class="clipped">{{item.session.title}}</text>
                <text ink:if="{{item.session.project || item.session.tokens}}" class="dim clipped">{{item.session.project}}{{item.session.project && item.session.tokens ? ' · ' : ''}}{{item.session.tokens}}</text>
              </view>
              <text ink:if="{{item.session}}" class="{{item.session.waiting ? 'alert' : 'dim'}}">{{item.session.waiting ? '△' : '●'}} {{item.session.status}}</text>
              <text ink:else class="grow">{{item.label}}</text>
            </view>
          </view>
        </view>
        <view ink:if="{{view.approvals.length}}" class="section" id="requests">
          <text class="title">{{copy.requests}}</text>
          <text class="dim notice">{{copy.approvalUnavailable}}</text>
          <view ink:for="{{view.approvals}}" ink:key="id" class="request-row">
            <view class="line">
              <image class="mark" src="/assets/{{item.provider}}.png" mode="aspectFit"></image>
              <text class="grow">{{item.who}} · {{item.badge}}</text>
              <text class="alert">△ {{item.status}}</text>
            </view>
            <text class="dim text-block">{{item.summary}}</text>
          </view>
        </view>
      </scroll-view>
      <text class="dim hint">{{copy.listHint}}</text>
    </view>
  </view>
</page>

<style>
.rest { display: flex; flex-direction: row; justify-content: center; padding-top: 4px; }
.rest-note { text-align: center; }
.panel { display: flex; flex-direction: column; flex: 1; min-height: 0; overflow: hidden; }
.dock {
  display: flex;
  flex-direction: row;
  align-items: center;
  gap: 16px;
  padding: 5px 16px;
  color: #40ff5e;
  background-color: transparent;
  border: 1px solid rgba(64, 255, 94, 0.24);
  border-radius: 28px;
}
.dock:active { border-color: #40ff5e; background-color: rgba(64, 255, 94, 0.12); }
.dock-cell { display: flex; flex-direction: row; align-items: center; gap: 7px; }
.dock-cell.gone { display: none; }
.figure { font-size: 17px; font-weight: 500; }
.ring { position: relative; flex-shrink: 0; width: 36px; height: 36px; }
.ring-image { position: absolute; left: 0; top: 0; width: 100%; height: 100%; }
.ring-logo { position: absolute; left: 9px; top: 9px; width: 18px; height: 18px; }
.quota-group { display: flex; flex-direction: row; align-items: flex-start; gap: 12px; margin: 8px 0 10px; }
.quota-row { padding: 2px 0; }
.group { display: block; margin-top: 8px; font-size: 12px; }
.request-row { margin-top: 7px; }
</style>
