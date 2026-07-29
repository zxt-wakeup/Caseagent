'''
自动下单脚本
'''
import requests
import pandas as pd
import json
import numpy as np
from odps import ODPS                                                                                                           
from odps import options
import time

calc_date = args['calc_date']


def getAccessToken():
    app_id = "cli_a3cb85acb1fc900d"
    app_secret = "r9ghVWi6lRgl1HmVRflBHhDpFnY0E5xP"
    url_app = "https://open.feishu.cn/open-apis/auth/v3/app_access_token/internal"
    header_app = {"content-type": "application/json; charset=utf-8"}
    post_data_app = {"app_id": app_id,
                     "app_secret": app_secret}
    r_app = requests.post(url_app, post_data_app, header_app)
    global tenant_access_token
    tenant_access_token = r_app.json()['tenant_access_token']
    return tenant_access_token

class Order():
    def __init__(self,AccessToken):
        self.AccessToken = AccessToken
        
    #获取门店所有可开货物料信息
    def openGoodsGet(self,shopId):
        #测试环境
        # url = 'https://ipms.hdltest.com/hdl/app/seal/stock/order/goods/openGoodsGet/list/{}'.format(shopId) 
        #生产环境
        url = 'https://ipms.haidilao.com/hdl/app/seal/stock/order/goods/openGoodsGet/list/{}'.format(shopId) 
        headers = {
            'token': self.AccessToken
        }
        params = {
            'shopId': shopId
        }
        response = requests.get(url, headers=headers, params=params)

        if response.status_code == 200:
            data = response.json()
            return data
        else:
            print('请求失败，状态码：', response.status_code)
        
    #确认订单
    def saveOrder(self,df):
        dic = {}
        items = []
        materials = []
        for index,s in df.iterrows():
            row = json.loads(s["input_log"])   
            if s["check_status"] == "已核查" and int(s["status"]) in (0,3) and float(s["recommend"]) > 0 and int(s["response_status"]) == 0 and row["r_status"] == 1:
                items.append({"materialCode":row["r_materialCode"],"materialName":row["r_materialName"]
                                         ,"storageType":row["r_storageType"],"businessType":row["r_businessType"]
                                         ,"recommendNum":row["r_recommendNum"],"recommendUnit":row["r_recommendUnit"]
                                         ,"recommendUnitCode":row["r_recommendUnitCode"],"actualNum":row["r_actualNum"]
                                         ,"actualUnit":row["r_actualUnit"],"actualUnitCode":row["r_actualUnitCode"]
                                         ,"parentCategoryId":row["r_parentCategoryId"],"parentCategoryName":row["r_parentCategoryName"]
                                         ,"categoryId":row["r_categoryId"],"categoryName":row["r_categoryName"]
                                         ,"gaiaProductCode":row["r_gaiaProductCode"]
                                        })
                customerCode = row["r_customerCode"]
                shopId = row["r_shopId"]
                deliveryDate = s["deliver_date"]

            if s["check_status"] == "已核查" and int(s["status"]) in (0,3) and float(s["recommend"]) > 0 and int(s["response_status"]) == 0 and row["r_status"] == 0:
                df.loc[df["material_code"] == s["material_code"], "response_status"] = 501

        df["response_msg"] = '初始化'
        df.loc[df["response_status"] == 200, "response_msg"] = '已下单成功，本次无需下单'
        df.loc[df["response_status"] == 501, "response_msg"] = '下单品未获取到入参，请检查物料是否可开货'

        if len(items) > 0 :
            
            #测试环境
            # url = 'https://ipms.hdltest.com/hdl/app/seal/stock/order/goods/shuhai/saveSalesOrder'
            #生产环境
            url = 'https://ipms.haidilao.com/hdl/app/seal/stock/order/goods/shuhai/saveSalesOrder'

            headers = {
                'Content-Type': 'application/json;charset=UTF-8',
                'token': self.AccessToken
            }

            payload = {
                "items": items,
                "customerCode": customerCode,
                "shopId": shopId,
                "deliveryDate": deliveryDate
            }
            json_payload = json.dumps(payload)

            response = requests.post(url, data=json_payload, headers=headers)
            if response.status_code == 200 :
                success_materials = []
                response = response.json()
                response_msg = response["msg"]
                response_code = response["code"]
                response_data = response["data"]
                for success in response_data:
                    success_materials.append(success["materialCode"])
                
                for item in items:
                    if item["materialCode"] in success_materials:
                        materialCode = int(item["materialCode"])
                        df.loc[df["material_code"] == materialCode, "response_msg"] = '蜀海下单成功'
                        df.loc[df["material_code"] == materialCode, "response_status"] = 200
                    else:
                        materialCode = int(item["materialCode"])
                        df.loc[df["material_code"] == materialCode, "response_msg"] = '蜀海下单失败'
                        df.loc[df["material_code"] == materialCode, "response_status"] = 500                    
            else:
                for item in items:
                    materialCode = int(item["materialCode"])
                    df.loc[df["material_code"] == materialCode, "response_msg"] = '调用下单接口失败'
                    df.loc[df["material_code"] == materialCode, "response_status"] = 500
                print(f'Request failed. Status code: {response.status_code}')
                
        df.loc[df["response_status"] == 0, "response_msg"] = '不开货'

        
        return df
    
    #处理入参字段
    def fix(self,x):
        json_openGoods = json.loads(x["openGoods"])
        r_materialCode = ''
        r_materialName = ''
        r_storageType = ''
        r_businessType = ''
        r_recommendNum = ''
        r_recommendUnit = ''
        r_recommendUnitCode = ''
        r_actualNum = ''
        r_actualUnit = ''
        r_actualUnitCode = ''
        r_parentCategoryId = ''
        r_parentCategoryName = ''
        r_categoryId = ''
        r_categoryName = ''
        r_gaiaProductCode = ''
        r_customerCode = ''
        r_shopId = ''
        r_status = 0
        for material in json_openGoods["data"]:
            #因为kpad前端将直送品拆成了ZS和FZS 2条，选择入参信息时需要source_code+bussiness_type一起判断
            if material["materialCode"] == str(x["material_code"]) and material["businessType"] == str(x["bussiness_type"]):
                for openMateriaUnit in material["openMateriaUnits"]:
                    
                    if openMateriaUnit["gaiaProductCode"] == str(x["source_code"]) :
                        r_materialCode = material["materialCode"]
                        r_materialName = material["materialName"]
                        r_storageType = material["storageType"]
                        r_businessType = x["bussiness_type"]
                        r_recommendNum = str(x["recommend"])
                        r_recommendUnit = openMateriaUnit["openUnitName"]
                        r_recommendUnitCode = openMateriaUnit["openUnitCode"]
                        r_actualNum = str(x["recommend"])
                        r_actualUnit = openMateriaUnit["openUnitName"]
                        r_actualUnitCode = openMateriaUnit["openUnitCode"]
                        r_parentCategoryId = material["parentCategoryId"]
                        r_parentCategoryName = material["parentCategoryName"]
                        r_categoryId = material["categoryId"]
                        r_categoryName = material["categoryName"]
                        r_gaiaProductCode = openMateriaUnit["gaiaProductCode"]
                        r_customerCode = material["customerCode"]
                        r_shopId = x["shop_id"]
                        r_status = 1
        
        input_log = {}
        input_log["r_materialCode"] = r_materialCode
        input_log["r_materialName"] = r_materialName
        input_log["r_storageType"] = r_storageType
        input_log["r_businessType"] = r_businessType
        input_log["r_recommendNum"] = r_recommendNum
        input_log["r_recommendUnit"] = r_recommendUnit
        input_log["r_recommendUnitCode"] = r_recommendUnitCode
        input_log["r_actualNum"] = r_actualNum
        input_log["r_actualUnit"] = r_actualUnit
        input_log["r_actualUnitCode"] = r_actualUnitCode
        input_log["r_parentCategoryId"] = r_parentCategoryId
        input_log["r_parentCategoryName"] = r_parentCategoryName
        input_log["r_categoryId"] = r_categoryId
        input_log["r_categoryName"] = r_categoryName
        input_log["r_gaiaProductCode"] = r_gaiaProductCode
        input_log["r_customerCode"] = r_customerCode
        input_log["r_shopId"] = r_shopId
        input_log["r_status"] = r_status
        x["input_log"] = json.dumps(input_log)
        return x
    
    #合并同一门店下的物料订单
    def openMaterials(self,s):
        dic = {}
        dic["items"] = []
        for index,row in s.iterrows():
            dic["items"].append({"materialCode":row["r_materialCode"],"materialName":row["r_materialName"]
                                 ,"storageType":row["r_storageType"],"businessType":row["r_businessType"]
                                 ,"recommendNum":row["r_recommendNum"],"recommendUnit":row["r_recommendUnit"]
                                 ,"recommendUnitCode":row["r_recommendUnitCode"],"actualNum":row["r_actualNum"]
                                 ,"actualUnit":row["r_actualUnit"],"actualUnitCode":row["r_actualUnitCode"]
                                 ,"parentCategoryId":row["r_parentCategoryId"],"parentCategoryName":row["r_parentCategoryName"]
                                 ,"categoryId":row["r_categoryId"],"categoryName":row["r_categoryName"]
                                 ,"gaiaProductCode":row["r_gaiaProductCode"]
                                })
        return json.dumps(dic)


class getData():
    def __init__(self):
        self.o =  ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                project='uat', #odps上的项目名称                                                                                       
                endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')
    
    #加载核查后的数据
    def inputData(self,calc_date):
        sql = """
        SELECT
            c.store_name AS shop_name,
            c.shop_id,
            c.category_name,
            c.material_code,
            c.material_name,
            a.bussiness_type,
            a.source_code,
            a.status,
            a.version,
            a.check_result,
            a.check_status,
            a.recommend,
            a.recommend_unit,
            c.recommendnum AS recommend_base,
            c.material_base_unit_name AS material_base_unit,
            c.surplus_available_stock AS inventory,
            c.surplus_available_stock AS count_inventory,
            c.real_calc_sell AS real_out,
            c.receive AS receive_out,
            c.real_inventory,
            c.trans_inventory_all_real,
            c.trans_inventory_all AS truns_inventory,
            c.sell_num_low AS low_peaks,
            c.sell_num_hight AS high_peaks,
            c.max_qty AS max_30_sales,
            c.divides AS goods_cat,
            c.safe_day AS turnover_day,
            c.forecast AS for_qty,
            c.reduce_last1,
            c.trans_inventory_today,
            c.trans_inventory_tomorrow,
            c.is_short_sku,
            c.expiration_date,
            NVL(b.response_status,0) AS response_status,
            TO_CHAR(TO_DATE(a.deliver_date,'yyyymmdd'),'YYYY-MM-DD') AS deliver_date
        FROM 
            (SELECT * 
            FROM alg_prd.src_feishu_extract_material_recommend_check_df
            WHERE hs = max_pt("alg_prd.src_feishu_extract_material_recommend_check_df")
            AND type = 'primers'
            ) a
        LEFT JOIN 
            (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) = {calc_data}) c  
        ON  a.data_id = c.data_id
        LEFT JOIN 
            (SELECT shop_id,material_code,version,response_status
            FROM alg_prd.dwd_feishu_material_recommend_check_df  
            WHERE ds = {calc_data}
            AND type = 'primers'
            AND response_status = '200'
            ) b 
        ON c.shop_id = b.shop_id AND c.material_code = b.material_code AND a.version = b.version  
        """.format(calc_data = calc_date)

        with self.o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        
        df = pd.DataFrame(data)

        return df

    #处理下单后的数据
    def dealData(self,df,result):
        for index,row in df.iterrows():
            shop_name = row["shop_name"]
            shop_id = row["shop_id"]
            category_name = row["category_name"]
            material_code = row["material_code"]
            material_name = row["material_name"]
            bussiness_type = row["bussiness_type"]
            source_code = row["source_code"]
            status = row["status"]
            check_result = row["check_result"]
            check_status = row["check_status"]
            recommend = row["recommend"]
            recommend_unit = row["recommend_unit"]
            recommend_base = row["recommend_base"]
            material_base_unit = row["material_base_unit"]
            inventory = row["inventory"]
            count_inventory = row["count_inventory"]
            real_out = row["real_out"]
            receive_out = row["receive_out"]
            truns_inventory = row["truns_inventory"]
            low_peaks = row["low_peaks"]
            high_peaks = row["high_peaks"]
            max_30_sales = row["max_30_sales"]
            goods_cat = row["goods_cat"]
            turnover_day = row["turnover_day"]
            for_qty = row["for_qty"]
            input_log = row["input_log"]
            response_status = row["response_status"]
            response_msg = row["response_msg"]
            real_inventory = row["real_inventory"]
            trans_inventory_all_real = row["trans_inventory_all_real"]
            reduce_last1 = row["reduce_last1"]
            trans_inventory_today = row["trans_inventory_today"]
            trans_inventory_tomorrow = row["trans_inventory_tomorrow"]
            is_short_sku = row["is_short_sku"]
            expiration_date = row["expiration_date"]

            output_row = [shop_name,shop_id,category_name,material_code,material_name,bussiness_type,source_code,status,check_result,check_status,recommend,recommend_unit,recommend_base,material_base_unit,inventory,count_inventory,real_out,receive_out,truns_inventory,low_peaks,high_peaks,max_30_sales,goods_cat,turnover_day,for_qty,input_log,response_status,response_msg,real_inventory,trans_inventory_all_real,reduce_last1,trans_inventory_today,trans_inventory_tomorrow,is_short_sku,expiration_date]
            column_cnt = 35   
            for i in range(column_cnt):
                if output_row[i] is None:
                    output_row[i] = ""
            result.append(output_row)
        return result
    
    #将下单结果落表
    def outputData(self,result,calc_date,version):
        
        table = "alg_prd.dwd_feishu_material_recommend_check_df"
        pt='ds='+calc_date+",type='primers'"+',version='+str(version)
        del_table = self.o.get_table(table)
        del_table.delete_partition(pt, if_exists=True) 
        self.o.write_table(table, result, partition=pt, create_partition=True)

class sendMsg():
    def __init__(self):
        self.AccessToken = getAccessToken()

    def send_feishu_group(self,data,url):
        # webhook
        url = url
        header = {
            "Content-type": "application/json; charset=utf-8"
        }
        requests.post(url, data=data, headers=header)

    def gen_feishu_msg(self,msg,w_num,x_num,y_num,n_num):
        list_data=[
            [{
                "tag": "text",
                                "text": "开货条数：" +str(x_num)+" 成功数量："+str(y_num)+" 失败数量："+str(n_num)+" 未核查数量："+str(w_num)+'\n'+str(msg)
                            }
                    ]
        ]
        data = {
                "msg_type": "post",
                "content": {
                    "post": {
                    "zh_cn": {
                        "title": "智能开货自动下单完成！！",
                        "content": list_data
                    }
                }
            }
        }
        return json.dumps(data, ensure_ascii=True).encode("utf-8")
        
    def send_feishu_msg(self,result,msg):
        w_num = 0
        x_num = 0
        y_num = 0
        n_num = 0
        for data in result:
            if data[9] == '未核查':
                w_num += 1
            else: 
                pass

            if data[9] == '已核查' and int(data[7]) in (0,3) and float(data[10]) > 0 :
                x_num += 1
            else :
                pass

            if data[9] == '已核查' and int(data[7]) in (0,3) and float(data[10]) > 0 and int(data[26]) == 200:
                y_num += 1
            elif data[9] == '已核查' and int(data[7]) in (0,3) and float(data[10]) > 0 and int(data[26]) != 200:
                n_num += 1
            else :
                pass
        
        jsonArr = self.gen_feishu_msg(msg,w_num,x_num,y_num,n_num);

        #飞书群webhook
        url="https://open.feishu.cn/open-apis/bot/v2/hook/5b27ea3e-efed-442a-8fb1-f41653e5a111"

        #测试飞书群webhook链接
        # url="https://open.feishu.cn/open-apis/bot/v2/hook/5a5a82c6-896e-4ff5-99cc-80fe437d8103"
        self.send_feishu_group(jsonArr,url)
    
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
#         print(response.headers['X-Tt-Logid']) # for debug or oncall
#         print(response.content) # Print Response

    def sendUsrMsg(self,result,calc_date):
        usrMobiles = self.getMobile()
        usrIds = self.getUserId(usrMobiles)
        msg_usr = calc_date+'日底料订单如下：'
        n = 1
        for usrId in usrIds:
            shop = usrId[0]
            open_id = usrId[4]
            msg = "您好，"+shop+' '+calc_date+'日底料订单如下：'
            msg_usr += '\n' + str(n) + '.' + shop + '订单明细：'
            order = 0
            for data in result:
                if data[0] == shop and int(data[26]) == 200:
                    material = data[4]
                    num = data[10]
                    unit = data[11]
                    msg +='\n'+ material +' '+ str(num) +' '+ unit 
                    msg_usr +='\n'+ material +' '+ str(num) +' '+ unit 
                    order += 1
            if order == 0 :
                 msg = "您好，"+shop+' '+calc_date+'日本次底料未开货！！'
            self.sendMsg(open_id,msg)
            n+=1
        return msg_usr

    #给运营发送直送品订单信息   
    def send_feishu_msg_usr(self,result,calc_date):
        open_id = "ou_43f73329492b0fa9c929ca6330907777"
        msg_usr = calc_date+'日直送底料订单如下，请尽快喊货：'
        n = 1
        order = 0
        for data in result:
            if data[5] == "ZS" and int(data[26]) == 200:
                shop = data[0]
                material = data[4]
                num = data[10]
                unit = data[11]
                msg_usr +='\n'+ str(n) + shop + ' ' + material +' '+ str(num) +' '+ unit 
                order += 1
        if order == 0 :
            msg_usr = "您好，"+calc_date+'日直送底料未开货！！'
        self.sendMsg(open_id,msg_usr)
        return 
    
    

def run(calc_date):
    #生产token
    AccessToken = '757aaa4ca24449539732ee4a286e5be2' 
    #测试环境token   
    # AccessToken = '00000da07d3c430e83ad98d8b799000f'
    order = Order(AccessToken)
    data = getData()
    msg = sendMsg()

    df = data.inputData(calc_date)
    version = df.drop_duplicates(subset='version')['version'].values[0]
    shops = df['shop_id'].drop_duplicates().tolist()
    result = []
    for shop in shops:
        try:
            openGoods = order.openGoodsGet(shop)
            openGoods_str = json.dumps(openGoods)
            df_shop = df[df["shop_id"]==shop]
            df_shop["openGoods"] = openGoods_str
            df_shop = df_shop.apply(order.fix,axis = 1)
            df_shop = order.saveOrder(df_shop)
        except Exception:
            df_shop["response_msg"] = '核查数据异常'
        result = data.dealData(df_shop,result)
        
    
    # #结果落表
    data.outputData(result,calc_date,version)
    # #发送订单给库管
    # msg_usr = msg.sendUsrMsg(result,calc_date)
    #发送飞书消息
    # msg.send_feishu_msg(result,msg_usr)
    #给蔡豆豆发送青岛9度的订单信息
    # msg.send_feishu_msg_usr(result,calc_date)
    


run(calc_date)
