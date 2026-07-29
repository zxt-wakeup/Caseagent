import requests
import pandas as pd
import json,datetime

def get_access_token():
    app_id = "cli_a3cb85acb1fc900d"
    app_secret = "r9ghVWi6lRgl1HmVRflBHhDpFnY0E5xP"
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
    #print(tenant_access_token)
    return tenant_access_token

def sen_end_time(AccessToken,token,open_id,msg,endTime):
    # 设置请求的URL
    url = 'http://ipms.haidilao.com/hdl/app/seal/stock/order/goods/openGoodsStorageManager/idc/insertOpenGoodsTask'
    # url =  'https://ipms-uat.hdltest.com/hdl/app/seal/stock/order/goods/openGoodsStorageManager/idc/insertOpenGoodsTask' # 测试地址
    # # 设置请求头信息
    headers = {
        'Content-Type': 'application/json;charset=UTF-8',
        'token': token
    }
    payload = {
        "endTime": str(endTime)
    }
    # convert the payload to JSON
    json_payload = json.dumps(payload)
    # 发送POST请求
    response = requests.post(url, data=json_payload, headers=headers)
    # 解析响应数据
    if response.status_code == 200:
        response_data = response.json()
        print(response_data)
    else:
        sendMsg(AccessToken,open_id,msg)
        print(f'Request failed. Status code: {response.status_code}')


def sendMsg(AccessToken,open_id,msg):
    url = "https://open.feishu.cn/open-apis/im/v1/messages"
    params = {"receive_id_type":"open_id"}
    msgContent = {
        "text": msg,
    }
    req = {
        "receive_id": open_id, 
        "msg_type": "text",
        "content": json.dumps(msgContent)
    }
    payload = json.dumps(req)
    header = {
        "content-type": "application/json; charset=utf-8",
        "Authorization": "Bearer " + AccessToken 
    }
    response = requests.request("POST", url, params=params, headers=header, data=payload)

AccessToken = get_access_token()
open_id = "ou_071f89c7a2de40d8df7562d382ae2de8"
msg = "全品类开货下发通知失败"
token = '757aaa4ca24449539732ee4a286e5be2' # 正式
# token = '00000da07d3c430e83ad98d8b799000f' # 测试
str_calc_date = args["today"]
hh = args["hh"]
calc_date = datetime.datetime.strptime(str_calc_date, "%Y%m%d")

if int(hh) < 15:
    endTime = calc_date + datetime.timedelta(hours=13,minutes=30)
elif int(hh) == 16:
    endTime = calc_date + datetime.timedelta(hours=19,minutes=30)
else:
    endTime = calc_date + datetime.timedelta(hours=22)
    
print(endTime)
sen_end_time(AccessToken,token,open_id,msg,endTime)