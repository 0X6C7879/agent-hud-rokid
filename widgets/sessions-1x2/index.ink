<script def>
{ "widget": { "family": "1x2" } }
</script>

<script setup>
import { sessionsWidget } from '../../lib/widgets.js';

// Large: three most urgent sessions with project and status, waiting ones highlighted.
export default { ...sessionsWidget(3) };
</script>

<widget>
  <view class="widget">
    <view class="head">
      <text class="title grow">{{copy.sessions}} {{ready ? total : ''}}</text>
      <text ink:if="{{attention}}" class="alert">△ {{attention}} {{copy.requests}}</text>
    </view>
    <view ink:for="{{sessions}}" ink:key="id" class="row">
      <image class="mark" src="/assets/{{item.provider}}.png" mode="aspectFit"></image>
      <text class="title-cell clipped">{{item.title}}</text>
      <text ink:if="{{item.project}}" class="grow clipped dim">{{item.project}}</text>
      <view ink:else class="grow"></view>
      <text class="status {{item.waiting ? 'alert' : 'dim'}}">{{item.waiting ? '△' : '●'}} {{item.status}}</text>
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
  gap: 5px;
  padding: 8px 14px;
  color: rgba(64, 255, 94, 0.72);
  font-size: 14px;
}
.head, .row { display: flex; flex-direction: row; align-items: center; gap: 8px; }
.head { padding-bottom: 4px; border-bottom: 1px solid rgba(64, 255, 94, 0.24); }
.title { color: #40ff5e; font-size: 16px; font-weight: 500; }
.grow { flex: 1; min-width: 0; }
.title-cell { flex: 2; min-width: 0; }
.status { flex-shrink: 0; font-size: 12px; }
.mark { width: 18px; height: 18px; flex-shrink: 0; }
.clipped { overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.dim { color: rgba(64, 255, 94, 0.48); }
.alert { color: #40ff5e; padding: 0 4px; border: 1px solid #40ff5e; border-radius: 4px; }
</style>
