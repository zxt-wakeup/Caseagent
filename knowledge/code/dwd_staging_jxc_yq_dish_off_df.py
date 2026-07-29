'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://help.aliyun.com/document_detail/90481.html
'''

import requests
import json
import pandas as pd
from odps import ODPS
from odps import options
import datetime

#链接odps
o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号
         secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码
         project='alg_prd', #odps上的项目名称
         endpoint='http://service.cn-beijing.maxcompute.aliyun-inc.com/api') #官方提供的接口


def get_base_date(bizdate, sql_base_data):
    sql_base_data = sql_base_data.format(bizdate=bizdate)
    with o.execute_sql(sql_base_data).open_reader() as reader:
        data = reader.to_pandas()
    df = pd.DataFrame(data)
    print(df.describe())
    return df


bizdate = args['bizdate']
print(f"version:{bizdate}")

now = datetime.datetime.strftime(datetime.datetime.now(), "%Y-%m-%d %H:%M:%S")
sql = f"""
    select 
        id,
        GET_JSON_OBJECT(section_value,'$.effTime') eff_time,
        GET_JSON_OBJECT(section_value,'$.createTime') create_time,
        GET_JSON_OBJECT(section_value,'$.createBy') create_by,
        GET_JSON_OBJECT(section_value,'$.createName') create_name,
        GET_JSON_OBJECT(section_value,'$.updateTime') update_time,
        GET_JSON_OBJECT(section_value,'$.updateBy') update_by,
        GET_JSON_OBJECT(section_value,'$.updateName') update_name,
        GET_JSON_OBJECT(section_value,'$.jobCode') job_code,
        GET_JSON_OBJECT(section_value,'$.jobName') job_name,
        GET_JSON_OBJECT(section_value,'$.departmentCode') department_code,
        GET_JSON_OBJECT(section_value,'$.departmentName') department_name,
        GET_JSON_OBJECT(section_value,'$.groupCode') group_code,
        GET_JSON_OBJECT(section_value,'$.brandCode') brand_code,
        GET_JSON_OBJECT(section_value,'$.brandName') brand_name,
        GET_JSON_OBJECT(section_value,'$.dishCode') dish_code,
        GET_JSON_OBJECT(section_value,'$.dishName') dish_name,
        GET_JSON_OBJECT(section_value,'$.status') status,
        GET_JSON_OBJECT(section_value,'$.processType') process_type,
        GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(section_value,'$.attrValueData'),'$.basicInfo'), '$.offReason') off_reason,
        GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(section_value,'$.attrValueData'),'$.basicInfo'), '$.shopCodes') shop_codes,
        GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(section_value,'$.attrValueData'),'$.basicInfo'), '$.shopNames') shop_names
    from argo_2.ods_ipms_dish_audit_record_df  
    where ds = '{bizdate}' and GET_JSON_OBJECT(section_value,'$.processType')=3
"""

df = get_base_date(bizdate, sql)

res_all = []
for index, row in df.iterrows():
    # print(f"----------------------------{index}-----------------------------------")
    id = row["id"]
    
    section_value = ''
    effTime = row['eff_time']
    createTime = row['create_time']
    createBy = row['create_by']
    createName = row['create_name']
    updateTime = row['update_time']
    updateBy = row['update_by']
    updateName = row['update_name']
    
    jobCode = row['job_code']
    jobName = row['job_name']
    departmentCode = row['department_code']
    departmentName = row['department_name']
    groupCode = row['group_code']
    brandCode = row['brand_code']
    brandName = row['brand_name']

    dishCode = row['dish_code']
    dishName = row['dish_name']
    status = row['status']

    processType = row['process_type']

    offReason = row['off_reason']
    shopCodes = json.loads(row['shop_codes'])
    shopNames = json.loads(row['shop_names'])
    

    for i, shop in enumerate(shopCodes):
        try : 
            store_name = shopNames[i]
        except :
            print(id)
            print(shopNames)

        res_all.append({
            "id": id,
            "eff_time": effTime,
            "create_time": createTime,
            "create_by": createBy,
            "create_name": createName,
            "update_time": updateTime,
            "update_by": updateBy,
            "update_name": updateName,
            "job_code": jobCode,
            "job_name": jobName,
            "department_code": departmentCode,
            "department_name": departmentName,
            "group_code": groupCode,
            "brand_code": brandCode,
            "dish_code": dishCode,
            "dish_name": dishName,
            "status": status,
            "process_type": processType,
            "off_reason": offReason,
            "store_code": shop,
            "store_name": store_name,
            "section_value": json.dumps(section_value) 
        })
        

res_df = pd.DataFrame(res_all)
print(f"res_df:{res_df.shape}")

data=res_df.values.tolist()

table = o.get_table('argo_2.dwd_staging_jxc_yq_dish_off_df')
pt=f'ds={bizdate}'
table.delete_partition(pt, if_exists=True)  # 存在的时候才删除
# #预测结果写到目标表
o.write_table('argo_2.dwd_staging_jxc_yq_dish_off_df', data, partition=pt, create_partition=True)