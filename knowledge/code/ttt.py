import os
import importlib, sys
importlib.reload(sys)
from odps import ODPS
import time
from datetime import datetime
from datetime import timedelta
import hashlib
import requests
import json
import logging
from odps import options
import pandas as pd
import argparse

import dashscope
from volcengine.maas import MaasService, MaasException, ChatRole
from volcenginesdkarkruntime import Ark
from concurrent.futures import ThreadPoolExecutor

options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False

# prompt="""
# 你是一个算法专家，现在有每个店物料每天的订货量和高低峰，订货日期可能不连续，可能是n个低峰日然后m个高峰日，并不是一个低峰日后跟着一个高峰日，请从这些数据中确认是否存在低峰平滑了高峰订货、最多平滑了多少及判定原因，
# 比如某个物料低峰订货一直是1，高峰订货一直是3，突然低峰订货变成2，后面的高峰订货变成2，若做了平滑，只会对后面第一个(或第一批连续)高峰日做平滑，可以认定为这个物料将高峰一个单位的订货平滑到了低峰，
# 输出格式{"是否做过平货订货":"是/否","平滑数量":"平滑数量(若未平滑则为-1)","判断原因":"具体原因","判断依赖数据":"判断依赖的数据"}
# 下面是订货数据，order_date是订货日期，order_num是订货量，date_attribute是高低峰(1:当天是高峰，2:当天是低峰)，数据为:%s"
# """
prompt="""
你是运筹优化与时间序列结构分析专家，需基于门店物料的每日订货数据，判定该物料是否存在「低峰平滑高峰订货」的行为，并量化最大平滑数量、说明判定原因及依赖数据。

 核心规则（必须严格遵循）
1. 基础定义：
   - 高峰日：date_attribute=1的订货日期；低峰日：date_attribute=2的订货日期；
   - 订货日期可能不连续，低峰/高峰会以「连续n天低峰（低峰批次）+连续m天高峰（高峰批次）」的形式出现（n≥1、m≥1），非单日交替；
   - 无固定基准值：每日订货量存在自然波动，无需计算“常规值”，仅通过「批次间的趋势关联」判定平滑行为。
2. 平滑判定核心逻辑：
   - 平滑行为判定条件（需同时满足）：
     1 某一低峰批次的订货量整体呈现「显著上升趋势」（相较于该批次之前最近的1个/多个低峰批次的订货量均值）；
     2 该低峰批次后「紧邻的第一个/第一批连续高峰批次」的订货量整体呈现「显著下降趋势」（相较于该高峰批次之前最近的1个/多个高峰批次的订货量均值）；
     3 低峰的上升与高峰的下降存在时间序列上的直接关联性（仅针对紧邻批次，非跨批次）；
   - 平滑行为本质：将高峰批次的部分订货量提前至前置低峰批次完成，表现为低峰订货量上升、紧邻高峰订货量下降。
3. 平滑数量量化规则：
   - 无基准值场景下，「最大平滑数量」为：min(低峰批次相较前期低峰批次的增量总和, 高峰批次相较前期高峰批次的减量总和)；
   - 若仅满足平滑行为判定条件但无法量化具体数值（如波动无明确增量/减量），平滑数量取可识别的最大关联波动值；
   - 平滑上升量≠下降量为正常场景，无需强制匹配，仅需基于趋势判定行为、基于实际波动量化最大平滑量。
4. 无平滑判定：低峰批次无显著上升趋势，或紧邻高峰批次无显著下降趋势，或两者无时间序列关联性。

### 输入数据格式
order_date（订货日期）、order_num（订货量）、date_attribute（高低峰：1=高峰，2=低峰），具体数据：%s

 严格按照以下格式输出，不要写处理过程，数据不足的情况在判断原因里写明即可
 输出格式（JSON字符串，字段不可缺失、值需符合规则）
{
  "是否做过平滑订货": "是/否",
  "平滑数量": 具体数值（未平滑则为-1；有平滑但无明确量化值时，填可识别的最大关联波动值）,
  "判断原因": "基于时间序列趋势分析的具体判定逻辑，需明确低峰/高峰批次的划分、各批次订货量均值、趋势变化（上升/下降）、时间关联性，说明平滑数量的计算依据",
  "判断依赖数据": "列出判定所依赖的关键数据（批次划分：起止日期+高低峰属性、各批次订货量列表+均值、增量/减量计算过程）"
}
"""

# 链接odps
o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd',  # 登陆账号
         secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB',  # 登陆密码
         project='argo_2',  # odps上的项目名称
         endpoint='http://service.cn-beijing.maxcompute.aliyun-inc.com/api')  # 官方提供的接口
# o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号
#          secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码
#          project='uat', #odps上的项目名称
#          endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')

def parse_args():

	parser = argparse.ArgumentParser(description="PythonV2 component script example.")
	parser.add_argument("--input1", type=str, default=None, help="Component input port 1.")
	parser.add_argument("--input2", type=str, default=None, help="Component input port 2.")
	parser.add_argument("--input3", type=str, default=None, help="Component input port 3.")
	parser.add_argument("--input4", type=str, default=None, help="Component input port 4.")
	parser.add_argument("--output1", type=str, default=None, help="Output OSS port 1.")
	parser.add_argument("--output2", type=str, default=None, help="Output OSS port 2.")
	parser.add_argument("--output3", type=str, default=None, help="Output MaxComputeTable 1.")
	parser.add_argument("--output4", type=str, default=None, help="Output MaxComputeTable 2.")
	parser.add_argument("--today", required=False, help='today')

	args, _ = parser.parse_known_args()
	return args




class inputData():
    def __init__(self):
        pass

    def get_data_df(self,today,today90):
        sql = """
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
                where a.material_code in (
                    select material_code
                    from argo_2.src_jxc_algo_mid_material_detail_df
                    where ds = max_pt('argo_2.src_jxc_algo_mid_material_detail_df')
                    and (first_level_name in ('常温','火锅底料','杂货','酒水','粮油干货','日常杂货') or second_level_name in ('水果','浆果小果类','核果仁果类','带壳厚皮类','瓜类大型果','柑橘橙柚类','果切类'))
                )
                and if(unit_molecule is null or unit_denominator is null or d.day_diff is null,0,1) = 1
                order by a.pos_store_id,a.material_code,a.order_date
            )
            group by pos_store_id,material_code
        ),
        sc_material as (
            select material_code
            from argo_2.dwd_jxc_material_grading_df
            where ds =max_pt('argo_2.dwd_jxc_material_grading_df')
            and category_name in ('蔬菜','瓜果茄类蔬菜','根茎类','花卉类','叶菜类','菌菇类','茎秆类蔬菜','花球类蔬菜','外卖专用果蔬','特色蔬菜')
            group by material_code
        )  
        select pos_store_id,order_data.material_code,store_name,material_name,
            to_json(order_data) order_data
        from order_data
        left anti join sc_material
        on order_data.material_code = sc_material.material_code
        where pos_store_id='40C00F283A053BAB000163E06628F007' --and material_code='4028198'
        --where pos_store_id in ('438BE31CA5D32C1E000163E06628F00A','40590FF86A7CD7B9000163E06628F045','45B63B0BC3D24BA0000163E06011D016')

        """.format(today=today,today90=today90)
        print(sql)
        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        return data

class DeepSeekChat():
    def __init__(self):
        self.client = Ark(
            # api_key="df5f4a99-fcf8-4d5c-bceb-de5a2f2a5f61",
            api_key="dd3fd451-5927-4ea9-b062-4dd9fa2d8683",
            base_url="https://ark.cn-beijing.volces.com/api/v3"
        )

    def skylark(self,prompt):
        completion = self.client.chat.completions.create(
            # model="ep-20260316170958-dzdhs",
            model="ep-20250829074826-cjjms",
            messages = [
                {"role": ChatRole.USER, "content": prompt},
            ],
        )
        response_content = completion.choices[0].message.content
        return response_content



def process(row):

    store_name = row['store_name']
    material_name = row['material_name']
    order_data = row['order_data']
    req_input = (prompt % (order_data))
    retry_cnt=3
    for attempt in range(retry_cnt+1):
        try:
            response = chat.skylark(req_input)
            # print('*'*13+'response'+'*'*13)
            # print(response)
            # print('*'*30)
            # response_json = json.loads(response)
            break  # 如果成功，跳出循环
        except Exception as e:
            print(f"Attempt {attempt + 1} failed: {str(e)}")
            if attempt < retry_cnt:
                print(f"Retrying in 1 second...")
                time.sleep(1)  # 等待1秒后重试
            else:
                print(f"All {retry_cnt} retries failed.")
                raise  # 重试次数用完后抛出异常
    res_dict = {}
    res_dict['pos_store_id'] = row['pos_store_id']
    res_dict['store_name'] = row['store_name']
    res_dict['material_code'] = row['material_code']
    res_dict['material_name'] = row['material_name']
    res_dict['order_data'] = row['order_data']
    res_dict['response'] = response
    return res_dict


def output(df):
    df_list = []
    for index, row in df.iterrows():
        pos_store_id = row['pos_store_id']
        store_name = row['store_name']
        material_code = row['material_code']
        material_name = row['material_name']
        order_data = row['order_data']
        response = row['response']
        df_list.append(pd.DataFrame({
            'pos_store_id': [pos_store_id],
            'store_name': [store_name],
            'material_code': [material_code],
            'material_name': [material_name],
            'order_data': [order_data],
            'response': [response]
        }))

    df_expanded =pd.concat(df_list, ignore_index=True)
    df_final = df_expanded[['pos_store_id', 'store_name', 'material_code', 'material_name', 'order_data','response']]
    return df_final


if __name__ == '__main__':
    chat = DeepSeekChat()
    input = inputData()
    # bizdate = '20250424'
    # today = '20260323'
    # args = parse_args()
    today ='20260601'##= args.today
    # dt = datetime.strptime(today, "%Y%m%d")
    #ym = dt.strptime("%Y%m")
    today90 = '20260301'##(dt - timedelta(days=90)).strftime("%Y%m%d")
    order_df = input.get_data_df(today,today90)

    if order_df.empty:
        print('无数据')
    else :
        with ThreadPoolExecutor(max_workers=1000) as pool:
            results = pool.map(process,order_df.to_dict('records'))

        df = pd.DataFrame(results)
        df = output(df)
        # print(str(df))
        table = o.get_table('argo_2_dev.dwd_jxc_algo_smooth_material_ai_result_df')
        pt='ds='+today
        table.delete_partition(pt, if_exists=True)
        data=df.values.tolist()
        o.write_table('argo_2_dev.dwd_jxc_algo_smooth_material_ai_result_df',data, partition=pt, create_partition=True)


