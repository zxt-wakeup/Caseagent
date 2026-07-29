from odps import ODPS
from odps import options
import requests
import pandas as pd
import json, datetime
import time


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


# bizdate = 20250423
# bizdatem1 = 20250311
# bizdatemonth3 = 20241213
t1 = time.time()
bizdate = args['bizdate']

shop_name = fetch(f"""SELECT
                      shop_name,
                      ds
                     FROM alg_prd.src_algo_ai_push_shopname_df
                     WHERE ds = '{bizdate}' """)
print('读取的试点门店配置',shop_name)
target_name = [
    "北京二十四店",
    "北京二十八店",
    "北京四十一店",
    "北京五十五店",
    "北京九十八店",
    "北京八十七店",
    "北京五十四店",
    "北京九十四店",
    "北京七十三店",
    "北京五十三店",
    "北京七十店",
    "北京七十二店",
    "北京十七店",
    "北京十四店",
    "北京三十六店",
    "北京五十八店",
    '南京十七店',
    '南京二十六店',
    '南京十八店',
    '南京三十三店',
    '南京十三店',
    '南京三十店',
    '北京六十一店',
    '北京三十九店',
    '北京三十二店',
    '北京六十九店',
    '北京八十九店',
    '北京十六店',
    '深圳十三店',
    '中山七店',
    '合肥三店',
    '西安五十七店',
    '北京三十五店',
    '合肥十二店',
    '深圳六十二店',
    '杭州十七店',
    '上海二十八店', '上海八十一店', '上海四十六店', '西安二十二店', '深圳三十六店',
    '杭州十七店', '杭州二十三店', '杭州三十五店', '北京二十八店', '深圳三十六店', '郑州新一店', '郑州三十四店', '厦门三店', '厦门十二店']
# target_name = ['深圳六十二店']
target_name1 = shop_name['shop_name'].values.tolist()
# targetname的门店加上target_name1的门店，做去重
target_name = list(set(target_name1 + target_name))
print('试点门店为:', target_name,'数量为',len(target_name))
c1_str = "('" + "','".join(target_name) + "')"


from odps import ODPS
from odps import options
import pandas as pd
import joblib
import sys
import pandas as pd
import numpy as np

path = 'offline'


def get_date_type(data, col_name, date):
    """
    date 包含day_type 可通过get_date_imfor获取
    返回day_type为日期类型
    """
    # date_imfor = get_date_imfor()
    date['date_time'] = pd.to_datetime(date['date_time'])
    data['new_datetime_nor'] = data[col_name].dt.normalize()
    data = data.merge(date[['date_time', 'day_type']],
                      left_on=['new_datetime_nor'],
                      right_on=['date_time'],
                      how='left')
    data.pop('new_datetime_nor')
    data.pop('date_time')
    return data


def get_date_imfor():
    # if path != 'jupyter':
    #     date_imfor = pd.read_csv("E:\hdl_data\data\hzy_date_imformation.csv", encoding='gbk')
    # else:
    #     date_imfor = pd.read_csv("../data/hzy_date_imformation.csv", encoding='gbk')  # jupyter
    date_imfor = fetch("""select date_time,solar_term_name,holiday_type,other_holiday_type from cmdm.dim_date_ya""")
    # 放假的
    date_imfor['is_holiday'] = np.where((date_imfor['holiday_type'] != 1) & (date_imfor['other_holiday_type'] != 1), 1,
                                        0)
    date_imfor.sort_values('date_time', inplace=True)
    date_imfor['next_type'] = date_imfor['is_holiday'].shift(-1)
    date_imfor['next_type'] = date_imfor['next_type'].fillna(1)
    date_imfor['next_type'] = date_imfor['next_type'].astype(int)

    date_imfor['day_type'] = np.where(date_imfor['is_holiday'] == 0,
                                      np.where(date_imfor['next_type'] == 0, 1, 2),
                                      np.where(date_imfor['next_type'] == 0, 3, 4))
    return date_imfor


def get_format_date(data):
    data['adb_time'] = data['adb_time'].astype(str).str.zfill(8)
    data['time'] = data['time'].astype(str).str.zfill(2)
    # 创建一个新的列来存储日期时间字符串
    data['datetime_str'] = data['adb_time'] + data['time'].astype(str)
    # 使用 pd.to_datetime 一次性转换整个列，而不是在循环中逐行转换
    data['original_datetime'] = pd.to_datetime(data['datetime_str'], format='%Y%m%d%H')
    data['time'] = data['time'].astype(int)
    # 向量化地计算新的日期时间
    data['add_day'] = (data['time'] <= 7).astype(int)  # 如果 time 小于等于 7，则为 1，否则为 0
    data['new_datetime'] = np.where(data['add_day'] == 1, data['original_datetime'] + pd.Timedelta(days=1),
                                    data['original_datetime'])
    # 清理不再需要的辅助列
    data.drop(['datetime_str', 'original_datetime', 'add_day'], axis=1, inplace=True)
    data['adb_time'] = data['adb_time'].astype(int)
    return data


def get_store_name(data):
    # p2 = r"store_name.xlsx"
    # st_na = pd.read_excel(p2)
    st_na = fetch("""SELECT
                      store_code,
                      store_name
                     FROM cmdm.dim_pub_store_basic
                     WHERE ds=MAX_PT('cmdm.dim_pub_store_basic') GROUP BY store_code,store_name""")
    st_na = st_na[['store_name', 'store_code']]
    data = data.merge(st_na, on='store_code', how='left')
    return data


def get_data(data):
    data = get_store_name(data)
    data.dropna(subset=['store_name'], inplace=True)

    if len(target_name) != 0:
        data = data[data['store_name'].isin(target_name)]

    # data = data[data['store_name'].str.contains('北京')]
    # data = data[data['store_name'] == '北京七十三店']

    if 'capacity' not in data.columns:
        data.rename(columns={'capacity1': 'capacity'}, inplace=True)

    data = get_format_date(data)
    data.reset_index(drop=True, inplace=True)
    for j in ['real_tabs_num', 'total_table', 'busi_table_cou', 'busi_table_rate', 'pre_num',
              'pre_store_num', 'pre_store_trade_num', 'max_tab_num', 'disperse_num',
              'empty_tab', 'candidate', 'candidate_success', 'candidate_fail',
              'user_cancel', 'ftl', 'xs_tfl', 'table_allowance']:
        data[j] = pd.to_numeric(data[j], errors='coerce')

    data['disperse_saturate'] = data['disperse_num'] / data['max_tab_num']
    data['dayofweek'] = data['new_datetime'].dt.dayofweek
    data['hour'] = data['new_datetime'].dt.hour

    date_imfor = get_date_imfor()

    date_imfor['date_time'] = pd.to_datetime(date_imfor['date_time'])

    data['new_datetime_nor'] = data['new_datetime'].dt.normalize()
    data = data.merge(date_imfor[['date_time', 'day_type']],
                      left_on=['new_datetime_nor'],
                      right_on=['date_time'],
                      how='left')
    data.pop('new_datetime_nor')
    data.pop('date_time')
    return data


"""
这里开始是预测部分
"""


# # 开始预测 选择北京门店先试点


def get_forecast():

    fr_data1 = fetch(f"""SELECT
                          forecast_date,
                          store_code,
                          hour,
                          capacity,
                          forecast_walkin_num,
                          open_time,
                          reserve_num,
                          real_tabs_num,
                          total_table,
                          store_name,
                          week_day,
                          is_holiday,
                          disperse_saturate,
                          nvl(dif_disperse_saturate,0.5) as dif_disperse_saturate,
                          compliance_rate,
                          max_tab_num_90percent,
                          his_push_num,
                          nvl(his_push_num_type,1) as his_push_num_type,
                          ds
                         FROM alg_prd.ads_ai_push_foundation_static_di
                         WHERE ds = '{bizdate}' and store_name in {c1_str};""")
    print(f'data is {fr_data1}')
    return fr_data1


# In[ ]:
# # 计算投放量
# ## 计算饱和度 历史、未来饱和度。
# data 可以取为jinyige
## 获取饱和度

def get_his_compliance_rate(data):
    his_compliance_rate = data.groupby(['store_name', 'capacity', 'dayofweek', 'hour'], as_index=False)[
        ['pre_num', 'pre_store_num']].sum()
    his_compliance_rate['compliance_rate'] = his_compliance_rate['pre_store_num'] / his_compliance_rate['pre_num']

    # his_compliance_rate.to_excel('lyl.xlsx')

    # ## 履约率太低不正常 -- 一般在夜间时段履约率比较低
    his_compliance_rate['compliance_rate'] = his_compliance_rate['compliance_rate'].clip(0.6, 1)
    his_compliance_rate['compliance_rate'] = his_compliance_rate['compliance_rate'].ffill()
    his_compliance_rate.pop('pre_num')
    his_compliance_rate.pop('pre_store_num')
    return his_compliance_rate
    # 投放量计算
    # 假设data是你的DataFrame


def calculate_value(row):
    if row['forecast_walkin_num_saturate'] >= 1:
        if row['end_his_disperse_saturate'] >= 1:
            return min(3, 0.05 * row['total_table'])
        elif 0.9 <= row['end_his_disperse_saturate'] < 1:
            return min(4, 0.06 * row['total_table'])
        elif row['end_his_disperse_saturate'] < 0.8:
            return min(5, 0.07 * row['total_table'])
    # elif row['forecast_walkin_num_saturate'] >= 0.9 and row['forecast_walkin_num_saturate'] < 1:
    #     if row['end_his_disperse_saturate'] >= 0.8:
    #         return row['max_tab_num_90percent'] - row['forecast_walkin_num']
    #     else:
    #         return 1.2 * (row['max_tab_num_90percent'] - row['forecast_walkin_num'])
    # elif row['forecast_walkin_num_saturate'] >= 0.7 and row['forecast_walkin_num_saturate'] < 0.9:
    #     if row['end_his_disperse_saturate'] >= 0.7:
    #         return row['max_tab_num_90percent'] - row['forecast_walkin_num']
    #     else:
    #         return 1.2 * (row['max_tab_num_90percent'] - row['forecast_walkin_num'])
    # else:
    #     return (row['max_tab_num_90percent'] - row['forecast_walkin_num']) / row['compliance_rate']

    return row['max_tab_num_90percent'] - row['forecast_walkin_num']



def fallback_strategy(ll1):
    # **兜底策略一，小时投放量不能大于该桌型的总桌数**
    # 1. 预测散客饱和度很低、历史饱和度也很低（0.2），那么限制投放量为桌数。
    # 2. 投放量小于最大可承接桌数。
    # 1008 直接限制最大为桌数
    ll1['push_number'] = np.where(
        (ll1['forecast_walkin_num_saturate'] < 0.2) &
        (ll1['disperse_saturate'] < 0.2) &
        (ll1['push_number'] > ll1['total_table']),
        ll1['total_table'],
        ll1['push_number']
    )
    ll1['push_number'] = ll1['push_number'].clip(0, ll1['max_tab_num_90percent'])
    # # 限制为总桌数
    ll1['push_number'] = ll1['push_number'].clip(0, ll1['total_table'])
    # ##  参考投放量计算
    # ll1 = get_his_push(ll1)
    ll1['push_reference_value'] = np.where(ll1['is_holiday'] == 0, ll1['his_push_num'], ll1['his_push_num_type'])

    # ll1 = ll1.query('capacity==3')
    # %% ## 兜底策略二、参考平均小时投放量 不能比这个少
    s1 = sum(np.where(ll1['push_number'] < ll1['push_reference_value'], 1, 0))
    print(f'total is {len(ll1)},push less than his {s1}')
    ll1['push_number'] = np.where(ll1['push_number'] < ll1['push_reference_value'], ll1['push_reference_value'],
                                  ll1['push_number'])
    s1 = sum(np.where(ll1['push_number'] < ll1['push_reference_value'], 1, 0))
    print(f'after total is {len(ll1)},push less than his {s1}')
    # ## 兜底策略三、大桌包间少、高饱和度则，参考历史投放量。
    # **大桌、包间少的定义，高饱和度的定义**
    # **小于5，历史、预测饱和度大于0.7**
    ll1['new_push_number'] = np.where(
        (ll1['capacity'] >= 4) &
        (ll1['total_table'] < 5) &
        (ll1['end_his_disperse_saturate'] > 0.7) &
        (ll1['forecast_walkin_num_saturate'] > 0.7) &
        (ll1['push_number'] > ll1['push_reference_value']),
        0.5 * (ll1['push_number'] + ll1['push_reference_value']),
        ll1['push_number'])
    # 兜底策略四
    # 中卓上探查15% 大桌10% 超大桌 +1  包间+1 探
    ll1['new_push_number'] = np.where((ll1['capacity'] == 2) & (~ll1['push_reference_value'].isna()),
                                      np.minimum(ll1['push_reference_value'] + ll1['total_table'] * 0.05,
                                                 ll1['new_push_number']), ll1['new_push_number'])
    ll1['new_push_number'] = np.where((ll1['capacity'] == 3) & (~ll1['push_reference_value'].isna()),
                                      np.minimum(np.maximum(ll1['push_reference_value'] + ll1['total_table'] * 0.05,
                                                            ll1['push_reference_value'] + 2),
                                                 ll1['new_push_number']), ll1['new_push_number'])
    ll1['new_push_number'] = np.where((ll1['capacity'] == 4) & (~ll1['push_reference_value'].isna()),
                                      np.minimum(np.maximum(ll1['push_reference_value'] + ll1['total_table'] * 0.05,
                                                            ll1['push_reference_value'] + 1),
                                                 ll1['new_push_number']), ll1['new_push_number'])
    ll1['new_push_number'] = np.where((ll1['capacity'] == 5) & (~ll1['push_reference_value'].isna()),
                                      np.minimum(np.maximum(ll1['push_reference_value'] + ll1['total_table'] * 0.05,
                                                            ll1['push_reference_value'] + 1),
                                                 ll1['new_push_number']), ll1['new_push_number'])
    #
    # ll1['new_push_number'] = (1 - ll1[['disperse_saturate', 'forecast_walkin_num_saturate']].min(axis=1)) * ll1['new_push_number']
    ll1['new_push_number'] = np.ceil(ll1['new_push_number'])  # 向上取整

    # 限制下再
    ll1['new_push_number'] = ll1['new_push_number'].clip(0, ll1['total_table'])
    ## 限制下最大桌数，包间一定保留一桌
    ll1['new_push_number'] = np.where(ll1['capacity'] == 5 & (ll1['total_table'] > 1),
                                      np.minimum(ll1['total_table'] - 1, ll1['new_push_number']),
                                      ll1['new_push_number'])

    trans_num = {1: 4, 2: 2, 3: 2, 4: 1, 5: 1}
    ll1['up_number'] = ll1['capacity'].map(trans_num)
    # ll1['new_push_number_base_up'] = np.where(np.isnan(ll1['push_reference_value']),
    #                                           round(ll1['total_table'] * 0.3, 0),
    #                                           ll1['push_reference_value'] + ll1['up_number'])
    #
    # ll1['new_push_number_base_up'] = np.ceil(ll1['new_push_number_base_up'])  # 向上取整
    #
    # # 限制下再
    # ll1['new_push_number_base_up'] = ll1['new_push_number_base_up'].clip(0, ll1['total_table'])
    # ## 限制下最大桌数，包间一定保留一桌
    # ll1['new_push_number_base_up'] = np.where(ll1['capacity'] == 5 & (ll1['total_table'] > 1),
    #                                           np.minimum(ll1['total_table'] - 1, ll1['new_push_number_base_up']),
    #                                           ll1['new_push_number_base_up'])


    return ll1


def get_push_number(ll1):
    # 预测需求饱和度
    ll1['forecast_walkin_num_saturate'] = ll1['forecast_walkin_num'] / ll1['max_tab_num_90percent']
    # 获取历史参考投放量
    # date_imfor = get_date_imfor()
    # ll1 = get_date_type(ll1, 'new_datetime', date_imfor)
    ll1['total_table'] = pd.to_numeric(ll1['total_table'])
    ll1['dayofweek'] = ll1['week_day']
    ll1['adb_time'] = ll1['forecast_date']
    ll1.rename(columns={'hour': 'time'}, inplace=True)
    ll1['time'] = ll1['time'].astype(int)
    # In[68]: 两种饱和度
    ll1['end_his_disperse_saturate'] = np.where(ll1['is_holiday'] == 0,
                                                (ll1['disperse_saturate'] + ll1['dif_disperse_saturate']) / 2
                                                , ll1['dif_disperse_saturate'])
    print(ll1)
    # 应用自定义函数
    ll1['push_number'] = ll1.apply(calculate_value, axis=1)
    ll1['push_number'] = np.where(np.isnan(ll1['push_number']), 0.8 * ll1['total_table'], ll1['push_number'])
    ll1['push_number'] = np.ceil(ll1['push_number']).astype(int)  # 向上取整
    print(ll1)
    # 兜底策略
    ll1 = fallback_strategy(ll1)
    # 根据预定量降低投放量
    ## 第一种 后一个小时投放量减去前一小时的已预定量
    #
    ## 第二种 距离大于15天 投放一半
    date_time = ll1['adb_time'].unique()
    date_time.sort()
    dict1 = {}
    for i, j in enumerate(date_time):
        dict1[j] = i + 1
    ##
    ll1['distance_day'] = ll1['adb_time'].map(dict1)
    ll1['limit_push'] = np.where(ll1['distance_day'] >= 15, 0.5 * ll1['new_push_number'], ll1['new_push_number'])
    ll1['limit_push'] = np.ceil(ll1['limit_push'])
    #
    # get_yesterday = fetch(f"""select * from alg_prd.ads_put_in_foundation_di where ds='{bizdatem1}'""")

    print(f'投放量大于桌数的数量{ll1[ll1.new_push_number > ll1.total_table].shape[0]}')
    # end_data = ll1[['adb_time', 'store_code', 'store_name', 'time', 'capacity', 'new_push_number', 'limit_push']]
    # end_data = ll1[['adb_time', 'store_code', 'store_name', 'time', 'capacity', 'new_push_number']]
    end_data = ll1[
        ['adb_time', 'store_code', 'store_name', 'time', 'capacity', 'new_push_number', 'limit_push']]
    # end_data_template = ll1[['adb_time', 'store_code', 'store_name', 'capacity', 'total_table']].drop_duplicates()
    # 建立主表，保证数据是全的 业务日期门店  + 门店 桌型 + time
    # 这里的主表要注意
    end_data_template = ll1[['adb_time', 'store_code', 'store_name', 'capacity', 'total_table']].drop_duplicates()
    # store_and_capacity = data[['store_code', 'capacity', 'total_table']].drop_duplicates()
    # store_and_capacity = fetch(""" SELECT
    #                                     store_code,
    #                                     capacity,
    #                                     total_table
    #                                 FROM
    #                                     uat.ai_push_temporary_0417
    #                                 GROUP BY
    #                                     store_code,
    #                                     capacity,
    #                                    total_table;""")
    # end_data_template = end_data_template.merge(store_and_capacity, on='store_code', how='left')

    hours = pd.Series(range(24), name='time')
    end_data_template = end_data_template.merge(hours, how='cross')
    end_data_template = end_data_template.merge(end_data, how='left',
                                                on=['adb_time', 'store_code', 'store_name', 'capacity', 'time'])
    # end_data = ll1[['adb_time', 'store_code', 'store_name', 'time', 'capacity', 'new_push_number']]
    end_data_template['new_push_number_ratio'] = np.round(end_data_template['total_table'] * 0.3)
    end_data_template['new_push_number'] = np.where(
        end_data_template['new_push_number'].isna(),  # 条件：new_push_number 是否为空
        end_data_template['new_push_number_ratio'],  # 如果条件为 True，则取这个值
        end_data_template['new_push_number']  # 如果条件为 False，则保持原值
    )

    # end_data_template['new_push_number_base_up'] = np.where(
    #     end_data_template['new_push_number_base_up'].isna(),  # 条件：new_push_number 是否为空
    #     end_data_template['new_push_number_ratio'],  # 如果条件为 True，则取这个值
    #     end_data_template['new_push_number_base_up']  # 如果条件为 False，则保持原值
    # )

    end_data = end_data_template[['adb_time', 'store_code', 'store_name', 'time', 'capacity',
                                  'new_push_number', 'limit_push',]]

    end_data['adb_time'] = end_data['adb_time'].astype(str)
    end_data['store_code'] = end_data['store_code'].astype(int).astype(str)
    end_data['time'] = end_data['time'].astype(int).astype(str)
    end_data['capacity'] = end_data['capacity'].map({1: '2~4人桌', 2: '6人桌', 3: '8人桌', 4: '8人以上桌', 5: '包间'})

    # end_data = pd.merge(end_data, get_yesterday[['adb_time', 'store_code', 'store_name', 'time', 'capacity', 'xs_tfl']],
    #                     how='left', on=['adb_time', 'store_code', 'store_name', 'time', 'capacity'])
    # end_data['tfl_dif'] = end_data['new_push_number'] - end_data['xs_tfl']
    end_data['tfl_dif'] = -1
    end_data = end_data[['adb_time', 'store_code', 'store_name', 'time', 'capacity',
                         'new_push_number', 'limit_push', 'tfl_dif']]
    end_data = end_data.drop_duplicates()

    ll2 = ll1.query('new_push_number>70')
    return end_data, ll1


def insert_data(a, bus):
    options.tunnel.use_instance_tunnel = True
    options.tunnel.limit_instance_tunnel = False
    # 链接odps
    o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd',
             # 登陆账号
             secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB',
             # 登陆密码
             project='uat',
             # odps上的项目名称
             endpoint='http://service.cn-beijing.maxcompute.aliyun-inc.com/api')  # 官方提供的接口

    d1 = a.values.tolist()
    table = o.get_table('alg_prd.ads_put_in_foundation_di')
    table.delete_partition(partition_spec=f'ds={bus}', if_exists=True)  # 存在的时候才删除
    o.write_table('alg_prd.ads_put_in_foundation_di', d1, partition=f'ds = {bus}', create_partition=True)
    print('insert success')


def main():
    ll1 = get_forecast()  # 获取预测数据并且拼接
    a, b = get_push_number(ll1)
    busi_date = args['bizdate']
    insert_data(a, busi_date)
    return a, b


"""
依赖数据：    
data = pd.read_parquet('./data/dwd_put_in_foundation_forecast.parquet') - 截至今天的基础数据表 取2个月数据 统计相关参数
fr_data = pd.read_csv("./data/dwd_put_in_foundation_forecast_result.csv", encoding='gbk') - 未来30天预测结果
日期类型表 p2 = r"store_name.xlsx"
date_imfor = pd.read_csv("../data/hzy_date_imformation.csv", encoding='gbk')  # jupyter

tunnel download  -h=true -c=gbk -cf=true  dwd_put_in_foundation_forecast  E:/hdl_data/data/dwd_put_in_foundation_forecast.csv;
tunnel download  -h=true -c=gbk -cf=true  dwd_put_in_foundation_forecast_valid E:/hdl_data/data/dwd_put_in_foundation_forecast_valid.csv;
tunnel download  -h=true -c=gbk -cf=true  dwd_put_in_foundation_forecast_result  E:/hdl_data/data/dwd_put_in_foundation_forecast_result.csv;
select date_time,solar_term_name,holiday_type,other_holiday_type from cmdm.dim_date_ya;

如何上线？
1、往pai平台上导数-基础数据跟预测结果，日期类型、门店编码。 -- dataworks sql文件 依赖数据 执行即可。
2、挂pai任务，天更新往结果表吐数。
3、投放量是否修正？
4、预计工作量半天-一天
"""

col1 = ['real_tabs_num', 'total_table', 'busi_table_cou', 'busi_table_rate', 'pre_num',
        'pre_store_num', 'pre_store_trade_num', 'max_tab_num', 'disperse_num',
        'empty_tab', 'candidate', 'candidate_success', 'candidate_fail',
        'user_cancel', 'ftl', 'xs_tfl', 'table_allowance']
a, b = main()
# a.to_csv('./data/result_push1.csv', index=False)
print(a['new_push_number'].sum())
bb = b.query('store_name=="北京五十八店" and capacity==1 and adb_time==20241019')
print(f'task success cost {time.time() - t1}')
# a.to_excel('ana3.xlsx')
