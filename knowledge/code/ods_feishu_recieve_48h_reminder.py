# 飞书提醒门店库管和大堂经理，及时收货
import requests
import json
import sys,os
import pandas as pd
from odps import ODPS
from odps import options
import datetime
import time
import lark_oapi as lark
from lark_oapi.api.im.v1 import *
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False

bizdate = args['bizdate']
bizdatehh = args['bizdatehh']


#算法应用
def get_access_token():
    app_id = "cli_a7fcbec7562f100e"
    app_secret = "F3hVqoYd74cahVLAi8tHgfIhZbDY7ye0"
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

#疑似员工积分数据
def recieve_date () :
    sql = """

    SELECT 
        distinct 
        --UUID() AS data_id -- 数据id
       -- ,main.receive_date AS data_time -- 数据时间
        substr({bizdatehh},1,8) AS adb_time -- 业务时间
        -- ,area.area AS area_name -- 蜀海仓库名称
        -- ,info.manager_region_name -- 大区经理姓名
        -- ,info.city_name -- 城市名称
        ,main.shop_name AS 门店名称 -- 门店名称
         ,main.receive_bill_id 收货单-- 收货单id
        ,substr(main.receive_date,1,10) 交货日期 -- 预计签收时间
	  
         ,cast(detail.material_kinds as STRING ) 物料种类
         ,cast(detail.material_num  as string)物料数量
        ,(CASE 
            WHEN main.receiving_status = '0' THEN '未签收'
            WHEN main.receiving_status = '1' THEN '已签收'
            WHEN main.receiving_status = '2' THEN '签收中'
         END) AS 收货任务状态
        ,(CASE 
	    	WHEN  detail.a1 > 0 THEN '未发运'
	    	WHEN  detail.a2 > 0 THEN '未运抵'
	    	WHEN  detail.a3 > 0 THEN '待签收'
	    	WHEN  detail.a4 > 0 THEN '已完成'
	    	WHEN main.order_type = 'ZS' and detail.a5 > 0 THEN '未发运'
	    	WHEN main.order_type = 'ZS' and detail.a6 > 0 THEN '配送中'
	    	WHEN main.order_type = 'ZS' and detail.a7 > 0 THEN '已完成'
	     END) AS  物料明细状态
        -- ,(CASE 
        --     WHEN detail.a8 > 0 THEN '未同步'
        --     ELSE '已同步'
        --  END) AS store_receive_status -- 数据同步状态
        ,detail.sign_status 合同签署状态
        -- ,NVL(detail.quality_check_num,0) AS quality_check_num -- 质检数量
        -- ,NVL(detail.repeat_weight,0) AS repeat_weight -- 复称重量
        -- ,GETDATE() AS etl_time
        ,cast(联系方式 as STRING ) 手机号
        ,coalesce(人员姓名,'kong') AS "库管名称"
        ,cast(cast(substr('${bizdatehh}',9,10) as int)+2 AS string)  pici
          ,(CASE
	    	WHEN main.order_type = 'REGULAR_ORDER' THEN '常规订单'
	    	WHEN main.order_type = 'SUPPLEMENT' THEN '补签'
	    	WHEN main.order_type = 'ZERO_STOCK' THEN '大宗零库存'
	    	WHEN main.order_type = 'AREA_STOCK' THEN '片区零库存'
	    	WHEN main.order_type = 'ZS' THEN '直送'	
	    	WHEN main.order_type = 'FINISHEDVEGETABLES' THEN '成品/加工品'				
	     END) AS 订单类型
         ,职位

FROM(
	SELECT receive_bill_id
			,SUM(CASE 
						WHEN consignment_order_item_status="WAITING_SEND" THEN 1
						ELSE 0 
					 END) AS A1
			,SUM(CASE 
						WHEN consignment_order_item_status="SENDING" THEN 1
						ELSE 0 
					 END) AS A2
			,SUM(CASE 
						WHEN consignment_order_item_status="WAITING_SIGN" THEN 1
						ELSE 0 
					 END) AS A3
			,SUM(CASE 
						WHEN consignment_order_item_status="SIGN" THEN 1
						ELSE 0 
					 END) AS A4
			,SUM(CASE 
						WHEN open_bill_status="init" THEN 1
						ELSE 0 
					 END) AS A5
			,SUM(CASE 
						WHEN open_bill_status="delivery" THEN 1
						ELSE 0 
					 END) AS A6
			,SUM(CASE 
						WHEN open_bill_status="receipt" THEN 1
						ELSE 0 
					 END) AS A7
            ,SUM(CASE 
                    WHEN synchronization_shu_hai_status = 1 THEN 1
                    ELSE 0
                 END) AS A8
            ,SUM(CAST(quality_check_num AS DOUBLE)) AS quality_check_num -- 质检数量
            ,SUM(CAST(repeat_weight AS DOUBLE)) AS repeat_weight -- 复称重量
            ,CONCAT_WS(',',COLLECT_SET((CASE 
                                            WHEN sign_status = 'COMPLETE' THEN '签署完成' 
                                            WHEN sign_status = 'WAIT_CREATE' THEN '待生成'
                                            WHEN sign_status = 'SENT' THEN '待签署'
                                            WHEN sign_status IS NULL THEN '直送订单无合同'
                                         END))) AS sign_status -- 合同签署状态
            ,COUNt(DISTINCT material_id) AS material_kinds -- 物料种类
            ,SUM(NVL(order_num,0)) AS material_num -- 物料数量
                from udi.src_chain_scm_receive_bill_detail_remainder
                WHERE ds = {bizdatehh}
                    AND ((open_bill_status!="cancel" and consignment_order_id is null) or (consignment_order_item_status!="CANCEL" and consignment_order_id is not null ))
                group by receive_bill_id
            )detail
            JOIN(
                select a.*
                from udi.src_chain_scm_receive_bill_df_remainder a 
                inner join (
                        select  --大陆门店全部开通
                        distinct pos_store_id shop_id
                                               
                        FROM cmdm.dim_pub_store_basic
                        WHERE ds = {bizdate}  and   store_type='大陆'
                            )b 
                on a.shop_id=b.shop_id
            
                WHERE ds = {bizdatehh}
            )main 
            ON main.receive_bill_id = detail.receive_bill_id 
            LEFT OUTER JOIN(
                SELECT pos_store_id -- pos门店id
                        ,manager_region_name -- 管理大区姓名
                        ,city_name -- 城市名称
                        ,store_status_name
                FROM cmdm.dim_pub_store_basic
                WHERE ds = {bizdate}
            )info
            ON main.shop_id = info.pos_store_id
            LEFT OUTER JOIN(
                SELECT shop_id,area
                FROM udi.ods_chain_scm_white_shop_list_receive_df
                WHERE ds = {bizdate}
            )area 
            ON main.shop_id = area.shop_id

            left join 
            (
                SELECT store_code AS "门店编码"
                            ,store_name
                            ,employ_name AS "人员姓名"
                            ,employ_phone AS "联系方式"
                            ,job_name AS "职位"
                            ,employ_id AS "员工编码"
                        FROM edw_prd.dwd_per_emp_staff_df AS a
                        WHERE ds = MAX_PT('edw_prd.dwd_per_emp_staff_df')
                        --AND job_name IN ('店经理','大堂经理','后堂经理','值班经理')
                        AND empl_status = '在职'
                        AND store_type = '大陆'
                        AND job_name IN ('库管','后堂经理')
            ) kuguan
            on kuguan.store_name=main.shop_name

            where --main.receive_date <= DATeADD(TO_DATE({bizdate},'yyyymmdd' ),-1,"dd")
            main.receive_date <= TO_DATE({bizdate},'yyyymmdd' )
            and  main.order_type in ('REGULAR_ORDER','FINISHEDVEGETABLES','SUPPLEMENT')
            AND main.shop_name <> '酒泉一店'
            and store_status_name='营业'
            and(
            main.receiving_status <> '1'  --不是已签收的
            or sign_status='待签署'	)


    """.format(bizdate = bizdate,bizdatehh = bizdatehh)
    with o.execute_sql(sql).open_reader() as reader:
        data = reader.to_pandas()

    df = pd.DataFrame(data)
    return df

class sendMsg():
    def __init__(self):
        self.AccessToken = get_access_token()
    
    #拿店经理open_id
    def getUserId(self,manager_phone):
        
        #接口休眠
        time.sleep(0.1)
        header = {
            "content-type": "application/json; charset=utf-8",
            "Authorization": "Bearer " + self.AccessToken 
        }
        params = {"user_id_type":"open_id"}
        url = "https://open.feishu.cn/open-apis/contact/v3/users/batch_get_id"
        payload = {
        "mobiles": [manager_phone]
        }
        json_payload = json.dumps(payload)
        response = requests.request("POST",url,params=params, headers=header, data=json_payload)
        
        if response.status_code == 200:
            response_data = response.json()
            print(response_data)
            
            try:
                userid = response_data["data"]["user_list"][0]["user_id"]        
                return userid
    
            except Exception as e:
                return '000'
        
        return '0000'
    
    #给店经理发消息
    def getStore(self,kuguan,recieve_date,receive_bill_id,store_name,receiving_status,receive_id):
        
        if receiving_status == "未签收" or receiving_status == "签收中" :
            text = "【"+store_name+"超时未签收的收货任务预警】\n "+kuguan+" 您好，您有超过24小时的收货任务未完成签收，为避免影响今日开货任务失败，请尽快登陆KPAD, 将待签收/签署的电子交货单处理完成。交货日期: "+recieve_date+" 收货单号："+receive_bill_id+"；如有问题，请联系KPAD热线咨询，谢谢！"
        else:
            text = "【"+store_name+"超时未签收的收货任务预警】\n "+kuguan+" 您好，您有超过24小时的收货任务未完成签收，为避免影响今日开货任务失败，请尽快登陆KPAD, 将待签收/签署的电子交货单处理完成。交货日期: "+recieve_date+" 收货单号："+receive_bill_id+"；如有问题，请联系KPAD热线咨询，谢谢！"
        
        

        url = 'https://open.feishu.cn/open-apis/im/v1/messages?receive_id_type=open_id'
        # url = 'https://open.feishu.cn/open-apis/im/v1/messages/:message_id/urgent_app'
        headers = {
            "content-type": "application/json; charset=utf-8",
            'Authorization': 'Bearer ' + self.AccessToken 
        }

        data = {
        "receive_id": receive_id,
        "msg_type": "text",
        "content": json.dumps({
            "text": text
            }),
        'is_priority':1
        }

        response = requests.post(url, headers=headers, json=data)

        if response.status_code == 200:
            
            r = json.loads(response.content)
            if "code" in r and r["code"] == 0:
                try:
                    message_id = r["data"]["message_id"]
                    return message_id
                except Exception as e:
                    return '000'

        return '0000'





def jiaji(message_id,receive_id):

        # 创建client
    client = lark.Client.builder() \
            .app_id("cli_a7fcbec7562f100e") \
            .app_secret("F3hVqoYd74cahVLAi8tHgfIhZbDY7ye0") \
            .log_level(lark.LogLevel.DEBUG) \
            .build()

        # 构造请求对象
    request: UrgentAppMessageRequest = UrgentAppMessageRequest.builder() \
            .message_id(message_id) \
            .user_id_type("open_id") \
            .request_body(UrgentReceivers.builder()
                .user_id_list([receive_id])
                .build()) \
            .build()

        # 发起请求
    response: UrgentAppMessageResponse = client.im.v1.message.urgent_app(request)
    if not response.success():

        lark.logger.error(
                 f"client.im.v1.message.urgent_app failed, code: {response.code}, msg: {response.msg}, log_id: {response.get_log_id()}")
    return
#    except ExceptionType as e:


df_recieve = recieve_date()
print(df_recieve)

if df_recieve.shape[0] > 0:
    fei=sendMsg()
    
    feishu_ids = []
    message_ids = []
    for index, row in df_recieve.iterrows():
        kuguan = row['库管名称']
        recieve_date = row['交货日期']
        receive_bill_id = row['收货单']
        store_name = row['门店名称']
        receiving_status = row['收货任务状态']
        manager_phone= row['手机号']
        receive_id = fei.getUserId(manager_phone)
        message_id = fei.getStore(kuguan,recieve_date,receive_bill_id,store_name,receiving_status,receive_id)
        jiaji(message_id,receive_id)
        
        feishu_ids.append(receive_id)
        message_ids.append(message_id)
        
        
    df_recieve['feishu_id'] = feishu_ids
    df_recieve['message_id'] = message_ids
    df_recieve['tenant_access_token_ids'] = tenant_access_token
    print(df_recieve)
    print (f'tenant_access_token 是：{tenant_access_token}')
    
    data=df_recieve.values.tolist()
    # print(data)
    table = o.get_table('alg_prd.ods_feishu_remainder_to_kugun_records')
    pt="ds="+bizdate
    o.write_table('alg_prd.ods_feishu_remainder_to_kugun_records',data , partition=pt , create_partition=True)

