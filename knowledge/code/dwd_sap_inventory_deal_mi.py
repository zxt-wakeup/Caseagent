import requests
import numpy as np
import json
import datetime
import pandas as pd
from odps import ODPS
from odps import options
import datetime,sys
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False

end = str(args['end'])
lastmonth = str(args['lastmonth'])
bizmonth = str(args['bizmonth'])
month01 = bizmonth + '01'

t_month01 = datetime.datetime.strptime(month01, "%Y%m%d")
t_start = t_month01 + datetime.timedelta(days=-1)
start = datetime.datetime.strftime(t_start, "%Y%m%d")

print(start,end,lastmonth,bizmonth,month01)

# start = '20230930'
# end = '20231026'
# bizmonth = '202309'
# month01 = '20231001'

o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
         secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
         project='argo_2', #odps上的项目名称                                                                                       
         endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口 


sql1 = """
with flow as (
  SELECT  sap_store_id,store_name
  ,material_code
,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT) >= 8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(DATEADD(change_time,-1,'dd'),'yyyymmdd')) AS busi_date
,SUM(change_amount) as change_amount
        ,SUM(ABS(if(change_type IN ('SCM_COLLECT_TYPE_02','SCM_COLLECT_TYPE_06','SCM_COLLECT_TYPE_07','REDUCE_SALE') AND change_amount<0,change_amount,0))) as out_amount
FROM    udi.ods_chain_scm_material_change_record_df t1
join store t2  on shop_id = t2.pos_store_id
WHERE   ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
and change_time >=CONCAT(TO_CHAR(TO_DATE({start},'yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
and change_time <=CONCAT(TO_CHAR(TO_DATE({end},'yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
GROUP BY sap_store_id,store_name
,material_code
,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT) >= 8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(DATEADD(change_time,-1,'dd'),'yyyymmdd'))
)
,tp AS
(
  SELECT t1.material_code,parent_category_name,material_name
  FROM udi.ods_chain_scm_material_category_rel_df t1
  join uds.ads_supply_scm_material_unit_conversion_view_df t2 on t1.material_code = t2.material_code and t2.ds=MAX_PT('uds.ads_supply_scm_material_unit_conversion_view_df')
  WHERE t1.ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
  AND parent_category_name IN ('酒水','火锅底料','冷冻','保鲜','果蔬','菜品','常温','粮油干货')
    group by t1.material_code,parent_category_name,material_name

),store AS 
(
    SELECT  store_code
            ,store_name
            ,sap_store_id
            ,code AS customer_code
            ,pos_store_id
    FROM    argo_2.ads_algo_gyl_base_organization_day_df a
    LEFT JOIN   (
                    SELECT  code
                            ,sap_code
                    FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                    WHERE   ds = MAX_PT("udi.ods_supc_gyl_t_base_organization_hh_df")
                    AND     hh = (
                                SELECT  MAX(CAST(hh AS INT))
                                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                                WHERE   ds = MAX_PT("udi.ods_supc_gyl_t_base_organization_hh_df")
                            ) 
                ) b
    ON      a.sap_store_id = sap_code
    WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
)
SELECT sap_store_id,store_name,flow.material_code,material_name,parent_category_name,busi_date,change_amount,out_amount
,sum(change_amount) over(partition by store_name,flow.material_code order by busi_date) as sum_change_amount
FROM flow
JOIN tp
ON flow.material_code = tp.material_code
order by store_name,flow.material_code,busi_date
""".format(start = start,end = end)

sql2 = """
SELECT bukrs,BIGINT(matnr),matxt,meins,menge_pd,msehi1,zdate,ztime FROM udi.src_caiwu_ztinv_item_mf WHERE ms = {lastmonth}
""".format(lastmonth = lastmonth)

reader = o.execute_sql(sql1).open_reader()
df = reader.to_pandas()
ds_list = df.drop_duplicates(subset=['busi_date'])['busi_date'].tolist()
material_code_list = df["material_code"].tolist()
sap_code_list = df["sap_store_id"].tolist()

reader = o.execute_sql(sql2).open_reader()
df_base = reader.to_pandas()
df_base["matnr"] = df_base["matnr"].astype("str")
df_base["bukrs"] = df_base["bukrs"].astype("str")
# print(df_base)
df_base = df_base[df_base["matnr"].isin(material_code_list)]
df_base = df_base[df_base["bukrs"].isin(sap_code_list)]
df_base.columns=["sap_store_id","material_code","material_name","unit","change_amount","unit1","busi_date","t"]
df_base["out_amount"] = 0
df_base["sum_change_amount"]= 0
df_base["store_name"] = ""
df_base["parent_category_name"] = ""
df_storage = df_base[["sap_store_id","store_name","material_code","material_name","parent_category_name","busi_date","change_amount","out_amount","sum_change_amount"]]
df_storage["busi_date"]=start
# print(df_base)
df_data = pd.concat([df_storage,df],axis=0)
df_data = df_data.sort_values(by=["sap_store_id","material_code","busi_date"])

dic_base = {}
dic_store = {}
dic_category = {}
dic_mat = {}
dic_flow = {}
for index,row in df_base.iterrows():
    key = str(row["sap_store_id"])+"\t"+str(row["material_code"])
    dic_base[key] = float(row["change_amount"])
    dic_mat[str(row["material_code"])] = row["material_name"]
    
    
for index,row in df.iterrows():
    key = str(row["sap_store_id"])+"\t"+str(row["material_code"]+"\t"+str(row["busi_date"]))
    dic_flow[key] = [float(row["change_amount"]),float(row["out_amount"])]
    dic_store[str(row["sap_store_id"])] = str(row["store_name"])
    dic_category[str(row["material_code"])] = row["parent_category_name"]

fdata = []
# print(ds_list)
# print(dic_base)
for i in dic_base:
    for j in ds_list:
        if j == start:
            # print(j)
            fdata.append(i.split("\t")+[j,dic_base[i],0.0])
            # print(i.split("\t")+[j,dic_base[i],0.0])
        elif i+"\t"+j in dic_flow:
            fdata.append(i.split("\t")+[j,dic_flow[i+"\t"+j][0],dic_flow[i+"\t"+j][1]])
#             print(i.split("\t")+[j,dic_flow[i+"\t"+j][0],dic_flow[i+"\t"+j][1]])
        else:
            fdata.append(i.split("\t")+[j,0.0,0.0])
#             print(i.split("\t")+[j,0.0,0.0])
# print(fdata)

df_final = pd.DataFrame(fdata)
df_final.columns = ["sap_store_id","material_code","ds","change_amount","out_amount"]
df_final["store_name"] = df_final["sap_store_id"].apply(lambda x:dic_store[x])
df_final["material_name"] = df_final["material_code"].apply(lambda x:dic_mat[x])
df_final["parent_category_name"] = df_final["material_code"].apply(lambda x:dic_category[x])
df_final["end_storage"] = df_final.groupby(["sap_store_id","material_code"])["change_amount"].cumsum()
df_final["begin_storage"] = df_final["end_storage"] - df_final["change_amount"]

df_final_1 = df_final[["sap_store_id","store_name","material_code","material_name","parent_category_name","ds","begin_storage","out_amount"]]
df_final_1 = df_final_1[df_final_1["ds"]>=month01]
df_final_1["begin_storage"] = df_final_1["begin_storage"].astype("float")
df_final_1["out_amount"] = df_final_1["out_amount"].astype("float")
result = df_final_1.values.tolist()
# print(result)

#删除目标分区
table = o.get_table('argo_2.dwd_sap_inventory_deal_mi')
table.delete_partition('ms='+bizmonth, if_exists=True)  # 存在的时候才删除
o.write_table('argo_2.dwd_sap_inventory_deal_mi', result, partition='ms='+bizmonth, create_partition=True)