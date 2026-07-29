import os
import importlib, sys
importlib.reload(sys)
from odps import ODPS
import time
import datetime
from datetime import timedelta
import hashlib
import requests
import json
import logging
import traceback
import csv
import uuid
from odps import options
from typing import List
import re
import base64
from http import HTTPStatus
import pandas as pd

import dashscope
from volcengine.maas import MaasService, MaasException, ChatRole
from volcenginesdkarkruntime import Ark

options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False

prompt="""
你是一名专业的营养师，擅长为不同需求的就餐人群提供科学的菜品建议。现在需要你根据提供的菜品和原料信息，分别判断该菜品是否适合以下四类特殊需求人群：健身人群、孕妇人群、老人群体、三高群体。请按照以下要求输出你的建议：

判断标准：
1. 对每类人群分别给出明确的就餐建议，建议类型包括：推荐吃、可以吃、建议少量，不要出现其他的建议类型！
2. 若菜品信息不完全明确或存在模糊情况，默认建议“可以吃”
3. 简要说明每条建议的原因，重点考虑菜品的营养成分、烹饪方式、对特殊人群的潜在影响等因素
4. 菜品编码需完整保留，包括前置的 0

输出格式：
请严格按照以下 JSON 格式输出：
{
  "健身人群": "建议类型|简要原因",
  "孕妇人群": "建议类型|简要原因",
  "老人群体": "建议类型|简要原因",
  "三高人群": "建议类型|简要原因"
}

已知菜品信息：
菜品编码：%s
菜品名称：%s
原料组成：%s

请根据上述要求，给出针对这四类特殊人群的就餐建议。"""

class inputData():
    def __init__(self):
        pass
									
    def get_data_df(self,bizdate):
        sql = """
        select 
            a.dish_code,a.dish_name,
            nvl(CONCAT_WS(",",COLLECT_SET(material_name_b)),'') material_name_set
        from (
            SELECT 
                a.*,b.show_relate_id,c.dish_type_name
            FROM  
            (
                SELECT *
                from udi.src_chain_scm_wf_dish_report_df_remainder  a
                where a.status=6 and a.dr='0' and purpose=2 
                    and ds=MAX_PT('udi.src_chain_scm_wf_dish_report_df_remainder')
                    and dish_name not like '%测试%'
                    and TO_CHAR(update_time,'yyyymmdd')='{bizdate}'
            )a 
            LEFT JOIN 
            (
                SELECT * from
                udi.src_ipms_wf_dish_menu_info_common_df
                where ds=MAX_PT('udi.src_ipms_wf_dish_menu_info_common')
            )b ON a.menu_id=b.id
            LEFT JOIN 
            (
                select * from 
                udi.ods_ipms_pro_dish_type_df 
                where ds=MAX_PT('udi.ods_ipms_pro_dish_type_df')
            )c ON b.show_relate_id=c.relate_id
            WHERE dish_type_name is null or dish_type_name not in (
                    '即食火锅','方便菜肴','底料及礼盒','风味零食','特色周边','赠送及其他','春节礼盒',
                    '现做鲜食','萌宠餐食', '萌宠蛋糕', '萌宠零食')
                    and (parent_id!='C25A97FCD00000008E0000000035700A' or dish_type_name not like '%酒%') 
                    and (parent_id!='5F07E1E5BE074955000163E32F6DB000' or dish_type_name not like '%酒%')
        )  a 
        LEFT JOIN (
            SELECT SPLIT_PART(material_name_b, '（', 1) as material_name_b,bom_relate_id
            FROM                        
            udi.src_pos_pro_bom_material_pro_bom_stock_consume_df
            WHERE ds = MAX_PT('udi.src_pos_pro_bom_material_pro_bom_stock_consume_df')
        )b ON a.bom_relate_id=b.bom_relate_id
        GROUP BY a.dish_code,a.dish_name
        """.format(bizdate=bizdate)
        print(sql)
        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        return data

class DeepSeekChat():
    def __init__(self):
        self.client = Ark(
            api_key="dd3fd451-5927-4ea9-b062-4dd9fa2d8683", 
            base_url="https://ark.cn-beijing.volces.com/api/v3"
        )

    def skylark(self,prompt):
        completion = self.client.chat.completions.create(
            model="ep-20250829074826-cjjms",
            # model="ep-20250403191349-2rjnh",
            messages = [
                {"role": ChatRole.USER, "content": prompt},
            ],
        )
        response_content = completion.choices[0].message.content
        return response_content

def output(df):
    df_list = []
    for index, row in df.iterrows():
        dish_code = row['dish_code']
        dish_name = row['dish_name']
        material_name_set = row['material_name_set']
        for label_name, label_value in row['response'].items():
            df_list.append(pd.DataFrame({
                'dish_code': [dish_code],
                'dish_name': [dish_name],
                'material_name_set': [material_name_set],
                'label_name': [label_name],
                'label_value': [label_value]
            }))
    df_expanded =pd.concat(df_list, ignore_index=True)
    df_final = df_expanded[['dish_code', 'dish_name', 'material_name_set', 'label_name', 'label_value']]
    return df_final


def process(dish_df):
    responses=[]
    for index, row in dish_df.iterrows():
        print("当前菜品:", row['dish_name'])
        #输出的数据新增菜品编码字段，但要注意是str，否则前置0会被删除
        
        req_input = (prompt % (row['dish_code'],row['dish_name'],row['material_name_set']))
        
        print('*'*13+'prompt'+'*'*13)
        print(req_input)
        print('*'*30)

        retry_cnt=3
        for attempt in range(retry_cnt+1):
            try:
                response = chat.skylark(req_input)
                print('*'*13+'response'+'*'*13)
                print(response)
                print('*'*30)
                response_json = json.loads(response)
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
        res_dict['dish_code']=row['dish_code']
        res_dict['dish_name']=row['dish_name']
        res_dict['material_name_set']=row.get('material_name_set')[:30] if row.get('material_name_set') else None
        res_dict['response']=response_json
        responses.append(res_dict)
        
    # 输出得数据转化成pd格式
    df = pd.DataFrame(responses)
    df = output(df)
    print(df.head())

    # 将结果写入ads_alg_dish_preference_label_di
    data=df.values.tolist()
    table = o.get_table('alg_prd.ads_alg_dish_preference_label_di')
    pt='ds='+bizdate
    table.delete_partition(pt, if_exists=True)  # 存在的时候才删除
    o.write_table('alg_prd.ads_alg_dish_preference_label_di', data, partition=pt, create_partition=True)
    



if __name__ == '__main__':
    chat = DeepSeekChat()
    input = inputData()
    # bizdate = '20250424'
    bizdate = args['bizdate']
    dish_df = input.get_data_df(bizdate)
    print(dish_df.head())

    if dish_df.empty:
        print(f'ds:{bizdate} 无新菜品')
    else :
        process(dish_df)

