'''
将订单信息用飞书表格通知给门店
'''
import requests
import pandas as pd
import json
import numpy as np
from odps import ODPS                                                                                                           
from odps import options
import time
import datetime
from datetime import timedelta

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

class feishuSheet():
    def __init__(self):
        self.tenant_access_token=get_access_token()

    def create_folder(self,name,folder_token):
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
    
    
        url = "https://open.feishu.cn/open-apis/drive/v1/files/create_folder"
        data_json = json.dumps({
            "folder_token": folder_token ,
            "name": name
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
            "length":17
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
        print(r)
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
                    "range":sheet_id+"!AI2:AI"+row,
                    "dataValidationType":"list",
                    "dataValidation":{
                        "conditionValues":["异常（入参异常）", "异常","正常（符合预期的错误）","正常（库存充足无需开货）","正常（核查数=推荐数）","正常（允差率以内）","异常（允差率以外）"],
                        "options":{
                            "multipleValues":False,
                            "highlightValidData":True,
                            "colors":["#FB16C3","#FFB6C1","#F5DEB3","#9370DB","#4682B4","#00FF7F","#F0FFF0"]
                        }
                    }
                }
        )
        headers = {
          'Content-Type': 'application/json'
        }
        response = requests.request("POST",url, headers=header, data=payload)
        print(response.text)
    
    def set_validation_v2(self,sheet_token,sheet_id,row):
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
    
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/dataValidation"
        payload = json.dumps(
                {
                    "range":sheet_id+"!AI2:AI"+row,
                    "dataValidationType":"list",
                    "dataValidation":{
                        "conditionValues":["异常（入参异常）","正常（符合预期的错误）","异常（库存不足）","异常（库存充足不需要订货）","异常（今日出库量过大）","正常"],
                        "options":{
                            "multipleValues":False,
                            "highlightValidData":True,
                            "colors":["#FB16C3","#FFB6C1","#F5DEB3","#9370DB","#4682B4","#00FF7F"]
                        }
                    }
                }
        )
        headers = {
          'Content-Type': 'application/json'
        }
        response = requests.request("POST",url, headers=header, data=payload)
        print(response.text)

    def styles_batch(self,sheet_token,sheet_id,row):

        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
    
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/styles_batch_update"
        payload = json.dumps(
                {
                    "data":[
                        {
                            "ranges":[
                                sheet_id+"!A1:K1"
                            ],
                            "style":{
                                "font":{
                                    "bold":True,
                                    "clean":False
                                },
                                "textDecoration":0,
                                "formatter":"",
                                "hAlign":0,
                                "vAlign":0,
                                "backColor":"#b7b7b7",
                                "clean":False
                            }
                        },
                        {
                            "ranges":[
                                sheet_id+"!A2:E"+str(row)
                                
                            ],
                            "style":{
                                "font":{
                                    "bold":False,
                                    "italic":False,
                                    "clean":False
                                },
                                "textDecoration":0,
                                "formatter":"",
                                "hAlign":0,
                                "vAlign":0,
                                "backColor":"#81ca9d",
                                "clean":False
                            }
                        },
                        {
                            "ranges":[
                                sheet_id+"!F2:K"+str(row)
                            ],
                            "style":{
                                "font":{
                                    "bold":False,
                                    "italic":False,
                                    "clean":False
                                },
                                "textDecoration":0,
                                "formatter":"",
                                "hAlign":0,
                                "vAlign":0,
                                "backColor":"#fff100",
                                "clean":False
                            }
                        }
                        
                    ]
                }
        )

        response = requests.request("put",url, headers=header, data=payload)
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

class sendMsg():
    def __init__(self):
        self.AccessToken = get_access_token()

    def getMobile(self):
        sheet_token = 'MwuzsBkdVhFaxYtGuwTcdmWenib'
        sheet_id = 'f6980f'
        header = {
            "Authorization": "Bearer " + self.AccessToken 
        }
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/values_batch_get?ranges="+sheet_id+"!A2:E200"
        r = requests.request("GET", url, headers=header)
        r = json.loads(r.content)
        result = list()
        if "code" in r and r["code"] == 0:
            prop = r["data"]["valueRanges"][0]["values"]
            sum_h = 0
            for item in prop:
                if 'None, None, None, None' in str(item):
                    break
                result.append(item[0:4])
        return result 

    def getUserId(self,usrMobiles):
        mobiles = list()
        for mobile in usrMobiles:
            mobiles.append(mobile[3])
        header = {
            "content-type": "application/json; charset=utf-8",
            "Authorization": "Bearer " + self.AccessToken 
        }
        params = {"user_id_type":"open_id"}
        url = "https://open.feishu.cn/open-apis/contact/v3/users/batch_get_id"
        payload = {
        "mobiles": mobiles
        }
        json_payload = json.dumps(payload)
        response = requests.request("POST",url,params=params, headers=header, data=json_payload)
        if response.status_code == 200:
            response_data = response.json()
            for i in range(0,len(usrMobiles)):
                if "user_id" in response_data["data"]["user_list"][i]:
                    usrMobiles[i].append(response_data["data"]["user_list"][i]["user_id"])
                else:
                    print(response_data["data"]["user_list"][i])
            return usrMobiles
        else:
            print(f'Request failed. Status code: {response.status_code}')

    def send_feishu_msg_usr(self,sheet_token):
        open_id = "ou_43f73329492b0fa9c929ca6330907777"
        
        # open_id = "ou_071f89c7a2de40d8df7562d382ae2de8"
        msg_usr = "https://haidilao.feishu.cn/sheets/"+sheet_token

        self.sendMsg(open_id,msg_usr)
        return 
    def sendMsg(self,open_id,msg):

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
            "Authorization": "Bearer " + self.AccessToken 
        }
        response = requests.request("POST", url, params=params, headers=header, data=payload)

    def sendUsrMsg(self,result,calc_date,calc_time,root_folder_token):
        rslt = []
        sheet = feishuSheet()
        usrMobiles = self.getMobile()
        data_len = len(usrMobiles)
        begin = 0
        end = data_len
        usrIds = []
        while begin < end:
            page_size = 40 if end - begin > 40 else end - begin
            usrMobiles1 = usrMobiles[begin:(begin+page_size)]
            usrIds1 = self.getUserId(usrMobiles1)
            usrIds = usrIds + usrIds1
            begin += page_size
            
        print(usrIds)       
        for usrId in usrIds:
            shop = usrId[0]
            try:
                open_id = usrId[4]
            except:
                print("手机号有误",shop,usrIds)
                open_id = "lj17733477369"
            user = usrId[2]
            mobile = usrId[3]
            data_shop = []

            for data in result:
                if data[0] == shop:
                    data_shop.append(data)

            if len(data_shop) > 0 :
                if dd == '01':
                    sheet.create_folder("酒水下单门店消息推送"+month,root_folder_token)
                
                parent_folder_token = sheet.get_folder("酒水下单门店消息推送"+month)

                sheet.create_folder("酒水下单门店消息推送"+calc_date+hh,parent_folder_token)

                folder_token = sheet.get_folder("酒水下单门店消息推送"+calc_date+hh)

                sheet_token = sheet.create_sheet(shop+"酒水下单"+calc_date+hh,folder_token)
				
                times=0
                while sheet_token == None and times<10:
                    print('times',times,"token",folder_token,sheet_token)
                    folder_token = sheet.get_folder("酒水下单门店消息推送"+calc_date+hh)
                    time.sleep(10)
                    sheet_token = sheet.create_sheet(shop+"酒水下单"+calc_date+hh,folder_token)
                    times+=1

                sheets_id = sheet.create_sheets("酒水下单明细"+calc_date,sheet_token)

                data_top = [["门店","物料编码","物料名称","本次开货数量","物料开货单位","物料基本单位","在店库存","历史在途库存","今日在途库存","今日盘差","提醒"]]
                data = data_top + data_shop
                sheet.write_sheet(sheet_token,sheets_id,data)
                sheet.styles_batch(sheet_token,sheets_id,len(data))
                msg = "https://haidilao.feishu.cn/sheets/"+sheet_token
                clunms = []
                clunms.append("酒水下单门店消息推送"+calc_date+hh)
                clunms.append(folder_token)
                clunms.append(shop+"酒水下单门店消息推送"+calc_date+hh)
                clunms.append(sheet_token)
                clunms.append(shop)
                clunms.append(user)
                clunms.append(open_id)
                clunms.append(calc_time)
                clunms.append('酒水')
                rslt.append(clunms)
                self.sendMsg(open_id,msg)
            else:
                msg = "您好，"+shop+' '+calc_date+'日本次酒水未开货！！'
            #未下单门店不再推送消息
            # self.sendMsg(open_id,msg)

        return rslt

#######################################################################################################################################   
    def send_feishu_msg(self,sheet_token,resultNum):
        for data in resultNum:
            w_num = data[0]
            x_num = data[1]
            y_num = data[2]
            n_num = data[3]
            err_num = data[4]

        sheetUrl = "https://haidilao.feishu.cn/sheets/"+sheet_token

        jsonArr = self.gen_feishu_msg(w_num,x_num,y_num,n_num,err_num,sheetUrl);

        #飞书群webhook
        url="https://open.feishu.cn/open-apis/bot/v2/hook/5b27ea3e-efed-442a-8fb1-f41653e5a111"

        #测试飞书群webhook链接
        # url="https://open.feishu.cn/open-apis/bot/v2/hook/5a5a82c6-896e-4ff5-99cc-80fe437d8103"
        
        self.send_feishu_group(jsonArr,url)
    
    def gen_feishu_msg(self,w_num,x_num,y_num,n_num,err_num,sheetUrl):
        list_data=[
            [{
                "tag": "text",
                                "text": "开货条数：" +str(x_num)+" 成功数量："+str(y_num)+" 失败数量："+str(n_num)+" 未核查数量："+str(w_num)+"校验异常："+str(err_num)
                            }
            ,{
                                "tag": "a",
                                "text": "请查看",
                                "href": sheetUrl
                            }
            ,{
                                "tag": "at",
                                "user_id": "ou_43f73329492b0fa9c929ca6330907777"
                            }
                    ]
        ]
        data = {
                "msg_type": "post",
                "content": {
                    "post": {
                    "zh_cn": {
                        "title": "智能开货酒水自动下单完成！！",
                        "content": list_data
                    }
                }
            }
        }
        return json.dumps(data, ensure_ascii=True).encode("utf-8")


    def send_feishu_group(self,data,url):
        # webhook
        header = {
            "Content-type": "application/json; charset=utf-8"
        }
        requests.post(url, data=data, headers=header)
    

class getData():
    def __init__(self):
        self.o =  ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                project='uat', #odps上的项目名称                                                                                       
                endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')

    #加载下单后的数据
    def inputData(self,calc_date):
        sql = """
        SELECT 
            a.shop_name
            ,a.material_code
            ,a.material_name
            ,a.recommend 
            ,a.recommend_unit  
            ,a.material_base_unit 
            ,NVL(CAST(b.real_inventory AS string),0) 
            ,NVL(CAST(c.all_delivery_num AS string),0) 
            ,NVL(CAST(c.today_delivery_num AS string),0) 
            ,CAST(NVL(d.change_amount,'-') AS string)  AS change_amount
            ,CASE 
                WHEN NVL(d.change_amount,'-') = '-' THEN '今日未盘点;' 
                WHEN d.change_amount <> 0 THEN '请注意核实盘点差异;'
                ELSE ' '
            END 
            || IF(c.all_delivery_num > c.today_delivery_num,'请注意及时提交历史收货任务;',' ') 
            AS msg
        FROM 
            (SELECT 
                shop_id 
                ,shop_name
                ,material_code
                ,material_name
                ,recommend
                ,recommend_unit
                ,material_base_unit
            FROM    
                alg_prd.dwd_feishu_material_recommend_check_df
            WHERE   
                ds = {calc_data}
            AND type = 'beverage'
            AND response_status = '200'  
            AND version IN (SELECT MAX(version) FROM alg_prd.dwd_feishu_material_recommend_check_df WHERE  type = 'beverage' AND ds = {calc_data})      
            ) a 
        LEFT JOIN 
            (SELECT 
                shopname,material_code
                ,GET_JSON_OBJECT(calc_log,'$.real_inventory') AS real_inventory
            FROM 
                alg_prd.ads_material_recommend_num_di 
            WHERE
                ds = 'result'   
            ) b
        ON  a.shop_name = b.shopname AND a.material_code = b.material_code
        LEFT JOIN 
            (SELECT  
                shopid
                ,material_code
                ,SUM(IF (SUBSTR(REPLACE(onthewaydate,'-',''),1,8) = {calc_data},onthewaynum,0)) AS today_delivery_num
                ,SUM(IF (SUBSTR(REPLACE(onthewaydate,'-',''),1,8) <= {calc_data},onthewaynum,0)) AS all_delivery_num
            FROM    alg_prd.dws_stock_opengoods_ontheway_hh_df
            WHERE   ds = {calc_data}
            AND     hh = (
                    SELECT  MAX(CAST(hh AS INT))
                    FROM    alg_prd.dws_stock_opengoods_ontheway_hh_df
                    WHERE   ds = {calc_data}
                ) 
            GROUP BY
                shopid
                ,material_code
            ) c
        ON  a.shop_id = c.shopid AND a.material_code = c.material_code 
        LEFT JOIN 
            (SELECT 
                shop_id,material_code,change_amount
            FROM 
                (SELECT 
                    shop_id,change_amount,material_code
                    ,ROW_NUMBER() OVER (PARTITION BY shop_id,material_code ORDER BY inventory_date DESC) rn 
                FROM 
                    udi.ods_chain_scm_inventory_count_details_df
                WHERE 
                    ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
                AND SUBSTR(REPLACE(inventory_date,'-',''),1,8) = {calc_data}
                )
            WHERE rn = 1    
            ) d
        ON  a.shop_id = d.shop_id AND a.material_code = d.material_code
        """.format(calc_data = calc_date)

        with self.o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()

        result = data.values.tolist()
        return result
    def inputDataNum(self,calc_date):
        sql = """
        SELECT 
            SUM(if(check_status = '未核查',1,0)) AS w_num
            ,SUM(if(check_status = '已核查' AND status IN ('0','3') AND double(recommend) >0,1,0)) AS x_num
            ,SUM(if(check_status = '已核查' AND status IN ('0','3') AND double(recommend) >0 AND response_status = '200',1,0)) AS y_num
            ,SUM(if(check_status = '已核查' AND status IN ('0','3') AND double(recommend) >0 AND response_status <> '200',1,0)) AS n_num
            ,SUM(if(check_status = '已核查' AND status IN ('1','2') AND double(recommend) >0 ,1,0)) AS err_num
            FROM    
                alg_prd.dwd_feishu_material_recommend_check_df
            WHERE   
                ds = {calc_data}
            AND type = 'beverage'
            AND version IN (SELECT MAX(version) FROM alg_prd.dwd_feishu_material_recommend_check_df WHERE  type = 'beverage' AND ds = {calc_data})      
        """.format(calc_data = calc_date)

        with self.o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()

        result = data.values.tolist()
        return result

def run(today,month,dd,calc_time,hh):
    input = getData()
    sheet = feishuSheet()
    msg = sendMsg()
    root_folder_token = "fldcnGmrPCur9cRUt8G3HyC7EIe"
    #每月1号创建一个文件夹
    if dd == '01':
        sheet.create_folder("酒水下单消息推送"+month,root_folder_token)

    folder_token = sheet.get_folder("酒水下单消息推送"+month)

    sheet_token = sheet.create_sheet("酒水下单消息推送"+today+hh,folder_token)
																									
    sheets_id = sheet.create_sheets("酒水下单明细"+today,sheet_token)

    result = input.inputData(today) 
    
    resultNum = input.inputDataNum(today) 

    if len(result)>0:
        data_top = [["门店","物料编码","物料名称","本次开货数量","物料开货单位","物料基本单位","在店库存","历史在途库存","今日在途库存","今日盘差","提醒"]]
        data = data_top + result
        sheet.write_sheet(sheet_token,sheets_id,data)
        sheet.styles_batch(sheet_token,sheets_id,len(data))
        print("https://haidilao.feishu.cn/sheets/"+sheet_token)
        rslt = msg.sendUsrMsg(data,today,calc_time,root_folder_token)
        o.write_table('alg_prd.ads_algo_material_recommend_order_token_di', rslt, partition='ds='+today, create_partition=True)

    #发送飞书消息到群
    msg.send_feishu_msg(sheet_token,resultNum)
    # # print("https://haidilao.feishu.cn/sheets/"+sheet_token)

today = args['today']
hh = args['hh']
month = args['month']
dd = args['dd']
calc_time = datetime.datetime.now().strftime('%Y-%m-%d %H:%M:%S')

run(today,month,dd,calc_time,hh)







