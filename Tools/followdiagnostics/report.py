"""Read numeric-only opt-in CueFlow logs; never reads script/audio/preferences."""
import json
import sys
from pathlib import Path
from statistics import median

files = [Path(p) for p in sys.argv[1:]] or sorted((Path.home() / 'Library/Logs/CueFlow').glob('follow-*.jsonl'), key=lambda p: p.stat().st_mtime)[-1:]
for path in files:
    rows = []
    for line in path.read_text().splitlines():
        try:
            rows.append(json.loads(line))
        except json.JSONDecodeError:
            pass  # A live writer may not have completed its last line.
    recognition = [r for r in rows if r['event'] == 'recognition']
    frames = [r for r in rows if r['event'] == 'frame']
    print(path)
    print(f'识别回调 {len(recognition)}，绘制采样 {len(frames)}')
    def summary(label, values):
        values = sorted(v for v in values if v >= 0)
        if values:
            print(f'{label}：中位数 {median(values):.2f}，P95 {values[min(len(values)-1,int(len(values)*.95))]:.2f}')
    summary('回调间隔 ms（不是ASR延迟）', [r['values']['callbackGapMs'] for r in recognition])
    summary('定位处理 ms', [r['values']['processingMs'] for r in recognition])
    changed = {r['values']['sequence'] for r in recognition if r['values']['before'] != r['values']['after']}
    first_visible = {}
    for row in frames:
        v = row['values']
        if v['sequence'] in changed and v['currentVisible'] == 1 and v['sequence'] not in first_visible:
            first_visible[v['sequence']] = v['sinceRecognitionMs']
    summary('定位变化后首次采样到确认行完整可见 ms', list(first_visible.values()))
    print(f'未采样到确认行完整可见的位置变化：{len(changed - first_visible.keys())}（可能被后续回调覆盖）')
    eligible = [r['values'] for r in frames if r['values']['nextVisible'] >= 0]
    if eligible:
        print(f'绘制采样中下一行完整可见比例：{sum(v["nextVisible"] for v in eligible)/len(eligible):.1%}（不是时间加权）')
        summary('完整后续行数', [v['followingLines'] for v in eligible])
    if not recognition:
        print('没有真实识别事件，不能诊断识别或定位等待。')

    reasons = {0: '空输入', 1: '重复回调', 2: '唯一新近内容', 3: '新位置接续', 4: '附近匹配', 5: '无充分匹配', 6: '候选重复', 7: '等待确认', 8: '重定位确认', 9: '识别修订'}
    counts = {}
    for row in recognition:
        v = row['values']
        if v['before'] == v['after'] and 'decision' in v:
            name = reasons.get(v['decision'], '未知')
            counts[name] = counts.get(name, 0) + 1
    if counts:
        print('位置未推进原因：', counts)
    for row in rows:
        if row['event'] == 'engine':
            print('识别引擎启动/回退：', row['values'])
