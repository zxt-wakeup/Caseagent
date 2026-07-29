from collections import defaultdict
from decimal import Decimal, ROUND_HALF_UP
import os
import re

from odps import options

options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False

try:
    from ortools.sat.python import cp_model
except ImportError as exc:
    raise RuntimeError("当前 DataWorks Python 环境未安装 ortools，请先在资源组安装 ortools 后再运行。") from exc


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

SOLVER_TIME_LIMIT_SECONDS = 60
SOLVER_NUM_WORKERS = 8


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


def overwrite_partition(table_name, records, partition):
    table = o.get_table(table_name)
    table.delete_partition(partition, if_exists=True)
    if records:
        o.write_table(table, records, partition=partition, create_partition=True)


def target_code(target):
    return norm_key(target["position_code"])


def choose_overflow_target(item, targets):
    compatible = [t for t in sorted(targets, key=lambda x: (x["priority"], target_code(x)), reverse=True) if can_assign(item, t)]
    if not compatible:
        return None, None
    target = compatible[0]
    max_priority = max(t["priority"] for t in targets)
    if target["priority"] == max_priority:
        return target, "fallback_overflow"
    return target, "fallback_incompatible_use_lowest_compatible"


def solve_day_assignments(day_key, day_positions, day_items):
    targets = [p for p in day_positions.values() if p["people_num"] > 0]
    if not targets or not day_items:
        return {}, 0

    targets = sorted(targets, key=lambda x: (x["priority"], target_code(x)))
    fallback = sorted(targets, key=lambda x: (x["priority"], target_code(x)), reverse=True)[0]
    fallback_code = target_code(fallback)
    normal_targets = [t for t in targets if target_code(t) != fallback_code]

    if not normal_targets:
        direct_assignments = {}
        unassigned_count = 0
        for item in day_items:
            target, reason = choose_overflow_target(item, targets)
            if not target:
                unassigned_count += 1
                continue
            direct_assignments[item["item_key"]] = (target, "Y", reason)
        return direct_assignments, unassigned_count

    model = cp_model.CpModel()
    fill_vars = {}
    overflow_vars = {}
    load_terms_by_target = defaultdict(list)
    unassigned_count = 0

    for item in day_items:
        item_key = item["item_key"]
        assign_terms = []

        for target in normal_targets:
            cap = max(0, target["gap_seconds"])
            if cap <= 0 or not can_assign(item, target):
                continue
            var = model.NewBoolVar("fill_%s_%s" % (abs(hash(item_key)), target_code(target)))
            fill_vars[(item_key, target_code(target))] = (var, target)
            load_terms_by_target[target_code(target)].append(item["total_seconds"] * var)
            assign_terms.append(var)

        overflow_target, overflow_reason = choose_overflow_target(item, targets)
        if overflow_target:
            var = model.NewBoolVar("overflow_%s" % abs(hash(item_key)))
            overflow_vars[item_key] = (var, overflow_target, overflow_reason)
            assign_terms.append(var)

        if assign_terms:
            model.Add(sum(assign_terms) == 1)
        else:
            unassigned_count += 1

    load_vars = {}
    for target in normal_targets:
        code = target_code(target)
        cap = max(0, target["gap_seconds"])
        load_var = model.NewIntVar(0, cap, "load_%s" % code)
        model.Add(load_var == sum(load_terms_by_target.get(code, [])))
        load_vars[code] = load_var

    solver = cp_model.CpSolver()
    solver.parameters.max_time_in_seconds = SOLVER_TIME_LIMIT_SECONDS
    solver.parameters.num_search_workers = SOLVER_NUM_WORKERS

    for target in normal_targets:
        code = target_code(target)
        model.Maximize(load_vars[code])
        status = solver.Solve(model)
        if status not in (cp_model.OPTIMAL, cp_model.FEASIBLE):
            print("solver infeasible day_key =", day_key, "status =", status)
            return {}, len(day_items)
        best_load = solver.Value(load_vars[code])
        model.Add(load_vars[code] == best_load)

    tie_break_terms = []
    for (item_key, _), (var, _) in fill_vars.items():
        item = next_item_by_key[item_key]
        tie_break_terms.append(item["source_priority"] * item["total_seconds"] * var)

    model.Maximize(sum(tie_break_terms) if tie_break_terms else 0)
    status = solver.Solve(model)
    if status not in (cp_model.OPTIMAL, cp_model.FEASIBLE):
        print("solver final infeasible day_key =", day_key, "status =", status)
        return {}, len(day_items)

    result = {}
    for item_key, (var, target, reason) in overflow_vars.items():
        if solver.BooleanValue(var):
            result[item_key] = (target, "Y", reason)

    for (item_key, _), (var, target) in fill_vars.items():
        if solver.BooleanValue(var):
            result[item_key] = (target, "N", "fill_gap")

    return result, unassigned_count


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
        "position_code": norm_key(r["position_code"]),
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
            "source_position_code": norm_key(day_position["position_code"]),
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
next_item_by_key = {}
for item in items.values():
    if item["total_seconds"] > 0:
        day_key = (norm_key(item["store_code"]), item["forecast_date"])
        items_by_day[day_key].append(item)
        next_item_by_key[item["item_key"]] = item

assignments = {}
unassigned_item_count = 0

for day_key, day_positions in positions_by_day.items():
    day_items = items_by_day.get(day_key, [])
    day_assignments, day_unassigned = solve_day_assignments(day_key, day_positions, day_items)
    assignments.update(day_assignments)
    unassigned_item_count += day_unassigned

print("assigned_item_count =", len(assignments))
print("unassigned_item_count =", unassigned_item_count)

detail_records = []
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

PARTITION_TYPE = "ortools"

partition = "ds=%s,type=%s" % (DS, PARTITION_TYPE)
overwrite_partition(DETAIL_TABLE, detail_records, partition)
overwrite_partition(HOUR_OUT_TABLE, hour_records, partition)

print("done")
print("ds =", DS)
print("detail_records =", len(detail_records))
print("hour_records =", len(hour_records))
