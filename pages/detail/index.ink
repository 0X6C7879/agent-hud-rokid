<script type="application/json" def>
{
  "navigationBarTitleText": "会话详情"
}
</script>

<script setup>
import wx from 'wx';
import { savedPair, request } from '../../lib/bridge.js';
import { copy } from '../../lib/copy.js';
import { listen, cancelSpeech } from '../../lib/speech.js';

export default {
  data: { copy, choice: 0, detail: null, draft: '', voiceNote: '', listening: false, heard: '', finishing: false, sending: false, sent: false, error: '', scrollTop: 0 },
  onLoad({ provider, id, draft }) {
    // Ink hands route query values to onLoad still percent-encoded, as the home page encoded them.
    this.path = '/v1/session/' + provider + '/' + id;
    // A phrase dictated on the home page arrives as a draft; it still waits for the wearer's tap.
    if (draft) this.setData({ draft: decodeURIComponent(draft) });
  },
  // Polls while shown so the agent's answer to what was just sent appears here.
  onShow() {
    this.refresh();
    this.timer = setInterval(() => this.refresh(), 3000);
  },
  onHide() {
    clearInterval(this.timer);
    this.read?.abort();
    cancelSpeech(this);
    this.setData({ finishing: false });
  },
  // Temple: single tap runs the highlighted button, swipes move between buttons or
  // scroll the reply, double tap (Backspace) keeps its default and goes back.
  onKeyUp(event) {
    const { code } = event;
    if (code === 'Enter') {
      event.preventDefault();
      this.act(this.data.choice);
    } else if (code === 'ArrowDown' || code === 'ArrowUp') {
      event.preventDefault();
      const { choice, draft, sending, listening } = this.data;
      // A shown draft offers 发送 / 重说 / 丢弃; every other state has one button.
      if (code === 'ArrowUp' && choice > 0) this.setData({ choice: choice - 1 });
      else if (code === 'ArrowDown' && draft && !sending && !listening && choice < 2) this.setData({ choice: choice + 1 });
      else this.scrollBy(code === 'ArrowDown' ? 80 : -80);
    }
  },
  // bindscroll reports the real position where the runtime emits it; otherwise step from the last value set.
  scrolled(event) { this.scrollTop = event.detail.scrollTop; },
  scrollBy(delta) {
    const scrollTop = Math.max(0, (this.scrollTop ?? this.data.scrollTop) + delta);
    this.scrollTop = scrollTop;
    this.setData({ scrollTop });
  },
  act(choice) {
    const { detail, draft, listening, sending, error } = this.data;
    if (sending) return;
    if (listening) this.stop();
    else if (draft) [() => this.send(), () => this.record(), () => this.clearDraft()][choice]();
    else if (detail) this.record();
    else if (error) this.refresh();
  },
  tapChoice(event) {
    const choice = Number(event.currentTarget.dataset.choice);
    this.setData({ choice });
    this.act(choice);
  },
  async refresh() {
    this.read?.abort();
    const read = new AbortController();
    this.read = read;
    const { signal } = read;
    try {
      const { data } = await request(savedPair(), this.path, { signal });
      // Only a loading error clears on success; a send refusal stays until the wearer moves on.
      if (!signal.aborted)
        this.setData({ detail: data, error: [copy.disconnected, copy.sessionError].includes(this.data.error) ? '' : this.data.error });
    } catch (error) {
      if (!signal.aborted)
        this.setData({ error: error.status === 404 ? copy.sessionError : copy.disconnected });
    }
  },
  record() {
    this.setData({ draft: '', sent: false, choice: 0 });
    listen(
      this,
      (draft) => this.setData({ draft }),
      () => this.setData({ finishing: false }),
    );
  },
  stop() {
    if (this.data.finishing) return;
    this.setData({ finishing: true });
    this.recognition?.stop();
  },
  clearDraft() { this.setData({ draft: '', error: '', voiceNote: '', sent: false, choice: 0 }); },
  onVoiceWakeup(event) {
    if (!this.data.detail || this.data.draft || this.data.listening || this.data.sending) return;
    event.preventDefault();
    this.record();
  },
  // The wearer's own tap on the shown draft is the confirmation; recognition never sends by itself.
  async send() {
    const { detail, draft, sending } = this.data;
    if (!draft || sending) return;
    this.setData({ sending: true, error: '' });
    try {
      const { data } = await request(savedPair(), '/v1/reply', {
        body: { provider: detail.provider, sessionId: detail.id, text: draft },
      });
      if (data.delivered === true && !data.waitsForUser) this.setData({ sent: true, draft: '' });
      else this.setData({ error: data.reason || copy.unconfirmed, draft: '' });
    } catch (error) {
      const refusal = error.receipt?.delivered === false;
      this.setData({
        error: refusal ? (error.receipt.reason || copy.notSent) : copy.unconfirmed,
        draft: refusal ? draft : '',
      });
    } finally {
      this.setData({ sending: false });
    }
  },
};
</script>

<page>
  <view class="shell">
    <view class="header">
      <image ink:if="{{detail}}" class="mark" src="/assets/{{detail.provider}}.png" mode="aspectFit"></image>
      <text class="title grow clipped">{{detail ? detail.title : copy.details}}</text>
      <text ink:if="{{detail.status}}" class="dim">{{detail.status}}</text>
    </view>
    <text ink:if="{{error}}" class="notice">△ {{error}}</text>
    <text ink:if="{{!detail && !error}}" class="notice">{{copy.loading}}</text>
    <scroll-view ink:if="{{detail}}" class="body" scroll-y="true" scroll-top="{{scrollTop}}" bindscroll="scrolled">
      <text ink:if="{{detail.project}}" class="dim">{{detail.project}}</text>
      <view ink:if="{{detail.prompt}}" class="section">
        <text class="title">{{copy.turn}}</text>
        <text class="text-block">{{detail.prompt}}</text>
      </view>
      <view class="section">
        <text class="title">{{copy.lastReply}}</text>
        <text class="text-block">{{detail.reply || detail.notice || copy.noReply}}</text>
      </view>
    </scroll-view>
    <text ink:if="{{sent && !draft}}" class="notice">✓ {{copy.done}}</text>
    <text ink:if="{{voiceNote}}" class="notice">△ {{voiceNote}}</text>
    <!-- Outside the scroll so the draft stays in view next to the tap that sends it. -->
    <view ink:if="{{draft}}" class="section">
      <text class="dim">{{copy.draft}}</text>
      <text class="text-block">{{draft}}</text>
    </view>
    <text ink:if="{{listening}}" class="heard">◉ {{heard || copy.listening}}</text>
    <view class="actions">
      <text ink:if="{{sending}}" class="action selected">{{copy.sending}}</text>
      <text ink:elif="{{listening}}" class="action selected" data-choice="0" bindtap="tapChoice">● {{finishing ? copy.listening : copy.hintListening}}</text>
      <view ink:elif="{{draft}}" class="choices">
        <text class="action {{choice === 0 ? 'selected' : ''}}" data-choice="0" bindtap="tapChoice">{{copy.send}}</text>
        <text class="action {{choice === 1 ? 'selected' : ''}}" data-choice="1" bindtap="tapChoice">{{copy.redo}}</text>
        <text class="action {{choice === 2 ? 'selected' : ''}}" data-choice="2" bindtap="tapChoice">{{copy.discard}}</text>
      </view>
      <text ink:elif="{{detail}}" class="action selected" data-choice="0" bindtap="tapChoice">● {{copy.speak}}</text>
      <text ink:elif="{{error}}" class="action selected" data-choice="0" bindtap="tapChoice">{{copy.retry}}</text>
      <text ink:else class="action dim">{{copy.loading}}</text>
    </view>
    <text class="dim hint">{{draft && !sending && !listening ? copy.draftHint : copy.detailHint}}</text>
  </view>
</page>
