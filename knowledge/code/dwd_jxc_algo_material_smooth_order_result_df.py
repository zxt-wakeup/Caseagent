from __future__ import annotations

import argparse
import datetime as dt
import json
import math
import os
from dataclasses import dataclass
from typing import Any, Iterable
from odps import ODPS


HIGH = 1
LOW = 2
EPSILON = 1e-9
TYPE_LABEL = {
    HIGH: "高峰",
    LOW: "低峰",
}
METADATA_FIELDS = ("pos_store_id", "material_code", "store_name", "material_name")
ORDER_DATA_FIELD = "order_data"
__all__ = ("main", "insert_result")
ODPS_RESULT_COLUMN_ALIASES = {
    "is_smooth_order": "是否做过平滑订货",
    "smooth_num": "平滑数量",
    "smooth_quantity": "平滑数量",
    "judge_reason": "判断原因",
    "reason": "判断原因",
    "judge_dependency_data": "判断依赖数据",
    "dependency_data": "判断依赖数据",
}


@dataclass(frozen=True)
class OrderRecord:
    order_date: str
    order_num: float
    date_attribute: int


@dataclass(frozen=True)
class Batch:
    index: int
    type_index: int
    date_attribute: int
    label: str
    name: str
    start_date: str
    end_date: str
    dates: tuple[str, ...]
    order_nums: tuple[float, ...]
    days: int
    total: float
    avg: float


@dataclass(frozen=True)
class DayDeviation:
    order_date: str
    order_num: float
    delta: float


@dataclass(frozen=True)
class MatchPair:
    low_date: str
    high_date: str
    quantity: float


@dataclass(frozen=True)
class WindowDeviation:
    start_date: str
    end_date: str
    order_nums: tuple[float, ...]
    delta_total: float


@dataclass(frozen=True)
class EvidenceDecision:
    is_smoothing: bool
    rule: str
    counter_evidence: tuple[str, ...]


@dataclass(frozen=True)
class CandidateEvaluation:
    low_batch: Batch
    high_batch: Batch
    previous_low_batches: tuple[Batch, ...]
    previous_high_batches: tuple[Batch, ...]
    previous_low_avg: float | None
    previous_high_avg: float | None
    low_delta_per_day: float | None
    high_delta_per_day: float | None
    low_increment_total: float
    high_decrement_total: float
    low_is_significant_up: bool
    high_is_significant_down: bool
    low_daily_excesses: tuple[DayDeviation, ...]
    high_daily_shortages: tuple[DayDeviation, ...]
    low_daily_excess_total: float
    high_daily_shortage_total: float
    low_cumulative_excesses: tuple[DayDeviation, ...]
    high_cumulative_shortages: tuple[DayDeviation, ...]
    low_cumulative_excess_total: float
    high_cumulative_shortage_total: float
    matched_pairs: tuple[MatchPair, ...]
    matched_quantity: float
    previous_low_median: float | None
    previous_high_median: float | None
    previous_low_q75: float | None
    previous_high_q25: float | None
    low_quantile_excesses: tuple[DayDeviation, ...]
    high_quantile_shortages: tuple[DayDeviation, ...]
    low_quantile_excess_total: float
    high_quantile_shortage_total: float
    low_window_excesses: tuple[WindowDeviation, ...]
    high_window_shortages: tuple[WindowDeviation, ...]
    low_window_excess_total: float
    high_window_shortage_total: float
    previous_low_forecast: float | None
    previous_high_forecast: float | None
    low_forecast_increment_total: float
    high_forecast_decrement_total: float
    batch_level_is_smoothing: bool
    day_level_is_smoothing: bool
    cumulative_level_is_smoothing: bool
    matching_level_is_smoothing: bool
    quantile_level_is_smoothing: bool
    window_level_is_smoothing: bool
    forecast_level_is_smoothing: bool
    evidence_decision: str
    counter_evidence: tuple[str, ...]
    data_sufficient: bool
    is_smoothing: bool
    smooth_quantity: float


def _analyze_smoothing_order(
    records: Iterable[dict[str, Any]],
    *,
    lookback: int = 3,
    significant_ratio: float = 0.1,
    min_abs_delta: float = 0.0,
) -> dict[str, Any]:
    """Analyze whether order records show low-peak smoothing behavior.

    The returned dict follows the required Chinese JSON schema:
    是否做过平滑订货, 平滑数量, 判断原因, 判断依赖数据.
    """

    if lookback < 1:
        raise ValueError("lookback must be >= 1")
    if significant_ratio < 0:
        raise ValueError("significant_ratio must be >= 0")
    if min_abs_delta < 0:
        raise ValueError("min_abs_delta must be >= 0")

    normalized = _normalize_records(records)
    if not normalized:
        return {
            "是否做过平滑订货": "否",
            "平滑数量": -1,
            "判断原因": "输入数据为空，无法划分低峰/高峰批次，也无法判断低峰上升、紧邻高峰下降及时间序列关联性。",
            "判断依赖数据": "无有效订货记录。",
        }

    batches = _build_batches(normalized)
    evaluations = _evaluate_candidates(
        batches,
        lookback=lookback,
        significant_ratio=significant_ratio,
        min_abs_delta=min_abs_delta,
    )

    smoothing_evaluations = [item for item in evaluations if item.is_smoothing]
    if smoothing_evaluations:
        selected = max(smoothing_evaluations, key=lambda item: item.smooth_quantity)
        smooth_quantity = _clean_number(selected.smooth_quantity)
        return {
            "是否做过平滑订货": "是",
            "平滑数量": smooth_quantity,
            "判断原因": _build_positive_reason(
                batches,
                selected,
                lookback=lookback,
                significant_ratio=significant_ratio,
                min_abs_delta=min_abs_delta,
            ),
            "判断依赖数据": _build_dependency_text(
                batches,
                selected,
                lookback=lookback,
                significant_ratio=significant_ratio,
                min_abs_delta=min_abs_delta,
            ),
        }

    representative = _choose_representative_negative(evaluations)
    return {
        "是否做过平滑订货": "否",
        "平滑数量": -1,
        "判断原因": _build_negative_reason(
            batches,
            evaluations,
            representative,
            lookback=lookback,
            significant_ratio=significant_ratio,
            min_abs_delta=min_abs_delta,
        ),
        "判断依赖数据": _build_dependency_text(
            batches,
            representative,
            lookback=lookback,
            significant_ratio=significant_ratio,
            min_abs_delta=min_abs_delta,
        ),
    }


def _analyze_order_row(
    row: dict[str, Any],
    *,
    lookback: int = 3,
    significant_ratio: float = 0.1,
    min_abs_delta: float = 0.0,
) -> dict[str, Any]:
    """Analyze one ODPS result row whose order_data field contains order records."""

    if not isinstance(row, dict):
        raise ValueError("ODPS row must be an object")
    if ORDER_DATA_FIELD not in row:
        raise ValueError(f"ODPS row missing field: {ORDER_DATA_FIELD}")

    order_records = _parse_order_data(row[ORDER_DATA_FIELD])
    result = _analyze_smoothing_order(
        order_records,
        lookback=lookback,
        significant_ratio=significant_ratio,
        min_abs_delta=min_abs_delta,
    )

    output = {field: row.get(field) for field in METADATA_FIELDS}
    output.update(result)
    return output


def _analyze_order_rows(
    rows: Iterable[dict[str, Any]],
    *,
    lookback: int = 3,
    significant_ratio: float = 0.1,
    min_abs_delta: float = 0.0,
) -> list[dict[str, Any]]:
    """Analyze multiple ODPS result rows."""

    return [
        _analyze_order_row(
            row,
            lookback=lookback,
            significant_ratio=significant_ratio,
            min_abs_delta=min_abs_delta,
        )
        for row in rows
    ]


def _build_order_sql(today: str | int, today90: str | int) -> str:
    """Build the ODPS SQL that returns store-material order_data rows."""

    today_text = _validate_yyyymmdd(today, "today")
    today90_text = _validate_yyyymmdd(today90, "today90")
    return """
        with real_order AS (
            SELECT
                c.pos_store_id
                ,max(c.store_name) store_name
            ,b.material_code
            ,max(b.material_name) material_name
            ,max(b.unit_no) unit_no
            ,MAX(unit_name) AS unit_name
            ,order_date
            ,min(delivery_date) delivery_date
            ,sum(order_num) order_num
            FROM (
                SELECT
                    order_code,customer_code,to_char(create_time,'yyyymmdd') AS order_date,
                    REPLACE(SUBSTR(delivery_date,1,10),'-','') delivery_date
                FROM udi.ods_supc_gyl_t_hi_order_hh_df
                WHERE ds = '{today}'
                    AND hh = '23'
                    AND order_status IN ('finish','process')
                    AND TO_CHAR(create_time,'yyyymmdd') >= '{today90}'
                    and order_status <> 'cancel'
                ) a
            INNER JOIN (
                SELECT
                    order_code,sap_product_code AS material_code,product_name material_name,unit_no,unit_name,
                    nvl(real_ship_num,order_num) order_num
                FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df
                WHERE ds = '{today}'
                    AND hh = '23'
                    AND item_status IN ('ready','delivery','init','receipt')
                    AND nvl(real_ship_num,order_num) > 0
                    and item_status <> 'cancel'
            ) b
            ON a.order_code = b.order_code
            JOIN argo_2.ads_algo_gyl_base_organization_day_df c
            ON c.customer_code = a.customer_code
            and c.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
            where to_date(order_date,'yyyymmdd') <= to_date(delivery_date,'yyyymmdd')
            GROUP BY
                c.pos_store_id
            ,b.material_code
            ,order_date
        ),
        gdf as (
            select TO_CHAR(use_date,'yyyymmdd') as rq,date_attribute
            from argo_2.ads_alg_ieos_marketing_calendar_df
            where ds = max_pt('argo_2.ads_alg_ieos_marketing_calendar_df')
        ),
        unit as (
            select material_code,material_unit_code,unit_molecule,unit_denominator,ds
            from udi.src_scm_material_unit_conversion_df
            where ds >= '{today90}'
        ),
        order_diff_day as (
            select pos_store_id,material_code,order_date as order_day,delivery_date,next_delivery_date,
                if(ABS(COALESCE(datediff(next_delivery_date,delivery_date,'dd'),1)) = 0 ,1,
                    ABS(COALESCE(datediff(next_delivery_date,delivery_date,'dd'),1))) day_diff
            from (
                select pos_store_id
                    ,store_name
                    ,material_code
                    ,material_name
                    ,order_date
                    ,to_date(delivery_date,'yyyymmdd') delivery_date
                    ,lead(to_date(delivery_date,'yyyymmdd'),1) over (partition by pos_store_id,material_code order by order_date,delivery_date) as next_delivery_date
                from real_order
            )
        ),
        order_data as (
            select pos_store_id,material_code,max(store_name) store_name,max(material_name) material_name,
                COLLECT_LIST(
                NAMED_STRUCT(
                'order_date', order_date,
                'order_num', order_num,
                'date_attribute', date_attribute
                )) order_data
            from (
                select a.pos_store_id,a.store_name,a.material_code,a.material_name,a.order_date,a.unit_no,a.unit_name,
                    a.order_num open_order_num,
                    if(unit_molecule is null or unit_denominator is null or d.day_diff is null,
                        a.order_num,
                        (a.order_num * unit_molecule / unit_denominator) / d.day_diff) as order_num,
                    if(unit_molecule is null or unit_denominator is null or d.day_diff is null,0,1) is_base_unit,
                    d.day_diff,b.date_attribute,unit_denominator
                from real_order a
                left join unit c
                on a.material_code = c.material_code
                    and a.unit_no = c.material_unit_code
                    and a.order_date = c.ds
                left join gdf b
                on a.order_date = b.rq
                left join order_diff_day d
                on a.pos_store_id = d.pos_store_id
                    and a.material_code = d.material_code
                    and a.order_date = d.order_day
                where 
                --    a.material_code in (
                --    select material_code
                --    from argo_2.src_jxc_algo_mid_material_detail_df
                --    where ds = max_pt('argo_2.src_jxc_algo_mid_material_detail_df')
                --    and (first_level_name in ('常温','火锅底料','杂货','酒水','粮油干货','日常杂货') or second_level_name in ('水果','浆果小果类','核果仁果类','带壳厚皮类','瓜类大型果','柑橘橙柚类','果切类'))
                --)
                --and 
                if(unit_molecule is null or unit_denominator is null or d.day_diff is null,0,1) = 1
                order by a.pos_store_id,a.material_code,a.order_date
            )
            group by pos_store_id,material_code
        ),
        sc_material as (
            select distinct pos_store_id,material_code
            from argo_2.src_jxc_algo_smooth_store_material_base_df
            where ds = max_pt('argo_2.src_jxc_algo_smooth_store_material_base_df')
        )
        select order_data.pos_store_id,order_data.material_code,store_name,material_name,
            to_json(order_data) order_data
        from order_data
        inner join sc_material
        on order_data.pos_store_id = sc_material.pos_store_id and order_data.material_code = sc_material.material_code
        
        """.format(today=today_text, today90=today90_text)


def _get_data_df(
    odps_client: Any,
    today: str | int,
    today90: str | int,
) -> Any:
    """Execute the ODPS SQL and return its pandas DataFrame result."""

    sql = _build_order_sql(today, today90)
    print(sql)
    with odps_client.execute_sql(sql).open_reader() as reader:
        return reader.to_pandas()


def _run_smooth_order(
    odps_client: Any | None = None,
    today: str | int | None = None,
    today90: str | int | None = None,
    *,
    lookback: int = 3,
    significant_ratio: float = 0.1,
    min_abs_delta: float = 0.0,
    output_table: str | None = None,
    return_dataframe: bool = True,
) -> Any:
    """Program entry: query ODPS data, then analyze smoothing order behavior."""
    normalized_today, normalized_today90 = _normalize_date_range(today, today90)
    client = _resolve_odps_client(odps_client)
    data_df = _get_data_df(
        client,
        normalized_today,
        normalized_today90,
    )
    results = _analyze_order_df(
        data_df,
        lookback=lookback,
        significant_ratio=significant_ratio,
        min_abs_delta=min_abs_delta,
    )
    result_df = _results_to_dataframe(results)
    print(len(result_df))
    print(result_df.columns)
    print('1111111111111111111111111111111111111111111111111111111111111111111111')
    if output_table:
        insert_result(
            output_table,
            normalized_today,
            result_df,
            odps_client=client,
        )
    if not return_dataframe:
        return results
    return result_df


def main(
    odps_client: Any | None = None,
    today: str | int | None = None,
    today90: str | int | None = None,
    *,
    lookback: int = 3,
    significant_ratio: float = 0.1,
    min_abs_delta: float = 0.0,
    output_table: str | None = None,
    return_dataframe: bool = True,
) -> Any:
    """Callable program entry for PyODPS/DataWorks jobs."""
    return _run_smooth_order(
        odps_client=odps_client,
        today=today,
        today90=today90,
        lookback=lookback,
        significant_ratio=significant_ratio,
        min_abs_delta=min_abs_delta,
        output_table=output_table,
        return_dataframe=return_dataframe,
    )


def _analyze_order_df(
    df: Any,
    *,
    lookback: int = 3,
    significant_ratio: float = 0.1,
    min_abs_delta: float = 0.0,
) -> list[dict[str, Any]]:
    """Analyze the pandas DataFrame returned by the built-in ODPS SQL query."""

    return _analyze_order_rows(
        _dataframe_to_records(df),
        lookback=lookback,
        significant_ratio=significant_ratio,
        min_abs_delta=min_abs_delta,
    )


def _looks_like_dataframe(value: Any) -> bool:
    return hasattr(value, "to_dict") and hasattr(value, "columns")


def _dataframe_to_records(df: Any) -> list[dict[str, Any]]:
    if not _looks_like_dataframe(df):
        raise ValueError("df must be a pandas-like DataFrame")
    rows = df.to_dict(orient="records")
    if not isinstance(rows, list):
        raise ValueError("DataFrame.to_dict(orient='records') must return a list")
    return rows


def _normalize_date_range(
    today: str | int | None,
    today90: str | int | None,
) -> tuple[str, str]:
    if today is None:
        today_text = dt.date.today().strftime("%Y%m%d")
    else:
        today_text = _validate_yyyymmdd(today, "today")

    if today90 is None:
        today_date = dt.datetime.strptime(today_text, "%Y%m%d").date()
        today90_text = (today_date - dt.timedelta(days=90)).strftime("%Y%m%d")
    else:
        today90_text = _validate_yyyymmdd(today90, "today90")
    return today_text, today90_text


def _validate_yyyymmdd(value: str | int, field_name: str) -> str:
    text = str(value)
    if len(text) != 8 or not text.isdigit():
        raise ValueError(f"{field_name} must be yyyymmdd, got {value!r}")
    try:
        dt.datetime.strptime(text, "%Y%m%d")
    except ValueError as exc:
        raise ValueError(f"{field_name} must be a valid yyyymmdd date") from exc
    return text


def _resolve_odps_client(odps_client: Any | None) -> Any:
    if odps_client is not None:
        return odps_client
    injected_client = globals().get("o")
    if injected_client is not None:
        return injected_client
    return _create_odps_client_from_env()


def _create_odps_client_from_env() -> Any:
    odps_config = {
        # 注释：写入字段 access_id，作为当前结果表的一列。
        'access_id': 'LTAI5tHR2kA15sReE43dyBzd',
        # 注释：写入字段 secret_access_key，作为当前结果表的一列。
        'secret_access_key': 'ivet83K57dGWyulGw2bbmtXb7HdGFB',
        # 注释：写入字段 project，作为当前结果表的一列。
        'project': 'alg_prd',
        # 注释：写入字段 endpoint，作为当前结果表的一列。
        'endpoint': 'http://service.cn-beijing.maxcompute.aliyun.com/api'
    # 注释：结束上一段多行表达式，完成参数、列表或字典的构造。
    }
    # 注释：根据连接配置创建 ODPS 客户端，后续用它执行 SQL 或写表。
    odps_df = ODPS(access_id=odps_config['access_id'],
                    # 注释：传入参数 secret_access_key，作为当前函数调用的输入或控制项。
                    secret_access_key=odps_config['secret_access_key'],
                    # 注释：传入参数 project，作为当前函数调用的输入或控制项。
                    project=odps_config['project'],
                    # 注释：传入参数 endpoint，作为当前函数调用的输入或控制项。
                    endpoint=odps_config['endpoint'])  
    return odps_df




def insert_result(
    table: str,
    bizdate: str,
    result: Any,
    *,
    odps_client: Any | None = None,
) -> None:
    """Write result DataFrame to an ODPS table partition, replacing existing data."""

    part = "ds=" + str(bizdate)
    client = _resolve_odps_client(odps_client)
    target_table = client.get_table(table)
    output_result = _prepare_result_for_odps_table(result, target_table)
    target_table.delete_partition(part, if_exists=True)
    client.write_table(
        target_table,
        output_result.values.tolist(),
        partition=part,
        create_partition=True,
    )


def _prepare_result_for_odps_table(result: Any, target_table: Any) -> Any:
    if _looks_like_dataframe(result):
        result_df = result
    elif isinstance(result, list):
        result_df = _results_to_dataframe(result)
    else:
        raise ValueError("result must be a pandas-like DataFrame or list[dict]")

    target_columns = [
        column.name for column in target_table.table_schema.simple_columns
    ]
    source_columns = set(result_df.columns)
    output_data = {}
    missing_columns = []
    for target_column in target_columns:
        source_column = target_column
        if source_column not in source_columns:
            source_column = ODPS_RESULT_COLUMN_ALIASES.get(target_column, target_column)
        if source_column not in source_columns:
            missing_columns.append(target_column)
            continue
        output_data[target_column] = result_df[source_column]

    if missing_columns:
        raise ValueError(
            "ODPS result table columns cannot be mapped from analysis result: "
            + ", ".join(missing_columns)
        )

    try:
        import pandas as pd
    except ImportError as exc:
        raise RuntimeError("pandas is required to prepare ODPS output data.") from exc
    return pd.DataFrame(output_data, columns=target_columns)


def _results_to_dataframe(results: list[dict[str, Any]]) -> Any:
    try:
        import pandas as pd
    except ImportError as exc:
        raise RuntimeError(
            "pandas is required when return_dataframe=True. "
            "Use return_dataframe=False to get list[dict] results."
        ) from exc
    return pd.DataFrame(results)


def _parse_order_data(order_data: Any) -> list[dict[str, Any]]:
    if isinstance(order_data, str):
        text = order_data.strip()
        if not text:
            return []
        payload = json.loads(text)
    else:
        payload = order_data

    if isinstance(payload, dict) and "data" in payload:
        payload = payload["data"]
    if not isinstance(payload, list):
        raise ValueError("order_data must be a JSON array or a list of objects")
    return payload


def _normalize_records(records: Iterable[dict[str, Any]]) -> list[OrderRecord]:
    normalized: list[OrderRecord] = []
    for row_number, row in enumerate(records, start=1):
        if not isinstance(row, dict):
            raise ValueError(f"row {row_number} must be an object")

        missing = {
            field
            for field in ("order_date", "order_num", "date_attribute")
            if field not in row
        }
        if missing:
            raise ValueError(f"row {row_number} missing fields: {sorted(missing)}")

        order_date = str(row["order_date"])
        order_num = _to_float(row["order_num"], f"row {row_number} order_num")
        date_attribute = _to_int(
            row["date_attribute"],
            f"row {row_number} date_attribute",
        )
        if date_attribute not in TYPE_LABEL:
            raise ValueError(
                f"row {row_number} date_attribute must be 1(high) or 2(low)"
            )
        normalized.append(
            OrderRecord(
                order_date=order_date,
                order_num=order_num,
                date_attribute=date_attribute,
            )
        )

    return sorted(normalized, key=lambda item: item.order_date)


def _build_batches(records: list[OrderRecord]) -> list[Batch]:
    batches: list[Batch] = []
    type_counters = {
        HIGH: 0,
        LOW: 0,
    }

    current: list[OrderRecord] = []
    current_attribute: int | None = None

    def flush() -> None:
        if not current or current_attribute is None:
            return
        type_counters[current_attribute] += 1
        type_index = type_counters[current_attribute]
        prefix = "H" if current_attribute == HIGH else "L"
        dates = tuple(item.order_date for item in current)
        order_nums = tuple(item.order_num for item in current)
        total = sum(order_nums)
        days = len(order_nums)
        batches.append(
            Batch(
                index=len(batches) + 1,
                type_index=type_index,
                date_attribute=current_attribute,
                label=TYPE_LABEL[current_attribute],
                name=f"{prefix}{type_index}",
                start_date=current[0].order_date,
                end_date=current[-1].order_date,
                dates=dates,
                order_nums=order_nums,
                days=days,
                total=total,
                avg=total / days,
            )
        )

    for record in records:
        if current_attribute is None:
            current_attribute = record.date_attribute
            current = [record]
            continue
        if record.date_attribute == current_attribute:
            current.append(record)
            continue
        flush()
        current_attribute = record.date_attribute
        current = [record]

    flush()
    return batches


def _evaluate_candidates(
    batches: list[Batch],
    *,
    lookback: int,
    significant_ratio: float,
    min_abs_delta: float,
) -> list[CandidateEvaluation]:
    evaluations: list[CandidateEvaluation] = []
    for index, low_batch in enumerate(batches[:-1]):
        high_batch = batches[index + 1]
        if low_batch.date_attribute != LOW or high_batch.date_attribute != HIGH:
            continue

        previous_low_batches = tuple(
            batch for batch in batches[:index] if batch.date_attribute == LOW
        )[-lookback:]
        previous_high_batches = tuple(
            batch for batch in batches[: index + 1] if batch.date_attribute == HIGH
        )[-lookback:]

        data_sufficient = bool(previous_low_batches and previous_high_batches)
        if not data_sufficient:
            evaluations.append(
                CandidateEvaluation(
                    low_batch=low_batch,
                    high_batch=high_batch,
                    previous_low_batches=previous_low_batches,
                    previous_high_batches=previous_high_batches,
                    previous_low_avg=None,
                    previous_high_avg=None,
                    low_delta_per_day=None,
                    high_delta_per_day=None,
                    low_increment_total=0.0,
                    high_decrement_total=0.0,
                    low_is_significant_up=False,
                    high_is_significant_down=False,
                    low_daily_excesses=(),
                    high_daily_shortages=(),
                    low_daily_excess_total=0.0,
                    high_daily_shortage_total=0.0,
                    low_cumulative_excesses=(),
                    high_cumulative_shortages=(),
                    low_cumulative_excess_total=0.0,
                    high_cumulative_shortage_total=0.0,
                    matched_pairs=(),
                    matched_quantity=0.0,
                    previous_low_median=None,
                    previous_high_median=None,
                    previous_low_q75=None,
                    previous_high_q25=None,
                    low_quantile_excesses=(),
                    high_quantile_shortages=(),
                    low_quantile_excess_total=0.0,
                    high_quantile_shortage_total=0.0,
                    low_window_excesses=(),
                    high_window_shortages=(),
                    low_window_excess_total=0.0,
                    high_window_shortage_total=0.0,
                    previous_low_forecast=None,
                    previous_high_forecast=None,
                    low_forecast_increment_total=0.0,
                    high_forecast_decrement_total=0.0,
                    batch_level_is_smoothing=False,
                    day_level_is_smoothing=False,
                    cumulative_level_is_smoothing=False,
                    matching_level_is_smoothing=False,
                    quantile_level_is_smoothing=False,
                    window_level_is_smoothing=False,
                    forecast_level_is_smoothing=False,
                    evidence_decision="历史批次不足，无法进入证据融合裁决",
                    counter_evidence=("缺少前置低峰或前置高峰历史批次",),
                    data_sufficient=False,
                    is_smoothing=False,
                    smooth_quantity=0.0,
                )
            )
            continue

        previous_low_avg = _mean(batch.avg for batch in previous_low_batches)
        previous_high_avg = _mean(batch.avg for batch in previous_high_batches)
        previous_low_values = _batch_values(previous_low_batches)
        previous_high_values = _batch_values(previous_high_batches)
        previous_low_median = _percentile(previous_low_values, 0.5)
        previous_high_median = _percentile(previous_high_values, 0.5)
        previous_low_q75 = _percentile(previous_low_values, 0.75)
        previous_high_q25 = _percentile(previous_high_values, 0.25)
        previous_low_forecast = _exponential_smoothing_forecast(previous_low_values)
        previous_high_forecast = _exponential_smoothing_forecast(previous_high_values)
        low_delta_per_day = low_batch.avg - previous_low_avg
        high_delta_per_day = previous_high_avg - high_batch.avg
        low_increment_total = max(0.0, low_delta_per_day * low_batch.days)
        high_decrement_total = max(0.0, high_delta_per_day * high_batch.days)

        low_is_significant_up = _is_significant_positive_delta(
            delta=low_delta_per_day,
            baseline=previous_low_avg,
            significant_ratio=significant_ratio,
            min_abs_delta=min_abs_delta,
        )
        high_is_significant_down = _is_significant_positive_delta(
            delta=high_delta_per_day,
            baseline=previous_high_avg,
            significant_ratio=significant_ratio,
            min_abs_delta=min_abs_delta,
        )
        low_daily_excesses = _find_significant_day_deviations(
            batch=low_batch,
            baseline=previous_low_avg,
            direction="above",
            significant_ratio=significant_ratio,
            min_abs_delta=min_abs_delta,
        )
        high_daily_shortages = _find_significant_day_deviations(
            batch=high_batch,
            baseline=previous_high_avg,
            direction="below",
            significant_ratio=significant_ratio,
            min_abs_delta=min_abs_delta,
        )
        low_daily_excess_total = sum(item.delta for item in low_daily_excesses)
        high_daily_shortage_total = sum(item.delta for item in high_daily_shortages)
        low_cumulative_excesses = _find_positive_day_deviations(
            batch=low_batch,
            baseline=previous_low_avg,
            direction="above",
        )
        high_cumulative_shortages = _find_positive_day_deviations(
            batch=high_batch,
            baseline=previous_high_avg,
            direction="below",
        )
        low_cumulative_excess_total = sum(
            item.delta for item in low_cumulative_excesses
        )
        high_cumulative_shortage_total = sum(
            item.delta for item in high_cumulative_shortages
        )
        matched_pairs = _match_deviations(
            low_cumulative_excesses,
            high_cumulative_shortages,
        )
        matched_quantity = sum(item.quantity for item in matched_pairs)
        low_quantile_excesses = _find_threshold_deviations(
            batch=low_batch,
            threshold=previous_low_q75,
            direction="above",
        )
        high_quantile_shortages = _find_threshold_deviations(
            batch=high_batch,
            threshold=previous_high_q25,
            direction="below",
        )
        low_quantile_excess_total = sum(item.delta for item in low_quantile_excesses)
        high_quantile_shortage_total = sum(
            item.delta for item in high_quantile_shortages
        )
        low_window_excesses = _find_window_deviations(
            batch=low_batch,
            baseline=previous_low_avg,
            direction="above",
            significant_ratio=significant_ratio,
            min_abs_delta=min_abs_delta,
        )
        high_window_shortages = _find_window_deviations(
            batch=high_batch,
            baseline=previous_high_avg,
            direction="below",
            significant_ratio=significant_ratio,
            min_abs_delta=min_abs_delta,
        )
        low_window_excess_total = _best_window_quantity(low_window_excesses)
        high_window_shortage_total = _best_window_quantity(high_window_shortages)
        low_forecast_delta_per_day = low_batch.avg - previous_low_forecast
        high_forecast_delta_per_day = previous_high_forecast - high_batch.avg
        low_forecast_increment_total = max(
            0.0,
            low_forecast_delta_per_day * low_batch.days,
        )
        high_forecast_decrement_total = max(
            0.0,
            high_forecast_delta_per_day * high_batch.days,
        )
        batch_level_smooth_quantity = min(
            low_increment_total,
            high_decrement_total,
        )
        day_level_smooth_quantity = min(
            low_daily_excess_total,
            high_daily_shortage_total,
        )
        cumulative_level_smooth_quantity = min(
            low_cumulative_excess_total,
            high_cumulative_shortage_total,
        )
        quantile_level_smooth_quantity = min(
            low_quantile_excess_total,
            high_quantile_shortage_total,
        )
        window_level_smooth_quantity = min(
            low_window_excess_total,
            high_window_shortage_total,
        )
        forecast_level_smooth_quantity = min(
            low_forecast_increment_total,
            high_forecast_decrement_total,
        )
        batch_level_is_smoothing = low_is_significant_up and high_is_significant_down
        day_level_is_smoothing = bool(low_daily_excesses and high_daily_shortages)
        cumulative_level_is_smoothing = (
            _is_significant_cumulative_deviation(
                deviations=low_cumulative_excesses,
                baseline=previous_low_avg,
                significant_ratio=significant_ratio,
                min_abs_delta=min_abs_delta,
            )
            and _is_significant_cumulative_deviation(
                deviations=high_cumulative_shortages,
                baseline=previous_high_avg,
                significant_ratio=significant_ratio,
                min_abs_delta=min_abs_delta,
            )
        )
        matching_level_is_smoothing = (
            cumulative_level_is_smoothing and matched_quantity > 0
        )
        quantile_level_is_smoothing = _is_quantile_level_smoothing(
            low_batch=low_batch,
            high_batch=high_batch,
            low_deviations=low_quantile_excesses,
            high_deviations=high_quantile_shortages,
            min_abs_delta=min_abs_delta,
        )
        window_level_is_smoothing = bool(
            low_window_excesses and high_window_shortages
        )
        forecast_level_is_smoothing = (
            _is_significant_positive_delta(
                delta=low_forecast_delta_per_day,
                baseline=previous_low_forecast,
                significant_ratio=significant_ratio,
                min_abs_delta=min_abs_delta,
            )
            and _is_significant_positive_delta(
                delta=high_forecast_delta_per_day,
                baseline=previous_high_forecast,
                significant_ratio=significant_ratio,
                min_abs_delta=min_abs_delta,
            )
        )
        evidence_decision = _fuse_evidence(
            previous_low_avg=previous_low_avg,
            previous_high_avg=previous_high_avg,
            low_delta_per_day=low_delta_per_day,
            high_delta_per_day=high_delta_per_day,
            low_cumulative_excess_total=low_cumulative_excess_total,
            high_cumulative_shortage_total=high_cumulative_shortage_total,
            matched_quantity=matched_quantity,
            batch_level_is_smoothing=batch_level_is_smoothing,
            day_level_is_smoothing=day_level_is_smoothing,
            cumulative_level_is_smoothing=cumulative_level_is_smoothing,
            matching_level_is_smoothing=matching_level_is_smoothing,
            quantile_level_is_smoothing=quantile_level_is_smoothing,
            window_level_is_smoothing=window_level_is_smoothing,
            forecast_level_is_smoothing=forecast_level_is_smoothing,
            significant_ratio=significant_ratio,
            min_abs_delta=min_abs_delta,
        )
        is_smoothing = evidence_decision.is_smoothing
        if is_smoothing:
            smooth_quantity = max(
                batch_level_smooth_quantity if batch_level_is_smoothing else 0.0,
                day_level_smooth_quantity if day_level_is_smoothing else 0.0,
                cumulative_level_smooth_quantity
                if cumulative_level_is_smoothing
                else 0.0,
                matched_quantity if matching_level_is_smoothing else 0.0,
                window_level_smooth_quantity if window_level_is_smoothing else 0.0,
            )
        else:
            smooth_quantity = 0.0

        evaluations.append(
            CandidateEvaluation(
                low_batch=low_batch,
                high_batch=high_batch,
                previous_low_batches=previous_low_batches,
                previous_high_batches=previous_high_batches,
                previous_low_avg=previous_low_avg,
                previous_high_avg=previous_high_avg,
                low_delta_per_day=low_delta_per_day,
                high_delta_per_day=high_delta_per_day,
                low_increment_total=low_increment_total,
                high_decrement_total=high_decrement_total,
                low_is_significant_up=low_is_significant_up,
                high_is_significant_down=high_is_significant_down,
                low_daily_excesses=low_daily_excesses,
                high_daily_shortages=high_daily_shortages,
                low_daily_excess_total=low_daily_excess_total,
                high_daily_shortage_total=high_daily_shortage_total,
                low_cumulative_excesses=low_cumulative_excesses,
                high_cumulative_shortages=high_cumulative_shortages,
                low_cumulative_excess_total=low_cumulative_excess_total,
                high_cumulative_shortage_total=high_cumulative_shortage_total,
                matched_pairs=matched_pairs,
                matched_quantity=matched_quantity,
                previous_low_median=previous_low_median,
                previous_high_median=previous_high_median,
                previous_low_q75=previous_low_q75,
                previous_high_q25=previous_high_q25,
                low_quantile_excesses=low_quantile_excesses,
                high_quantile_shortages=high_quantile_shortages,
                low_quantile_excess_total=low_quantile_excess_total,
                high_quantile_shortage_total=high_quantile_shortage_total,
                low_window_excesses=low_window_excesses,
                high_window_shortages=high_window_shortages,
                low_window_excess_total=low_window_excess_total,
                high_window_shortage_total=high_window_shortage_total,
                previous_low_forecast=previous_low_forecast,
                previous_high_forecast=previous_high_forecast,
                low_forecast_increment_total=low_forecast_increment_total,
                high_forecast_decrement_total=high_forecast_decrement_total,
                batch_level_is_smoothing=batch_level_is_smoothing,
                day_level_is_smoothing=day_level_is_smoothing,
                cumulative_level_is_smoothing=cumulative_level_is_smoothing,
                matching_level_is_smoothing=matching_level_is_smoothing,
                quantile_level_is_smoothing=quantile_level_is_smoothing,
                window_level_is_smoothing=window_level_is_smoothing,
                forecast_level_is_smoothing=forecast_level_is_smoothing,
                evidence_decision=evidence_decision.rule,
                counter_evidence=evidence_decision.counter_evidence,
                data_sufficient=True,
                is_smoothing=is_smoothing,
                smooth_quantity=smooth_quantity,
            )
        )

    return evaluations


def _find_positive_day_deviations(
    *,
    batch: Batch,
    baseline: float,
    direction: str,
) -> tuple[DayDeviation, ...]:
    deviations: list[DayDeviation] = []
    for order_date, order_num in zip(batch.dates, batch.order_nums):
        if direction == "above":
            delta = order_num - baseline
        elif direction == "below":
            delta = baseline - order_num
        else:
            raise ValueError("direction must be 'above' or 'below'")
        if delta > EPSILON:
            deviations.append(
                DayDeviation(
                    order_date=order_date,
                    order_num=order_num,
                    delta=delta,
                )
            )
    return tuple(deviations)


def _batch_values(batches: Iterable[Batch]) -> tuple[float, ...]:
    values: list[float] = []
    for batch in batches:
        values.extend(batch.order_nums)
    return tuple(values)


def _percentile(values: Iterable[float], q: float) -> float:
    items = sorted(values)
    if not items:
        raise ValueError("percentile requires at least one value")
    if q <= 0:
        return items[0]
    if q >= 1:
        return items[-1]
    position = (len(items) - 1) * q
    lower_index = math.floor(position)
    upper_index = math.ceil(position)
    if lower_index == upper_index:
        return items[int(position)]
    lower_value = items[lower_index]
    upper_value = items[upper_index]
    weight = position - lower_index
    return lower_value + (upper_value - lower_value) * weight


def _exponential_smoothing_forecast(
    values: Iterable[float],
    *,
    alpha: float = 0.5,
) -> float:
    items = list(values)
    if not items:
        raise ValueError("forecast requires at least one value")
    forecast = items[0]
    for value in items[1:]:
        forecast = alpha * value + (1 - alpha) * forecast
    return forecast


def _find_threshold_deviations(
    *,
    batch: Batch,
    threshold: float,
    direction: str,
) -> tuple[DayDeviation, ...]:
    deviations: list[DayDeviation] = []
    for order_date, order_num in zip(batch.dates, batch.order_nums):
        if direction == "above":
            delta = order_num - threshold
        elif direction == "below":
            delta = threshold - order_num
        else:
            raise ValueError("direction must be 'above' or 'below'")
        if delta > EPSILON:
            deviations.append(
                DayDeviation(
                    order_date=order_date,
                    order_num=order_num,
                    delta=delta,
                )
            )
    return tuple(deviations)


def _find_window_deviations(
    *,
    batch: Batch,
    baseline: float,
    direction: str,
    significant_ratio: float,
    min_abs_delta: float,
) -> tuple[WindowDeviation, ...]:
    window_size = 2
    if batch.days < window_size:
        return ()

    threshold = max(min_abs_delta, abs(baseline) * significant_ratio)
    windows: list[WindowDeviation] = []
    for start in range(0, batch.days - window_size + 1):
        end = start + window_size
        values = batch.order_nums[start:end]
        if direction == "above":
            delta_total = sum(order_num - baseline for order_num in values)
        elif direction == "below":
            delta_total = sum(baseline - order_num for order_num in values)
        else:
            raise ValueError("direction must be 'above' or 'below'")
        if delta_total >= threshold and delta_total > 0:
            windows.append(
                WindowDeviation(
                    start_date=batch.dates[start],
                    end_date=batch.dates[end - 1],
                    order_nums=values,
                    delta_total=delta_total,
                )
            )
    return tuple(windows)


def _best_window_quantity(windows: Iterable[WindowDeviation]) -> float:
    items = list(windows)
    if not items:
        return 0.0
    return max(item.delta_total for item in items)


def _is_quantile_level_smoothing(
    *,
    low_batch: Batch,
    high_batch: Batch,
    low_deviations: tuple[DayDeviation, ...],
    high_deviations: tuple[DayDeviation, ...],
    min_abs_delta: float,
) -> bool:
    if not low_deviations or not high_deviations:
        return False
    low_coverage = len(low_deviations) / low_batch.days
    high_coverage = len(high_deviations) / high_batch.days
    low_avg_delta = sum(item.delta for item in low_deviations) / len(low_deviations)
    high_avg_delta = sum(item.delta for item in high_deviations) / len(
        high_deviations
    )
    return (
        low_coverage >= 0.5
        and high_coverage >= 0.5
        and low_avg_delta >= min_abs_delta
        and high_avg_delta >= min_abs_delta
    )


def _find_significant_day_deviations(
    *,
    batch: Batch,
    baseline: float,
    direction: str,
    significant_ratio: float,
    min_abs_delta: float,
) -> tuple[DayDeviation, ...]:
    deviations: list[DayDeviation] = []
    for order_date, order_num in zip(batch.dates, batch.order_nums):
        if direction == "above":
            delta = order_num - baseline
        elif direction == "below":
            delta = baseline - order_num
        else:
            raise ValueError("direction must be 'above' or 'below'")
        if _is_significant_positive_delta(
            delta=delta,
            baseline=baseline,
            significant_ratio=significant_ratio,
            min_abs_delta=min_abs_delta,
        ):
            deviations.append(
                DayDeviation(
                    order_date=order_date,
                    order_num=order_num,
                    delta=delta,
                )
            )
    return tuple(deviations)


def _match_deviations(
    low_excesses: tuple[DayDeviation, ...],
    high_shortages: tuple[DayDeviation, ...],
) -> tuple[MatchPair, ...]:
    matches: list[MatchPair] = []
    high_index = 0
    high_remaining = high_shortages[0].delta if high_shortages else 0.0

    for low_excess in low_excesses:
        low_remaining = low_excess.delta
        while low_remaining > EPSILON and high_index < len(high_shortages):
            quantity = min(low_remaining, high_remaining)
            if quantity > EPSILON:
                matches.append(
                    MatchPair(
                        low_date=low_excess.order_date,
                        high_date=high_shortages[high_index].order_date,
                        quantity=quantity,
                    )
                )
            low_remaining -= quantity
            high_remaining -= quantity
            if high_remaining <= EPSILON:
                high_index += 1
                if high_index < len(high_shortages):
                    high_remaining = high_shortages[high_index].delta

    return tuple(matches)


def _is_significant_cumulative_deviation(
    *,
    deviations: tuple[DayDeviation, ...],
    baseline: float,
    significant_ratio: float,
    min_abs_delta: float,
) -> bool:
    if not deviations:
        return False
    total_delta = sum(item.delta for item in deviations)
    avg_positive_delta = total_delta / len(deviations)
    if avg_positive_delta < min_abs_delta:
        return False
    if baseline == 0:
        return total_delta > 0
    return (
        total_delta / abs(baseline) >= significant_ratio
        and avg_positive_delta / abs(baseline) >= significant_ratio / 2
    )


def _is_significant_positive_delta(
    *,
    delta: float,
    baseline: float,
    significant_ratio: float,
    min_abs_delta: float,
) -> bool:
    if delta <= EPSILON:
        return False
    if delta < min_abs_delta:
        return False
    if baseline == 0:
        return True
    return delta / abs(baseline) >= significant_ratio


def _fuse_evidence(
    *,
    previous_low_avg: float,
    previous_high_avg: float,
    low_delta_per_day: float,
    high_delta_per_day: float,
    low_cumulative_excess_total: float,
    high_cumulative_shortage_total: float,
    matched_quantity: float,
    batch_level_is_smoothing: bool,
    day_level_is_smoothing: bool,
    cumulative_level_is_smoothing: bool,
    matching_level_is_smoothing: bool,
    quantile_level_is_smoothing: bool,
    window_level_is_smoothing: bool,
    forecast_level_is_smoothing: bool,
    significant_ratio: float,
    min_abs_delta: float,
) -> EvidenceDecision:
    counter_evidence: list[str] = []
    if low_cumulative_excess_total <= 1e-9:
        counter_evidence.append("当前低峰批次无正向增量")
    if high_cumulative_shortage_total <= 1e-9:
        counter_evidence.append("紧邻高峰批次无正向缺口")
    low_is_significant_down = _is_significant_positive_delta(
        delta=-low_delta_per_day,
        baseline=previous_low_avg,
        significant_ratio=significant_ratio,
        min_abs_delta=min_abs_delta,
    )
    high_is_significant_up = _is_significant_positive_delta(
        delta=-high_delta_per_day,
        baseline=previous_high_avg,
        significant_ratio=significant_ratio,
        min_abs_delta=min_abs_delta,
    )
    if low_is_significant_down:
        counter_evidence.append("当前低峰批次均值显著下降")
    if high_is_significant_up:
        counter_evidence.append("紧邻高峰批次均值显著上升")

    medium_support_count = int(day_level_is_smoothing) + int(window_level_is_smoothing)
    auxiliary_support_count = int(quantile_level_is_smoothing) + int(
        forecast_level_is_smoothing
    )
    direct_support_count = sum(
        int(value)
        for value in (
            batch_level_is_smoothing,
            day_level_is_smoothing,
            cumulative_level_is_smoothing,
            matching_level_is_smoothing,
            window_level_is_smoothing,
        )
    )

    if counter_evidence:
        return EvidenceDecision(
            False,
            "存在强反证：" + "、".join(counter_evidence),
            tuple(counter_evidence),
        )

    if matching_level_is_smoothing and matched_quantity > 0:
        return EvidenceDecision(
            True,
            "供需匹配强证据成立，低峰正向偏差可直接匹配紧邻高峰缺口",
            (),
        )

    if batch_level_is_smoothing and cumulative_level_is_smoothing:
        return EvidenceDecision(
            True,
            "批次整体证据与累计偏差证据同时成立",
            (),
        )
    if batch_level_is_smoothing and (day_level_is_smoothing or window_level_is_smoothing):
        return EvidenceDecision(
            True,
            "批次整体证据获得批次内局部或滑动窗口证据确认",
            (),
        )
    if cumulative_level_is_smoothing and (
        day_level_is_smoothing or window_level_is_smoothing
    ):
        return EvidenceDecision(
            True,
            "累计偏差证据获得批次内局部或滑动窗口证据确认",
            (),
        )
    if medium_support_count >= 2:
        return EvidenceDecision(
            True,
            "批次内局部证据与滑动窗口证据同时成立",
            (),
        )

    if auxiliary_support_count > 0 and direct_support_count == 0:
        counter = ("仅分位数鲁棒或反事实预测辅助证据成立，缺少直接迁移证据",)
        return EvidenceDecision(False, "存在强反证：" + counter[0], counter)
    if batch_level_is_smoothing:
        counter = ("仅批次整体证据成立，缺少累计偏差、供需匹配或局部窗口确认",)
        return EvidenceDecision(False, "存在强反证：" + counter[0], counter)
    if day_level_is_smoothing or window_level_is_smoothing:
        counter = ("仅单一局部证据成立，缺少批次整体、累计偏差或供需匹配确认",)
        return EvidenceDecision(False, "存在强反证：" + counter[0], counter)
    if auxiliary_support_count > 0:
        counter = ("辅助证据未获得直接迁移证据确认",)
        return EvidenceDecision(False, "存在强反证：" + counter[0], counter)

    return EvidenceDecision(False, "无支持平滑的有效证据组合", ())


def _choose_representative_negative(
    evaluations: list[CandidateEvaluation],
) -> CandidateEvaluation | None:
    if not evaluations:
        return None
    return max(
        evaluations,
        key=lambda item: (
            item.data_sufficient,
            max(
                min(item.low_increment_total, item.high_decrement_total),
                min(item.low_daily_excess_total, item.high_daily_shortage_total),
                min(
                    item.low_cumulative_excess_total,
                    item.high_cumulative_shortage_total,
                ),
                item.matched_quantity,
                min(item.low_quantile_excess_total, item.high_quantile_shortage_total),
                min(item.low_window_excess_total, item.high_window_shortage_total),
                min(
                    item.low_forecast_increment_total,
                    item.high_forecast_decrement_total,
                ),
            ),
            item.low_increment_total
            + item.high_decrement_total
            + item.low_daily_excess_total
            + item.high_daily_shortage_total
            + item.low_cumulative_excess_total
            + item.high_cumulative_shortage_total
            + item.matched_quantity
            + item.low_quantile_excess_total
            + item.high_quantile_shortage_total
            + item.low_window_excess_total
            + item.high_window_shortage_total
            + item.low_forecast_increment_total
            + item.high_forecast_decrement_total,
        ),
    )


def _build_positive_reason(
    batches: list[Batch],
    selected: CandidateEvaluation,
    *,
    lookback: int,
    significant_ratio: float,
    min_abs_delta: float,
) -> str:
    assert selected.previous_low_avg is not None
    assert selected.previous_high_avg is not None
    assert selected.low_delta_per_day is not None
    assert selected.high_delta_per_day is not None
    assert selected.previous_low_q75 is not None
    assert selected.previous_high_q25 is not None
    assert selected.previous_low_forecast is not None
    assert selected.previous_high_forecast is not None

    batch_status = "成立" if selected.batch_level_is_smoothing else "不成立"
    day_status = "成立" if selected.day_level_is_smoothing else "不成立"
    cumulative_status = "成立" if selected.cumulative_level_is_smoothing else "不成立"
    matching_status = "成立" if selected.matching_level_is_smoothing else "不成立"
    quantile_status = "成立" if selected.quantile_level_is_smoothing else "不成立"
    window_status = "成立" if selected.window_level_is_smoothing else "不成立"
    forecast_status = "成立" if selected.forecast_level_is_smoothing else "不成立"
    return (
        f"按订货日期排序后共划分为{len(batches)}个连续高低峰批次："
        f"{_format_batch_names(batches)}。选中的直接关联结构为"
        f"{_format_batch_brief(selected.low_batch)}后紧邻"
        f"{_format_batch_brief(selected.high_batch)}，判定证据类型为"
        f"{_evidence_label(selected)}，证据融合裁决为{selected.evidence_decision}，"
        f"反证检查为{_format_counter_evidence(selected.counter_evidence)}。"
        "批次整体证据："
        f"{selected.low_batch.name}相较前置低峰批次"
        f"{_format_batch_names(selected.previous_low_batches)}的均值"
        f"{_fmt(selected.previous_low_avg)}上升至{_fmt(selected.low_batch.avg)}，"
        f"日均增量{_fmt(selected.low_delta_per_day)}，"
        f"总增量{_fmt(selected.low_increment_total)}；"
        f"{selected.high_batch.name}相较前置高峰批次"
        f"{_format_batch_names(selected.previous_high_batches)}的均值"
        f"{_fmt(selected.previous_high_avg)}下降至{_fmt(selected.high_batch.avg)}，"
        f"日均减量{_fmt(selected.high_delta_per_day)}，"
        f"总减量{_fmt(selected.high_decrement_total)}，批次整体结论{batch_status}。"
        "批次内局部证据："
        f"低峰显著超额日{_format_day_deviations(selected.low_daily_excesses, '超额')}，"
        f"低峰日级超额合计{_fmt(selected.low_daily_excess_total)}；"
        f"高峰显著缺口日{_format_day_deviations(selected.high_daily_shortages, '缺口')}，"
        f"高峰日级缺口合计{_fmt(selected.high_daily_shortage_total)}，"
        f"日级局部结论{day_status}。"
        "累计偏差证据："
        f"低峰正向偏差日{_format_day_deviations(selected.low_cumulative_excesses, '超额')}，"
        f"累计超额{_fmt(selected.low_cumulative_excess_total)}；"
        f"高峰正向缺口日{_format_day_deviations(selected.high_cumulative_shortages, '缺口')}，"
        f"累计缺口{_fmt(selected.high_cumulative_shortage_total)}，"
        f"累计偏差结论{cumulative_status}。"
        "供需匹配证据："
        f"匹配明细{_format_match_pairs(selected.matched_pairs)}，"
        f"最大可匹配数量{_fmt(selected.matched_quantity)}，匹配结论{matching_status}。"
        "分位数鲁棒证据："
        f"历史低峰P75={_fmt(selected.previous_low_q75)}，"
        f"低峰超过P75日期{_format_day_deviations(selected.low_quantile_excesses, '超额')}，"
        f"超额合计{_fmt(selected.low_quantile_excess_total)}；"
        f"历史高峰P25={_fmt(selected.previous_high_q25)}，"
        f"高峰低于P25日期{_format_day_deviations(selected.high_quantile_shortages, '缺口')}，"
        f"缺口合计{_fmt(selected.high_quantile_shortage_total)}，"
        f"分位数鲁棒结论{quantile_status}。"
        "滑动窗口证据："
        f"低峰窗口{_format_window_deviations(selected.low_window_excesses, '超额')}，"
        f"最佳低峰窗口超额{_fmt(selected.low_window_excess_total)}；"
        f"高峰窗口{_format_window_deviations(selected.high_window_shortages, '缺口')}，"
        f"最佳高峰窗口缺口{_fmt(selected.high_window_shortage_total)}，"
        f"滑动窗口结论{window_status}。"
        "反事实预测证据："
        f"历史低峰指数平滑预测值{_fmt(selected.previous_low_forecast)}，"
        f"当前低峰相对预测增量{_fmt(selected.low_forecast_increment_total)}；"
        f"历史高峰指数平滑预测值{_fmt(selected.previous_high_forecast)}，"
        f"当前高峰相对预测减量{_fmt(selected.high_forecast_decrement_total)}，"
        f"反事实预测结论{forecast_status}。"
        f"显著阈值为最近{lookback}个历史同属性批次、"
        f"相对比例>={_fmt(significant_ratio * 100)}%，"
        f"绝对日均变化>={_fmt(min_abs_delta)}；低峰批次与高峰批次在时间序列上直接相邻，"
        "且通过证据融合裁决，判定存在低峰平滑高峰订货。"
        "平滑数量取通过融合裁决后已成立的直接迁移证据中的最大可识别关联波动值；"
        "分位数鲁棒和反事实预测只作为辅助说明，不抬高最终平滑数量："
        f"批次级min({_fmt(selected.low_increment_total)}, "
        f"{_fmt(selected.high_decrement_total)})={_fmt(_batch_level_quantity(selected))}，"
        f"日级min({_fmt(selected.low_daily_excess_total)}, "
        f"{_fmt(selected.high_daily_shortage_total)})={_fmt(_day_level_quantity(selected))}，"
        f"累计偏差min({_fmt(selected.low_cumulative_excess_total)}, "
        f"{_fmt(selected.high_cumulative_shortage_total)})={_fmt(_cumulative_level_quantity(selected))}，"
        f"供需匹配={_fmt(_matching_level_quantity(selected))}，"
        f"辅助分位数min({_fmt(selected.low_quantile_excess_total)}, "
        f"{_fmt(selected.high_quantile_shortage_total)})={_fmt(_quantile_level_quantity(selected))}，"
        f"窗口min({_fmt(selected.low_window_excess_total)}, "
        f"{_fmt(selected.high_window_shortage_total)})={_fmt(_window_level_quantity(selected))}，"
        f"辅助预测min({_fmt(selected.low_forecast_increment_total)}, "
        f"{_fmt(selected.high_forecast_decrement_total)})={_fmt(_forecast_level_quantity(selected))}，"
        f"最终为{_fmt(selected.smooth_quantity)}。"
    )


def _build_negative_reason(
    batches: list[Batch],
    evaluations: list[CandidateEvaluation],
    representative: CandidateEvaluation | None,
    *,
    lookback: int,
    significant_ratio: float,
    min_abs_delta: float,
) -> str:
    if not evaluations:
        return (
            f"按订货日期排序后共划分为{len(batches)}个连续高低峰批次："
            f"{_format_batch_names(batches)}。未出现“低峰批次后紧邻高峰批次”的候选结构，"
            "无法建立低峰上升与高峰下降的直接时间序列关联性，判定未发生平滑订货。"
        )

    assert representative is not None
    if not representative.data_sufficient:
        missing_parts = []
        if not representative.previous_low_batches:
            missing_parts.append("缺少前置低峰批次")
        if not representative.previous_high_batches:
            missing_parts.append("缺少前置高峰批次")
        return (
            f"按订货日期排序后共划分为{len(batches)}个连续高低峰批次："
            f"{_format_batch_names(batches)}。存在候选结构"
            f"{_format_batch_brief(representative.low_batch)}后紧邻"
            f"{_format_batch_brief(representative.high_batch)}，但"
            f"{'、'.join(missing_parts)}，无法比较该低峰批次是否相较历史低峰显著上升，"
            "或无法比较紧邻高峰批次是否相较历史高峰显著下降，判定未发生平滑订货。"
        )

    assert representative.previous_low_avg is not None
    assert representative.previous_high_avg is not None
    assert representative.low_delta_per_day is not None
    assert representative.high_delta_per_day is not None
    assert representative.previous_low_q75 is not None
    assert representative.previous_high_q25 is not None
    assert representative.previous_low_forecast is not None
    assert representative.previous_high_forecast is not None

    low_status = "达到显著上升" if representative.low_is_significant_up else "未达到显著上升"
    high_status = (
        "达到显著下降" if representative.high_is_significant_down else "未达到显著下降"
    )
    low_day_status = (
        f"存在显著超额日{_format_day_deviations(representative.low_daily_excesses, '超额')}"
        if representative.low_daily_excesses
        else "无显著超额日"
    )
    high_day_status = (
        f"存在显著缺口日{_format_day_deviations(representative.high_daily_shortages, '缺口')}"
        if representative.high_daily_shortages
        else "无显著缺口日"
    )
    low_cumulative_status = (
        f"存在正向偏差日{_format_day_deviations(representative.low_cumulative_excesses, '超额')}，"
        f"累计超额{_fmt(representative.low_cumulative_excess_total)}"
        if representative.low_cumulative_excesses
        else "无正向偏差日"
    )
    high_cumulative_status = (
        f"存在正向缺口日{_format_day_deviations(representative.high_cumulative_shortages, '缺口')}，"
        f"累计缺口{_fmt(representative.high_cumulative_shortage_total)}"
        if representative.high_cumulative_shortages
        else "无正向缺口日"
    )
    return (
        f"按订货日期排序后共划分为{len(batches)}个连续高低峰批次："
        f"{_format_batch_names(batches)}。共评估{len(evaluations)}个"
        "“低峰批次+紧邻高峰批次”候选结构，未发现通过证据融合裁决的结构。"
        "代表性候选为"
        f"{_format_batch_brief(representative.low_batch)}后紧邻"
        f"{_format_batch_brief(representative.high_batch)}，已成立证据类型为"
        f"{_evidence_label(representative)}，融合裁决为{representative.evidence_decision}，"
        f"反证检查为{_format_counter_evidence(representative.counter_evidence)}。"
        "该候选中，低峰均值从前置"
        f"{_format_batch_names(representative.previous_low_batches)}的"
        f"{_fmt(representative.previous_low_avg)}变为"
        f"{_fmt(representative.low_batch.avg)}，日均变化"
        f"{_fmt(representative.low_delta_per_day)}，{low_status}；"
        f"高峰均值从前置{_format_batch_names(representative.previous_high_batches)}"
        f"的{_fmt(representative.previous_high_avg)}变为"
        f"{_fmt(representative.high_batch.avg)}，日均减量"
        f"{_fmt(representative.high_delta_per_day)}，{high_status}。"
        f"批次内局部检查中，低峰{low_day_status}，"
        f"高峰{high_day_status}；只有低峰显著超额日与紧邻高峰显著缺口日同时存在时，"
        "才认定局部平滑证据成立。"
        f"累计偏差检查中，低峰{low_cumulative_status}，高峰{high_cumulative_status}；"
        f"供需匹配数量为{_fmt(representative.matched_quantity)}，"
        f"匹配明细{_format_match_pairs(representative.matched_pairs)}。"
        f"分位数鲁棒检查中，历史低峰P75={_fmt(representative.previous_low_q75)}，"
        f"低峰超过P75日期{_format_day_deviations(representative.low_quantile_excesses, '超额')}；"
        f"历史高峰P25={_fmt(representative.previous_high_q25)}，"
        f"高峰低于P25日期{_format_day_deviations(representative.high_quantile_shortages, '缺口')}。"
        f"滑动窗口检查中，低峰窗口{_format_window_deviations(representative.low_window_excesses, '超额')}，"
        f"高峰窗口{_format_window_deviations(representative.high_window_shortages, '缺口')}。"
        f"反事实预测检查中，低峰预测值{_fmt(representative.previous_low_forecast)}，"
        f"低峰预测增量{_fmt(representative.low_forecast_increment_total)}；"
        f"高峰预测值{_fmt(representative.previous_high_forecast)}，"
        f"高峰预测减量{_fmt(representative.high_forecast_decrement_total)}。"
        f"显著阈值为最近{lookback}个历史同属性批次、"
        f"相对比例>={_fmt(significant_ratio * 100)}%、"
        f"绝对日均变化>={_fmt(min_abs_delta)}，因此判定未发生平滑订货。"
    )


def _build_dependency_text(
    batches: list[Batch],
    selected: CandidateEvaluation | None,
    *,
    lookback: int,
    significant_ratio: float,
    min_abs_delta: float,
) -> str:
    batch_text = "批次划分：" + "; ".join(_format_batch_detail(batch) for batch in batches)
    threshold_text = (
        f"显著性参数：lookback={lookback}，使用最近历史同属性批次，"
        f"相对阈值={_fmt(significant_ratio * 100)}%，"
        f"绝对日均变化阈值={_fmt(min_abs_delta)}。"
    )
    if selected is None:
        return f"{batch_text}。{threshold_text}未形成可评估的低峰+紧邻高峰候选结构。"

    candidate_text = (
        f"候选结构：{selected.low_batch.name}({selected.low_batch.start_date}至"
        f"{selected.low_batch.end_date}, 低峰) + {selected.high_batch.name}"
        f"({selected.high_batch.start_date}至{selected.high_batch.end_date}, 高峰)。"
    )
    if not selected.data_sufficient:
        previous_low_text = (
            _format_batch_names(selected.previous_low_batches)
            if selected.previous_low_batches
            else "无"
        )
        previous_high_text = (
            _format_batch_names(selected.previous_high_batches)
            if selected.previous_high_batches
            else "无"
        )
        return (
            f"{batch_text}。{threshold_text}{candidate_text}"
            f"前置低峰批次={previous_low_text}；前置高峰批次={previous_high_text}；"
            "历史批次不足，无法计算完整增量/减量。"
        )

    assert selected.previous_low_avg is not None
    assert selected.previous_high_avg is not None
    assert selected.low_delta_per_day is not None
    assert selected.high_delta_per_day is not None
    assert selected.previous_low_median is not None
    assert selected.previous_high_median is not None
    assert selected.previous_low_q75 is not None
    assert selected.previous_high_q25 is not None
    assert selected.previous_low_forecast is not None
    assert selected.previous_high_forecast is not None

    return (
        f"{batch_text}。{threshold_text}{candidate_text}"
        f"前置低峰={_format_batch_names(selected.previous_low_batches)}，"
        f"前置低峰均值=mean({_format_number_list(batch.avg for batch in selected.previous_low_batches)})"
        f"={_fmt(selected.previous_low_avg)}；当前低峰{selected.low_batch.name}"
        f"均值={_fmt(selected.low_batch.avg)}，低峰增量总和="
        f"max(0, {_fmt(selected.low_batch.avg)}-{_fmt(selected.previous_low_avg)})"
        f"*{selected.low_batch.days}={_fmt(selected.low_increment_total)}。"
        f"前置高峰={_format_batch_names(selected.previous_high_batches)}，"
        f"前置高峰均值=mean({_format_number_list(batch.avg for batch in selected.previous_high_batches)})"
        f"={_fmt(selected.previous_high_avg)}；当前高峰{selected.high_batch.name}"
        f"均值={_fmt(selected.high_batch.avg)}，高峰减量总和="
        f"max(0, {_fmt(selected.previous_high_avg)}-{_fmt(selected.high_batch.avg)})"
        f"*{selected.high_batch.days}={_fmt(selected.high_decrement_total)}。"
        f"批次级关联波动=min({_fmt(selected.low_increment_total)}, "
        f"{_fmt(selected.high_decrement_total)})={_fmt(_batch_level_quantity(selected))}，"
        f"批次级结论={'成立' if selected.batch_level_is_smoothing else '不成立'}。"
        f"低峰显著超额日={_format_day_deviations(selected.low_daily_excesses, '超额')}，"
        f"低峰日级超额合计={_fmt(selected.low_daily_excess_total)}；"
        f"高峰显著缺口日={_format_day_deviations(selected.high_daily_shortages, '缺口')}，"
        f"高峰日级缺口合计={_fmt(selected.high_daily_shortage_total)}；"
        f"日级局部关联波动=min({_fmt(selected.low_daily_excess_total)}, "
        f"{_fmt(selected.high_daily_shortage_total)})={_fmt(_day_level_quantity(selected))}，"
        f"日级局部结论={'成立' if selected.day_level_is_smoothing else '不成立'}。"
        f"低峰正向偏差日={_format_day_deviations(selected.low_cumulative_excesses, '超额')}，"
        f"低峰累计超额={_fmt(selected.low_cumulative_excess_total)}；"
        f"高峰正向缺口日={_format_day_deviations(selected.high_cumulative_shortages, '缺口')}，"
        f"高峰累计缺口={_fmt(selected.high_cumulative_shortage_total)}；"
        f"累计偏差关联波动=min({_fmt(selected.low_cumulative_excess_total)}, "
        f"{_fmt(selected.high_cumulative_shortage_total)})={_fmt(_cumulative_level_quantity(selected))}，"
        f"累计偏差结论={'成立' if selected.cumulative_level_is_smoothing else '不成立'}。"
        f"供需匹配明细={_format_match_pairs(selected.matched_pairs)}，"
        f"供需匹配数量={_fmt(selected.matched_quantity)}，"
        f"供需匹配结论={'成立' if selected.matching_level_is_smoothing else '不成立'}。"
        f"历史低峰中位数={_fmt(selected.previous_low_median)}，"
        f"历史低峰P75={_fmt(selected.previous_low_q75)}，"
        f"低峰超过P75日期={_format_day_deviations(selected.low_quantile_excesses, '超额')}，"
        f"低峰分位数超额合计={_fmt(selected.low_quantile_excess_total)}；"
        f"历史高峰中位数={_fmt(selected.previous_high_median)}，"
        f"历史高峰P25={_fmt(selected.previous_high_q25)}，"
        f"高峰低于P25日期={_format_day_deviations(selected.high_quantile_shortages, '缺口')}，"
        f"高峰分位数缺口合计={_fmt(selected.high_quantile_shortage_total)}；"
        f"分位数鲁棒关联波动=min({_fmt(selected.low_quantile_excess_total)}, "
        f"{_fmt(selected.high_quantile_shortage_total)})={_fmt(_quantile_level_quantity(selected))}，"
        f"分位数鲁棒结论={'成立' if selected.quantile_level_is_smoothing else '不成立'}。"
        f"低峰滑动窗口={_format_window_deviations(selected.low_window_excesses, '超额')}，"
        f"最佳低峰窗口超额={_fmt(selected.low_window_excess_total)}；"
        f"高峰滑动窗口={_format_window_deviations(selected.high_window_shortages, '缺口')}，"
        f"最佳高峰窗口缺口={_fmt(selected.high_window_shortage_total)}；"
        f"滑动窗口关联波动=min({_fmt(selected.low_window_excess_total)}, "
        f"{_fmt(selected.high_window_shortage_total)})={_fmt(_window_level_quantity(selected))}，"
        f"滑动窗口结论={'成立' if selected.window_level_is_smoothing else '不成立'}。"
        f"低峰反事实预测值={_fmt(selected.previous_low_forecast)}，"
        f"低峰预测增量总和={_fmt(selected.low_forecast_increment_total)}；"
        f"高峰反事实预测值={_fmt(selected.previous_high_forecast)}，"
        f"高峰预测减量总和={_fmt(selected.high_forecast_decrement_total)}；"
        f"反事实预测关联波动=min({_fmt(selected.low_forecast_increment_total)}, "
        f"{_fmt(selected.high_forecast_decrement_total)})={_fmt(_forecast_level_quantity(selected))}，"
        f"反事实预测结论={'成立' if selected.forecast_level_is_smoothing else '不成立'}。"
        f"证据类型={_evidence_label(selected)}；证据融合裁决={selected.evidence_decision}；"
        f"反证检查={_format_counter_evidence(selected.counter_evidence)}；"
        f"最终平滑数量={_fmt(selected.smooth_quantity)}。"
    )


def _batch_level_quantity(candidate: CandidateEvaluation) -> float:
    return min(candidate.low_increment_total, candidate.high_decrement_total)


def _day_level_quantity(candidate: CandidateEvaluation) -> float:
    return min(candidate.low_daily_excess_total, candidate.high_daily_shortage_total)


def _cumulative_level_quantity(candidate: CandidateEvaluation) -> float:
    return min(
        candidate.low_cumulative_excess_total,
        candidate.high_cumulative_shortage_total,
    )


def _matching_level_quantity(candidate: CandidateEvaluation) -> float:
    return candidate.matched_quantity


def _quantile_level_quantity(candidate: CandidateEvaluation) -> float:
    return min(candidate.low_quantile_excess_total, candidate.high_quantile_shortage_total)


def _window_level_quantity(candidate: CandidateEvaluation) -> float:
    return min(candidate.low_window_excess_total, candidate.high_window_shortage_total)


def _forecast_level_quantity(candidate: CandidateEvaluation) -> float:
    return min(
        candidate.low_forecast_increment_total,
        candidate.high_forecast_decrement_total,
    )


def _evidence_label(candidate: CandidateEvaluation) -> str:
    labels = []
    if candidate.batch_level_is_smoothing:
        labels.append("批次整体")
    if candidate.day_level_is_smoothing:
        labels.append("批次内局部")
    if candidate.cumulative_level_is_smoothing:
        labels.append("累计偏差")
    if candidate.matching_level_is_smoothing:
        labels.append("供需匹配")
    if candidate.quantile_level_is_smoothing:
        labels.append("分位数鲁棒")
    if candidate.window_level_is_smoothing:
        labels.append("滑动窗口")
    if candidate.forecast_level_is_smoothing:
        labels.append("反事实预测")
    return "+".join(labels) if labels else "无"


def _format_counter_evidence(counter_evidence: Iterable[str]) -> str:
    items = list(counter_evidence)
    if not items:
        return "无强反证"
    return "、".join(items)


def _format_batch_names(batches: Iterable[Batch]) -> str:
    items = list(batches)
    if not items:
        return "无"
    return "、".join(batch.name for batch in items)


def _format_batch_brief(batch: Batch) -> str:
    return (
        f"{batch.name}({batch.label},{batch.start_date}至{batch.end_date},"
        f"均值{_fmt(batch.avg)})"
    )


def _format_batch_detail(batch: Batch) -> str:
    return (
        f"{batch.name}[{batch.label},{batch.start_date}至{batch.end_date},"
        f"订货量={_format_daily_orders(batch)},均值={_fmt(batch.avg)}]"
    )


def _format_daily_orders(batch: Batch) -> str:
    return (
        "["
        + ",".join(
            f"{order_date}:{_fmt(order_num)}"
            for order_date, order_num in zip(batch.dates, batch.order_nums)
        )
        + "]"
    )


def _format_day_deviations(
    deviations: Iterable[DayDeviation],
    delta_label: str,
) -> str:
    items = list(deviations)
    if not items:
        return "无"
    return (
        "["
        + ",".join(
            f"{item.order_date}(订货量{_fmt(item.order_num)},{delta_label}{_fmt(item.delta)})"
            for item in items
        )
        + "]"
    )


def _format_match_pairs(matches: Iterable[MatchPair]) -> str:
    items = list(matches)
    if not items:
        return "无"
    return (
        "["
        + ",".join(
            f"{item.low_date}->{item.high_date}(匹配{_fmt(item.quantity)})"
            for item in items
        )
        + "]"
    )


def _format_window_deviations(
    windows: Iterable[WindowDeviation],
    delta_label: str,
) -> str:
    items = list(windows)
    if not items:
        return "无"
    return (
        "["
        + ",".join(
            f"{item.start_date}至{item.end_date}"
            f"(订货量{_format_number_list(item.order_nums)},"
            f"{delta_label}{_fmt(item.delta_total)})"
            for item in items
        )
        + "]"
    )


def _format_number_list(values: Iterable[float]) -> str:
    return "[" + ",".join(_fmt(value) for value in values) + "]"


def _mean(values: Iterable[float]) -> float:
    items = list(values)
    return sum(items) / len(items)


def _to_float(value: Any, field_name: str) -> float:
    try:
        number = float(value)
    except (TypeError, ValueError) as exc:
        raise ValueError(f"{field_name} must be numeric") from exc
    if not math.isfinite(number):
        raise ValueError(f"{field_name} must be finite")
    return number


def _to_int(value: Any, field_name: str) -> int:
    try:
        return int(value)
    except (TypeError, ValueError) as exc:
        raise ValueError(f"{field_name} must be integer-like") from exc


def _clean_number(value: float) -> int | float:
    if abs(value - round(value)) < 1e-9:
        return int(round(value))
    return round(value, 6)


def _fmt(value: float | int) -> str:
    cleaned = _clean_number(float(value))
    if isinstance(cleaned, int):
        return str(cleaned)
    return f"{cleaned:.6f}".rstrip("0").rstrip(".")


def _main(argv: list[str] | None = None) -> int:
    # parser = argparse.ArgumentParser(description="Detect low-to-high order smoothing from ODPS data.")
    # parser.add_argument("--today", help="ODPS ds partition date, yyyymmdd. Defaults to today.")
    # parser.add_argument(
    #     "--today90",
    #     help="Start date for the 90-day lookback window, yyyymmdd. Defaults to today - 90 days.",
    # )
    # parser.add_argument("--lookback", type=int, default=3)
    # parser.add_argument("--significant-ratio", type=float, default=0.1)
    # parser.add_argument("--min-abs-delta", type=float, default=0.0)
    # parser.add_argument(
    #     "--output-table",
    #     required=True,
    #     default="argo_2.dwd_jxc_algo_material_smooth_order_result_df",
    #     help="ODPS result table to write. Existing ds partition will be replaced.",
    # )
    # args = parser.parse_args(argv)

    today = args['today']
    today90 = args['today-90']
    lookback = 3
    significant_ratio = 0.1
    min_abs_delta = 0.0
    output_table = "argo_2.dwd_jxc_algo_material_smooth_order_result_df"
    try:
        result_df = main(
            today=today,
            today90=today90,
            lookback=lookback,
            significant_ratio=significant_ratio,
            min_abs_delta=min_abs_delta,
            output_table=output_table,
            return_dataframe=True,
        )
    except Exception as exc:
        raise SystemExit(f"命令行执行失败：{exc}") from exc
    print(
        f"已写入ODPS表{args.output_table}，"
        f"分区ds={_normalize_date_range(args.today, args.today90)[0]}，"
        f"记录数={len(result_df)}"
    )
    return 0

# python3 smooth_order.py --today "20260705" --output-table "argo_2_dev.dwd_jxc_algo_material_smooth_order_result_df"
if __name__ == "__main__":
    raise SystemExit(_main())
