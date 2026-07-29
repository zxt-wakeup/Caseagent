
'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://help.aliyun.com/document_detail/90481.html
'''

import sys
import pandas as pd 
import pymysql
import configparser
import json,pickle,pandas,datetime
from odps import ODPS                                                                                                           
from odps import options

"""
[seal_stock_adb]
host=t4qjhmptg3m9s-ac.oceanbase.aliyuncs.com
port=3306
user=bi_ro
password=8gullGhweiIF
db=seal_stock
"""

host='t4qjhmptg3m9s-ac.oceanbase.aliyuncs.com'
port='3306'
user='bi_ro'
password='8gullGhweiIF'
db='seal_stock'
# db = 'seal_stock_adb'
#获取取数表
#连接数据库
con = pymysql.connect(read_timeout=240,
                        host=host,
                        port=int(port),
                        user=user,
                        password=password,
                        db=db,
                        charset="utf8")
cur = con.cursor(cursor=pymysql.cursors.DictCursor)
#读取门店、物料基础信息表
cur.execute("SELECT /*+ QUERY_TIMEOUT(500000000) */ x.pos_store_id,x.shop_name,x.material_code,z.material_name,IF(category_id is null,9999,category_id) AS category_id,x.category_name,x.parent_category_id,x.parent_category_name,z.material_base_unit_code,w.unit_name AS material_base_unit_name,stock_days,work_time FROM (select a.shop_id AS pos_store_id,a.shop_name,a.material_code,b.category_id,b.category_name,b.parent_category_id,b.parent_category_name,a.stock_days,a.work_time from seal_stock.scm_open_goods_shop_material a left join seal_stock.scm_material_category_rel b ON a.material_code = b.material_code where a.deleted = 0 union select c.shop_id ,c.shop_name,d.material_code,c.category_id,d.category_name,d.parent_category_id,d.parent_category_name,c.stock_days,c.work_time from seal_stock.scm_open_goods_shop_category c inner join seal_stock.scm_material_category_rel d on c.category_id = d.category_id where c.deleted = 0 and c.type = 0 AND not exists (select 1 from seal_stock.scm_open_goods_shop_material m where c.shop_id = m.shop_id and d.material_code = m.material_code and m.deleted = 0)) X INNER JOIN (select * from seal_stock.scm_order_freq_conf) q ON x.pos_store_id = q.pos_store_id AND x.material_code = q.material_code left join seal_stock.scm_material_unit_conversion Z on x.material_code = z.material_code left join seal_stock.scm_unit w on z.material_base_unit_code = w.unit_code  WHERE NOT EXISTS (SELECT 1 FROM seal_stock.scm_open_goods_shop_material Y WHERE x.pos_store_id = y.shop_id AND x.material_code = y.material_code AND y.black_list_status = 1 and y.deleted = 0)group by pos_store_id,x.shop_name,x.material_code,z.material_name,category_id,x.category_name,x.parent_category_id,x.parent_category_name,z.material_base_unit_code,w.unit_name,stock_days,work_time;")
get_df = pd.DataFrame(cur.fetchall())  # 获取结果转为dataframe
if get_df.shape[0]< 500000:
    print('小于50w 重读 等待1min') # 为解决读数的时候， 正好在开货频率往海豹推的时候，造成读数读少的情况 短期处理方案
    time.sleep(60)
    con = pymysql.connect(read_timeout=240,
                            host=host,
                            port=int(port),
                            user=user,
                            password=password,
                            db=db,
                            charset="utf8")
    cur = con.cursor(cursor=pymysql.cursors.DictCursor)
    cur.execute("SELECT /*+ QUERY_TIMEOUT(500000000) */ x.pos_store_id,x.shop_name,x.material_code,z.material_name,IF(category_id is null,9999,category_id) AS category_id,x.category_name,x.parent_category_id,x.parent_category_name,z.material_base_unit_code,w.unit_name AS material_base_unit_name,stock_days,work_time FROM (select a.shop_id AS pos_store_id,a.shop_name,a.material_code,b.category_id,b.category_name,b.parent_category_id,b.parent_category_name,a.stock_days,a.work_time from seal_stock.scm_open_goods_shop_material a left join seal_stock.scm_material_category_rel b ON a.material_code = b.material_code where a.deleted = 0 union select c.shop_id ,c.shop_name,d.material_code,c.category_id,d.category_name,d.parent_category_id,d.parent_category_name,c.stock_days,c.work_time from seal_stock.scm_open_goods_shop_category c inner join seal_stock.scm_material_category_rel d on c.category_id = d.category_id where c.deleted = 0 and c.type = 0 AND not exists (select 1 from seal_stock.scm_open_goods_shop_material m where c.shop_id = m.shop_id and d.material_code = m.material_code and m.deleted = 0)) X INNER JOIN (select * from seal_stock.scm_order_freq_conf) q ON x.pos_store_id = q.pos_store_id AND x.material_code = q.material_code left join seal_stock.scm_material_unit_conversion Z on x.material_code = z.material_code left join seal_stock.scm_unit w on z.material_base_unit_code = w.unit_code  WHERE NOT EXISTS (SELECT 1 FROM seal_stock.scm_open_goods_shop_material Y WHERE x.pos_store_id = y.shop_id AND x.material_code = y.material_code AND y.black_list_status = 1 and y.deleted = 0)group by pos_store_id,x.shop_name,x.material_code,z.material_name,category_id,x.category_name,x.parent_category_id,x.parent_category_name,z.material_base_unit_code,w.unit_name,stock_days,work_time;")
    get_df1 = pd.DataFrame(cur.fetchall())
    alen = get_df1.shape[0]
    print('重读后数量为',alen) 
    if get_df1.shape[0]>get_df.shape[0]:
        print('重读后数量变多 替换原来的')
        get_df = get_df1

# 获取列名
columns = [desc[0] for desc in cur.description]
get_df.columns = columns

# 打印 DataFrame 各列的数据类型
for col in get_df.columns:
    get_df[col] = get_df[col].astype('string')
print(get_df.dtypes)
print('读取的数据条数为',get_df.shape[0])

def insert_data(a, bus):
    options.tunnel.use_instance_tunnel = True
    options.tunnel.limit_instance_tunnel = False
    # 链接odps
    o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd',
             # 登陆账号
             secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB',
             # 登陆密码
             project='uat',
             # odps上的项目名称
             endpoint='http://service.cn-beijing.maxcompute.aliyun-inc.com/api')  # 官方提供的接口

    d1 = a.values.tolist()
    table = o.get_table('alg_prd_dev.ads_openstore_material_df')
    table.delete_partition(partition_spec=f'ds={bus}', if_exists=True)  # 存在的时候才删除
    o.write_table('alg_prd_dev.ads_openstore_material_df', d1, partition=f'ds = {bus}', create_partition=True)
    print('insert success')

todayhh = args['todayhh']
insert_data(get_df,todayhh)