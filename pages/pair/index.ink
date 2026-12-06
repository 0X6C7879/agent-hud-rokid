<script type="application/json" def>
{
  "navigationBarTitleText": "配对设备"
}
</script>

<script setup>
import wx from 'wx';
import { parsePair, request, savePair } from '../../lib/bridge.js';
import { copy } from '../../lib/copy.js';

export default {
  data: { copy, busy: false, error: '', manual: false, typed: false },
  onHide() { this.connection?.abort(); },
  back() { wx.navigateBack(); },
  // Temple: single tap scans (or pairs with a pasted link); double tap keeps its default and goes back.
  onKeyUp(event) {
    if (event.code !== 'Enter') return;
    event.preventDefault();
    this.confirm();
  },
  // Hosts without a camera (Studio simulator, web preview) can pair by pasting the link the bridge prints.
  input(event) {
    this.link = event.detail.value.trim();
    this.setData({ typed: Boolean(this.link) });
  },
  confirm() { return this.link ? this.connect(() => this.link) : this.scan(); },
  scan() {
    if (this.data.busy) return;
    // As the official scanner sample does: take the photo directly from the tap, before any await.
    const camera = wx.media.createCameraContext();
    if (!camera) return this.setData({ error: copy.scanFailed + '：' + copy.noCamera, manual: true });
    const photo = camera.takePhoto({ quality: 'high', mode: 'wide', enableSystemPreview: true });
    return this.connect(async () => {
      const { data, mimeType } = await photo;
      const codes = await new BarcodeDetector({ formats: ['qr_code'] }).detect(new Blob([data], { type: mimeType }));
      const link = codes.find((code) => code.rawValue.startsWith('agenthud://pair?'))?.rawValue;
      if (!link) throw new Error(copy.noCode);
      return link;
    });
  },
  async connect(readLink) {
    if (this.data.busy) return;
    this.setData({ busy: true, error: '' });
    const connection = new AbortController();
    this.connection = connection;
    const { signal } = connection;
    let failure = copy.scanFailed;
    try {
      const link = await readLink();
      failure = copy.badPair;
      const pair = parsePair(link);
      failure = copy.disconnected;
      if (signal.aborted) return;
      await request(pair, '/v1/view', { signal });
      if (signal.aborted) return;
      savePair(pair);
      this.back();
    } catch (error) {
      if (signal.aborted) return;
      // Scan failures show their cause; it is the only clue when the camera misbehaves on a device.
      if (failure === copy.scanFailed)
        this.setData({ error: error.name === 'NotAllowedError' ? copy.cameraDenied : failure + '：' + error.message, manual: true });
      else if (failure === copy.badPair) this.setData({ error: error.message });
      else this.setData({ error: error.status === 401 ? copy.pair : failure });
    } finally {
      this.setData({ busy: false });
    }
  },
};
</script>

<page>
  <view class="shell">
    <view class="header">
      <text class="title">{{copy.pair}}</text>
    </view>
    <text class="dim notice">{{copy.pairHelp}}</text>
    <text ink:if="{{error}}" class="notice">△ {{error}}</text>
    <input ink:if="{{manual}}" class="pair-input" placeholder="{{copy.link}}" maxLength="285" bindinput="input" />
    <view class="row selected" bindtap="confirm">
      <text class="grow">{{busy ? copy.loading : typed ? copy.hintPaste : copy.hintScan}}</text>
    </view>
  </view>
</page>

<style>
.pair-input {
  height: 36px;
  margin-top: 6px;
  padding: 3px 8px;
  color: #40ff5e;
  white-space: nowrap;
  background-color: rgba(64, 255, 94, 0.06);
  border: 1px solid rgba(64, 255, 94, 0.48);
  border-radius: 4px;
}
</style>
