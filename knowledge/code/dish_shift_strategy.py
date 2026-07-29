from collections import defaultdict
from decimal import Decimal, ROUND_HALF_UP
import os
import re

from odps import options

options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False


try:
    today = args["today"]
except NameError:
    today = os.environ.get("today", "20260608")
except KeyError:
    today = os.environ.get("today", "20260608")

DS = str(today).replace("-", "")

GAP_TABLE = "argo_2.ads_argo_position_gap_time_df"
SOURCE_HOUR_TABLE = "argo_2.ads_argo_prepare_dish_hour_df"

DETAIL_TABLE = "argo_2.ads_argo_position_shift_dish_detail_df"
HOUR_OUT_TABLE = "argo_2.ads_argo_position_shift_dish_hour_df"

MAX_DP_STATES = 200000


def get_odps_entry():
    if "o" in globals():
        return globals()["o"]
    from odps import ODPS
    return ODPS(
        os.environ["ODPS_ACCESS_ID"],
        os.environ["ODPS_ACCESS_KEY"],
        os.environ["ODPS_PROJECT"],
        endpoint=os.environ["ODPS_ENDPOINT"],
    )


o = get_odps_entry()


def execute(sql):
    return o.execute_sql(sql)


def read_rows(sql):
    print(sql)
    inst = execute(sql)
    with inst.open_reader(tunnel=True, limit=False) as reader:
        cols = reader._schema.names
        return [{c: r[c] for c in cols} for r in reader]


def norm_key(value):
    if value is None:
        return ""
    return str(value).strip()


def norm_date(value):
    if value is None:
        return None
    digits = re.sub(r"\D", "", str(value))
    if len(digits) >= 8:
        return digits[:8]
    return str(value).strip().replace("-", "")[:8]


def to_int_seconds(value):
    if value is None:
        return 0
    return int(Decimal(str(value)).quantize(Decimal("1"), rounding=ROUND_HALF_UP))


def to_float(value):
    if value is None:
        return 0.0
    return float(value)


def is_window_role(position_name):
    return "上菜窗口" in str(position_name or "")


def can_window_prepare(value):
    if value is None:
        return False
    return str(value).strip().lower() in {"1", "y", "yes", "true", "t", "是", "可备", "可以"}


def can_assign(item, target):
    if is_window_role(target["position_name"]):
        return item["window_can_prepare"]
    return True


def choose_subset_under_gap(candidates, gap_seconds):
    """0/1 subset-sum: choose max total <= gap_seconds."""
    if gap_seconds <= 0 or not candidates:
        return []

    dp = {0: None}  # total -> (previous_total, item_key)
    item_by_key = {item["item_key"]: item for item in candidates}

    for item in candidates:
        w = item["total_seconds"]
        if w <= 0:
            continue
        snapshot = list(dp.keys())
        for current_total in snapshot:
            next_total = current_total + w
            if next_total <= gap_seconds and next_total not in dp:
                dp[next_total] = (current_total, item["item_key"])

        if len(dp) > MAX_DP_STATES:
            keep = sorted(dp.keys(), reverse=True)[:MAX_DP_STATES]
            dp = {k: dp[k] for k in keep}
            dp[0] = None

    best_total = max(dp.keys())
    chosen_keys = []
    while best_total and dp[best_total] is not None:
        prev_total, item_key = dp[best_total]
        chosen_keys.append(item_key)
        best_total = prev_total
    return [item_by_key[k] for k in chosen_keys]


def overwrite_partition(table_name, records, partition):
    table = o.get_table(table_name)
    table.delete_partition(partition, if_exists=True)
    if records:
        o.write_table(table, records, partition=partition, create_partition=True)


gap_sql = """
SELECT
    store_code, store_name, forecast_date, data_type, all_people_num, priority,
    position_code, position_name, position_people_num,
    position_total_standard_seconds, position_original_gap_seconds
FROM {gap_table}
WHERE ds = '{today}'
""".format(gap_table=GAP_TABLE, today=DS)

gap_rows = read_rows(gap_sql)

print("gap_rows =", len(gap_rows))

hour_sql = """
SELECT
    store_code, store_name, forecast_date, data_type, hh, dish_unicode, dish_name,
    standard_name, category_name, group_role_code, group_role_name,
    window_can_prepare, hour_sale_cnt, prepare_standard_seconds, sum_time
FROM {source_hour_table}
WHERE ds = '{today}'
  AND group_role_code IS NOT NULL
  AND dish_unicode IS NOT NULL
""".format(source_hour_table=SOURCE_HOUR_TABLE, today=DS)

hour_rows = read_rows(hour_sql)

print("hour_rows =", len(hour_rows))

positions_by_day = defaultdict(dict)
positions_by_day_name = defaultdict(dict)
for r in gap_rows:
    key = (norm_key(r["store_code"]), norm_date(r["forecast_date"]))
    code = norm_key(r["position_code"])
    name = norm_key(r["position_name"])
    position = {
        "store_code": r["store_code"],
        "store_name": r["store_name"],
        "forecast_date": norm_date(r["forecast_date"]),
        "data_type": r["data_type"],
        "position_code": r["position_code"],
        "position_name": r["position_name"],
        "priority": int(to_float(r["priority"])),
        "people_num": to_float(r["position_people_num"]),
        "gap_seconds": to_int_seconds(r["position_original_gap_seconds"]),
    }
    positions_by_day[key][code] = position
    positions_by_day_name[key][name] = position

staffed_position_count = 0
unstaffed_position_count = 0
for day_positions in positions_by_day.values():
    for pos in day_positions.values():
        if pos["people_num"] > 0:
            staffed_position_count += 1
        else:
            unstaffed_position_count += 1

print("position_day_count =", len(positions_by_day))
print("staffed_position_count =", staffed_position_count)
print("unstaffed_position_count =", unstaffed_position_count)

items = {}
hours_by_item = defaultdict(list)
target_original_hours = []
unmatched_hour_rows = 0
match_by_code_rows = 0
match_by_name_rows = 0
unmatched_examples = []

for r in hour_rows:
    store_date = (norm_key(r["store_code"]), norm_date(r["forecast_date"]))
    role_code = norm_key(r["group_role_code"])
    role_name = norm_key(r["group_role_name"])
    day_position = positions_by_day.get(store_date, {}).get(role_code)
    if day_position:
        match_by_code_rows += 1
    else:
        day_position = positions_by_day_name.get(store_date, {}).get(role_name)
        if day_position:
            match_by_name_rows += 1
    if not day_position:
        unmatched_hour_rows += 1
        if len(unmatched_examples) < 5:
            unmatched_examples.append((
                r["store_code"],
                norm_date(r["forecast_date"]),
                r["group_role_code"],
                r["group_role_name"],
            ))
        continue

    if day_position["people_num"] > 0:
        target_original_hours.append((r, day_position))
        continue

    item_key = (
        norm_key(r["store_code"]),
        norm_date(r["forecast_date"]),
        norm_key(day_position["position_code"]),
        norm_key(r["dish_unicode"]),
    )
    hours_by_item[item_key].append(r)
    if item_key not in items:
        items[item_key] = {
            "item_key": item_key,
            "store_code": r["store_code"],
            "store_name": r["store_name"],
            "forecast_date": norm_date(r["forecast_date"]),
            "data_type": r["data_type"],
            "source_position_code": day_position["position_code"],
            "source_position_name": day_position["position_name"],
            "source_priority": int(day_position.get("priority", 999999)),
            "dish_unicode": r["dish_unicode"],
            "dish_name": r["dish_name"],
            "window_can_prepare": False,
            "total_qty": 0.0,
            "total_seconds": 0,
        }
    items[item_key]["window_can_prepare"] = (
        items[item_key]["window_can_prepare"] or can_window_prepare(r["window_can_prepare"])
    )
    items[item_key]["total_qty"] += to_float(r["hour_sale_cnt"])
    items[item_key]["total_seconds"] += to_int_seconds(r["sum_time"])

print("target_original_hours =", len(target_original_hours))
print("unmatched_hour_rows =", unmatched_hour_rows)
print("match_by_code_rows =", match_by_code_rows)
print("match_by_name_rows =", match_by_name_rows)
print("unmatched_examples =", unmatched_examples)
print("transfer_candidate_item_count =", len(items))

items_by_day = defaultdict(list)
for item in items.values():
    if item["total_seconds"] > 0:
        items_by_day[(norm_key(item["store_code"]), item["forecast_date"])].append(item)

assignments = {}
detail_records = []

for day_key, day_positions in positions_by_day.items():
    targets = [p for p in day_positions.values() if p["people_num"] > 0]
    if not targets:
        continue

    targets = sorted(targets, key=lambda x: (x["priority"], x["position_code"]))
    fallback = sorted(targets, key=lambda x: (x["priority"], x["position_code"]), reverse=True)[0]
    normal_targets = [t for t in targets if t["position_code"] != fallback["position_code"]]
    remaining = {item["item_key"]: item for item in items_by_day.get(day_key, [])}

    source_order = sorted(
        {item["source_position_code"] for item in remaining.values()},
        key=lambda c: min(
            item["source_priority"]
            for item in remaining.values()
            if item["source_position_code"] == c
        ),
        reverse=True,
    )

    for target in normal_targets:
        rest_gap = max(0, target["gap_seconds"])
        if rest_gap <= 0:
            continue
        for source_code in source_order:
            candidates = [
                item for item in remaining.values()
                if item["source_position_code"] == source_code and can_assign(item, target)
            ]
            chosen = choose_subset_under_gap(candidates, rest_gap)
            for item in chosen:
                assignments[item["item_key"]] = (target, "N", "fill_gap")
                remaining.pop(item["item_key"], None)
                rest_gap -= item["total_seconds"]
            if rest_gap <= 0:
                break

    for item in list(remaining.values()):
        if can_assign(item, fallback):
            target = fallback
            reason = "fallback_overflow"
            is_fallback = "Y"
        else:
            compatible = [t for t in sorted(targets, key=lambda x: x["priority"], reverse=True) if can_assign(item, t)]
            if not compatible:
                continue
            target = compatible[0]
            reason = "fallback_incompatible_use_lowest_compatible"
            is_fallback = "N"
        assignments[item["item_key"]] = (target, is_fallback, reason)
        remaining.pop(item["item_key"], None)

for item_key, (target, is_fallback, reason) in assignments.items():
    item = items[item_key]
    detail_records.append((
        item["store_code"], item["store_name"], item["forecast_date"], item["data_type"],
        item["source_position_code"], item["source_position_name"], item["source_priority"],
        target["position_code"], target["position_name"], target["priority"],
        item["dish_unicode"], item["dish_name"],
        "Y" if item["window_can_prepare"] else "N",
        item["total_qty"], item["total_seconds"], target["gap_seconds"],
        is_fallback, reason,
    ))

hour_records = []
for r, target_position in target_original_hours:
    hour_records.append((
        r["store_code"], r["store_name"], norm_date(r["forecast_date"]), r["data_type"],
        int(r["hh"]), r["dish_unicode"], r["dish_name"], r["standard_name"], r["category_name"],
        r["group_role_code"], r["group_role_name"],
        target_position["position_code"], target_position["position_name"],
        r["window_can_prepare"], to_float(r["hour_sale_cnt"]),
        r["prepare_standard_seconds"], r["sum_time"], "ORIGINAL",
    ))

for item_key, (target, _, _) in assignments.items():
    for r in hours_by_item[item_key]:
        hour_records.append((
            r["store_code"], r["store_name"], norm_date(r["forecast_date"]), r["data_type"],
            int(r["hh"]), r["dish_unicode"], r["dish_name"], r["standard_name"], r["category_name"],
            r["group_role_code"], r["group_role_name"],
            target["position_code"], target["position_name"],
            r["window_can_prepare"], to_float(r["hour_sale_cnt"]),
            r["prepare_standard_seconds"], r["sum_time"], "TRANSFER",
        ))

PARTITION_TYPE = "DP"

partition = "ds=%s,type=%s" % (DS, PARTITION_TYPE)
overwrite_partition(DETAIL_TABLE, detail_records, partition)
overwrite_partition(HOUR_OUT_TABLE, hour_records, partition)

print("done")
print("ds =", DS)
print("detail_records =", len(detail_records))
print("hour_records =", len(hour_records))
