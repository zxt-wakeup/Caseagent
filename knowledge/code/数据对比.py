'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://help.aliyun.com/document_detail/90481.html
'''
import pymysql
import configparser
import pandas as pd

from odps import ODPS

def get_old():
    con = pymysql.connect(read_timeout=440,
                          host="t4qjhmptg3m9s-ac.oceanbase.aliyuncs.com",
                          port=3306,
                          user="bi_ro",
                          password="8gullGhweiIF",
                          db="seal_stock",
                          charset="utf8")
    cur = con.cursor(cursor=pymysql.cursors.DictCursor)
    cur.execute("""SELECT /*+ QUERY_TIMEOUT(500000000) */
 shop_id            AS pos_store_id,
 material_code,
 available_stock    AS inventory,
 material_unit_code AS material_unit
  FROM seal_stock.scm_inventory a
 WHERE a.available_stock > 0
 ORDER BY a.shop_id, a.material_code LIMIT 5000""")
    old = pd.DataFrame(cur.fetchall())
    return old

def get_new():
    o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd',
             secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB',
             project='uat',
             endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')

    sql = """SELECT a.shop_id            AS pos_store_id,
       a.material_code,
       a.available_stock    AS inventory_new,
       a.material_unit_code AS material_unit_new
  FROM alg_prd.src_seal_stock_scm_inventory_hour_df a
 WHERE a.ds = MAX_PT('alg_prd.src_seal_stock_scm_inventory_hour_df')
   AND a.available_stock > 0
 ORDER BY a.shop_id, a.material_code LIMIT 5000"""
   
    with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
        data = reader.to_pandas()
    
    new = pd.DataFrame(data)
    return new

if __name__ == "__main__":
    old = get_old()
    new = get_new()
    df = new.merge(old, on=["pos_store_id", "material_code"], how="inner")\
        .astype({"inventory": "float"})
    df["diff"] = df["inventory"] - df["inventory_new"]
    print(df["diff"].abs().mean())
    print(df[df["inventory_new"] > 0].head(20))