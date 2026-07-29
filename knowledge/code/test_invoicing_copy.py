'''
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://developer.aliyun.com/article/745029
'''
import pymysql

#from sqlalchemy import create_engine
import pandas as pd
import time
import os
import importlib,sys
importlib.reload(sys)

from odps import ODPS                                                                                                           
from odps import options
import pandas as pd
import datetime
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False
import math




from openpyxl.styles import Font, Border, Side
import openpyxl
from datetime import datetime,timedelta
from dateutil.relativedelta import relativedelta


_attachs = []
#初始化数据源配置信息


con1 = pymysql.connect(host='pc-2ze557z0y6vh52477.rwlb.rds.aliyuncs.com',
                        port=3306,
                        user='seal_stock_prod',
                        password='fl4NtBTrBJwQRUj',
                        db='seal_stock',
                        charset="utf8")
con2 = pymysql.connect(host='pc-2zeo18c3r9e1hfjit.rwlb.rds.aliyuncs.com',
                        port=3306,
                        user='bi_admin',
                        password='TLd2ms9KizF6',
                        db='gyl_dts',
                        charset="utf8")
con3 = pymysql.connect(host='pc-2zeeb43460962nov4.rwlb.rds.aliyuncs.com',
                        port=3306,
                        user='zadmin',
                        password='wk6kptPWe9Rx',
                        db='seal_stock',
                        charset="utf8")
con4 = pymysql.connect(host='pc-2zesa84sab630i5r5.rwlb.rds.aliyuncs.com',
                        port=3306,
                        user='mysql_dish_bi',
                        password='SftY2AsQvvbV2WL4',
                        db='dish_manage',
                        charset="utf8")
def sel(sql,con):
    # 读取表
    cur = con.cursor(cursor=pymysql.cursors.DictCursor)
    cur.execute(sql)  # 执行sql语句
    get_df = pd.DataFrame(cur.fetchall())  # 获取结果转为dataframe
    print(get_df)

sql1 = '''
SELECT 
    shop_code,material_code,surplus_available_stock,available_stock,material_unit_code 
FROM 
    `scm_inventory` limit 10
'''
sql3 = '''
SELECT 
    material_code,material_base_unit_code,material_unit_code,b.unit_name
FROM 
    scm_material_unit_conversion_view a 
INNER JOIN 
    scm_unit_view b 
ON  a.material_unit_code = b.unit_code
'''
sql4 = '''
select 
    c.sap_code,b.sap_product_code,a.delivery_date,SUM(order_num) order_num
from 
    gyl_t_hi_order a 
INNER JOIN 
    gyl_t_hi_order_item b
ON  a.order_code = b.order_code
INNER JOIN 
    (SELECT code,sap_code FROM gyl_t_base_organization group by code,sap_code) c 
ON b.customer_code = c.code
where 
    a.order_status = 'process' 
GROUP BY 
    a.delivery_date,c.sap_code,b.sap_product_code limit 10
'''
sql8 = '''
SELECT 
    d.sap_code,c.sap_product_code,c.delivery_date,c.order_num
FROM 
    (
select 
    b.customer_code,b.sap_product_code,a.delivery_date,SUM(order_num) order_num
from 
    gyl_t_hi_order a 
INNER JOIN 
    gyl_t_hi_order_item b
ON  a.order_code = b.order_code
where 
    a.order_status = 'process' 
GROUP BY 
    a.delivery_date,b.customer_code,b.sap_product_code limit 10) c
INNER JOIN 
    gyl_t_base_organization d
ON c.customer_code = d.code
'''
sql5 = '''
SELECT
    id,shop_id,material_code,black_list_status,deleted
FROM 
    scm_open_goods_shop_material
where shop_id = 'FCE2AF65FC000000A10000000014B004' AND material_code = '4021983'
'''
sql6 = '''
SELECT
    shop_id,material_code,cycle
FROM 
    scm_open_cycle_configuration
'''
sql7 = '''
SELECT
    COUNT( code )
FROM 
    gyl_t_base_organization
'''

sql11 = '''
select 
    unit_no,unit_name,standard
from 
    gyl_t_hi_order_item 
limit 10
'''
sql12 = '''
select 
    shop_id,dish_type_code,dish_type_name
from 
    scm_stock_category 
WHERE
    dr = 'N'
limit 10
'''
sql13 = '''
select 
    material_code,category_id,category_name,parent_category_id,parent_category_name
from 
    scm_material_category_rel 
limit 10
'''

sql14 = '''
SELECT
    *
FROM 
    scm_open_goods_shop_category
'''

sql15 = ''' SELECT material_code,material_base_unit_code,material_unit_code,unit_denominator,unit_molecule FROM scm_material_unit_conversion_view'''

sql16 = ''' select b.sap_code AS sap_store_id,a.sap_code AS material_code,a.source_code,a.unit_name,a.unit_code,min_quantity,a.status from gyl_t_customer_product_rel a left join gyl_t_base_organization b ON a.customer_code = b.code  where  b.sap_code = '6110' AND a.sap_code = '4005932' '''
sql17 = '''select shop_id AS pos_store_id,material_code,cycle_type,time_interval,no_open_date_type,no_open_date from scm_open_cycle_configuration WHERE open_goods_status = 1 AND material_code = '4005932' and shop_id = 'FCE2AF65FC000000A10000000014B004' '''

sql18 = ''' SELECT * FROM gyl_t_customer_product_rel where  status = 1 AND customer_code = '0N50001499' AND sap_code = '4001672' '''
sel(sql18,con2)



bizdate = args['bizdate']
sql15 = "delete from `ods_material_unsigned_inventory_df` WHERE etl_date = "+ str(bizdate)
