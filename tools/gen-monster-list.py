#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""生成 Zigrika 野怪召唤 ID 表 + 野怪名称索引（4.0 LEC CSV 版）

用法:
    python tools/gen-monster-list.py [LEC_csv 路径]
默认 LEC 路径: D:\\Downloads\\LEC_4.0.csv

怪物口径(两个来源取并集, 避免以下两类遗漏):
  1) LEC 里 EntityType == "Monster"      —— 覆盖全部 4.0 新怪物蓝图
  2) BlueprintType ∈ BlueprintConfig 中 EntityLogic=="Monster" 的蓝图
     —— 保留 CombatAnimal / CollectAnimal 等旧口径怪物
去重键: MapId + EntityId
"""
import json, csv, re, sys, os, shutil, time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LEC = sys.argv[1] if len(sys.argv) > 1 else r"D:\Downloads\LEC_4.0.csv"
BPCFG = os.path.join(ROOT, "assets", "BinData", "BlueprintConfig.json")
OUT_ID = os.path.join(ROOT, "野怪召唤ID表.txt")
OUT_IDX = os.path.join(ROOT, "野怪名称索引.txt")

# 1) 怪物蓝图集合(按 EntityLogic)
bp = json.load(open(BPCFG, encoding="utf-8"))
mon = {b.get("BlueprintType") for b in bp if b.get("EntityLogic") == "Monster"}
print(f"[i] BlueprintConfig 条目 {len(bp)}, EntityLogic=Monster 蓝图 {len(mon)}")

# 2) 扫 LEC, 取并集
rows = []
with open(LEC, encoding="utf-8", newline="") as f:
    for d in csv.DictReader(f):
        if d["EntityType"] == "Monster" or d["BlueprintType"] in mon:
            rows.append(d)

seen = set()
uniq = []
for d in rows:
    k = (d["MapId"], d["EntityId"])
    if k in seen:
        continue
    seen.add(k)
    uniq.append(d)
uniq.sort(key=lambda d: (int(d["MapId"]), int(d["EntityId"])))
maps = sorted({int(d["MapId"]) for d in uniq})
print(f"[i] 命中 {len(rows)} 行, 去重后 {len(uniq)} 条, 覆盖 {len(maps)} 张地图")

# 3) 备份旧产物
bakdir = os.path.join(ROOT, "_backup", "monster-list-" + time.strftime("%Y%m%d-%H%M%S"))
os.makedirs(bakdir, exist_ok=True)
for p in (OUT_ID, OUT_IDX):
    if os.path.exists(p):
        shutil.copy2(p, os.path.join(bakdir, os.path.basename(p)))
print(f"[i] 旧文件已备份到 {bakdir}")

# 4) 召唤 ID 表
out = [
    "# Zigrika 野怪召唤 ID 表",
    "# 由 tools/gen-monster-list.py 生成,数据来源: LEC 4.0 CSV(LevelEntityConfig 导出) + BlueprintConfig.json",
    "#",
    "# 用法(在游戏内聊天框直接发送):",
    "#   spawn <EntityId>                在当前地图生成",
    "#   spawn_map <EntityId> <MapId>    强制按指定地图的配置行生成(当前地图找不到时用这个)",
    "#   可选参数: spawn <EntityId> true           -> 冻结实体(不主动攻击)",
    "#             spawn <EntityId> false true     -> 开启韧性破坏(tune break)",
    "#   多个命令可用 ; 分隔,例如: spawn 12345; spawn 67890",
    "#",
    f"# 共 {len(uniq)} 条 (MapId+EntityId 去重) / 覆盖 {len(maps)} 张地图",
    "#",
    "MapId\tEntityId\tBlueprintType\tName",
]
for d in uniq:
    out.append(f'{d["MapId"]}\t{d["EntityId"]}\t{d["BlueprintType"]}\t{d["Name"]}')
open(OUT_ID, "w", encoding="utf-8", newline="\n").write("\n".join(out) + "\n")

# 5) 名称索引
byname = {}
for d in uniq:
    base = re.sub(r"\d+$", "", d["Name"])
    if not base.strip():
        base = "(无名)"
    byname.setdefault(base, []).append(d)
idx = [
    "# Zigrika 野怪名称索引 —— 用中文名反查 EntityId",
    "# 用法: 在游戏内聊天框发送   spawn <EntityId>",
    "# 说明: 名称里的尾部数字是同一怪物在地图上的多个摆放点,已合并;EntityId 取最小值",
    "#",
    f"# 共 {len(byname)} 个名称",
    "#",
    "名称\tEntityId\tMapId\tBlueprintType\t该名称总数",
]
for k in sorted(byname):
    items = byname[k]
    best = min(items, key=lambda d: int(d["EntityId"]))
    idx.append(f'{k}\t{best["EntityId"]}\t{best["MapId"]}\t{best["BlueprintType"]}\t{len(items)}')
open(OUT_IDX, "w", encoding="utf-8", newline="\n").write("\n".join(idx) + "\n")

print(f"[+] 已写出 {OUT_ID} ({len(uniq)} 条)")
print(f"[+] 已写出 {OUT_IDX} ({len(byname)} 个名称)")
