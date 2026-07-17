"""
关卡搜索器：为 5 个难度档位搜寻合适的 4×4 关卡。
规则: 数字格 + 起点 + 出口 免疫埋雷，纯空格才能埋。
用已有 solver 函数验证。
"""
import sys
sys.path.insert(0, ".")
from solver import solve

def fmt_board(level):
    """可视化棋盘"""
    lines = []
    for r in range(4):
        row = []
        for c in range(4):
            v = level[r][c]
            if v == -1: row.append(" S")
            elif v == -2: row.append(" E")
            elif v == 0: row.append(" .")
            else: row.append(f"{v:2d}")
        lines.append("[" + "][".join(row) + "]")
    return "\n".join(lines)

def stats(level):
    empties = 0
    mines = 0
    nums = 0
    for rr in range(4):
        for cc in range(4):
            x = level[rr][cc]
            if x == 0:
                empties += 1
            elif x > 0:
                mines += x
                nums += 1
    sols = solve(level)
    min_steps = min(len(s)-1 for s in sols) if sols else None
    return empties, mines, nums, len(sols), min_steps

# ============================================================
# 候选关卡池 (手工设计)
# ============================================================

CANDIDATES = {
    # ---- 简单: 2-3 个数字, 低雷数, 多空格 ----
    "easy": [
        # E1: 2个数字, 总雷3, 12空格
        ([[ 0, -1,  0,  0],
          [ 0,  1,  0,  0],
          [ 0,  0,  1,  0],
          [ 0,  0, -2,  0]], "E1"),

        ([[-1,  1,  0,  0],
          [ 0,  0,  0,  0],
          [ 0,  0,  2,  0],
          [ 0, -2,  0,  0]], "E2"),

        ([[-1,  0,  2,  0],
          [ 0,  0,  0,  0],
          [ 0,  1,  0,  0],
          [-2,  0,  0,  0]], "E3"),

        ([[ 0,  0,  0, -1],
          [ 0,  0,  1,  0],
          [ 1,  0,  0,  2],
          [-2,  0,  0,  0]], "E4"),

        ([[-1,  1,  0,  0],
          [ 2,  0,  0,  0],
          [ 0,  0,  0,  0],
          [ 0, -2,  0,  1]], "E5"),  # 3数字3雷

        ([[ 0,  0, -1,  1],
          [ 0,  0,  0,  0],
          [ 2,  0,  0,  0],
          [-2,  0,  1,  0]], "E6"),  # 3数字4雷
    ],

    # ---- 普通: 3个数字, 中等雷数 ----
    "normal": [
        ([[-1,  1,  0,  0],
          [ 2,  0,  0,  0],
          [ 0,  0,  3,  0],
          [ 0, -2,  0,  0]], "N1"),  # 3数6雷

        ([[ 2, -1,  0,  0],
          [ 0,  0,  3,  0],
          [ 0,  1,  0,  0],
          [-2,  0,  0,  0]], "N2"),  # 3数6雷

        ([[ 0, -1,  0,  2],
          [ 1,  0,  0,  0],
          [ 0,  0,  3,  0],
          [ 0, -2,  0,  0]], "N3"),  # 3数6雷

        ([[-1,  2,  0,  0],
          [ 0,  0,  1,  3],
          [ 0,  0,  0,  0],
          [-2,  0,  0,  0]], "N4"),  # 3数6雷

        ([[ 0,  2, -1,  0],
          [ 0,  0,  0,  3],
          [ 1,  0,  0,  0],
          [-2,  0,  0,  0]], "N5"),

        ([[ 0, -1,  2,  0],
          [ 0,  3,  0,  0],
          [ 1,  0,  0,  0],
          [-2,  0,  0,  0]], "N6"),
    ],

    # ---- 困难: 4个数字, 高雷数 ----
    "hard": [
        ([[-1,  3,  0,  0],
          [ 2,  0,  0,  0],
          [ 0,  0,  1,  4],
          [ 0, -2,  0,  0]], "H1"),  # 4数10雷

        ([[ 3, -1,  0,  0],
          [ 0,  0,  0,  4],
          [ 2,  0,  0,  0],
          [ 1, -2,  0,  0]], "H2"),

        ([[ 0, -1,  2,  0],
          [ 3,  0,  0,  0],
          [ 0,  0,  0,  4],
          [ 1, -2,  0,  0]], "H3"),

        ([[ 0,  3, -1,  0],
          [ 2,  0,  0,  4],
          [ 0,  0,  0,  0],
          [ 1, -2,  0,  0]], "H4"),

        ([[ 0, -1,  3,  0],
          [ 2,  0,  0,  0],
          [ 0,  0,  0,  4],
          [ 1,  0, -2,  0]], "H5"),

        ([[ 0,  2, -1,  0],
          [ 3,  0,  0,  1],
          [ 0,  0,  4,  0],
          [-2,  0,  0,  0]], "H6"),
    ],

    # ---- 极难: 4个数字, 雷数接近空格数, 解数 2-5 ----
    "very_hard": [
        ([[-1,  3,  0,  0],
          [ 2,  0,  0,  0],
          [ 0,  0,  0,  4],
          [ 1, -2,  0,  0]], "V-a: 包围"),  # 已知3解

        ([[-1,  2,  1,  0],
          [ 3,  0,  0,  2],
          [ 0,  0,  0,  0],
          [ 1,  0, -2,  0]], "V-b: 5数"),  # 已知3解

        ([[-1,  4,  2,  0],
          [ 0,  0,  0,  0],
          [ 3,  0,  0,  0],
          [ 0, -2,  1,  0]], "V-c: 4密"),  # 已知6解

        ([[ 4, -1,  3,  0],
          [ 0,  0,  0,  0],
          [ 2,  0,  0,  0],
          [ 0, -2,  1,  0]], "V-d: 顶4"),

        ([[ 3,  0, -1,  4],
          [ 0,  0,  0,  0],
          [ 2,  0,  0,  0],
          [ 1,  0, -2,  0]], "V-e: 上排"),

        ([[ 0,  3, -1,  0],
          [ 4,  0,  0,  2],
          [ 0,  0,  0,  0],
          [ 1,  0, -2,  0]], "V-f"),

        ([[ 0,  2,  0, -1],
          [ 3,  0,  4,  0],
          [ 0,  0,  0,  0],
          [ 1, -2,  0,  0]], "V-g: 右S"),

        ([[ 0, -1,  3,  0],
          [ 4,  0,  0,  2],
          [ 0,  0,  0,  0],
          [ 1,  0, -2,  0]], "V-h"),
    ],
}

print("=" * 90)
print(f"{'ID':6s} {'布局':36s} {'空格':<5s} {'雷':<5s} {'数字':<5s} {'解数':<6s} {'最少步'} {'判定'}")
print("-" * 90)

results = {}
for tier in ["easy", "normal", "hard", "very_hard"]:
    print(f"\n--- {tier} ---")
    results[tier] = []
    for level, lid in CANDIDATES[tier]:
        e, m, n, nsols, mstep = stats(level)
        tag = "✓" if nsols > 0 else "✗ 无解"
        if nsols == 1: tag = "★ 唯一解"
        elif nsols <= 5: tag = f"✓ {nsols}解(少)"
        elif nsols <= 30: tag = f"✓ {nsols}解"
        else: tag = f"✓ {nsols}解(多)"
        
        print(f"  {lid:<5s} {fmt_board(level)[:36]:36s} {e:5d} {m:5d} {n:5d} {nsols:5d}  {str(mstep) if mstep else '-':>5s}  {tag}")
        if nsols > 0:
            results[tier].append((lid, level, nsols, mstep))

# 挑选每档最佳
print("\n" + "=" * 90)
print("推荐关卡 (每档最佳):")
print("-" * 90)

selected = {}
for tier in ["easy", "normal", "hard", "very_hard"]:
    tier_results = results[tier]
    if not tier_results:
        continue
    
    if tier == "easy":
        # 简单: 选解数最多的 (路径自由度高)
        best = max(tier_results, key=lambda x: x[2])
    elif tier == "normal":
        # 普通: 选解数适中 (10-50)
        mid = [x for x in tier_results if 5 < x[2] < 50]
        best = sorted(mid, key=lambda x: abs(x[2]-20))[0] if mid else tier_results[0]
    elif tier == "hard":
        # 困难: 选解数较少 (2-15)
        tight = [x for x in tier_results if 1 < x[2] < 20]
        best = sorted(tight, key=lambda x: x[2])[0] if tight else tier_results[0]
    else:
        # 极难: 选解数 2-4 的
        tight = [x for x in tier_results if 1 < x[2] <= 5]
        best = sorted(tight, key=lambda x: x[2])[0] if tight else min(tier_results, key=lambda x: x[2])
    
    selected[tier] = best
    lid, level, nsols, mstep = best
    print(f"\n{tier}: {lid}")
    print(fmt_board(level))
    print(f"解数: {nsols}, 最少步: {mstep}")

# 地狱关卡 (已有)
print(f"\n地狱 (hell): B (现有唯一解)")
print(fmt_board([[ 0,  0, -1,  3],
                 [ 0,  4,  0,  0],
                 [ 2,  0,  0,  0],
                 [-2,  0,  1,  0]]))
print("解数: 1, 最少步: 15")

print("\n" + "=" * 90)
