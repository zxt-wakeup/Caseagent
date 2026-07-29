from odps import ODPS                                                                                                           
from odps import options
import pandas as pd
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False
#链接odps                         
pd.set_option('display.max_columns', None)

today = args['today']

o = ODPS(access_id='LTAI5tSqfbv1qUyWkgFoTkkt', #登陆账号                                                                        
         secret_access_key='nY3XgkThPEjVdsWQLMy8y42a8p9XQA', #登陆密码                                                          
         project='alg_prd', #odps上的项目名称                                                                                       
         endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口 

sql = '''
SELECT store_code, dish_unicode, dish_code, material_code,
       material_name, material_base_unit_code, stock_usage,
       stock_unit, stock_unit_code, material_usage, material_usage_unit, unit_denominator, unit_molecule,
       calc_date
FROM 
alg_prd.ads_dish_material_stock_usage_tmp_di 
WHERE 
ds='{today}'
;
'''.format (today=today)
reader = o.execute_sql(sql).open_reader()
# print(reader)
rslt = []
column = []

for record in reader:
    column = [i[0] for i in record]
    r = [record[i] for i in range(len(record))]
    rslt.append(r)

df = pd.DataFrame(rslt)
print(column)
df.columns = column

df = df.drop_duplicates()
print(df.head())
df['stock_usage'] = df['stock_usage'].astype(float)
d = df[['store_code','material_code','stock_usage']]
d = d.groupby(['store_code','material_code'])['stock_usage'].sum()
dd = pd.merge(df,d,on=['store_code','material_code'],how='left')
dd['rate'] = dd['stock_usage_x']/dd['stock_usage_y']
print(dd.columns)
print(dd.head())

dd = dd.astype(str)

result = list()
for i,row in dd.iterrows():
    print("\t".join(row.values))
    lists = [row['store_code'],row['dish_unicode'],row['dish_code'],row['material_code'],row['material_name'],row['material_base_unit_code'],row['stock_usage_x'],row['stock_unit'],row['stock_unit_code'],row['material_usage'],row['material_usage_unit'],row['unit_denominator'],row['unit_molecule'],row['calc_date'],row['stock_usage_y'],row['rate']]
    result.append(lists)

print(result)
print(today)
table = o.get_table('alg_prd.ads_dish_material_stock_usage_di')
table.delete_partition('ds='+today, if_exists=True)  # 存在的时候才删除
o.write_table('alg_prd.ads_dish_material_stock_usage_di', result, partition='ds='+today, create_partition=True)
