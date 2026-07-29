import sys
import pandas as pd 
import pymysql
import configparser
import json,pickle,pandas
from datetime import datetime
from odps import ODPS                                                                                                           
from odps import options    

options.tunnel.string_as_binary = True
    
class inputInventory():
    def __init__(self,ds):
        self.ds = ds
    def getData(self):
        df = self.fetch()
        return df
    def fetch(self):
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口
        data = []
        sql = """
            SELECT 
            shop_id AS pos_store_id,
            material_code,
            available_stock AS inventory, --库存快照，8/12点库存
            material_unit_code AS material_unit 
            FROM alg_prd.dwd_seal_stock_scm_inventory_df 
            where ds='{ds}'
        """.format(ds=self.ds)
        n = 0
        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            for record in reader:
                data.append([record["pos_store_id"],record["material_code"],record["inventory"],record["material_unit"]])
                n += 1
        get_df = pd.DataFrame(data)
        get_df.columns = ["pos_store_id","material_code","inventory","material_unit"]
        return get_df
        
        
class inputTransInventory():
    def __init__(self,ds):
        self.ds = ds
        
    def deal(self,df,df_ikms):
        def f(s):
            dic = {}
            for index,row in s.iterrows():
                if not row["delivery_date"] in dic:
                    dic[row["delivery_date"]] = {}
                dic[row["delivery_date"]]["material_unit"] = row["material_unit"]
                dic[row["delivery_date"]]["unsigned_inventory"] = row["unsigne_inventory"]
                dic[row["delivery_date"]]["unsigne_inventory_signfor"] = row["unsigne_inventory_signfor"]
            # return json.dumps(dic)
            return pickle.dumps(dic)
        if len(df_ikms) > 0:
            merged_df = df.merge(df_ikms, on=['store_code', 'material_code'], how='left')
            merged_df['unsigne_inventory'] = merged_df['unsigne_inventory_y'].combine_first(merged_df['unsigne_inventory_x'])
            merged_df['material_unit'] = merged_df['material_unit_y'].combine_first(merged_df['material_unit_x'])
            merged_df['delivery_date'] = merged_df['delivery_date_y'].combine_first(merged_df['delivery_date_x'])
            df = merged_df[['pos_store_id','store_code', 'material_code', 'unsigne_inventory','unsigne_inventory_signfor', 'material_unit','delivery_date']]
            df['unsigne_inventory'] = df['unsigne_inventory'].astype(float)
            df['unsigne_inventory_signfor'] = df['unsigne_inventory_signfor'].astype(float)
        result = df.groupby(["pos_store_id","store_code","material_code"]).apply(f).reset_index(drop=False)
        result.columns = ["pos_store_id","store_code","material_code","trans_inventory"]
        return result
            
    def getData(self):
        ####暂时不用IKMS的在途数据，直接使用蜀海订单
        df_ikms = self.fetchIkms()
        df = self.fetch()
        df = self.deal(df,df_ikms)
        return df 
    
    def fetch(self):
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口
        data = []
        sql = """
        SELECT 
        store_code,pos_store_id,material_code,
        SUM(unsigne_inventory) AS unsigne_inventory,
        SUM(unsigne_inventory_signfor) as unsigne_inventory_signfor,
        material_unit,delivery_date 
        FROM 
        (   
            select
            a.*, NVL(b.unsigne_inventory_signfor,0) as unsigne_inventory_signfor
            from
            (
            SELECT store_code,material_code,shopid as pos_store_id,
            onthewaynum AS unsigne_inventory,
            onthewayunitcode AS material_unit,
            SUBSTR(REPLACE(onthewaydate,'-',''),1,8) AS delivery_date 
            FROM alg_prd.dws_stock_opengoods_ontheway_hh_df 
            WHERE ds = {ds} 
            AND hh = (SELECT max(CAST(hh AS INT)) 
                FROM alg_prd.dws_stock_opengoods_ontheway_hh_df WHERE ds = {ds}) 
            UNION ALL 
            SELECT store_code,material_code,shopid as pos_store_id,
            onthewaynum AS unsigne_inventory,
            onthewayunitcode AS material_unit,
            SUBSTR(REPLACE(onthewaydate,'-',''),1,8) AS delivery_date 
            FROM alg_prd.dws_stock_opengoods_signfor_hh_df WHERE ds = {ds} 
            AND CAST(hh AS int) >= IF(parent_category_name = '酒水',8,12)
            ) a
            left JOIN 
            (SELECT 
            store_code,material_code,shopid as pos_store_id,
            onthewaynum AS unsigne_inventory_signfor,
            onthewayunitcode AS material_unit,
            SUBSTR(REPLACE(onthewaydate,'-',''),1,8) AS delivery_date 
            FROM alg_prd.dws_stock_opengoods_ontheway_hh_df 
            WHERE ds = {ds} 
            AND hh = (SELECT max(CAST(hh AS INT)) 
            FROM alg_prd.dws_stock_opengoods_ontheway_hh_df WHERE ds = {ds}) 
            ) b
            on a.store_code=b.store_code
            and a.pos_store_id=b.pos_store_id
            and a.material_code=b.material_code
            and a.delivery_date=b.delivery_date
        ) 
        GROUP BY store_code,pos_store_id,material_code,material_unit,delivery_date
        """.format(ds=self.ds)
        n = 0
    
        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            for record in reader:
                data.append([record["store_code"],record["pos_store_id"],record["material_code"],record["unsigne_inventory"],record["unsigne_inventory_signfor"],record["material_unit"],record["delivery_date"]])
                n += 1
        get_df = pd.DataFrame(data)
        get_df.columns = ["store_code","pos_store_id","material_code","unsigne_inventory","unsigne_inventory_signfor","material_unit","delivery_date"]
        return get_df
    
    def fetchIkms(self):
        #连接数据库
        con = pymysql.connect(host='pc-2zel6trq9517cg265.mysql.polardb.rds.aliyuncs.com',
                            port=3306,
                            user='bi_algo',
                            password='R%k$uWM1A#GGe!OE',
                            db='ikms_operate',
                                charset="utf8")
        cur = con.cursor(cursor=pymysql.cursors.DictCursor)
        # a.dept_id = '109763'  b.shop_code = '102244' 
        get_sql = '''
        SELECT
            CAST(shop_code AS char) AS store_code,
            CAST(a.material_code AS char) material_code,
            CAST(SUM(distinct a.material_num ) AS char) AS unsigne_inventory,
            '盒' AS material_unit,
            CAST(SUBSTR( REPLACE ( b.send_time, '-', '' ), 1, 8 ) AS char) AS delivery_date 
        FROM
            ckms_operate.ckms_goods_bill b
            LEFT JOIN ckms_operate.ckms_goods_bill_detail a ON b.id = a.goods_bill_id
            INNER JOIN (
            SELECT
                b.material_code,
                b.CODE,
                b.dept_id,
                b.factory_code,
                b.flag 
            FROM
                (
                SELECT
                    a.material_code,
                    a.CODE,
                    a.dept_id,
                    a.factory_code,
                    a.flag,
                    ROW_NUMBER ( ) OVER ( PARTITION BY a.CODE, dept_id ORDER BY flag ASC ) rn 
                FROM
                    (
                    SELECT
                        material_code,
                        CODE,
                        factory_code,
                        dept_id,
                        1 AS flag 
                    FROM
                        ikms_operate.ikms_dish_standard_rel 
                    WHERE
                        del_flag = '0' UNION ALL
                    SELECT
                        material_code,
                        CODE,
                        a1.factory_code,
                        a2.dept_id,
                        2 AS flag 
                    FROM
                        ikms_operate.ikms_dish_material_rel a1
                        LEFT JOIN ( SELECT factory_code, dept_id FROM ikms_operate.ikms_dish_standard_rel GROUP BY factory_code, dept_id ) a2 ON a1.factory_code = a2.factory_code 
                    WHERE
                        del_flag = '0' 
                    ) a 
                WHERE
                    a.dept_id = '109763' 
                    AND a.CODE IN (SELECT  code
                FROM    ikms_operate.ikms_dish_standard
                WHERE   pos_shop_code = '102244'
                AND     switch_num = 1
                AND     del_flag = 0
                AND     `enable` = 'Y'
                AND     finished_goods = 'Y')
                ) b 
            WHERE
                rn = 1 
            ) d ON a.material_code = d.material_code 
        left join 
            ckms_operate.ckms_sh_send_bill e 
        on IFNULL(b.send_plan_id, 0) = e.send_plan_id 
        left join 
            (select STATUS,send_batch_no,modify_time from ikms_operate.ckms_send_package group by STATUS,send_batch_no,modify_time) f 
        on e.sh_send_bill_code = f.send_batch_no
        WHERE
            b.shop_code = '102244' 
            AND b.del_flag = 0 
            AND (IFNULL(f.STATUS,0) <> 1 or (f.STATUS = 1 AND from_unixtime( f.modify_time / 1000 ) >= DATE_ADD(STR_TO_DATE({today},'%Y%m%d'), INTERVAL 21 HOUR)))
            AND SUBSTR( REPLACE ( b.order_time, '-', '' ), 1, 8 ) >= '20230601' 
        GROUP BY
            b.shop_code,
            a.material_code,
            SUBSTR( REPLACE ( b.send_time, '-', '' ), 1, 8 )
        '''.format(today = self.ds)
        cur.execute(get_sql)  # 执行sql语句
        get_df = pd.DataFrame(cur.fetchall())  # 获取结果转为dataframe
        return get_df

class inputMaterialOutBound():
    def __init__(self,ds):
        self.ds = ds

    def getData(self):
        try:
            df = self.fetch()
        except Exception:
            column = {'pos_store_id':[],'material_code':[],'out_sale':[],'residue':[]}
            df = pd.DataFrame(column)
            print("数据为空！")

        return df
    def fetch(self):
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口  
        #获取取数表
        data = []
        sql = """
        SELECT 
        shop_id AS pos_store_id,
        material_code,
        out_sale,
        residue 
        FROM alg_prd.dwd_material_out_bound_df
        WHERE ds = MAX_PT('alg_prd.dwd_material_out_bound_df') 
        """

        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            data = reader.to_pandas()
        get_df = pd.DataFrame(data)

        return get_df 


ds = args['today']
hs = args['hs']
current_time = datetime.now()
input_data = inputInventory(ds)
df = input_data.getData()
end_time = datetime.now()
duration = end_time-current_time
print("耗时",duration.total_seconds(),"秒")
input_data2 = inputTransInventory(ds)
df2 = input_data2.getData()
end_time = datetime.now()
duration = end_time-current_time
print("耗时",duration.total_seconds(),"秒")
input_data3 = inputMaterialOutBound(ds)
df3 = input_data3.getData()
end_time = datetime.now()
duration = end_time-current_time
print("耗时",duration.total_seconds(),"秒")

total_df = pd.merge(df,df2,on=['pos_store_id','material_code'],how='outer')
total_df = pd.merge(total_df,df3,on=['pos_store_id','material_code'],how='outer')
total_df = total_df[['pos_store_id','store_code','material_code','material_unit'
                    ,'inventory','trans_inventory','out_sale','residue']]
total_df['inventory'] = total_df['inventory'].fillna(0)
total_df['out_sale'] = total_df['out_sale'].fillna(0)
total_df['residue'] = total_df['residue'].fillna(0)
total_df['trans_inventory'] = total_df['trans_inventory'].fillna('{}')

result = []
for index,row in total_df.iterrows():
    result.append([row['pos_store_id'],row['store_code'],row['material_code'],row['material_unit'],row['inventory'],row['trans_inventory'],row['out_sale'],row['residue']])
end_time = datetime.now()
duration = end_time-current_time
print("耗时",duration.total_seconds(),"秒")
table = 'alg_prd_dev.src_algo_material_inventory_df'
o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
            secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
            project='uat', #odps上的项目名称                                                                                       
            endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')
o.write_table(table, result, partition="ds="+ds+',hs='+hs, create_partition=True)
