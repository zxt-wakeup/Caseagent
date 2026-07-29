'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://help.aliyun.com/document_detail/90481.html
'''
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

from odps import ODPS
from odps import options
import pandas as pd
import datetime
import joblib
import sys
from lightgbm.sklearn import LGBMRegressor
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False
#链接odps
o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号
         secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码
         project='uat', #odps上的项目名称
         endpoint='http://service.cn-beijing.maxcompute.aliyun-inc.com/api') #官方提供的接口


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

class inputData():
    def __init__(self):
        pass
									
    def get_wl_data_new(self,bizdate):
        sql = """
        select a.* from 
        (
        select * from (
        select --a.shop_id,c.store_name, 
        a.dish_code, dishs.dish_name,a.material_code, a.material_name, a.loss_rate/100  
        ,row_number() over(partition by  a.shop_id,  a.material_code order by a.loss_rate ) rn 
        ,count(distinct  a.loss_rate ) over(partition by  a.shop_id,  a.material_code ) rn1 
        FROM udi.ods_chain_pro_dish_loss_record_df a
        inner join --取最新状态 ，避免重复
        (select  a.dish_code, a.material_code, max(updated_time)updated_time
          from  udi.ods_chain_pro_dish_loss_record_df a
          where  a.ds='20240328'  and dr='N'
          group by  a.dish_code, a.material_code
          ) zi
          on a.dish_code=zi.dish_code
          and a.material_code=zi.material_code
          and a.updated_time=zi.updated_time
        left join  
        ( ---可开货

        select distinct  material_code
         from alg_prd.src_jxc_scm_open_goods_shop_material_df  a  

          --智能开货门店
        inner join (
                                SELECT 
                                    distinct b.store_name,b.shop_id
                                FROM    
                                    (SELECT * FROM alg_prd.src_feishu_extract_material_recommend_check_df 
                                    WHERE SUBSTR(hs,1,8) >=  '20240201' AND check_status = '已核查'
                                    AND type IN ('experiment02','experiment01','cutorder') AND status IN ('0','3')
                                    ) a 
                                LEFT JOIN 
                                    (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df 
                                    WHERE SUBSTR(ds,1,8) >=  '20240201') b  
                                ON  a.data_id = b.data_id
                                where b.store_name  is not null
                                    )c 
                        on a.shop_id=c.shop_id
        where ds= concat({bizdate},'09')
        and open_goods_status=1
        and deleted=0
        ) b 
        on a.material_code=b.material_code


        left join  
             (
                 SELECT
                
               -- mdm_dish_id,        --菜品主键
                dish_code,          --菜品统一编码
              --  dish_unicode,       --菜品短编码
                max(dish_name) dish_name       --菜品名
               -- standard_name,      --规格名称
               -- consumption_rate    --菜品税率
            FROM 
                cmdm.dim_itm_dish
            WHERE
             ds = max_pt('cmdm.dim_itm_dish')
             group by dish_code
             ) dishs
        on a.dish_code=dishs.dish_code



        where a.ds={bizdate}  and dr='N'
        
        )a  
        where rn1>1
        )a  
        
        left join  alg_prd.open_marterial_lossrate_not_certect_remainder_whitepaper wp
        
        on cast(a.dish_code as int )=cast (wp.dish_code as int )
        and cast (a.material_code as int )=cast (wp.material_code as int )
        and wp.ds={bizdate}
        
        where  wp.dish_code is null
        """.format(bizdate = bizdate)

        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        
        data_list = data.values.tolist()
        return data_list


class feishuSheet():
    def __init__(self):
        self.tenant_access_token=get_access_token()

    def create_folder(self,bizdate):
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
    
    
        url = "https://open.feishu.cn/open-apis/drive/v1/files/create_folder"
        data_json = json.dumps({
            "folder_token": "fldcnGmrPCur9cRUt8G3HyC7EIe" ,       #这里用修改吗？
            "name": "自动开货门店物料损耗维护不一致清单"+bizdate           #修改名称
        })
    
        r = requests.request("POST", url, headers=header, data=data_json)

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
        if "code" in r and r["code"] == 0:
            return r["data"]["replies"][0]["addSheet"]["properties"]["sheetId"]
        return None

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
        return False

    def write_sheet(self,sheet_token,sheet_id,data_list):
        tenant_access_token = self.tenant_access_token
        
        header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
        }

        data_len = len(data_list)
        begin = 0
        end = data_len
        pos = 1
        while begin < end:
            page_size = 4000 if end - begin > 4000 else end - begin
            sheet_range = sheet_id+"!A"+str(pos + begin)+":AK"+str(begin + page_size )
            data = data_list[begin:(begin+page_size)]
            
            self.update_rows(sheet_token,data,sheet_range)

            begin += page_size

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


class sendMsg():
    def __init__(self):
        pass

    def send_feishu_group(self,data,url,todayhs):
        # webhook
        url = url
        todayhs = todayhs
        header = {
            "Content-type": "application/json; charset=utf-8"
        }
        requests.post(url, data=data, headers=header)

    def gen_feishu_msg(self,url, row,todayhs):

        list_data=[
            [{
                "tag": "text",
                                "text": "不一致的物料+菜品数量："+row
                            },
                            {
                                "tag": "a",
                                "text": "请查看",
                                "href": url
                            },
#                             {
#                                 "tag": "at",
#                                 "user_id": "e4c83846"
#                             },
#                             {
#                                 "tag": "at",
#                                 "user_id": "6g7gg24e"
#                             },
#                             {
#                                 "tag": "at",
#                                 "user_id": "98a64g1g"
#                             },
#                             {
#                                 "tag": "at",
#                                 "user_id": "gg3d64bf"
#                             },
                            {
                                "tag": "at",
                                "user_id": "42685a1c"
                            }
#                 ,
#                             {
#                                 "tag": "at",
#                                 "user_id": "8c39cffc"
#                             }
                    ]
        ]
        data = {
                "msg_type": "post",
                "content": {
                    "post": {
                    "zh_cn": {
                        "title": todayhs + "自动开货店物料维护损耗率不一致列表",
                        "content": list_data
                    }
                }
            }
        }
        return json.dumps(data, ensure_ascii=True).encode("utf-8")
        
    def send_feishu_msg(self,file_token,row,todayhs):
        
        # 发送飞书电子表格的地址
        url = "https://haidilao.feishu.cn/sheets/"+file_token
        jsonArr = self.gen_feishu_msg(url,row,todayhs);

        #飞书群webhook
#         url="https://open.feishu.cn/open-apis/bot/v2/hook/5b27ea3e-efed-442a-8fb1-f41653e5a111"
        url="https://open.feishu.cn/open-apis/bot/v2/hook/da05870b-0662-4f5b-8649-e92c802bce67" #测试
        self.send_feishu_group(jsonArr,url,todayhs)





def run(bizdate,todayhs):
    input = inputData()
    sheet = feishuSheet()
    msg = sendMsg()

    #每次创建一个文件夹
    sheet.create_folder(bizdate)

    folder_token = sheet.get_folder("物料损耗维护不一致清单"+bizdate)

    sheet_token = sheet.create_sheet("物料损耗维护不一致清单",folder_token)
																									
    sheets_id = sheet.create_sheets("物料损耗维护不一致清单",sheet_token)

    data_list_wl = input.get_wl_data_new(bizdate)    

    if len(data_list_wl)>0:
        data_top = [["菜品code","菜品名称","物料编码","物料名称","损耗率","物料对应的菜品序号","损耗率不一致的数量"]]
        data = data_top + data_list_wl
# dish_code	dish_name	material_code	material_name	_c4	rn	rn1
        sheet.write_sheet(sheet_token,sheets_id,data)

    time.sleep(5)
    if len(data_list_wl)>0:   # 有内容就 发送飞书消息
        msg.send_feishu_msg(sheet_token,str(len(data_list_wl)),todayhs)

# 抽取白名单

class get_feishuSheet():
    def __init__(self):
        self.tenant_access_token=get_access_token()


    def get_all_rows(self,file_token,sheet_token):
        tenant_access_token = self.tenant_access_token
        
        header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
        }
        
        page_cnt = 1000
        idx_begin = 1
        idx_end = page_cnt
        rslt = []
        while True:

            ranges = sheet_token+"!A"+str(idx_begin)+":G"+str(idx_end) 
            print(ranges)
            url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+file_token+"/values/"+ranges
        
            r = requests.get(url=url, headers=header)    
            r = json.loads(r.content)
            valid_row_cnt = 0
            if "code" in r and r["code"] == 0:
                flag = False
                for row in r["data"]["valueRange"]["values"]:
                    if row[0] is not None or row[1] is not None :
                        rslt.append(row)
                        #print(len(rslt))                    
                    if row[0] is not None or row[1] is not None :
                        valid_row_cnt += 1

                if valid_row_cnt == 0:
                    break
            

            idx_begin += page_cnt
            idx_end += page_cnt
            
        return rslt[1:]


f = get_feishuSheet()
#物料损耗白名单url：https://haidilao.feishu.cn/sheets/Azpms12Jyhm54ZtxUT0cIOgmnog?sheet=0ObqWe
file_token = "Azpms12Jyhm54ZtxUT0cIOgmnog" 
sheet_token = "0ObqWe"

bizdate = args['bizdate']
todayhs = args['todayhs']

sheet_data = f.get_all_rows(file_token,sheet_token)
print(sheet_data)

if len(sheet_data) > 0:
    table = o.get_table('alg_prd.open_marterial_lossrate_not_certect_remainder_whitepaper')
    pt = "ds =" + bizdate 
#     pt='type="'+t+'",ds='+ds+',hh= "white_list" '
    # 存在的时候才删除
    table.delete_partition(pt, if_exists=True) 
    
    o.write_table('alg_prd.open_marterial_lossrate_not_certect_remainder_whitepaper',sheet_data, partition=pt, create_partition=True)  
   


# bizdate = '20240311'
# todayhs = '2024031109'

run(bizdate,todayhs)