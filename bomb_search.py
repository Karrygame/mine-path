"""
第三轮：极限密度。空格≈雷数，炸弹出在关键瓶颈位。
"""
import sys
sys.path.insert(0, ".")
from solver import solve, stats, board_str

def show(name, lv):
    e, m, n, b, ns, ms = stats(lv, 5, 5)
    tag = f"✓ {ns}解" if ns > 0 else "✗ 无解"
    if ns == 1: tag = "★"
    elif ns <= 3: tag = f"✓{ns}(极少)"
    elif ns <= 8: tag = f"✓{ns}"
    print(f"\n{name}: 空={e} 雷={m} 数={n} 弹={b} 解={ns} 步={ms or '-'} {tag}")
    print(board_str(lv, 5, 5))
    sys.stdout.flush()
    return ns, ms

RESULTS = []

# L6 easy: 3-4 numbers, 1 bomb, plenty of empties (5-6 mines, 16+ empties)
for i, lv in enumerate([
    ("6-1", [[-1,2,0,0,0],[0,0,0,0,0],[0,0,0,3,0],[0,0,-3,0,0],[0,0,0,-2,1]]),
    ("6-2", [[-1,2,0,0,3],[0,0,0,0,0],[0,0,0,0,1],[0,0,-3,0,0],[0,0,0,-2,0]]),
]):
    ns, ms = show(*lv)
    if ns > 100: RESULTS.append((6, lv[0], ns, ms))

# L7 normal: 4 numbers, 1 bomb, moderate empties (8-10 mines, 14+ empties)
for lv in [
    ("7-1", [[-1,2,0,0,0],[0,3,0,0,0],[0,0,0,0,4],[1,0,0,-3,0],[0,0,0,-2,0]]),
    ("7-2", [[-1,3,0,0,2],[0,0,0,0,0],[1,0,0,0,4],[0,0,-3,0,0],[0,0,0,-2,0]]),
]:
    ns, ms = show(*lv)
    if 10 < ns < 200: RESULTS.append((7, lv[0], ns, ms))

# L8 hard: 5 numbers, 2 bombs, tight (12-14 mines, 11-13 empties)
for lv in [
    ("8-1", [[-1,2,0,1,0],[0,3,0,0,0],[0,0,0,-3,4],[0,0,0,0,0],[0,-3,0,-2,2]]),
    ("8-2", [[-1,3,0,0,2],[0,0,0,4,0],[0,0,-3,0,0],[1,0,0,0,2],[0,-3,0,-2,0]]),
    ("8-3", [[-1,4,0,0,2],[3,0,0,0,0],[0,0,-3,0,0],[0,0,0,0,1],[0,0,0,-2,2]]),
]:
    ns, ms = show(*lv)
    if 3 < ns < 30: RESULTS.append((8, lv[0], ns, ms))

# L9 very hard: 6 numbers, 2 bombs, very tight (15-17 mines, 9-11 empties)
for lv in [
    ("9-1", [[-1,2,0,0,3],[0,4,0,0,0],[0,0,-3,0,1],[2,0,0,0,0],[0,-3,0,-2,3]]),
    ("9-2", [[-1,3,0,2,0],[0,0,0,0,4],[0,0,-3,0,0],[1,0,0,-3,2],[0,0,0,-2,0]]),
]:
    ns, ms = show(*lv)
    if 1 < ns <= 8: RESULTS.append((9, lv[0], ns, ms))

# L10 hell: 7+ numbers, 2-3 bombs, extreme tight
for lv in [
    ("10-1", [[-1,2,0,3,0],[0,4,0,0,1],[0,0,-3,0,0],[2,-3,0,0,0],[0,0,0,-2,3]]),
    ("10-2", [[-1,3,0,0,2],[4,0,0,0,0],[0,0,-3,0,1],[0,0,2,-3,0],[0,0,0,-2,3]]),
]:
    ns, ms = show(*lv)
    if ns <= 3: RESULTS.append((10, lv[0], ns, ms))

print("\n" + "="*60)
print("最终推荐:")
for tier, name, ns, ms in sorted(RESULTS):
    print(f"  第{tier}关 {name}: {ns}解, {ms}步")
