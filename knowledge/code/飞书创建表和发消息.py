import os
import importlib,sys
importlib.reload(sys)
from odps import ODPS
import time
import datetime
from datetime import timedelta
import hashlib
import requests
import sys
import json
import logging
import traceback
import csv
import uuid
import pandas
from odps import options
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False

#获取通用token
def get_access_token():
    app_id = "cli_a3cb85acb1fc900d"
    app_secret = "r9ghVWi6lRgl1HmVRflBHhDpFnY0E5xP"
    url_app = "https://open.feishu.cn/open-apis/auth/v3/app_access_token/internal"
    # 请求头-请求Header（字典形式储存）
    header_app = {"content-type": "application/json; charset=utf-8"}
    # 请求体-请求Body（字典形式储存）
    post_data_app = {"app_id": app_id,
                     "app_secret": app_secret}
    # 发送POST请求
    r_app = requests.post(url_app, post_data_app, header_app)
    # 获取tenant_access_token，通过global函数改变全局变量的值，作用例如：a变量全局是1，但在该方法内需要将a变为2使用
    global tenant_access_token
    tenant_access_token = r_app.json()['tenant_access_token']
    return tenant_access_token

#输入数据
class inputData():
    #Python中就规定好，函数的第一个参数，就必须是实例对象本身，并且建议，约定俗成，把其名字写为self,以safe为前缀的变量都可供类中的所有方法使用
    #类里面必须有主方法
    def __init__(self):
        pass

    def get_new_dish_data(self,bizdate):
        #py引用sql必须"""
        sql = """
        SELECT  t0.new_dish_id
                ,t0.dish_code
                ,t0.dish_name
                ,t0.shop_name
                ,t0.shop_name_amount
                ,TO_CHAR(t0.sx_create_time,'yyyy-mm-dd hh:mm:ss') as sx_create_time
                ,t1.creator_name AS creator_name
                ,t0.sx_status
                ,t0.ds
        FROM    (
                    SELECT  new_dish_id
                            ,dish_code
                            ,dish_name
                            ,CONCAT_WS(',',COLLECT_SET(shop_name)) AS shop_name
                            ,COUNT(shop_name) AS shop_name_amount
                            ,sx_create_time
                            ,CASE   WHEN sx_status = 6 THEN 'POS处理成功'
                                    WHEN sx_status = 0 THEN '待执行'
                                    WHEN sx_status = 1 THEN '失败'
                                    WHEN sx_status = 2 THEN '成功'
                                    WHEN sx_status = 3 THEN '启动'
                                    WHEN sx_status = 4 THEN '暂停'
                                    WHEN sx_status = 5 THEN '停止'
                                    ELSE '异常'
                            END AS sx_status
                            ,ds
                    FROM    alg_prd.dws_new_dish_shelve_df
                    WHERE   ds = {bizdate}
                    AND     TO_CHAR(sx_create_time,'yyyymmdd') = ds
                    AND     market_foreign = 0 
                    GROUP BY new_dish_id
                             ,dish_code
                             ,dish_name
                             ,sx_create_time
                             ,sx_status
                             ,ds
                    ORDER BY sx_create_time DESC
                ) t0
        LEFT JOIN   (
                        SELECT  relation_id
                                ,creator_name
                        FROM    udi.ods_ipms_wf_task_record_df
                        WHERE   ds = {bizdate}
                        AND     dr = 'N' 
                        AND     task_type = '01' 
                        GROUP BY relation_id,creator_name
                    ) t1
        ON      t0.new_dish_id = t1.relation_id
        ORDER BY sx_create_time DESC
        """.format(bizdate = bizdate)#加{}符号

        #读取表并转化为dateframe格式
        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()

        #将dateframe的数据转化为列表，并返回
        data_list = data.values.tolist()
        return data_list

class feishuSheet():
    def __init__(self):
        self.tenant_access_token=get_access_token()

    def create_folder(self,month):
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
    
    
        url = "https://open.feishu.cn/open-apis/drive/v1/files/create_folder"
        data_json = json.dumps({
            "folder_token": "fldcnGmrPCur9cRUt8G3HyC7EIe" ,
            "name": "新品上市"+month
        })
    
        r = requests.request("POST", url, headers=header, data=data_json)
        print(r.content)

    def create_sheet(self,sheet_title,folder_token):
        tenant_access_token = self.tenant_access_token
        header = {
            "content-type": "application/json; charset=utf-8",
            "Authorization": "Bearer " + tenant_access_token 
        }
        
        payload = json.dumps({
	        "title": sheet_title,
            "folder_token": folder_token
        })
        url = "https://open.feishu.cn/open-apis/sheets/v3/spreadsheets"
        
        r = requests.request("POST",url, headers=header, data=payload)
        print(r.text)
        r = json.loads(r.content)
        
        if "code" in r and r["code"] == 0:
            sheet_token = r["data"]["spreadsheet"]["spreadsheet_token"]
            self.set_pri(sheet_token)
            return r["data"]["spreadsheet"]["spreadsheet_token"]
          
        return None

    def create_sheets(self,sheets_title,sheet_token):
        tenant_access_token = self.tenant_access_token
        header = {
            "content-type": "application/json; charset=utf-8",
            "Authorization": "Bearer " + tenant_access_token 
        }
        
        data = json.dumps({
          "requests": [
            {
              "addSheet": {
                "properties": {
                  "title": sheets_title,
                  "index": 0
                }
              }
            }
          ]
        })
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/sheets_batch_update"
        
        r = requests.request("POST",url, headers=header, data=data)
        r = json.loads(r.content)
        print(r)
        if "code" in r and r["code"] == 0:
            return r["data"]["replies"][0]["addSheet"]["properties"]["sheetId"]
        return None
    
    #插入数据
    def update_rows(self,sheet_token,data_list,sheet_range):
        # 获取tenant_access_token
        tenant_access_token = self.tenant_access_token
        #print(tenant_access_token)

        header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
        }

        data_json = {
        "valueRange": {
            "range": sheet_range,
            "values": data_list
        }
        }
        
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/values_prepend"
        r = requests.post(url=url, headers=header, json=data_json) 
        print(r.content) 
        return False

    #写入数据
    def write_sheet(self,sheet_token,sheet_id,data_list,row):
        tenant_access_token = self.tenant_access_token
        
        header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
        }

        data_len = len(data_list)
        begin = 0
        end = data_len

        while begin < end:
            page_size = 4000 if end - begin > 4000 else end - begin           
            sheet_range = sheet_id+"!A1:"+row
            data = data_list[begin:(begin+page_size)]
            self.update_rows(sheet_token,data,sheet_range)
            begin += page_size

    def add_range_columns(self,sheet_token,sheets_id):
        # 获取tenant_access_token
        tenant_access_token = self.tenant_access_token
        #print(tenant_access_token)

        header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
        }

        data_json = {
        "dimension": {
            "sheetId": sheets_id,
            "majorDimension": "COLUMNS",
            "length":6
        }
        }
        
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/dimension_range"
        r = requests.post(url=url, headers=header, json=data_json) 
        print(r.content)          
        return False
    
    
    def del_rows(self,sheet_token,sheet_id,begin,end):
        print(begin,end)
        tenant_access_token = self.tenant_access_token
        
        header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
        }
        
        data_json = {
            "dimension":{
                "sheetId":sheet_id,
                "majorDimension":"ROWS",
                "startIndex":begin,
                "endIndex":end
            }
        }
        
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/dimension_range"
        r = requests.request("DELETE",url=url, headers=header, json=data_json)    
        r = json.loads(r.content)
        
        if "code" in r and r["code"] == 0:
            return r
        return None

    def get_sheet_prop(self,sheet_token,sheet_id):
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
        url = "https://open.feishu.cn/open-apis/sheets/v3/spreadsheets/"+sheet_token+"/sheets/"+sheet_id
        r = requests.request("GET", url, headers=header)
        r = json.loads(r.content)
        
        if "code" in r and r["code"] == 0:
            prop = r["data"]["sheet"]
            row_count = prop["grid_properties"]["row_count"]
            return row_count
        return {}

    def set_pri(self,token):
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
    
    
        url = "https://open.feishu.cn/open-apis/drive/v1/permissions/"+token+"/public?type=sheet"
        payload = json.dumps({
        "comment_entity": "anyone_can_edit",
        "external_access": True,
        "invite_external": True,
        "link_share_entity": "tenant_editable",
        "security_entity": "anyone_can_edit",
        "share_entity": "anyone"
        })

        headers = {
          'Content-Type': 'application/json'
        }
        response = requests.request("PATCH", url, headers=header, data=payload)
        print(response.text)

    def set_validation(self,sheet_token,sheet_id,row):
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
    
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/dataValidation"
        payload = json.dumps(
                {
                    "range":sheet_id+"!W2:W"+row,
                    "dataValidationType":"list",
                    "dataValidation":{
                        "conditionValues":["是", "否"],
                        "options":{
                            "multipleValues":False,
                            "highlightValidData":True,
                            "colors":["#FB16C3","#FFB6C1"]
                        }
                    }
                }
        )
        headers = {
          'Content-Type': 'application/json'
        }
        response = requests.request("POST",url, headers=header, data=payload)
        print(response.text)
  
    def get_folder(self,name):
        root_folder_token = "fldcnGmrPCur9cRUt8G3HyC7EIe"
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
    
        url = "https://open.feishu.cn/open-apis/drive/v1/files?folder_token=" + root_folder_token
        r = requests.request("GET", url, headers=header)
        r = json.loads(r.text)
        if r["code"] != 0:
            return None
    
        folder = ""
        for file in r["data"]["files"]:
            if file["type"] == "folder" and file["name"] == name:
                folder = file["token"]
                break
    
        if folder == "":
            url = "https://open.feishu.cn/open-apis/drive/v1/files/create_folder"
            data_json = json.dumps({
                "folder_token": root_folder_token ,
                "name": name
            })
            r = requests.request("POST", url, headers=header, data=data_json)
            r = json.loads(r.text)
            if r["code"] != 0:
                return None
            return r["data"]["token"]
    
        return folder
    
    
#发送飞书消息
class sendMsg():
    def __init__(self):
        pass

    #发送消息向群组
    def send_feishu_group(self,data,url):
        # webhook
        url = url
        header = {
            "Content-type": "application/json; charset=utf-8"
        }
        requests.post(url, data=data, headers=header)

    def gen_feishu_msg(self,url, t,row):
        list_data=[
            [{
                "tag": "text",
                                "text": "申请日:" +t+" 待核查数："+row
                            },
                            {
                                "tag": "a",
                                "text": "请查看",
                                "href": url
                            }
                    ]
        ]
        #富文本格式
        data = {
                "msg_type": "post",
                "content": {
                    "post": { #外面套一个post，没找到这个方法，可有可无
                    "zh_cn": {
                        "title": "新品上市表",
                        "content": list_data
                    }
                }
            }
        }
        return json.dumps(data, ensure_ascii=True).encode("utf-8")

    #发飞书消息
    def send_feishu_msg(self,file_token,t,row):
        
        # 发送飞书电子表格的地址
        url = "https://haidilao.feishu.cn/sheets/"+file_token
        jsonArr = self.gen_feishu_msg(url, t,row);

        #飞书群webhook
        url="https://open.feishu.cn/open-apis/bot/v2/hook/18ac7bea-b751-4d94-a7ed-fee321be0971"
        self.send_feishu_group(jsonArr,url)

#定义一个方法，执行任务
def run(today,bizdate,month,dd,calc_time):
#实例化各个类，然后去写各个类
    input = inputData()
    sheet = feishuSheet()
    msg = sendMsg()

    #每月1号创建一个文件夹
    if dd == '01':
        sheet.create_folder(month)
    
    #获得文件夹token
    folder_token = sheet.get_folder("新品上市"+month)
    #在该token下创建表
    #sheet_token = sheet.create_sheet("新品上市"+today,folder_token)
    sheet_token = sheet.create_sheet("新品上市"+bizdate,folder_token)

    #创建sheet页面-新品表
    sheets_id = sheet.create_sheets("新品上市",sheet_token)
    #get_new_dish_data = input.get_new_dish_data(today)
    get_new_dish_data = input.get_new_dish_data(bizdate)

    if len(get_new_dish_data)>0:
        data_top = [["新品id","菜品编码","菜品名称","上新门店","上新门店数量","上新创建时间","创建人名称","申请状态","ds"]]
        data = data_top + get_new_dish_data
        row = sheet.get_sheet_prop(sheet_token,sheets_id)
        begin = 1
        if row > 0:
            end = int(row) - 1
            r = sheet.del_rows(sheet_token,sheets_id,begin,end)
            print(r)
        sheet.write_sheet(sheet_token,sheets_id,data,'X'+str(len(data))) #我想写到X列
        sheet.set_validation(sheet_token,sheets_id,str(len(data)))

    #发送飞书消息
    msg.send_feishu_msg(sheet_token,bizdate,str(len(get_new_dish_data)))

    #记录文件token ?我用吗？
    #clunms = []
    #rslt = []
    #clunms.append("智能开货核查"+month)
    #clunms.append(folder_token)
    #clunms.append("智能开货核查表"+today)
    #clunms.append(sheet_token)
    #clunms.append(calc_time)
    #rslt.append(clunms)
    #o.write_table('alg_prd.ads_algo_material_recommend_check_token_di', rslt, partition='ds='+today, create_partition=True)

today = args['today']
bizdate = args['bizdate']
month = args['month']
dd = args['dd']
calc_time = datetime.datetime.now().strftime('%Y-%m-%d %H:%M:%S')
#jupyter测试时用
#bizdate = '20230312'
#today = ''
#month = ''
#dd = ''
#calc_time = ''

#today为申请time
#输入参数跑这个方法
run(today,bizdate,month,dd,calc_time)