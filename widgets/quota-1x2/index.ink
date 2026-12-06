<script def>
{ "widget": { "family": "1x2" } }
</script>

<script setup>
import { quotaWidget } from '../../lib/widgets.js';

// Large: bigger rings, plus when the tightest window resets.
export default { ...quotaWidget(60) };
</script>

<widget>
  <view class="widget">
    <view class="rings {{ready ? '' : 'gone'}}">
      <view class="cell {{markBy.claude ? '' : 'gone'}}">
        <view class="ring">
          <canvas id="ring-claude" class="ring-image" width="60" height="60"></canvas>
          <image class="ring-logo" src="/assets/claude.png" mode="aspectFit"></image>
        </view>
        <text class="figure {{markBy.claude.dim ? 'dim' : ''}}">{{markBy.claude.figure}}</text>
        <text ink:if="{{markBy.claude.reset}}" class="reset dim">{{markBy.claude.reset}}</text>
      </view>
      <view class="cell {{markBy.codex ? '' : 'gone'}}">
        <view class="ring">
          <canvas id="ring-codex" class="ring-image" width="60" height="60"></canvas>
          <image class="ring-logo" src="/assets/codex.png" mode="aspectFit"></image>
        </view>
        <text class="figure {{markBy.codex.dim ? 'dim' : ''}}">{{markBy.codex.figure}}</text>
        <text ink:if="{{markBy.codex.reset}}" class="reset dim">{{markBy.codex.reset}}</text>
      </view>
      <view class="cell {{markBy.antigravity ? '' : 'gone'}}">
        <view class="ring">
          <canvas id="ring-antigravity" class="ring-image" width="60" height="60"></canvas>
          <image class="ring-logo" src="/assets/antigravity.png" mode="aspectFit"></image>
        </view>
        <text class="figure {{markBy.antigravity.dim ? 'dim' : ''}}">{{markBy.antigravity.figure}}</text>
        <text ink:if="{{markBy.antigravity.reset}}" class="reset dim">{{markBy.antigravity.reset}}</text>
      </view>
    </view>
    <text ink:if="{{hint}}" class="dim hint">{{hint}}</text>
  </view>
</widget>

<style>
.widget {
  width: 100%;
  height: 100%;
  box-sizing: border-box;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  padding: 8px;
  color: rgba(64, 255, 94, 0.72);
  font-size: 14px;
}
.rings { width: 100%; display: flex; flex-direction: row; justify-content: space-evenly; align-items: flex-start; }
.gone { display: none; }
.cell { display: flex; flex-direction: column; align-items: center; gap: 4px; min-width: 0; }
.ring { position: relative; width: 60px; height: 60px; flex-shrink: 0; }
.ring-image { position: absolute; left: 0; top: 0; width: 100%; height: 100%; }
.ring-logo { position: absolute; left: 17px; top: 17px; width: 26px; height: 26px; }
.figure { color: #40ff5e; font-size: 20px; font-weight: 500; font-family: monospace; }
.reset { font-size: 11px; white-space: nowrap; }
.dim { color: rgba(64, 255, 94, 0.48); }
.hint { text-align: center; }
</style>
