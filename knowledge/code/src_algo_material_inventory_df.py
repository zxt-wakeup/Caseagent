import sys
import pandas as pd 
import pymysql
import configparser
import json,pickle,pandas
from datetime import datetime
from odps import ODPS                                                                                                           
from odps import options    

    
class inputInventory():
    def __init__(self,ds):
        self.ds = ds
    def getData(self):
        df = self.fetch()
        return df
    def fetch(self):
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='alg_ord', #odps上的项目名称                                                                                       
                 endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口
        data = []
        sql = """
            SELECT 
            shop_id AS pos_store_id,
            material_code,
            available_stock AS inventory, --库存快照，8/12点库存
            material_unit_code AS material_unit 
            FROM alg_prd.dwd_seal_stock_scm_inventory_snapshot_replace_df 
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
        
    def deal(self,df):
        def f(s):
            dic = {}
            for index,row in s.iterrows():
                if not row["delivery_date"] in dic:
                    dic[row["delivery_date"]] = {}
                dic[row["delivery_date"]]["material_unit"] = row["material_unit"]
                dic[row["delivery_date"]]["unsigned_inventory"] = row["unsigne_inventory"]
                dic[row["delivery_date"]]["unsigne_inventory_signfor"] = row["unsigne_inventory_signfor"]
            return json.dumps(dic)
        # if len(df_ikms) > 0:
        #     merged_df = df.merge(df_ikms, on=['store_code', 'material_code'], how='left')
        #     merged_df['unsigne_inventory'] = merged_df['unsigne_inventory_y'].combine_first(merged_df['unsigne_inventory_x'])
        #     merged_df['material_unit'] = merged_df['material_unit_y'].combine_first(merged_df['material_unit_x'])
        #     merged_df['delivery_date'] = merged_df['delivery_date_y'].combine_first(merged_df['delivery_date_x'])
        #     df = merged_df[['pos_store_id','store_code', 'material_code', 'unsigne_inventory','unsigne_inventory_signfor', 'material_unit','delivery_date']]
        #     df['unsigne_inventory'] = df['unsigne_inventory'].astype(float)
        #     df['unsigne_inventory_signfor'] = df['unsigne_inventory_signfor'].astype(float)
        result = df.groupby(["pos_store_id","store_code","material_code"]).apply(f).reset_index(drop=False)
        result.columns = ["pos_store_id","store_code","material_code","trans_inventory"]
        return result
            
    def getData(self):
        df = self.fetch()
        df = self.deal(df)
        return df 
    
    def fetch(self):
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='alg_ord', #odps上的项目名称                                                                                       
                 endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口
        data = []
        sql = """
        SELECT 
        store_code,shop_id AS pos_store_id,material_code,
        NVL(onthewaynum,0) + NVL(onthewaynum_signfor,0) AS unsigne_inventory,
        NVL(onthewaynum,0) AS unsigne_inventory_signfor,
        onthewayunitcode AS material_unit,SUBSTR(REPLACE(onthewaydate,'-',''),1,8) AS delivery_date 
        FROM alg_prd.dws_stock_opengoods_ontheway_material_replace_df
        WHERE ds = {ds}
        """.format(ds=self.ds)
        n = 0
    
        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            for record in reader:
                data.append([record["store_code"],record["pos_store_id"],record["material_code"],record["unsigne_inventory"],record["unsigne_inventory_signfor"],record["material_unit"],record["delivery_date"]])
                n += 1
        get_df = pd.DataFrame(data)
        get_df.columns = ["store_code","pos_store_id","material_code","unsigne_inventory","unsigne_inventory_signfor","material_unit","delivery_date"]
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
                 project='alg_ord', #odps上的项目名称                                                                                       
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
dshh = args['todayhh'] 
hs = args['hs']
current_time = datetime.now()
input_data = inputInventory(ds)
df = input_data.getData()
end_time = datetime.now()
duration = end_time-current_time
print("耗时",duration.total_seconds(),"秒")
input_data2 = inputTransInventory(dshh)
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

result = total_df.values.tolist()

end_time = datetime.now()
duration = end_time-current_time
print("耗时",duration.total_seconds(),"秒")
o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
            secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
            project='alg_ord', #odps上的项目名称                                                                                       
            endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')

pt_work = "ds="+ds+',hs='+hs
table = o.get_table('alg_prd.src_algo_material_inventory_df')
table.delete_partition(pt_work, if_exists=True) 
o.write_table(table, result, partition=pt_work, create_partition=True)
