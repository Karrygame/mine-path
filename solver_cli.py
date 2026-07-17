"""
命令行求解器 v4
用法:
  python solver_cli.py val1,val2,...                    → 解数+最优步数
  python solver_cli.py val1,val2,... --path              → 追加最优路径
  python solver_cli.py val1,val2,... --path --depth 60   → 指定深度
"""
import sys
sys.path.insert(0, ".")
from solver import solve

def parse_grid(s: str):
    vals = [int(x.strip()) for x in s.split(",")]
    sz = len(vals)
    if sz == 16:       rows = cols = 4
    elif sz == 25:     rows = cols = 5
    else: raise ValueError(f"需要 16 或 25 个值, 收到 {sz}")
    grid = [[vals[r*cols+c] for c in range(cols)] for r in range(rows)]
    return grid, rows, cols

if __name__ == "__main__":
    args = sys.argv[1:]
    want_path = "--path" in args
    max_depth = 60

    for i, a in enumerate(args):
        if a == "--depth" and i + 1 < len(args):
            max_depth = int(args[i + 1])
            break

    data = next(a for a in args if not a.startswith("--"))
    grid, rows, cols = parse_grid(data)
    sols = solve(grid, rows, cols, max_depth)

    min_steps = min(len(s) - 1 for s in sols) if sols else 0
    print(f"solutions={len(sols)} min_steps={min_steps}")

    if want_path and sols:
        best = min(sols, key=len)
        coords = ["%d,%d" % (c, r) for r, c, v, m in best]
        print(f"path={'|'.join(coords)}")
