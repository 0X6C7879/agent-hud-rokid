<script def>
{ "widget": { "family": "1x1" } }
</script>

<script setup>
import { sessionsWidget } from '../../lib/widgets.js';

// Small: the count, what needs attention, and the two most urgent session titles.
export default { ...sessionsWidget(2) };
</script>

<widget>
  <view class="widget">
    <view class="head">
      <text class="title grow">{{copy.sessions}} {{ready ? total : ''}}</text>
      <text ink:if="{{attention}}" class="alert">△ {{attention}}</text>
    </view>
    <view ink:for="{{sessions}}" ink:key="id" class="row">
      <image class="mark" src="/assets/{{item.provider}}.png" mode="aspectFit"></image>
      <text class="grow clipped {{item.waiting ? '' : 'dim'}}">{{item.waiting ? '△ ' : ''}}{{item.title}}</text>
    </view>
    <text ink:if="{{hint}}" class="dim">{{hint}}</text>
  </view>
</widget>

<style>
.widget {
  width: 100%;
  height: 100%;
  box-sizing: border-box;
  display: flex;
  flex-direction: column;
  justify-content: center;
  gap: 6px;
  padding: 8px 12px;
  color: rgba(64, 255, 94, 0.72);
  font-size: 14px;
}
.head, .row { display: flex; flex-direction: row; align-items: center; gap: 8px; }
.head { padding-bottom: 4px; border-bottom: 1px solid rgba(64, 255, 94, 0.24); }
.title { color: #40ff5e; font-size: 16px; font-weight: 500; }
.grow { flex: 1; min-width: 0; }
.mark { width: 18px; height: 18px; flex-shrink: 0; }
.clipped { overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.dim { color: rgba(64, 255, 94, 0.48); }
.alert { color: #40ff5e; padding: 0 4px; border: 1px solid #40ff5e; border-radius: 4px; }
</style>
