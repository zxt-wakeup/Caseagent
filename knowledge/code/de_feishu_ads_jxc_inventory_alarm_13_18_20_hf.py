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
hs = args['hs']
hs18 = args['hs18']
bzds = args['bzds']

import datetime

def is_weekday(input_date):
    # 将用户输入的日期字符串转换为日期格式
    current_date = datetime.datetime.strptime(input_date, '%Y%m%d').date()
    # 获取当前星期几（星期一为0，星期二为1，以此类推）
    weekday = current_date.weekday()
    # 如果当前日期是星期一、三、五，则返回1，否则返回0
    if weekday in [0, 2, 4]:
        return 1
    else:
        return 0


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
    def inputData(self,hs):
        sql = """
        SELECT store_code
              ,store_name
              ,employ_name
              ,employ_phone
              ,job_name
              ,city_name
              ,is_type
              ,yy
              ,material_name
        FROM alg_prd.ads_jxc_inventory_alarm_13_18_20_hf
        WHERE hs = {hs}
        """.format(hs = hs)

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

    def getStore(self,receive_id,store_name):
        
        url = 'https://open.feishu.cn/open-apis/im/v1/messages?receive_id_type=user_id'
        access_token = getAccessToken()
        headers = {
            "content-type": "application/json; charset=utf-8",
            'Authorization': 'Bearer ' + access_token
        }

        # 指定接收者的类型并设定其值
        data = {
        "receive_id": receive_id,
        "msg_type": "text",
        "content": json.dumps({
            "text": store_name + "你好，今日酒水盘点任务执行时，未先提交完成" + bzds + "交货日任务。如货已到会造成库存虚高，影响智能开货，易造成沽清。请在次日18点前，使用库存盘点或者联系运营重新下发任务进行盘点纠正库存"
            })
        }

        response = requests.post(url, headers=headers, json=data)
        if response.status_code == 200:
            return 'Success!'
        else:
            print('Error:', response.status_code, response.json())

    def getStore1(self,receive_id,store_name,material_name):
        
        url = 'https://open.feishu.cn/open-apis/im/v1/messages?receive_id_type=user_id'
        access_token = getAccessToken()
        headers = {
            "content-type": "application/json; charset=utf-8",
            'Authorization': 'Bearer ' + access_token
        }

        # 指定接收者的类型并设定其值
        data = {
        "receive_id": receive_id,
        "msg_type": "text",
        "content": json.dumps({
            "text": store_name + "您好，门店今日" + material_name + "盘点任务还未执行，盘点任务已经下发到kpad，系统自动开货依赖于各位盘点的库存数据，辛苦一定要按时盘点！\n盘点前注意事项：\n1、盘点前，未收货的任务（交货日" + bzds + "及以前的常规任务），一定要记得先完成收货\n2、外卖、员工餐及时操作领用出库、废弃物料及时操作主动废弃"
            })
        }

        response = requests.post(url, headers=headers, json=data)
        if response.status_code == 200:
            return 'Success!'
        else:
            print('Error:', response.status_code, response.json())
            
    def getStore2(self,receive_id,store_name,material_name):
        
        url = 'https://open.feishu.cn/open-apis/im/v1/messages?receive_id_type=user_id'
        access_token = getAccessToken()
        headers = {
            "content-type": "application/json; charset=utf-8",
            'Authorization': 'Bearer ' + access_token
        }

        # 指定接收者的类型并设定其值
        data = {
        "receive_id": receive_id,
        "msg_type": "text",
        "content": json.dumps({
            "text": store_name + "你好，今日" + material_name + "盘点任务执行时，未先提交完成" + bzds + "交货日任务。如货已到会造成库存虚高，影响智能开货，易造成沽清。请在次日12点前，使用库存盘点或者联系运营重新下发任务进行盘点纠正库存"
            })
        }

        response = requests.post(url, headers=headers, json=data)
        if response.status_code == 200:
            return 'Success!'
        else:
            print('Error:', response.status_code, response.json())
            

def run(bizdate,today,hs,hs18):
    print(is_weekday(today))
    data = getData()
    
    fei = sendMsg()
    df = data.inputData(hs)
    
    feishu_ids = []
    for index, row in df.iterrows():
        job_name = str(row['job_name'])
        is_type = str(row['is_type'])
        yy = str(row['yy'])
        material_name = str(row['material_name'])
        #13时酒水盘点前未收货告警
        if hs18 == '13' and is_type == '2' and yy == '盘点前未收货':
            print('13时酒水盘点前未收货告警')
            store_name = str(row['store_name'])
            employ_phone = [row['employ_phone']]
            receive_id = fei.getUserId(employ_phone)
            fei.getStore(receive_id,store_name)
            #feishu_ids.append(receive_id)
        #20时全品类&底料未盘点告警
        if hs18 == '20' and is_type in ('1','3') and yy == '未盘点':
            print('20时全品类&底料未盘点告警')
            store_name = str(row['store_name'])
            employ_phone = [row['employ_phone']]
            receive_id = fei.getUserId(employ_phone)
            fei.getStore1(receive_id,store_name,material_name)
        #22时全品类&底料盘点前未收货告警
        if hs18 == '22' and is_type in ('1','3') and yy == '盘点前未收货':
            print('22时全品类&底料盘点前未收货告警')
            store_name = str(row['store_name'])
            employ_phone = [row['employ_phone']]
            receive_id = fei.getUserId(employ_phone)
            fei.getStore2(receive_id,store_name,material_name)
            #feishu_ids.append(receive_id)
    # 将查询出的飞书id添加到DataFrame中
    #df['feishu_id'] = feishu_ids
    #print(df)
    
run(bizdate,today,hs,hs18)



