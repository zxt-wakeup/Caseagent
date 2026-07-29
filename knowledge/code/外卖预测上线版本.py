from __future__ import annotations

import argparse
import datetime
from dataclasses import dataclass
from typing import Iterable

import lightgbm as lgb
import numpy as np
import pandas as pd
from lightgbm.sklearn import LGBMRegressor
from odps import ODPS

@dataclass
class SplitBoundary:
    train_end: int
    valid_start: int
    valid_end: int
    test_start: int
    test_end: int

def fetch(sql):
    o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd',
            # 登陆账号
            secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB',
            # 登陆密码
            project='uat',
            # odps上的项目名称
            endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')  # 官方提供的接口
    # table = self.conf.get(section="input_table", option="history_recommend")
    # 获取取数表
    data = []
    with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
        data = reader.to_pandas()
    get_df = pd.DataFrame(data)
    return get_df

def insert1(result: list, partition: str, table: str):
    o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd',
             # 登陆账号
             secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB',
             # 登陆密码
             project='uat',
             # odps上的项目名称
             endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')  # 官方提供的接口
    table = o.get_table(table)
    # table = o.get_table('alg_prd_dev.src_feishu_extract_material_recommend_check_df')
    table.delete_partition(partition, if_exists=True)
    o.write_table(table, result, partition=partition, create_partition=True)
    
def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="销量预测（LightGBM + 8天迭代预测）")
    parser.add_argument("--input1", type=str, default=None, help="Component input port 1.")
    parser.add_argument("--input2", type=str, default=None, help="Component input port 2.")
    parser.add_argument("--input3", type=str, default=None, help="Component input port 3.")
    parser.add_argument("--input4", type=str, default=None, help="Component input port 4.")

    # 组件输出
    # - OSS输出
    # 组件的输出端口1和输出端口2是两个OSS输出端口，可以用于下游的使用OSS路径作为输入的组件。
    # 配置组件输出任务输出路径，对应的输出目录会被挂载到 /ml/output/ 下。
    # 组件的输出端口 "OSS输出-1"和"OSS输出-2"，分别对应子目录/ml/output/output1 和 ml/output/output2。

    # - MaxComputeTable的输出
    # 组件的输出端口3和输出端口4是MaxComputeTable输出.
    # 如果当前的工作空间配置了MaxComputeProject项目，则组件传递一个临时表URI给到脚本。
    # 例如 python main.py --output3 odps://<some-project-name>/tables/<output-table-name>
    # 用户的代码可以构建对应的表，写出数据到对应表，然后通过组件连线将表传递给到下游组件。
    parser.add_argument("--output1", type=str, default=None, help="Output OSS port 1.")
    parser.add_argument("--output2", type=str, default=None, help="Output OSS port 2.")
    parser.add_argument("--output3", type=str, default=None, help="Output MaxComputeTable 1.")
    parser.add_argument("--output4", type=str, default=None, help="Output MaxComputeTable 2.")
    parser.add_argument("--bizdate",  default=20260202, help="业务日期，格式 YYYYMMDD")
    parser.add_argument("--output_table",  default='alg_prd.dwd_store_tk_dish_qty_log_df', help="MaxCompute输出表名，格式 odps://<project-name>/tables/<table-name>")

    # parser.add_argument("--input-csv", required=True, help="训练数据 CSV，需包含 qty/ds/store_code/dish")
    # parser.add_argument("--weather-csv", required=True, help="未来天气 CSV，需包含 store_code/ds/day_weather_code/night_weather_code/day_air_temperature/night_air_temperature")
    # parser.add_argument("--output-forecast", default="forecast_next_8d.csv", help="8天预测输出路径")
    # parser.add_argument("--output-model", default="type_model.pkl", help="模型输出路径")
    args, _ = parser.parse_known_args()

    return args


def generate_lag_features(
    df: pd.DataFrame,
    group_cols: list[str],
    target_col: str,
    lag_periods: Iterable[int],
    date_col: str = "ds",
) -> pd.DataFrame:
    out = df.sort_values([*group_cols, date_col]).copy()
    for lag in list(lag_periods):
        out[f"{target_col}_lag_{lag}"] = out.groupby(group_cols)[target_col].shift(lag)
    return out


def generate_rolling_features(
    df: pd.DataFrame,
    group_cols: list[str],
    target_col: str,
    window_sizes: list[int],
    functions: list[str],
    date_col: str = "ds",
) -> pd.DataFrame:
    out = df.sort_values([*group_cols, date_col]).copy()
    grouped = out.groupby(group_cols)[target_col]
    for window in window_sizes:
        for func in functions:
            col = f"{target_col}_rolling_{window}d_{func}"
            out[col] = grouped.shift(1).rolling(window=window).agg(func)
    return out


def add_calendar_features(df: pd.DataFrame, date_col: str = "ds") -> pd.DataFrame:
    out = df.copy()
    dt = pd.to_datetime(out[date_col].astype(str), format="%Y%m%d")
    out["wk"] = dt.dt.dayofweek + 1
    out["day_of_month"] = dt.dt.day
    out["month"] = dt.dt.month
    out["is_weekend"] = (out["wk"] >= 6).astype(int)
    return out


def build_boundaries(bizdate: str) -> SplitBoundary:
    base = datetime.datetime.strptime(str(bizdate), "%Y%m%d")
    return SplitBoundary(
        train_end=int((base + datetime.timedelta(days=-14)).strftime("%Y%m%d")),
        valid_start=int((base + datetime.timedelta(days=-13)).strftime("%Y%m%d")),
        valid_end=int((base + datetime.timedelta(days=-7)).strftime("%Y%m%d")),
        test_start=int((base + datetime.timedelta(days=-6)).strftime("%Y%m%d")),
        test_end=int(base.strftime("%Y%m%d")),
    )


def bias_rate(y_true: np.ndarray, y_pred: np.ndarray) -> float:
    mask = y_true > 0
    y_true = y_true[mask]
    y_pred = y_pred[mask]
    if y_true.size == 0:
        return float("nan")
    return np.abs(y_true - y_pred).sum() / y_true.sum()


def badcase_rate(y_true: np.ndarray, y_pred: np.ndarray) -> float:
    mask = y_true > 0
    y_true = y_true[mask]
    y_pred = y_pred[mask]
    if y_true.size == 0:
        return float("nan")
    abs_err = np.abs(y_true - y_pred)
    return ((abs_err > 5) & (abs_err / y_true > 0.2)).mean()


def prepare_features(df: pd.DataFrame) -> pd.DataFrame:
    out = df.copy()
    out = add_calendar_features(out)
    out = generate_lag_features(out, ["store_code", "dish"], "qty", range(1, 15))
    out = generate_rolling_features(out, ["store_code", "dish"], "qty", [3, 7, 14], ["mean", "std", "min", "max"])

    # if "avg_temp" not in out.columns:
    #     out["avg_temp"] = (out["day_air_temperature"].fillna(0) + out["night_air_temperature"].fillna(0)) / 2.0
    # if "diurnal_temp_diff" not in out.columns:
    #     out["diurnal_temp_diff"] = out["day_air_temperature"].fillna(0) - out["night_air_temperature"].fillna(0)
    # if "is_bad_weather" not in out.columns:
    #     out["is_bad_weather"] = out["day_weather_code"].astype(str).isin(["04", "07", "08", "09", "10", "11"]).astype(int)
    for j in ["day_air_temperature","night_air_temperature"]:
        out[j] = out[j].astype(float)
    out['num_residence'] = out['num_residence'].astype(float)
    out["avg_temp"] = (out["day_air_temperature"].fillna(0) + out["night_air_temperature"].fillna(0)) / 2.0
    out["diurnal_temp_diff"] = out["day_air_temperature"].fillna(0) - out["night_air_temperature"].fillna(0)
    out["is_bad_weather"] = out["day_weather_code"].astype(str).isin(["04", "07", "08", "09", "10", "11"]).astype(int)
    lag_cols = [c for c in out.columns if c.startswith("qty_lag_")]
    rolling_cols = [c for c in out.columns if c.startswith("qty_rolling_")]
    out[lag_cols + rolling_cols] = out[lag_cols + rolling_cols].fillna(0.0)
    return out


def fit_two_stage_model(df_feat: pd.DataFrame, bizdate: str):
    bd = build_boundaries(bizdate)
    df_feat["ds"] = df_feat["ds"].astype(int)

    df_train = df_feat[df_feat["ds"] <= bd.train_end].copy()
    df_valid = df_feat[(df_feat["ds"] >= bd.valid_start) & (df_feat["ds"] <= bd.valid_end)].copy()
    df_test = df_feat[(df_feat["ds"] >= bd.test_start) & (df_feat["ds"] <= bd.test_end)].copy()

    base_cols = [
        "store_code", "dish_code", "dish", "city", "province", "wk", "type", "dish_type",
        "day_weather_code", "night_weather_code", "day_air_temperature", "night_air_temperature",
        "num_residence", "num_school", "num_shopping", "num_catering", "num_sights",
        "avg_temp", "diurnal_temp_diff", "is_bad_weather", "day_of_month", "is_weekend", "month",
    ]
    lag_cols = [c for c in df_feat.columns if c.startswith("qty_lag_")]
    rolling_cols = [c for c in df_feat.columns if c.startswith("qty_rolling_")]
    feat_cols = [c for c in base_cols if c in df_feat.columns] + lag_cols + rolling_cols
    cat_cols = [c for c in ["store_code", "dish_code", "dish", "city", "province", "wk", "type", "dish_type", "day_weather_code", "night_weather_code", "month", "is_weekend"] if c in feat_cols]

    for c in cat_cols:
        for part in (df_train, df_valid, df_test):
            part[c] = part[c].astype("category")

    model_stage1 = LGBMRegressor(
        objective="regression",
        n_estimators=4000,
        learning_rate=0.01,
        num_leaves=127,
        min_child_samples=50,
        subsample=0.85,
        colsample_bytree=0.85,
        reg_alpha=0.1,
        reg_lambda=0.2,
        random_state=42,
        n_jobs=8,
    )

    model_stage1.fit(
        df_train[feat_cols],
        df_train["qty"],
        eval_set=[(df_valid[feat_cols], df_valid["qty"])],
        eval_metric="l1",
        categorical_feature=cat_cols,
        callbacks=[lgb.early_stopping(200), lgb.log_evaluation(200)],
    )
    best_iter = model_stage1.best_iteration_
    # 预测并打印综合偏差
    pred_valid = np.clip(model_stage1.predict(df_valid[feat_cols]), 0, None)
    print(f"VALID(7d) 综合偏差率={bias_rate(df_valid['qty'].to_numpy(), pred_valid):.6f}")
    print(f"VALID(7d) 综合badcase={badcase_rate(df_valid['qty'].to_numpy(), pred_valid):.6f}")

    train_valid = pd.concat([df_train, df_valid,df_test], ignore_index=True)
    import gc
    del df_train, df_valid
    gc.collect()
    for c in cat_cols:
        train_valid[c] = train_valid[c].astype("category")

    final_model = LGBMRegressor(
        objective="regression",
        n_estimators=max(int(best_iter), 1),
        learning_rate=0.01,
        num_leaves=127,
        min_child_samples=50,
        subsample=0.85,
        colsample_bytree=0.85,
        reg_alpha=0.1,
        reg_lambda=0.2,
        random_state=42,
        n_jobs=8,
    )
    final_model.fit(train_valid[feat_cols], train_valid["qty"], categorical_feature=cat_cols)

    pred_test = np.clip(final_model.predict(df_test[feat_cols]), 0, None)
    print(f"best_iteration={best_iter}")
    print(f"TEST(7d) 综合偏差率={bias_rate(df_test['qty'].to_numpy(), pred_test):.6f}")
    print(f"TEST(7d) 综合badcase={badcase_rate(df_test['qty'].to_numpy(), pred_test):.6f}")

    return final_model, feat_cols, cat_cols


def iterative_forecast_next_8d(
    history_feat: pd.DataFrame,
    weather_future: pd.DataFrame,
    model: LGBMRegressor,
    feat_cols: list[str],
    cat_cols: list[str],
) -> pd.DataFrame:
    df_new = history_feat.copy()

    for c in cat_cols:
        df_new[c] = df_new[c].astype("category")


    base = datetime.datetime.strptime(str(df_new["ds"].max()), "%Y%m%d")
    remain_start=int((base + datetime.timedelta(days=-30)).strftime("%Y%m%d"))
    df_new = df_new[df_new["ds"]>=remain_start] # 只保留最近30天数据，减少内存占用
    import gc 
    del history_feat
    gc.collect()
    static_cols = ["dish_code", "dish", "city", "province", "type", "dish_type", "num_residence", "num_school", "num_shopping", "num_catering", "num_sights"]
    grp_cols = ["store_code", "dish"]

    weather_key = weather_future.copy()
    for j in ["day_air_temperature","night_air_temperature"]:
        weather_key[j] = weather_key[j].astype(float)
    weather_key["ds"] = weather_key["ds"].astype(int)
    weather_key['store_code'] = weather_key['store_code'].astype(int).astype(str)
    df_new['store_code'] = df_new['store_code'].astype(int).astype(str)
    pred_rows = []
    for _ in range(8):
        max_ds = int(df_new["ds"].max())
        pred_ds = int((datetime.datetime.strptime(str(max_ds), "%Y%m%d") + datetime.timedelta(days=1)).strftime("%Y%m%d"))

        cols = list(dict.fromkeys(grp_cols + static_cols))
        latest = (
            df_new.sort_values("ds")
            .groupby(grp_cols, as_index=False)
            .tail(1)[cols]
            .drop_duplicates(grp_cols)
        )
        latest["ds"] = pred_ds

        one_day = latest.merge(weather_key, on=["store_code", "ds"], how="left")
        one_day["qty"] = np.nan

        df_new = pd.concat([df_new, one_day], ignore_index=True)
        df_new = prepare_features(df_new)

        mask = df_new["ds"] == pred_ds
        x_pred = df_new.loc[mask, feat_cols].copy()
        for c in cat_cols:
            x_pred[c] = x_pred[c].astype("category")

        y_pred = np.clip(model.predict(x_pred), 0, None)
        df_new.loc[mask, "qty"] = y_pred
        pred_rows.append(df_new.loc[mask, ["store_code", "dish_code", "dish", "ds", "qty"]])

    return pd.concat(pred_rows, ignore_index=True)

def get_train_data(input_csv=None,bizdate=None) -> pd.DataFrame:
    # if input_csv is None:
    #     input_csv=r"D:\hdl_data\forecast_future_sales_feat0302_add1.csv"
    #     input_csv=r"D:\vs_code\small.csv"
    # df = pd.read_csv(input_csv)
    # df = df[(df['ds']>=20251101) & (df['ds']<=20260202)]
    # bizdate = '20231203'
    bizdate_low_90 = str(datetime.datetime.strptime(str(bizdate), '%Y%m%d') + datetime.timedelta(days=-120))[0:10].replace('-', '')
    start_date = bizdate_low_90
    end_date = bizdate
    print(f"查询日期范围: {start_date} - {end_date}")
    sql = f"""
    WITH base AS 
    (
        SELECT  store_code
                ,dish_code
                ,dish_unicode AS dish
                ,area_city_id AS city
                ,pro_id AS province
                ,day_of_week AS wk
                ,dish_category_code AS type
                ,dish_type
                ,sale_quantity AS qty
                ,ds
        FROM    alg_prd.ods_takeaway_forecast_dish_fix_di
        WHERE   ds >= {start_date}
        AND     ds <={end_date}
        AND     dish_type IS NOT NULL
        AND     store_code IS NOT NULL
        AND     dish_unicode <> '1'
    )
    ,weather AS 
    (
        SELECT  store_code
                ,ds
                ,CASE   WHEN day_weather = '雾' THEN '18'
                        WHEN day_weather = '大雨' THEN '09'
                        WHEN day_weather = '中雨' THEN '08'
                        WHEN day_weather = '大暴雨' THEN '11'
                        WHEN day_weather = '阵雨' THEN '03'
                        WHEN day_weather = '多云' THEN '01'
                        WHEN day_weather = '晴' THEN '00'
                        WHEN day_weather = '小雨' THEN '07'
                        WHEN day_weather = '阴' THEN '02'
                        WHEN day_weather = '暴雨' THEN '10'
                        WHEN day_weather = '雷阵雨' THEN '04'
                        ELSE day_weather_code
                END AS day_weather_code
                ,day_air_temperature
                ,CASE   WHEN night_weather = '雾' THEN '18'
                        WHEN night_weather = '大雨' THEN '09'
                        WHEN night_weather = '中雨' THEN '08'
                        WHEN night_weather = '大暴雨' THEN '11'
                        WHEN night_weather = '阵雨' THEN '03'
                        WHEN night_weather = '多云' THEN '01'
                        WHEN night_weather = '晴' THEN '00'
                        WHEN night_weather = '小雨' THEN '07'
                        WHEN night_weather = '阴' THEN '02'
                        WHEN night_weather = '暴雨' THEN '10'
                        WHEN night_weather = '雷阵雨' THEN '04'
                        ELSE night_weather_code
                END AS night_weather_code
                ,night_air_temperature
        FROM    alg_prd.ods_future_weather_week_di
        WHERE   ds >= {start_date}
    )
    ,poi AS 
    (
        SELECT  store_code
                ,NVL(num_residence,0) AS num_residence
                ,IF(NVL(num_school,0) >= 1,1,0) AS num_school
                ,IF(NVL(num_shopping,0) >= 1,1,0) AS num_shopping
                ,CASE   WHEN NVL(num_catering,0) > 0 AND NVL(num_catering,0) <= 5 THEN 1
                        WHEN NVL(num_catering,0) > 5 AND NVL(num_catering,0) <= 10 THEN 2
                        WHEN NVL(num_catering,0) > 10 AND NVL(num_catering,0) <= 15 THEN 3
                        WHEN NVL(num_catering,0) > 15 AND NVL(num_catering,0) <= 20 THEN 4
                        WHEN NVL(num_catering,0) > 20 AND NVL(num_catering,0) <= 25 THEN 5
                        WHEN NVL(num_catering,0) > 25 AND NVL(num_catering,0) <= 30 THEN 6
                        WHEN NVL(num_catering,0) > 30 AND NVL(num_catering,0) <= 35 THEN 7
                        WHEN NVL(num_catering,0) > 35 AND NVL(num_catering,0) <= 40 THEN 8
                        WHEN NVL(num_catering,0) > 40 AND NVL(num_catering,0) <= 45 THEN 9
                        WHEN NVL(num_catering,0) > 45 THEN 0
                        ELSE 0
                END AS num_catering
                ,CASE   WHEN NVL(num_sights,0) = 0 THEN 0
                        WHEN NVL(num_sights,0) = 1 THEN 1
                        WHEN NVL(num_sights,0) = 2 THEN 2
                        WHEN NVL(num_sights,0) = 3 THEN 3
                        WHEN NVL(num_sights,0) = 4 THEN 4
                        WHEN NVL(num_sights,0) >= 5 THEN 5
                        ELSE 0
                END AS num_sights
        FROM    alg_prd.ods_store_poi_features_df
        WHERE   ds = '20240710'
    )SELECT  b.*
            ,w.day_weather_code
            ,w.day_air_temperature
            ,w.night_weather_code
            ,w.night_air_temperature
            ,p.num_residence
            ,p.num_school
            ,p.num_shopping
            ,p.num_catering
            ,p.num_sights
            ,CAST((NVL(w.day_air_temperature,0) + NVL(w.night_air_temperature,0)) / 2.0 AS DOUBLE) AS avg_temp
            ,CAST(NVL(w.day_air_temperature,0) - NVL(w.night_air_temperature,0) AS DOUBLE) AS diurnal_temp_diff
            ,CASE   WHEN w.day_weather_code IN ('07','08','09','10','11','04') THEN 1
                    ELSE 0
            END AS is_bad_weather
    FROM    base b
    LEFT JOIN weather w
    ON      b.store_code = w.store_code
    AND     b.ds = w.ds
    LEFT JOIN poi p
    ON      b.store_code = p.store_code
    ;
    """
    print(sql)
    t1 = datetime.datetime.now()
    # df = fetch(sql)
    # df = pd.read_csv("/data/huangzeyi/dwd_store_tk_dish_feature_df.csv")
    df = pd.read_csv("/data/huangzeyi/dwd_store_tk_dish_feature_df.csv",dtype={'dish': 'string','store_code': 'string','dish_code': 'string'})    
    print(df.info())
    print(f"数据查询完成，耗时 {(datetime.datetime.now() - t1).total_seconds():.2f} 秒，记录数: {len(df)}")
    return df

def get_weather_data(weather_csv=None,bizdate='20260301') -> pd.DataFrame:
    sql = f"""SELECT  store_code
            ,ds
            ,CASE   WHEN day_weather = '雾' THEN '18'
                    WHEN day_weather = '大雨' THEN '09'
                    WHEN day_weather = '中雨' THEN '08'
                    WHEN day_weather = '大暴雨' THEN '11'
                    WHEN day_weather = '阵雨' THEN '03'
                    WHEN day_weather = '多云' THEN '01'
                    WHEN day_weather = '晴' THEN '00'
                    WHEN day_weather = '小雨' THEN '07'
                    WHEN day_weather = '阴' THEN '02'
                    WHEN day_weather = '暴雨' THEN '10'
                    WHEN day_weather = '雷阵雨' THEN '04'
                    ELSE day_weather_code
            END AS day_weather_code
            ,day_air_temperature
            ,CASE   WHEN night_weather = '雾' THEN '18'
                    WHEN night_weather = '大雨' THEN '09'
                    WHEN night_weather = '中雨' THEN '08'
                    WHEN night_weather = '大暴雨' THEN '11'
                    WHEN night_weather = '阵雨' THEN '03'
                    WHEN night_weather = '多云' THEN '01'
                    WHEN night_weather = '晴' THEN '00'
                    WHEN night_weather = '小雨' THEN '07'
                    WHEN night_weather = '阴' THEN '02'
                    WHEN night_weather = '暴雨' THEN '10'
                    WHEN night_weather = '雷阵雨' THEN '04'
                    ELSE night_weather_code
            END AS night_weather_code
            ,night_air_temperature
    FROM    alg_prd.ods_future_weather_week_di
    WHERE   ds >= {bizdate}"""
    weather_csv = fetch(sql)
    return weather_csv


def build_qty_bounds(df: pd.DataFrame) -> pd.DataFrame:
    """
    计算每个(store_code, dish)的历史销量上下界
    """
    grp_cols = ["store_code", "dish"]
    bounds = (
        df.groupby(grp_cols)["qty"]
        .agg(hist_min="min", hist_max="max")
        .reset_index()
    )
    return bounds
def apply_clip_with_stats(forecast: pd.DataFrame, bounds: pd.DataFrame) -> pd.DataFrame:
    """
    按历史min/max做clip，并输出clip统计
    """
    grp_cols = ["store_code", "dish"]

    # join上下界
    df = forecast.merge(bounds, on=grp_cols, how="left")

    # 原始预测
    df["qty_raw"] = df["qty"]

    # clip
    df["qty"] = np.where(
        df["qty"] > df["hist_max"], df["hist_max"],
        np.where(df["qty"] < df["hist_min"], df["hist_min"], df["qty"])
    )

    # 标记是否被clip
    df["is_clip"] = (df["qty"] != df["qty_raw"]).astype(int)

    # 统计信息
    total_cnt = len(df)
    clip_cnt = df["is_clip"].sum()
    clip_ratio = clip_cnt / total_cnt if total_cnt > 0 else 0

    print(f"[CLIP] 总样本数: {total_cnt}")
    print(f"[CLIP] 被clip数量: {clip_cnt}")
    print(f"[CLIP] clip比例: {clip_ratio:.4f}")

    # 可选：区分上下clip
    up_clip = (df["qty_raw"] > df["hist_max"]).sum()
    down_clip = (df["qty_raw"] < df["hist_min"]).sum()
    print(f"[CLIP] 上界clip: {up_clip}, 下界clip: {down_clip}")
    df.pop("qty_raw")
    df.pop("is_clip")
    df.pop("hist_min")
    df.pop("hist_max")
    return df


def main() -> None:
    args = parse_args()
    df = get_train_data(bizdate=args.bizdate)
    weather = get_weather_data(bizdate=args.bizdate)
    output_forecast = 'forecast_next_8d.csv'
    output_model = 'type_model.pkl'
    df = prepare_features(df)

    # 1. 构建历史上下界
    bounds = build_qty_bounds(df)


    model, feat_cols, cat_cols = fit_two_stage_model(df, args.bizdate)


    # 2. 做预测
    forecast = iterative_forecast_next_8d(df, weather, model, feat_cols, cat_cols)

    # 3. clip兜底
    forecast = apply_clip_with_stats(forecast, bounds)

    # 4.仅保留 最近一天有值的数
    store_dish  = df[df['ds']==df['ds'].max()][['store_code','dish']].drop_duplicates()
    forecast = forecast.merge(store_dish, on=['store_code', 'dish'], how='inner')
    forecast["calc_log"] = ""
    forecast["version"] = f"type_model_{args.bizdate}.pkl"

    forecast.to_csv(output_forecast, index=False)
    insert1(forecast.values.tolist(), partition=f"ds={args.bizdate},model=lgbv1", table=args.output_table)
    import joblib

    joblib.dump(model, output_model)
    print(f"模型已保存: {output_model}")
    print(f"未来8天预测已保存: {output_forecast}")


if __name__ == "__main__":
    main()
