import requests
import pandas as pd
import json
import numpy as np
from odps import ODPS                                                                                                           
from odps import options
import time
import math

bizdate = args['bizdate']
today = args['today']

import datetime

def get_nth_monday(n):
    current_date = datetime.date.today()
    first_day_of_month = datetime.date(current_date.year, current_date.month, 1)
    first_weekday = first_day_of_month.weekday()

    if first_weekday <= 0:  # 如果第一天是周一或之后的日期
        days_until_next_monday = 0 - first_weekday
    else:  # 如果第一天是周日或之前的日期
        days_until_next_monday = 7 - first_weekday

    first_monday = first_day_of_month + datetime.timedelta(days=days_until_next_monday)

    # 如果第一周的周一不在本月，则将first_monday设为下个月的第一个周一
    if first_monday.month != current_date.month:
        first_monday = first_day_of_month + datetime.timedelta(days=7)

    target_monday = first_monday + datetime.timedelta(days=(n - 1) * 7)
    return target_monday.strftime("%Y%m%d")  # 返回日期字符串格式为20231023

# 获取token 进销存应用密钥 提供者：张腾龙
def getAccessToken():
    app_id = "cli_a3dce92e8dbbd00e"
    app_secret = "iw5c9CRZz9uRxRzp2CtUReGQC3maLivn"
    url_app = "https://open.feishu.cn/open-apis/auth/v3/app_access_token/internal"
    # 请求Header（字典形式储存）
    header_app = {"content-type": "application/json; charset=utf-8"}
    # 请求Body（字典形式储存）
    post_data_app = {"app_id": app_id,
                     "app_secret": app_secret}
    # 发送POST请求
    r_app = requests.post(url_app, post_data_app, header_app)
    # 获取tenant_access_token
    global tenant_access_token
    tenant_access_token = r_app.json()['tenant_access_token']
    print(tenant_access_token)
    return tenant_access_token    


class getData():
    def __init__(self):
        self.o =  ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                project='uat', #odps上的项目名称                                                                                       
                endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')
    
    #加载核查后的数据
    def inputData(self,bizdate):
        sql = """
        SELECT mon
        ,store_code
        ,store_name
        ,je_1
        ,je_2
        ,employ_name
        ,employ_phone
        ,job_name
        ,top_zp
        ,dc
        ,ds
        FROM alg_prd.dwd_jxc_meals_chain_df
        WHERE ds = {bizdate}
        """.format(bizdate = bizdate)

        with self.o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        
        df = pd.DataFrame(data)

        return df



class sendMsg():
    def __init__(self):
        self.AccessToken = getAccessToken()
    def getUserId(self,usrMobiles):
        mobiles = usrMobiles
        header = {
            "content-type": "application/json; charset=utf-8",
            "Authorization": "Bearer " + self.AccessToken 
        }
        params = {"user_id_type":"user_id"}
        url = "https://open.feishu.cn/open-apis/contact/v3/users/batch_get_id"
        payload = {
        "mobiles": mobiles
        }
        json_payload = json.dumps(payload)
        response = requests.request("POST",url,params=params, headers=header, data=json_payload)
        if response.status_code == 200:
            response_data = response.json()
            #print(response_data)
            user_id = response_data.get('user_id', '000')  # 获取 'user_id' ，如果不存在则返回 '无'
            #print(user_id)
            try:
                userid = response_data["data"]["user_list"][0]["user_id"]
                #print(userid)
                #防止对接口压力过大
                time.sleep(0.1)
                return userid
            except Exception as e:
                return '000'
        else:
            return f'Request failed. Status code: {response.status_code}'

    def getStore(self,dc_num,receive_id,store_name,top_zp):
        
        url = 'https://open.feishu.cn/open-apis/im/v1/messages?receive_id_type=user_id'
        access_token = getAccessToken()
        headers = {
            "content-type": "application/json; charset=utf-8",
            'Authorization': 'Bearer ' + access_token
        }

        # 指定接收者的类型并设定其值
        #dc_num = '10000'
        #receive_id = '5c3de1g4'
        data = {
        "receive_id": receive_id,
        "msg_type": "text",
        "content": json.dumps({
            "text": store_name + "上月至今未使用kpad促销功能， 故提醒门店根据实际情况优先进行促销哦~如不需提醒，本店店经理可飞书私信刘梦说明原因取消\n\n全国共计" + dc_num + "家门店正在进行促销，有效降低了相关费用，减少了废弃。kpad促销操作问题联系刘梦\n应用场景&场景注释\n①商品备多or销售不好：无法复冻及回收的商品，短期内需要尽快消耗\n②开货错误：开货了短保商品，短期内需要尽快消耗\n③活动品库存积压：某活动菜品活动结束后，销量下滑严重，商品出现库存积压\n④不可抗力因素：临时紧急闭店或生意明显下滑，商品急需消耗库存\n⑤更换原材料商品：原有物料急需消耗库存"
            })
        }

        response = requests.post(url, headers=headers, json=data)
        if response.status_code == 200:
            return 'Success!'
        else:
            print('Error:', response.status_code, response.json())

    def getStore1(self,dc_num,receive_id,store_name,top_zp):
        
        url = 'https://open.feishu.cn/open-apis/im/v1/messages?receive_id_type=user_id'
        access_token = getAccessToken()
        headers = {
            "content-type": "application/json; charset=utf-8",
            'Authorization': 'Bearer ' + access_token
        }

        # 指定接收者的类型并设定其值
        #dc_num = '10000'
        #receive_id = '5c3de1g4'
        data = {
        "receive_id": receive_id,
        "msg_type": "text",
        "content": json.dumps({
            "text": store_name + "上月至今未使用kpad促销功能， 故提醒门店根据实际情况优先进行促销哦~如不需提醒，本店店经理可飞书私信刘梦说明原因取消\n\n全国共计" + dc_num + "家门店正在进行促销，有效降低了相关费用，减少了废弃。kpad促销操作问题联系刘梦\n应用场景&场景注释\n①商品备多or销售不好：无法复冻及回收的商品，短期内需要尽快消耗\n②开货错误：开货了短保商品，短期内需要尽快消耗\n③活动品库存积压：某活动菜品活动结束后，销量下滑严重，商品出现库存积压\n④不可抗力因素：临时紧急闭店或生意明显下滑，商品急需消耗库存\n⑤更换原材料商品：原有物料急需消耗库存\n辛苦您填写调查问卷：https://wenjuan.feishu.cn/m/cfm?t=sDfNbwhh8EOi-e5vy"
            })
        }

        response = requests.post(url, headers=headers, json=data)
        if response.status_code == 200:
            return 'Success!'
        else:
            print('Error:', response.status_code, response.json())
            

def run(bizdate,today):

    data = getData()
    
    fei = sendMsg()

    df = data.inputData(bizdate)

    nth_monday = get_nth_monday(3)
    
    feishu_ids = []
    for index, row in df.iterrows():
        top_zp = str(row['top_zp'])
        store_name = str(row['store_name'])
        employ_phone = [row['employ_phone']]
        dc = str(row['dc'])
        receive_id = fei.getUserId(employ_phone)

        if today == nth_monday:
            fei.getStore1(dc,receive_id,store_name,top_zp)
        else:
            fei.getStore(dc,receive_id,store_name,top_zp)
        feishu_ids.append(receive_id)
        #print(feishu_id)
    # 将查询出的飞书id添加到DataFrame中
    df['feishu_id'] = feishu_ids
    print(df)

run(bizdate,today)



