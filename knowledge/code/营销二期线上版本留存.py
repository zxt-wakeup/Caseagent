"""
精准营销过滤二期主函数
"""
import lightgbm as lgbm

import pandas as pd
import numpy as np
from datetime import datetime
import gc
import time
from deep_fm_forecast import main
# 获取参数
import argparse
import pandas as pd
from odps import ODPS
from coupon_code_online import get_uplift
from deep_fm_forecast import main as main_ctr
import json
from util.get_embedding import get_end_embedding
from uplift_lgb_smodel_v2 import get_new_mem_uplift_value_v2


#  初始参数
def timing_decorator(func):
    def wrapper(*args, **kwargs):
        start_time = time.time()  # 记录函数开始时间
        result = func(*args, **kwargs)  # 执行函数
        end_time = time.time()  # 记录函数结束时间
        print(f"Function {func.__name__} took {end_time - start_time:.6f} seconds to execute.")
        return result

    return wrapper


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


def get_mbr_id_mx(file_name):
    data = pd.read_csv(file_name, header=None)
    # 为列赋予名称 'mbr_id'
    data.columns = ['mbr_id']
    # 将 'mbr_id' 列的类型设置为字符串
    data['mbr_id'] = data['mbr_id'].astype(str)
    return data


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


# 初始参数
args = parse_args()
hh = args.hh
today_new = args.today
# hh = 18
# today_new = '20250912'
print(f'hh is {hh}')
print(f'today_new is {today_new}')
# 获取日期 需要改成传参的方式
today = datetime.today()

formatted_date = today_new


def get_total_sample():
    method = 3  # 3正式  1 测试
    if method == 1:
        # data_path = r"ads_message_uplift_forecast_di.csv"
        data_path = r"ads_message_uplift_forecast_di19_b1"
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
        total_sample = pd.read_csv(data_path, encoding='gbk', dtype=d1, nrows=5000000)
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
    return total_sample


@timing_decorator
def get_mbr_id_all_config(config):
    print('the all config mbr_id get function')
    mbr_list = []
    data = config
    set1 = []
    for j in range(len(data)):
        file_name = data.iloc[j]['filename']
        file_name = file_name.split('/')[-1]

        file_name = './inputdata/' + file_name
        if file_name in set1:
            continue
        set1.append(file_name)
        try:
            out = get_mbr_id_mx(file_name)
            mbr_list.append(out)
        except Exception as e:
            print(f'document abnormal error {e}')
            continue

    if len(mbr_list) != 0:
        mbr_list = pd.concat(mbr_list)
        # 降低数据量 后面记得删除！！！！！！！！！！！！！
        mbr_list = mbr_list.drop_duplicates()
        print(f'today batch mbr id  length{len(mbr_list)}')
        # 只取出今天需要的mbr-Id 降低数量量级

        # unionid转mbr_id  先转mbr_id 确保可以关联上。
        len1 = len(mbr_list[mbr_list['mbr_id'].str.contains('oF', na=False)])
        if len1 > 1:
            print(f'data contains unionId ,now transfer unionId to mbrId')
            mbr_list = union_id_to_mbr_id(mbr_list)
    return mbr_list


def get_mbr_id(config, total_sample):
    mbr_list = []
    data = config
    set1 = []
    for j in range(len(data)):
        file_name = data.iloc[j]['filename']
        file_name = file_name.split('/')[-1]

        file_name = './inputdata/' + file_name
        if file_name in set1:
            continue
        set1.append(file_name)
        try:
            out = get_mbr_id_mx(file_name)
            mbr_list.append(out)
        except Exception as e:
            print(f'document abnormal error {e}')
            continue

    if len(mbr_list) != 0:
        mbr_list = pd.concat(mbr_list)
        # 降低数据量 后面记得删除！！！！！！！！！！！！！
        mbr_list = mbr_list.drop_duplicates()
        print(f'today batch mbr id  length{len(mbr_list)}')
        # 只取出今天需要的mbr-Id 降低数量量级

        # unionid转mbr_id  先转mbr_id 确保可以关联上。
        len1 = len(mbr_list[mbr_list['mbr_id'].str.contains('oF', na=False)])
        if len1 > 1:
            print(f'data contains unionId ,now transfer unionId to mbrId')
            mbr_list = union_id_to_mbr_id(mbr_list)

        total_sample1 = pd.merge(mbr_list, total_sample, on='mbr_id', how='left')
        # 发群日重置
        total_sample1['send_time_day'] = int(formatted_date)
        print(f'send time day is {int(formatted_date)}')
        print(total_sample1.info())
        print(total_sample1.shape)
    else:
        print('no mbr_id,please check config')
        # 返回mbr_id为列的，空dataframe
        total_sample1 = pd.DataFrame(columns=['mbr_id'])
    return total_sample1


@timing_decorator
def get_config_imformation():
    global hh
    formatted_date2 = today_new[:4] + '-' + today_new[4:6] + '-' + today_new[6:]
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
        a.filename,
        a.status,
        a.config_detail_id,
        a.filter_date,
        b.filter_method_type,
        b.filter_ratio,
        c.algorithm_model_code as model_id,
        c.scene,
        c.status,
        c.marketing_type,
        c.marketing_detail,
        c.output_package_name,
        c.store_id
    FROM
        udi.src_multi_cdp_package_filter_queen a
    LEFT JOIN
        udi.src_multi_cdp_algorithm_filter_config b
    ON
        a.filter_config_id = b.id
    LEFT JOIN
        udi.src_multi_cdp_config_detail c
    ON
        a.filter_config_id = c.filter_config_id and a.config_detail_id = c.id
    WHERE
        a.ds = {todayhh}
        AND b.ds = {todayhh}
        AND c.ds = {todayhh}
         AND a.status = 0
        AND a.filter_date = CONCAT(
            SUBSTR('{today}', 1, 4),
            '-',
            SUBSTR('{today}', 5, 2),
            '-',
            SUBSTR('{today}', 7, 2)
         )
        and marketing_detail not like "%MKax%"
        and filename is not NULL 
        and output_package_name not like "%/%"
        and marketing_detail not like "%null%"
        ;
    """

    # 使用字符串格式化将变量填充到SQL语句中
    sql_statement = sql_template.format(today=today, todayhh=todayhh)
    # 打印生成的SQL语句
    print(sql_statement)
    data = fetch(sql_statement)
    print('len config',len(data))
    return data


def get_feature(total_data, mbr_list):
    data = pd.merge(mbr_list, total_data, on='mbr_id', how='left')
    return data


def get_model(model_id):
    return 1


def union_id_to_mbr_id(data):
    # data中unionid 转为mbr_id
    trans_data = pd.read_csv('dim_mbr_private_basic.csv')
    trans_data.rename(columns={'mbr_id': 'mbr_id1'}, inplace=True)
    trans_data.rename(columns={'unionid': 'mbr_id'}, inplace=True)
    mask = data['mbr_id'].str.contains('oF', na=False)  # 创建掩码
    data1 = data[mask]  # id为私域的样本
    data1 = pd.merge(data1, trans_data, on='mbr_id', how='left')
    data1['new_mbr_id'] = np.where(~data1['mbr_id1'].isnull(), data1['mbr_id1'], data1['mbr_id'])
    # data1 = data1.drop(columns=['mbr_id'])
    # data1.rename(columns={'mbr_id1': 'mbr_id'}, inplace=True)
    data1 = data1[['new_mbr_id']]
    data1.columns = ['mbr_id']
    # 真实mbr_Id的数据，与转化后的数据进行拼接
    data = pd.concat([data1, data[~mask]], axis=0)
    return data


def get_belong_store(data, data_belong):
    # 获取归属门店code - 优化内存使用
    # 先获取需要的mbr_id列表

    data_belong = data_belong[['mbr_id', 'belong_store_code']]
    # 执行合并
    data = pd.merge(data, data_belong, on='mbr_id', how='left')
    return data


@timing_decorator
def input_data_block(a, total_sample, belong_store_code):
    """
    外层遍历每个配置，单独取出独立的数据
    :return:
    a : 包含所有配置数据，一条一个过滤规则
    data：待过滤的人群，并且带有归属门店code，注意union_id的转化。

    """
    # 对配置数据进行处理  遍历所有配置取出需要使用到的mbr_id
    data = get_mbr_id(a, total_sample)  # 关联了特征了
    # total_data = pd.DataFrame([1, 2])

    # total_data = get_feature(total_data, data)
    # 获取归属门店code
    data = get_belong_store(data, belong_store_code)
    try:
        print(f'{a["config_id"].unique()} length is {len(data)} null data {data["belong_store_code"].isna().sum()}')
    except:
        pass
    return a, data


def process_store_ids(store_id_str, store_code_name):
    """
    处理门店ID字符串，转换为门店代码列表
    :param store_id_str: 门店ID字符串，如"[门店1,门店2]"
    :param store_code_name: 门店名称到代码的映射字典
    :return: 门店代码列表
    """
    store_id_list = store_id_str[1:-1].split(',')
    # store_id_list = ['北京四十三店' if i == '北京一店' else i for i in store_id_list]
    store_id_list = [store_code_name[i] for i in store_id_list if i in store_code_name.keys()]
    if len(store_id_list) == 0:
        print('存在空列表值')
        store_id_list = '[]'
    return store_id_list


def merge_data_by_store(data, imf_list, filter_column):
    """
    根据门店信息合并数据
    :param data: 原始数据
    :param imf_list: 配置信息列表
    :param filter_column: 用于过滤的列名
    :return: 合并后的数据
    """
    data_end_list = []

    # 存在门店信息的数据
    if len(imf_list[imf_list['belong_store_code'] != '[]']) != 0:
        data1 = pd.merge(data, imf_list[imf_list['belong_store_code'] != '[]'],
                         on='belong_store_code', how='left')
        data1 = data1[data1[filter_column].notnull()]
        data_end_list.append(data1)

    # 不存在门店信息的数据
    if len(imf_list[imf_list['belong_store_code'] == '[]']) != 0:
        im1 = imf_list[imf_list['belong_store_code'] == '[]'].copy()
        im1.pop('belong_store_code')
        data2 = data.merge(im1, how='cross')
        data_end_list.append(data2)

    return pd.concat(data_end_list, axis=0)


@timing_decorator
def data_process_block(data, config_imf, store_code_name):
    """
    数据处理模块
    首先区别模型：
    1、模型id为1、2则是券模型，需要为每个用户拓展多个样本（如果一个用户对应了多种券，用户首先会有归属门店信息，归属门店下可能有多种券，通过这个关联）
    2、模型id为3则是文案模型，需要为每个用户拓展多个样本，逻辑基本同上，通过归属门店关联。
    需要注意：
    1、如果某条配置归属门店为空，标识为 str ‘[]’，则对所有用户匹配这条配置对应的券或者文案。
    2、如果归属门店不空，则通过归属门店关联，为对应的用户匹配相应的券 or 文案。
    :param data:
    :param config_imf:
    :return:
    """
    # 获取配置数据
    # 每个用户生成若干样本
    model_id = config_imf['model_id'].max()
    if model_id in [1, 2]:
        imf_list = []
        for j in range(len(config_imf)):
            print(j, 'j is')
            config_imf1 = config_imf.iloc[j]

            store_id_list = config_imf1['store_id']
            store_id_list = process_store_ids(store_id_list, store_code_name)

            l1 = []
            # 记得加入异常捕获的模块
            try:
                detail = json.loads(config_imf1['marketing_detail'])
            except:
                print('config extrct error')
                detail = {"couponType": 1, "discountValue": 300.00, "discountMaxValue": 150.00}

            coupon_type = detail['couponType']
            config_id = config_imf1['config_detail_id']
            if coupon_type == 1:  # 为优惠券 拼接为唯一名称
                benefit_name = f'{detail["couponType"]}_{detail["discountValue"]}_{detail["discountMaxValue"]}'
            else:
                benefit_name = f'{detail["couponType"]}_{detail["discountRate"]}_{detail["discountMaxValue"]}'

            if coupon_type == 1:  # 获取折扣粒度，如果为1是满减券，需要计算折扣
                if detail['discountValue'] != 0:
                    discount_rate = 10 * detail['discountMaxValue'] / detail['discountValue']
                else:
                    discount_rate = 0  # 或根据业务逻辑设置默认值
                    print(f"Warning: Zero division avoided for config_id {config_id}")
            else:  # 其它的不需要计算折扣粒度 直接取即可
                discount_rate = detail['discountRate']
            if coupon_type == 3:  # 菜品折扣券，  转为中台的券类型
                coupon_type = 6  # 中台的折扣券6
            else:
                coupon_type = 5  # 其余的统一为折扣券
            coupon_max_reduce = detail['discountMaxValue']
            if store_id_list == '[]':
                data_slice = pd.DataFrame(
                    {'belong_store_code': [store_id_list]})
            else:
                data_slice = pd.DataFrame(
                    {'belong_store_code': store_id_list})
            data_slice['coupon_type'] = coupon_type
            data_slice['coupon_max_reduce'] = float(coupon_max_reduce)
            data_slice['coupon_discount'] = float(discount_rate)
            data_slice['benefit_name'] = benefit_name
            data_slice['config_id'] = config_id
            imf_list.append(data_slice)
        imf_list = pd.concat(imf_list, axis=0)
        imf_list['belong_store_code'] = imf_list['belong_store_code'].astype('str')

        data = merge_data_by_store(data, imf_list, 'coupon_type')
        return data
    else:
        # 文案的信息处理
        imf_list = []
        for j in range(len(config_imf)):
            config_imf1 = config_imf.iloc[j]
            store_id_list = config_imf1['store_id']
            # 获取归属门店代码
            store_id_list = process_store_ids(store_id_list, store_code_name)

            marketing_type = config_imf1['marketing_type']
            marketing_type1 = marketing_type.split('-')
            # 记得加入异常捕获的模块
            detail = json.loads(config_imf1['marketing_detail'])
            wenan = detail['content']
            config_id = config_imf1['config_detail_id']
            if store_id_list == '[]':
                data_slice = pd.DataFrame(
                    {'belong_store_code': [store_id_list]})
            else:
                data_slice = pd.DataFrame(
                    {'belong_store_code': store_id_list})

            data_slice['wenan'] = wenan
            data_slice['n1'] = marketing_type1[1]
            data_slice['n2'] = marketing_type1[2]
            embedding = get_end_embedding(wenan)
            data_slice[['vec_0', 'vec_1', 'vec_2', 'vec_3', 'vec_4',
                        'vec_5', 'vec_6', 'vec_7', 'vec_8', 'vec_9', 'vec_10', 'vec_11',
                        'vec_12', 'vec_13', 'vec_14', 'vec_15', 'vec_16', 'vec_17', 'vec_18',
                        'vec_19', 'vec_20', 'vec_21', 'vec_22', 'vec_23', 'vec_24', 'vec_25',
                        'vec_26', 'vec_27', 'vec_28', 'vec_29', 'vec_30', 'vec_31']] = embedding
            data_slice['config_id'] = config_id
            imf_list.append(data_slice)
        imf_list = pd.concat(imf_list, axis=0)
        imf_list['belong_store_code'] = imf_list['belong_store_code'].astype('str')
        imf_list.pop('wenan')  # 太长，防止合并后 内存爆炸
        data = merge_data_by_store(data, imf_list, 'n1')
        return data


@timing_decorator
def muti_coupon_select(data, config_imf, filter_end_length):
    """
    多券组合主函数
    :param data: 已经生成了若干样本
    :param config_imf:
    :return:
    """
    model_id = config_imf['model_id'].max()
    filter_ratio = config_imf['filter_ratio'].max()
    ratio = filter_ratio / 100

    coupon_max_reduce = None
    coupon_discount = None
    coupon_type = None
    print(f'多券组合model_id is {model_id}')
    if model_id == 1:
        data = get_uplift(data, coupon_max_reduce, coupon_discount, coupon_type, model_id)
    else:
        data = get_new_mem_uplift_value_v2(data,
                                           model_file_path='./model/uplift_v2/model_25M1126_uplift.txt',
                                           columns_file_path='./model/uplift_v2/columns_25M1126_uplift.txt',
                                           coupon_max_reduce=coupon_max_reduce,
                                           coupon_discount=coupon_discount, coupon_type=coupon_type)
    # 进入多券组合
    df_sorted = data.sort_values(by=['mbr_id', 't1_value', 'coupon_max_reduce', 'coupon_discount'],
                                 ascending=[True, False, True, False])

    df_sorted['rn'] = df_sorted.groupby('mbr_id').cumcount() + 1
    df_sorted = df_sorted.query('rn==1')  # 每个mbrId选择最大uplift的券
    df_sorted.sort_values(by=['uplift'],
                          ascending=[False], inplace=True)
    df_sorted.reset_index(drop=True)
    #
    # n = int(len(df_sorted) * ratio)
    n = filter_end_length
    df_sorted = df_sorted.iloc[:n, :]
    df_sorted.reset_index(drop=True)
    #
    df_sorted_count = df_sorted.groupby(by=['benefit_name']).size()
    df_sorted_count = pd.DataFrame(df_sorted_count)
    df_sorted_count.reset_index(inplace=True)
    df_sorted_count.columns = ['benefit_name', 'count']
    all_activity = df_sorted[
        ['coupon_type', 'coupon_discount', 'coupon_max_reduce', 'benefit_name']].drop_duplicates()

    # all_activity = all_activity.iloc[:3, ]  # 先跑三组看看
    all_activity.reset_index(drop=True, inplace=True)

    # %%% 多券从这里开始
    end_list = []
    end_list_single_coupon = []
    j = 1  # 代表组别
    M = []
    all_activity.sort_values(['coupon_discount', 'coupon_max_reduce'], ascending=[False, True], inplace=True)
    all_activity = pd.merge(all_activity, df_sorted_count, on='benefit_name', how='left')
    print(all_activity)
    mbr_id = []

    for j in range(len(all_activity)):
        benefit_name1 = all_activity['benefit_name'].iloc[j]
        df_result2 = data.query(f'benefit_name=="{benefit_name1}"')
        df_result2.sort_values('uplift', ascending=False, inplace=True)
        # df_result2.sort_values('t1_value', ascending=False, inplace=True)

        df_result2 = df_result2.iloc[:int(all_activity['count'].iloc[j])]
        # 圈选的用户不进行下一步的选择
        data = data[~data['mbr_id'].isin(df_result2['mbr_id'])]
        mbr_id.append(df_result2)
    df_result1 = pd.concat(mbr_id)
    print('mbr_Id equal num is ', df_result1['mbr_id'].isin(df_sorted['mbr_id']).sum())
    return df_result1


@timing_decorator
def muti_text_select(data, config_imf, filter_end_length):
    """
    多文案组合主函数
    :param data:
    :param config_imf:
    :return:
    """
    # 旧广告模型
    chanel_number_hd = config_imf['scene'].max()
    if config_imf['scene'].nunique() != 1:
        print('WARNING Multi-scene auto select not supported in Q3')
    filter_ratio = config_imf['filter_ratio'].max()
    ratio = filter_ratio / 100
    # if chanel_number_hd == 1:  # 后端1为私域，但算法为短信，所以需要转下。
    #     channel_number = 2
    # elif chanel_number_hd == 2:
    #     channel_number = 1
    # else:
    #     channel_number = 1
    config_imf_scene = config_imf[['config_detail_id', 'scene']]
    config_imf_scene['channel'] = config_imf['scene'].map({1: 2, 2: 1})
    config_imf_scene.columns = ['config_id', 'scene', 'channel']
    print('channel map is\n', config_imf_scene)
    data = pd.merge(data, config_imf_scene[['config_id', 'channel']], on='config_id', how='left')
    data_mbr_id = main_ctr(data)  # 广告模型获取响应率
    # recall重命名为uplift
    data_mbr_id.columns = ['mbr_id', 't1_value', 'config_id']

    data_sorted = data_mbr_id.sort_values(by=['mbr_id', 't1_value'], ascending=[True, False])
    data_sorted['rn'] = data_sorted.groupby('mbr_id').cumcount() + 1

    # 每个用户只保留t1_value最高的文案
    data_sorted = data_sorted[data_sorted['rn'] == 1].copy()
    # 根据过滤比例确定最终用户数量
    data_sorted = data_sorted.sort_values(by='t1_value', ascending=False)
    # 计算需要保留的用户数量
    # n = int(len(data_sorted) * ratio)
    n = filter_end_length
    # 只保留前n个用户
    data_sorted = data_sorted.iloc[:n]

    # 清理临时列
    if 'rn' in data_sorted.columns:
        data_sorted.drop(columns=['rn'], inplace=True)

    return data_sorted


@timing_decorator
def model_select_block(data, config_imf, filter_end_length):
    """
    期望什么参数？
    返回什么：一个字段，多个dataframe
    :param data:
    :param config_imf:
    :return:
    """
    print(f'model is is {config_imf["model_id"]}')
    max_model_id = config_imf['model_id'].max()
    if max_model_id in [1, 2]:
        # 走model 1，2的多券组合
        data = muti_coupon_select(data, config_imf, filter_end_length)
    elif max_model_id == 3:
        # 走model3的，多文案组合
        data = muti_text_select(data, config_imf, filter_end_length)
    elif max_model_id == 31:
        # 走model31的，多文案组合 预留端口
        data = muti_text_select(data, config_imf, filter_end_length)
    else:
        print(f"Warning: Unsupported model_id {max_model_id}, returning original data.")
    return data


@timing_decorator
def mbr_id_to_union_id(data, trans_data=None):
    # mbr_id 转为union_id
    if trans_data is None:
        print('trans_data is None')
        trans_data = pd.read_csv('dim_mbr_private_basic.csv')
        # 只保留需要的列并重命名
        trans_data = trans_data[['mbr_id', 'unionid']]
        trans_data['mbr_id'] = trans_data['mbr_id'].astype('str')
    # 打印data 与 trandata，mbrId重合的数量
    print('mbr_id equal union_id num is ', data['mbr_id'].isin(trans_data['mbr_id']).sum())
    data = pd.merge(data, trans_data, on='mbr_id', how='left')
    data = data.drop(columns=['mbr_id'])
    data.rename(columns={'unionid': 'mbr_id'}, inplace=True)
    return data


@timing_decorator
def output_block(data, config_imf, trans_data=None):
    """
    输出结果
    :param data:
    :return:
    """
    # 用户id转化 scene 为私域
    data = data[['mbr_id']]
    if len(data) == 0:
        pass
    elif config_imf['scene'] == 1:
        # 私域渠道则对mbr_id 转union_id
        data = mbr_id_to_union_id(data, trans_data=trans_data)
        print(f'need to transfer to union id ,former length is{len(data)}')
        data = data[~data['mbr_id'].isna()]
        print(f'after transfer to union id ,former length is{len(data)}')
    # 人群包生成
    path_name = config_imf['output_package_name']
    path_name = './output/' + path_name + '.csv'
    data.to_csv(path_name, index=False)
    # print(config_imf, f'processed end')


def insert_result(ll):
    from odps import ODPS
    from odps import options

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

    insert1(ll, f'ds = {formatted_date}{hh}', 'udi.dwd_muti_cdp_package_filter_flag')


def get_belong_store_code(need_mbr):
    belong_store_code = pd.read_csv('dws_mbr_belong_df_alg.csv')
    if 'avg_money' in belong_store_code.columns:
        belong_store_code.rename(columns={'avg_money': 'belong_store_code'}, inplace=True)
    belong_store_code['belong_store_code'] = belong_store_code['belong_store_code'].astype('str')
    belong_store_code = belong_store_code[belong_store_code['mbr_id'].isin(need_mbr['mbr_id'].values)]
    return belong_store_code


@timing_decorator
def main():
    # 数据输入
    a = get_config_imformation()
    if len(a) == 0:
        init_config = [[-1, -1, -1, -1, -5, -1, ]]
        insert_result(init_config)
        print('config empty end')
        return 1
    print('different model id', a.groupby('config_id')['model_id'].nunique())
    a = a[a.groupby('config_id')['model_id'].transform('nunique') == 1]
    trans_data = pd.read_csv('dim_mbr_private_basic.csv')
    # 只保留需要的列并重命名
    trans_data = trans_data[['mbr_id', 'unionid']]
    trans_data['mbr_id'] = trans_data['mbr_id'].astype('str')

    total_sample = get_total_sample()  # 总的特征文件
    need_mbr = get_mbr_id_all_config(a)
    print(f'need_mbr {need_mbr.head()}')
    total_sample = total_sample[total_sample['mbr_id'].isin(need_mbr['mbr_id'].values)]
    trans_data = trans_data[trans_data['mbr_id'].isin(need_mbr['mbr_id'].values)]
    print(f'traindata head is {trans_data.head()}')
    print(total_sample.info())
    data_split = {}
    data_total_leng = {}
    # a = a[a['model_id'] == 3]
    # 获取归属门店信息
    belong_store_code = get_belong_store_code(need_mbr)
    #
    for j in a['config_id'].unique():  # 所有的一级过滤id都是单独的，需要单独获取人群包
        a_1 = a[a['config_id'] == j]
        a_1, data_1 = input_data_block(a_1, total_sample, belong_store_code)
        data_split[j] = data_1
        data_total_leng[j] = len(data_1)
    del total_sample
    gc.collect()
    # a.loc[1, 'marketing_detail'] = '{"couponType":1,"discountValue":300.00,"discountMaxValue":150.00}'
    store_code_name = fetch(""" SELECT
                              cast(store_code as string),
                              store_name
                             FROM cmdm.dim_pub_store_basic
                             WHERE ds =MAX_PT('cmdm.dim_pub_store_basic') """)
    store_code_name.to_csv('store_code_name.csv', index=False)
    # store_code_name = pd.read_csv('store_code_name.csv')
    store_code_name['store_code'] = store_code_name['store_code'].astype(str)
    store_code_name = dict(zip(store_code_name['store_name'], store_code_name['store_code']))  # 数据处理，每个用户生成若干样本
    # 这里开始对数据进行循环遍历 遍历第一级别的id
    # a.to_csv('config.csv', index=False)
    # data.to_csv('test_data.csv', index=False)
    # a = pd.read_csv('config.csv')
    # data = pd.read_csv('test_data.csv')
    out_config = []
    for j in a['config_id'].unique():
        print(f'now config id is {j}')
        data = data_split[j]
        # config数据留存下 方便追溯错误
        data.to_csv(f'./output/{j}_save.csv', index=False)
        data['belong_store_code'] = data['belong_store_code'].astype(str)
        data['mbr_id'] = data['mbr_id'].astype(str)

        a1 = a[a['config_id'] == j]

        filter_ratio = a1['filter_ratio'].max()
        ratio = filter_ratio / 100
        filter_end_length = int(len(data) * ratio)
        print(f'total length is{len(data)}, filter_end_length is {filter_end_length},filter ratio is {ratio}')

        data = data_process_block(data, a1, store_code_name)
        # 下述模块，选择模型以及做优化，返回的是一个list dataframe形式。
        print(f'after process total length is{len(data)}')
        data['config_id'] = data['config_id'].astype(int)

        if len(data) != 0:  # 为了处理没有对应归属门店的问题
            if filter_end_length != 0:
                data = model_select_block(data, a1, filter_end_length)
            else:
                data = pd.DataFrame({'config_id': [], 'mbr_id': []})
            data.rename(columns={'config_id': 'config_detail_id'}, inplace=True)  # 避免混淆
            out_imf = a1[['config_id', 'config_detail_id', 'output_package_name', 'scene', 'status',
                          'filter_date']].drop_duplicates()
            for j in range(len(out_imf)):
                a11 = out_imf.iloc[j]
                data1 = data[data['config_detail_id'] == a11['config_detail_id']]
                output_block(data1, a11, trans_data)
                out_imf.loc[out_imf.index[j], 'status'] = 1  # 执行成功状态置1
            print('end')
            out_config.append(out_imf)
        else:
            out_imf = a1[['config_id', 'config_detail_id', 'output_package_name', 'scene', 'status',
                          'filter_date']].drop_duplicates()
            print('not exists predict data,because the belong store_code')
            # status全部置1，并根据output_package_name输出空的csv文件
            for j in range(len(out_imf)):
                a11 = out_imf.iloc[j]
                data1 = pd.DataFrame({'mbr_id': []})
                output_block(data1, a11, trans_data)
                out_imf.loc[out_imf.index[j], 'status'] = 1  # 执行成功状态置1
            print('end')
            out_config.append(out_imf)

    out_config = pd.concat(out_config)
    init_config = a[['config_id', 'config_detail_id', 'output_package_name', 'scene', 'status',
                     'filter_date']].drop_duplicates()
    out_config = out_config[['config_id', 'config_detail_id', 'status']]
    out_config.columns = ['config_id', 'config_detail_id', 'status2']
    init_config = pd.merge(init_config, out_config[['config_id', 'config_detail_id', 'status2']],
                           on=['config_id', 'config_detail_id'], how='left')
    init_config['new_status'] = np.where(init_config['status2'].isnull(), 2, init_config['status2'])
    init_config['batch_num'] = 1  # 不更新
    init_config = init_config[
        ['config_id', 'config_detail_id', 'filter_date', 'batch_num', 'new_status', 'output_package_name']]
    insert_result(init_config.values.tolist())


main()
