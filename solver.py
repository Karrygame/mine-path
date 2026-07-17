"""
穷举求解器 v7 —— 阻止 A→B→A 弹跳, 允许长路径回访
"""
import sys

DIRS = [(0, -1), (0, 1), (-1, 0), (1, 0)]

def solve(level, rows=4, cols=4, max_depth=50):
    start = exit_pos = None
    target = 0
    for r in range(rows):
        for c in range(cols):
            v = level[r][c]
            if v == -1: start = (r, c)
            elif v == -2: exit_pos = (r, c)
            elif v > 0: target += 1

    solutions = []
    seen: dict[tuple, int] = {}

    stack = [(start[0], start[1], -1, -1, 0, 0,
              frozenset(), frozenset(), frozenset(),
              [(start[0], start[1], -1, 0)])]

    while stack:
        r, c, pr, pc, mines, nums_done, consumed, buried, bombs_used, path = stack.pop()
        plen = len(path)

        if plen > max_depth:
            continue
        if mines == 0 and nums_done >= target and (r, c) == exit_pos:
            solutions.append(path)
            continue

        skey = (r, c, mines, consumed, buried, bombs_used, nums_done)
        if skey in seen and seen[skey] <= plen:
            continue
        seen[skey] = plen

        for dr, dc in DIRS:
            nr, nc = r + dr, c + dc
            if not (0 <= nr < rows and 0 <= nc < cols):
                continue
            if (nr, nc) in buried:
                continue
            if nr == pr and nc == pc:
                continue  # 阻止 A→B→A 立即回头

            val = level[nr][nc]
            new_mines = mines
            new_nums = nums_done
            new_consumed = set(consumed)
            new_buried = set(buried)
            new_bombs = set(bombs_used)

            if val == -2:
                new_path = path + [(nr, nc, val, mines)]
                stack.append((nr, nc, r, c, new_mines, new_nums,
                             frozenset(new_consumed), frozenset(new_buried),
                             frozenset(new_bombs), new_path))
                continue

            if val > 0:
                if (nr, nc) not in new_consumed:
                    new_mines += val
                    new_nums += 1
                    new_consumed.add((nr, nc))

            elif val == -3:
                if (nr, nc) not in new_bombs:
                    new_bombs.add((nr, nc))
                    for dc_ in range(-cols + 1, cols):
                        ac = nc + dc_
                        if 0 <= ac < cols and (nr, ac) in new_buried:
                            new_buried.discard((nr, ac))
                    for dr_ in range(-rows + 1, rows):
                        ar = nr + dr_
                        if 0 <= ar < rows and (ar, nc) in new_buried:
                            new_buried.discard((ar, nc))

            elif val == 0:
                if new_mines > 0:
                    new_mines -= 1
                    new_buried.add((nr, nc))

            new_path = path + [(nr, nc, val, new_mines)]
            stack.append((nr, nc, r, c, new_mines, new_nums,
                         frozenset(new_consumed), frozenset(new_buried),
                         frozenset(new_bombs), new_path))

    return solutions
