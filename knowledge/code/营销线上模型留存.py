import lightgbm as lgbm

import pandas as pd
import numpy as np
from datetime import datetime
import gc
import time
from deep_fm_forecast import main
# 获取参数
import argparse
from deep_fm_forecast_v1 import main as main_v1
from uplift_lgb_smodel_v1 import get_new_mem_uplift_value_v1
from uplift_lgb_smodel_v2 import get_new_mem_uplift_value_v2


def parse_args():
    """解析给到脚本的arguments."""
    parser = argparse.ArgumentParser(description="PythonV2 component script example.")

    # 从上游连线输入当前组件端口的输入，会通过arguments的方式传递给到执行的脚本

    # 1. 组件输入
    # - OSS的输入:
    # 来自上游组件的OSS输入，会被挂载到脚本执行的节点上， 然后挂载后的文件路径，会arguments的形式，传递给到运行的脚本。
    # 例如 "python main.py --input1 /ml/input/data/input1 "

    # - MaxComputeTable的输入:
    # MaxComputeTable的输入不支持挂载，对应的Table信息会以URI的形式，作为arguments传递给到运行脚本
    # 例如 "python main.py --input1 odps://some-project-name/tables/table
    # 对于ODPS URI形式输入，可以用示例的parse_odps_url函数解析出对应的元信息。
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
    parser.add_argument("--hh", type=str, required=False, help='hh')
    parser.add_argument("--today", type=str, required=False, help='today')
    args, _ = parser.parse_known_args()
    return args


# try:
args = parse_args()
hh = args.hh
today_new = args.today
# hh = '17'
# today_new = '20250620'
# hh = '08'
# today_new = '20251120'
# except:
#     hh= '12'
#     print('auto get variable fail')
print(f'hh is {hh}')
print(f'today_new is {today_new}')

# 获取日期 需要改成传参的方式
today = datetime.today()

# 格式化为 YYYYMMDD 格式
# formatted_date = today.strftime('%Y%m%d')
# formatted_date2 = today.strftime('%Y-%m-%d')
formatted_date = today_new
formatted_date2 = today_new[:4] + '-' + today_new[4:6] + '-' + today_new[6:]
from odps import ODPS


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


def timing_decorator(func):
    def wrapper(*args, **kwargs):
        start_time = time.time()  # 记录函数开始时间
        result = func(*args, **kwargs)  # 执行函数
        end_time = time.time()  # 记录函数结束时间
        print(f"Function {func.__name__} took {end_time - start_time:.6f} seconds to execute.")
        return result

    return wrapper


def add_coupon_mess(X_test1, coupon_max_reduce=None, coupon_discount=None, coupon_type=None):
    # 处理 coupon_discount
    if coupon_discount is None:
        X_test1['coupon_discount'] = 8.0
        print(f"coupon_discount use default: 8.0")
    else:
        X_test1['coupon_discount'] = coupon_discount
        print(f"coupon_discount use tranfer: {coupon_discount}")

    # 处理 coupon_type
    if coupon_type is None:
        X_test1['coupon_type'] = 6
        print(f"coupon_type use default: 6")
    else:
        X_test1['coupon_type'] = coupon_type
        print(f"coupon_type use tranfer: {coupon_type}")

    # 处理 coupon_max_reduce
    if coupon_max_reduce is None:
        X_test1['coupon_max_reduce'] = 40.0
        print(f"coupon_max_reduce use default: 40.0")
    else:
        X_test1['coupon_max_reduce'] = coupon_max_reduce
        print(f"coupon_max_reduce use tranfer: {coupon_max_reduce}")

    return X_test1


@timing_decorator
def get_new_mem_uplift_value(data, coupon_max_reduce=None, coupon_discount=None, coupon_type=None, model_id=None):
    data = data_process(data)
    # 不同模型的路由
    if model_id == 1:
        path_model = './model/model_message_model1.txt'
        columns_name = './model/columns_message_model1.txt'
    else:
        path_model = './model/model_v4.txt'
        columns_name = './model/columns_v4.txt'
    print(f'use model path{path_model} \n use columns imformation path{columns_name}')
    print('model_id', model_id)
    lgbm_model = lgbm.Booster(model_file=path_model)
    # 从文件中加载列名
    train_col = pd.read_csv(columns_name, header=None)[0].values
    train_col = pd.Index(train_col)
    # 先赋予默认发的券 先建立这几列
    data['treatment'] = 1
    data = add_coupon_mess(data, coupon_max_reduce, coupon_discount, coupon_type)

    #
    mbr_id_list = data['mbr_id']
    data_x = data[train_col]

    X_test1 = data_x.copy()  # 计算在有券时候的出单概率
    X_test1['treatment'] = 1
    X_test1 = add_coupon_mess(X_test1, coupon_max_reduce, coupon_discount, coupon_type)

    X_test2 = data_x.copy()  # 计算在无券时候的出单概率
    X_test2['treatment'] = 0
    X_test2[['coupon_discount', 'coupon_max_reduce', 'coupon_type']] = [10, 0, 99]

    y_pred11 = lgbm_model.predict(X_test1, num_iteration=lgbm_model.best_iteration)
    y_pred22 = lgbm_model.predict(X_test2, num_iteration=lgbm_model.best_iteration)
    uplift_score = y_pred11 - y_pred22
    data['uplift'] = uplift_score
    data['t1_value'] = y_pred11
    data['t2_value'] = y_pred22
    return data


def add_f(data):
    data['dayofweek'] = pd.to_datetime(data['send_time_day'], format='%Y%m%d').dt.dayofweek
    return data


@timing_decorator
def data_process(data):
    if 'last_expense_time' in data.columns:
        data.pop('last_expense_time')
    if '_c34' in data.columns:
        data.rename(columns={'_c34': 'if_awaken'}, inplace=True)
    for col in ['is_stu', 'is_emp', 'area_city_id_init', 'area_city_id_usually_city', 'pro_id']:
        if col not in data.columns:
            continue
        data[col] = pd.to_numeric(data[col], errors='coerce')
    for j in data.columns:
        print(f'column {j} nunique is {data[j].nunique()}')
    exclude_columns = ['is_stu', 'is_emp', 'is_hkh', 'is_dish_coupon']
    # 排除掉部分特征
    data = data[[i for i in data.columns if i not in exclude_columns]]
    # 券特征注意处理
    if 'coupon_type' in data.columns:
        data['coupon_type'] = data['coupon_type'].fillna(99)
    if 'is_dish_coupon' in data.columns:
        data['is_dish_coupon'] = data['is_dish_coupon'].fillna(99)
    if 'coupon_discount' in data.columns:
        data['coupon_discount'] = data['coupon_discount'].fillna(10)

    # 其它直接填充
    data = data.fillna(0)
    print(f'null data sum is {data.isna().sum().sum()}')
    data = add_f(data)
    return data


# 获取配置数据
today = formatted_date  # 示例值
hh = str(hh)

# 检查 hh 的长度，如果长度为 1，则在前面添加一个 "0"
if len(hh) == 1:
    hh = "0" + hh
todayhh = str(formatted_date) + str(hh)  # 示例值
print(f'todayhh is {todayhh}')
if hh == '08' or hh == '13':
    batch_num = 1
elif hh == '15':
    batch_num = 2
else:
    batch_num = 3

# SQL语句模板
sql_template = """
SELECT
    a.filter_config_id AS config_id,
    a.file_name,
    b.algorithm_model_code,
    b.filter_method_type,
    b.filter_ratio,
    c.discount_condition_type,
    c.discount_condition_value,
    c.discount_value,
    c.coupon_type,
    a.batch_num
FROM
    udi.src_cdp_package_filter_queen a
LEFT JOIN
    udi.src_cdp_algorithm_filter_config b
ON
    a.filter_config_id = b.id
LEFT JOIN
    udi.src_cdp_coupon_rule_config c
ON
    a.filter_config_id = c.filter_config_id
WHERE
    a.ds = '{todayhh}'
    AND b.ds = '{todayhh}'
    AND c.ds = '{todayhh}'
    AND a.status = 0
    AND a.filter_date = CONCAT(
        SUBSTR('{today}', 1, 4),
        '-',
        SUBSTR('{today}', 5, 2),
        '-',
        SUBSTR('{today}', 7, 2)
    );
"""

# 使用字符串格式化将变量填充到SQL语句中
sql_statement = sql_template.format(today=today, todayhh=todayhh)
# 打印生成的SQL语句
print(sql_statement)
data = fetch(sql_statement)
print(data)
if len(data) != 0:
    method = 3  # 3正式  1 测试
    if method == 1:
        data_path = r"ads_message_uplift_forecast_di.csv"
        # 去掉name
        d1 = {'mbr_id': 'object', 'mbr_level_name': 'float32', 'avg_money': 'float32', 'avg_reduce_money': 'float32',
              'reg_time': 'float32', 'bill_count': 'float32', 'account_money': 'float32', 'bill_count_3': 'float32',
              'account_money_3': 'float32', 'bill_cycle': 'float32', 'dissipate_psd': 'float32', 'if_silent': 'float32',
              'if_lower_price': 'float32', 'max_account_money': 'float32', 'account_money_psd': 'float32',
              'dish_code': 'float32', 'reduce_money': 'float32', 'average_reduce_money': 'float32',
              'bill_pre_pro': 'float32',
              'reduce_money_pro': 'float32', 'max_reduce_money': 'float32', 'coupons_count': 'float32',
              'hx_pro': 'float32',
              'min_coupons': 'float32', 'min_coupons_hx': 'float32', 'min_coupons_hx_pro': 'float32',
              'max_coupons': 'float32',
              'max_coupons_hx': 'float32', 'max_coupons_hx_pro': 'float32', 'if_awaken': 'float32',
              'reduce_money_book_pro': 'float32', 'if_silent_1': 'float32', 'if_silent_2': 'float32',
              'last_m': 'float32',
              'last_q': 'float32', 'last_dw': 'float32', 'last_wk': 'float32', 'df_last_expense_time': 'float32',
              'most_fre_m': 'float32', 'm_ar_times': 'float32', 'most_freq_q': 'float32', 'q_ar_times': 'float32',
              'most_freq_w': 'float32', 'w_ar_times': 'float32', 'avg_discount': 'float32', 'avg_person': 'float32',
              'median_person': 'float32', 'min_account': 'float32', 'max_account': 'float32',
              'median_account': 'float32',
              'min_reduce': 'float32', 'max_reduce': 'float32', 'median_reduce': 'float32', 'avg_discount_2': 'float32',
              'avg_per_discount_2': 'float32', 'avg_per_account_2': 'float32', 'usually_city_times': 'float32',
              'is_qw': 'float32', 'area_city_id_init': 'float32', 'area_city_id_usually': 'float32',
              'pro_id': 'float32',
              'send_time_day': 'int32'}
        total_sample = pd.read_csv(data_path, encoding='gbk', dtype=d1, nrows=1000000)
    elif method == 2:
        t1 = time.time()
        total_sample = pd.read_parquet('feature/feature321.parquet')
        mbr_id = np.load('feature/mbr_id.npy', allow_pickle=True)
        total_sample['mbr_id'] = mbr_id
        t2 = time.time()
        print(t2 - t1)
    elif method == 3:
        d1 = {
            'mbr_id': 'object', 'mbr_level_name': 'float32', 'avg_money': 'float32',
            'avg_reduce_money': 'float32', 'reg_time': 'float32', 'bill_count': 'float32',
            'account_money': 'float32', 'bill_count_3': 'float32', 'account_money_3': 'float32',
            'bill_cycle': 'float32', 'dissipate_psd': 'float32', 'if_silent': 'float32',
            'if_lower_price': 'float32', 'max_account_money': 'float32', 'account_money_psd': 'float32',
            'dish_code': 'float32', 'reduce_money': 'float32', 'average_reduce_money': 'float32',
            'bill_pre_pro': 'float32', 'reduce_money_pro': 'float32', 'max_reduce_money': 'float32',
            'coupons_count': 'float32', 'hx_pro': 'float32', 'min_coupons': 'float32',
            'min_coupons_hx': 'float32', 'min_coupons_hx_pro': 'float32', 'max_coupons': 'float32',
            'max_coupons_hx': 'float32', 'max_coupons_hx_pro': 'float32', 'if_awaken': 'float32',
            'reduce_money_book_pro': 'float32', 'if_silent_1': 'float32', 'if_silent_2': 'float32',
            'last_m': 'float32', 'last_q': 'float32', 'last_dw': 'float32', 'last_wk': 'float32',
            'df_last_expense_time': 'float32', 'most_fre_m': 'float32', 'm_ar_times': 'float32',
            'most_freq_q': 'float32', 'q_ar_times': 'float32', 'most_freq_w': 'float32',
            'w_ar_times': 'float32', 'avg_discount': 'float32', 'avg_person': 'float32',
            'median_person': 'float32', 'min_account': 'float32', 'max_account': 'float32',
            'median_account': 'float32', 'min_reduce': 'float32', 'max_reduce': 'float32',
            'median_reduce': 'float32', 'avg_discount_2': 'float32', 'avg_per_discount_2': 'float32',
            'avg_per_account_2': 'float32', 'usually_city_times': 'float32', 'is_qw': 'float32',
            'area_city_id_init': 'float32', 'area_city_id_usually': 'float32', 'pro_id': 'float32',
            'send_time_day': 'int32'
        }
        # 设置chunksize
        chunk_size = 50000000
        # 初始化保存结果的列表
        all_results = []
        # 记录开始时间
        t1 = time.time()
        # 分块读取CSV文件
        for chunk in pd.read_csv('ads_message_uplift_forecast_di19.csv', dtype=d1, chunksize=chunk_size):
            # 将结果追加到列表中
            all_results.append(chunk)
        # 将所有结果合并为一个DataFrame
        total_sample = pd.concat(all_results, ignore_index=True)
        del all_results
        gc.collect()
        print(total_sample.shape)
        print(total_sample.head())
    else:
        print('wrong method')
    print(total_sample.shape)
    print(total_sample.head())
    print(total_sample.info())
    total_sample = total_sample[['mbr_id', 'mbr_level_name', 'avg_money', 'avg_reduce_money', 'reg_time',
                                 'bill_count', 'account_money', 'bill_count_3', 'account_money_3',
                                 'bill_cycle', 'dissipate_psd', 'if_silent', 'if_lower_price',
                                 'max_account_money', 'account_money_psd', 'dish_code', 'reduce_money',
                                 'average_reduce_money', 'bill_pre_pro', 'reduce_money_pro',
                                 'max_reduce_money', 'coupons_count', 'hx_pro', 'min_coupons',
                                 'min_coupons_hx', 'min_coupons_hx_pro', 'max_coupons', 'max_coupons_hx',
                                 'max_coupons_hx_pro', 'if_awaken', 'reduce_money_book_pro',
                                 'if_silent_1', 'if_silent_2', 'last_m', 'last_q', 'last_dw', 'last_wk',
                                 'df_last_expense_time', 'most_fre_m', 'm_ar_times', 'most_freq_q',
                                 'q_ar_times', 'most_freq_w', 'w_ar_times', 'avg_discount', 'avg_person',
                                 'median_person', 'min_account', 'max_account', 'median_account',
                                 'min_reduce', 'max_reduce', 'median_reduce', 'avg_discount_2',
                                 'avg_per_discount_2', 'avg_per_account_2', 'usually_city_times',
                                 'is_qw', 'send_time_day',
                                 'area_city_id_init', 'area_city_id_usually', 'pro_id',
                                 ]]


    # %%
    @timing_decorator
    def get_mbr_id(file_name):
        data = pd.read_csv(file_name, header=None)
        # 为列赋予名称 'mbr_id'
        data.columns = ['mbr_id']
        # 将 'mbr_id' 列的类型设置为字符串
        data['mbr_id'] = data['mbr_id'].astype(str)
        return data


    @timing_decorator
    def get_feature(total_data, mbr_list):
        data = pd.merge(mbr_list, total_data, on='mbr_id', how='left')
        return data


    @timing_decorator
    def get_uplift(data, coupon_max_reduce, coupon_discount, coupon_type, model_id=None):
        a1 = get_new_mem_uplift_value(data, coupon_max_reduce, coupon_discount, coupon_type, model_id)

        # preprocess
        #     data['uplift'] = np.random.rand(len(data))  # 生成0-1之间的随机数
        return a1


    def select_mbr_new_strategy(data_mbr_id, filter_ratio):
        """
        串行筛选成员函数：先用券模型(Uplift)粗筛，再用广告模型(T1 Value)精筛

        Parameters:
        data_mbr_id: DataFrame, 包含'mbr_id', 't1_value', 'uplift'三列
        filter_ratio: float, 0-100之间的过滤比例，表示最终要保留的成员百分比

        Returns:
        DataFrame: 包含筛选出的成员ID及其对应分数
        """
        # 参数校验
        if filter_ratio <= 0 or filter_ratio > 100:
            raise ValueError("filter_ratio必须在0-100之间")

        required_columns = ['mbr_id', 't1_value', 'uplift']
        if not all(col in data_mbr_id.columns for col in required_columns):
            raise ValueError(f"数据必须包含列: {required_columns}")

        if len(data_mbr_id) == 0:
            return pd.DataFrame(columns=required_columns)

        # 复制数据避免修改原数据
        data = data_mbr_id.copy()

        # 计算各阶段的比例
        final_ratio = filter_ratio / 100.0
        first_stage_ratio = final_ratio + 0.2  # 第一阶段多保留20%

        # 确保比例在合理范围内
        first_stage_ratio = min(first_stage_ratio, 1.0)

        print(f"筛选策略: 总目标保留{filter_ratio}% -> 先用券模型保留{first_stage_ratio * 100:.1f}%，再用广告模型筛选到{filter_ratio}%")

        # 第一阶段：用券模型(Uplift)进行粗筛
        # 按Uplift降序排列，选择前 first_stage_ratio 的用户
        uplift_sorted = data.sort_values('uplift', ascending=False)
        first_stage_count = int(len(data) * first_stage_ratio)
        first_stage_mbr = uplift_sorted.head(first_stage_count)

        print(f"第一阶段: 从{len(data)}人中按Uplift筛选出{len(first_stage_mbr)}人")

        # 第二阶段：用广告模型(T1 Value)进行精筛
        # 在第一阶段结果中，按T1 Value降序排列，选择前 final_ratio 的用户
        t1_sorted = first_stage_mbr.sort_values('t1_value', ascending=False)
        final_count = int(len(data) * final_ratio)
        final_mbr = t1_sorted.head(final_count)

        print(f"第二阶段: 从{len(first_stage_mbr)}人中按T1 Value筛选出{len(final_mbr)}人")

        # 输出筛选统计信息
        print(f"\n筛选完成:")
        print(f"- 原始数据: {len(data)} 人")
        print(f"- 最终结果: {len(final_mbr)} 人 (目标: {filter_ratio}%)")
        print(f"- Uplift范围: [{final_mbr['uplift'].min():.4f}, {final_mbr['uplift'].max():.4f}]")
        print(f"- T1 Value范围: [{final_mbr['t1_value'].min():.4f}, {final_mbr['t1_value'].max():.4f}]")

        return final_mbr


    @timing_decorator
    def select_mbr(data, filter_method_type, filter_ratio):
        """ 根据 data中uplift列排序后进行筛选
        filter_method_type筛选方式类型
        1：前
        2：后
        3：中间
        4：随机
        filter_ratio比例
        1-100
    """
        # 将filter_ratio转换为比例
        ratio = filter_ratio / 100
        # 根据uplift降序排列
        sorted_data = data.sort_values('uplift', ascending=False)
        if filter_method_type == 1:
            # 前filter_ratio%
            n = int(len(sorted_data) * ratio)
            selected = sorted_data.head(n)
        elif filter_method_type == 2:
            # 后filter_ratio%
            n = int(len(sorted_data) * ratio)
            selected = sorted_data.tail(n)
        elif filter_method_type == 3:
            # 中间filter_ratio%
            n = int(len(sorted_data) * ratio)
            start = (len(sorted_data) - n) // 2
            selected = sorted_data.iloc[start:start + n]
        elif filter_method_type == 4:
            # 随机选择filter_ratio%
            selected = sorted_data.sample(frac=ratio)
        else:
            # 无效类型返回原数据
            selected = data
        return selected


    # config_path = r"./inputdata/config_imf.xlsx"
    # data = pd.read_excel(config_path)
    # 需要修改为 sql读取配置信息
    # config_path = r"./inputdata/config_imf.csv"
    # data = pd.read_csv(config_path)
    print(data)
    # total_sample = pd.read_csv(r"E:\hdl_data\data\ai_sale_user_id_0317_all_consume_feature_1.csv")
    # %% 有type不一定有value
    data['discount_condition_type'] = data['discount_condition_type'].fillna(2)
    data['discount_condition_value'] = np.where(
        (data['discount_condition_type'] == 1) & (pd.isna(data['discount_condition_value'])), 300,
        data['discount_condition_value'])
    data['discount_condition_value'] = data['discount_condition_value'].fillna(8.5)
    data['discount_value'] = data['discount_value'].fillna(30)
    data['coupon_type'] = data['coupon_type'].fillna(3)
    print('after coupon fill', data)

    data['coupon_discount'] = np.where(data['discount_condition_type'] == 2, data['discount_condition_value'],
                                       10 * (data['discount_condition_value'] - data['discount_value']) / data[
                                           'discount_condition_value'])
    data['today'] = f'{formatted_date2}'
    data['status'] = 0
    data['out_put_filename'] = np.nan
    print(data)
    # for i in range(len(data)):
    mbr_list = []
    for j in range(len(data)):
        file_name = data.iloc[j]['file_name']
        file_name = file_name.split('/')[-1]

        file_name = './inputdata/' + file_name
        print(file_name)
        try:
            out = get_mbr_id(file_name)
        except Exception as e:
            print(f'{file_name} document abnormal error {e}')
            data.loc[j, 'status'] = -1  # 赋予异常
            continue
        mbr_list.append(get_mbr_id(file_name))
    if len(mbr_list) != 0:
        mbr_list = pd.concat(mbr_list)
        mbr_list = mbr_list.drop_duplicates()
        print(f'today batch mbr id  length{len(mbr_list)}')
        # 只取出今天需要的mbr-Id 降低数量量级
        total_sample = pd.merge(mbr_list, total_sample, on='mbr_id', how='left')
        # 发群日重置
        total_sample['send_time_day'] = int(formatted_date)
        print(f'send time day is {int(formatted_date)}')
        print(total_sample.info())
        print(total_sample.shape)

        for j in range(len(data)):
            file_name = data.iloc[j]['file_name']
            file_name = file_name.split('/')[-1]
            if data.loc[j, 'status'] == -1:
                print(f'{file_name} abnormal skip')
                continue
            coupon_max_reduce = data.iloc[j]['discount_value']
            coupon_discount = data.iloc[j]['coupon_discount']
            coupon_type = data.iloc[j]['coupon_type']
            batch = data.iloc[j]['batch_num']
            filter_ratio = data.iloc[j]['filter_ratio']
            filter_method_type = data.iloc[j]['filter_method_type']
            config_id = data.iloc[j]['config_id']
            model_id = data.iloc[j]['algorithm_model_code']
            # model_id 强制转为3 ceshi guanggao moxing
            # model_id = 3
            if coupon_type == 3:  # 菜品折扣券，
                coupon_type = 6  # 中台的折扣券6
            elif coupon_type == 1:
                coupon_type = 2  # 代金券
            else:  # 其余的统一为折扣券
                coupon_type = 5
            use_default_information = False
            # 获取该次配置mbr-id
            file_name = './inputdata/' + file_name

            data_mbr_id = get_mbr_id(file_name)[['mbr_id']]
            data_mbr_id = data_mbr_id.drop_duplicates()
            print(
                f'config is {config_id} {file_name} {filter_method_type} {filter_ratio} model id is {model_id} inputdata number is {data_mbr_id.shape}')
            print(f'{data_mbr_id.shape}')
            if model_id in [1]:
                # 获取u特征值
                print(f'model id is {model_id},get uplift value')
                data_feature = get_feature(total_sample, data_mbr_id)
                # 获取up值
                data_mbr_id = get_uplift(data_feature, coupon_max_reduce, coupon_discount, coupon_type, model_id)
                # 人群获取
                out_data = select_mbr(data_mbr_id, filter_method_type, filter_ratio)
            elif model_id == 2:
                print(f'model id is {model_id},get recall value')
                data_feature = get_feature(total_sample, data_mbr_id)
                # 获取up值  r"dwd_mbr_marketing_model_feature_v2_1.csv"
                # ts = r"dwd_mbr_marketing_model_feature_v2_small_test_data.csv"
                ts = r"dwd_mbr_marketing_model_feature_v2_1.csv"
                data_mbr_id = get_new_mem_uplift_value_v1(data_feature,
                                                          model_file_path='./model/uplift_v1/model_25M10_uplift.txt',
                                                          columns_file_path='./model/uplift_v1/columns_25M10_uplift.txt',
                                                          add_f=ts,
                                                          coupon_max_reduce=coupon_max_reduce,
                                                          coupon_discount=coupon_discount, coupon_type=coupon_type)
                # 人群获取
                data_mbr_id = data_mbr_id[['mbr_id', 'uplift', 't1_value', 't2_value']]
                out_data = select_mbr(data_mbr_id, filter_method_type, filter_ratio)
            elif model_id == 21:
                print(f'model id is {model_id},get recall value')
                data_feature = get_feature(total_sample, data_mbr_id)
                # 获取up值  r"dwd_mbr_marketing_model_feature_v2_1.csv"
                # ts = r"dwd_mbr_marketing_model_feature_v2_small_test_data.csv"
                ts = r"dwd_mbr_marketing_model_feature_v2_1.csv"
                data_mbr_id = get_new_mem_uplift_value_v2(data_feature,
                                                          model_file_path='./model/uplift_v2/model_25M1126_uplift.txt',
                                                          columns_file_path='./model/uplift_v2/columns_25M1126_uplift.txt',
                                                          coupon_max_reduce=coupon_max_reduce,
                                                          coupon_discount=coupon_discount, coupon_type=coupon_type)
                # 人群获取
                data_mbr_id = data_mbr_id[['mbr_id', 'uplift', 't1_value', 't2_value']]
                out_data = select_mbr(data_mbr_id, filter_method_type, filter_ratio)
            elif model_id == 22:
                print(f'model id is {model_id},get recall value')
                data_feature = get_feature(total_sample, data_mbr_id)
                # 获取up值  r"dwd_mbr_marketing_model_feature_v2_1.csv"
                # ts = r"dwd_mbr_marketing_model_feature_v2_small_test_data.csv"
                ts = r"dwd_mbr_marketing_model_feature_v2_1.csv"
                data_mbr_id = get_new_mem_uplift_value_v2(data_feature,
                                                          model_file_path='./model/uplift_v2/model_25M1126_uplift.txt',
                                                          columns_file_path='./model/uplift_v2/columns_25M1126_uplift.txt',
                                                          coupon_max_reduce=coupon_max_reduce,
                                                          coupon_discount=coupon_discount, coupon_type=coupon_type)
                # 人群获取
                data_mbr_id = data_mbr_id[['mbr_id', 'uplift', 't1_value', 't2_value']]
                data_mbr_id['uplift'] = data_mbr_id['t1_value']
                out_data = select_mbr(data_mbr_id, filter_method_type, filter_ratio)
            elif model_id == 3:
                print(f'model id is {model_id},get recall ratio value')
                channel_number = 1
                data_feature = get_feature(total_sample, data_mbr_id)
                data_mbr_id = main(data_feature, channel_number)  # 广告模型获取响应率
                # recall重命名为uplift
                data_mbr_id.columns = ['mbr_id', 'uplift']
                out_data = select_mbr(data_mbr_id, filter_method_type, filter_ratio)
            elif model_id == 31000:
                print(f'model id is {model_id},get recall ratio value')
                channel_number = 1
                data_feature = get_feature(total_sample, data_mbr_id)
                data_mbr_id = main_v1(data_feature, channel_number)  # 广告模型获取响应率
                # recall重命名为uplift
                data_mbr_id.columns = ['mbr_id', 'uplift']
                out_data = select_mbr(data_mbr_id, filter_method_type, filter_ratio)
            elif model_id == 31:
                print(f'model id is {model_id},get recall ratio value')
                # p1 券模型
                print(f'model id is {model_id},get uplift value')
                data_feature = get_feature(total_sample, data_mbr_id)
                # 获取up值
                data_mbr_id1 = get_uplift(data_feature.copy(), coupon_max_reduce, coupon_discount, coupon_type,
                                          model_id)
                # 人群获取
                # p2 广告模型
                channel_number = 1
                data_mbr_id = main_v1(data_feature, channel_number)  # 广告模型获取响应率
                # recall重命名为uplift
                data_mbr_id.columns = ['mbr_id', 't1_value']
                data_mbr_id['uplift'] = data_mbr_id1['uplift']
                if filter_method_type != 1:
                    out_data = select_mbr(data_mbr_id, filter_method_type, filter_ratio)
                else:
                    out_data = select_mbr_new_strategy(data_mbr_id, filter_ratio)

            else:
                raise Exception('model id error')
            # uplift数据留存
            t1 = time.time()
            save_name_npy = f'outputdata_withuplift/{config_id}_{formatted_date}_{batch}_all.npy'
            np.save(save_name_npy, data_mbr_id[['mbr_id', 'uplift']].values)
            save_name_npy_select = f'outputdata_withuplift/{config_id}_{formatted_date}_{batch}_select.npy'
            np.save(save_name_npy_select, out_data[['mbr_id', 'uplift']].values)
            print(f'uplift data save cost {time.time() - t1}')
            # 数据保存
            t1 = time.time()
            save_name = f'{config_id}_{formatted_date}_{batch}.csv'
            print(f'output number is{out_data.shape}')
            out_data[['mbr_id']].to_csv('./output/' + save_name, index=False, header=False)
            data.iloc[j, -1] = save_name
            print(f'end data save cost {time.time() - t1}')
            data.loc[j, 'status'] = 1
    else:
        data['status'] = -1
        print(data, 'data abnormal please check')

else:
    print('the config ')
    data = {
        'config_id': [-11],  # 空值
        'today': [np.nan],  # 空值
        'batch_num': [-1],  # 空值
        'status': [-2],  # status 为 -2
        'out_put_filename': [np.nan]  # 空值
    }
    data = pd.DataFrame(data)
print(data[['config_id', 'today', 'batch_num', 'status', 'out_put_filename']])

ll = data[['config_id', 'today', 'batch_num', 'status', 'out_put_filename']].values.tolist()

from odps import ODPS
from odps import options
import pandas as pd
import joblib
import sys

options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False
# 链接odps
o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd',  # 登陆账号
         secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB',  # 登陆密码
         project='uat',  # odps上的项目名称
         endpoint='http://service.cn-beijing.maxcompute.aliyun-inc.com/api')  # 官方提供的接口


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


insert1(ll, f'ds = {formatted_date}{hh}', 'udi.dwd_cdp_package_filter_flag')
