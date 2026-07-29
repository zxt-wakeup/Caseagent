# encoding:utf-8
import sys
import pandas as pd

data = []


def output(df):
    df = df.astype(str)
    for i,row in df.iterrows():
        # print("\t".join(row.values))
        lists = [row['store_code'],row['dish_unicode'],row['material_code'],row['material_name'],row['material_base_unit_code'],row['stock_usage_x'],row['stock_unit'],row['stock_unit_code'],row['unit_denominator'],row['unit_molecule'],row['calc_date'],row['stock_usage_y']]
        print("\t".join(lists))

def fe(df):
    df = df.drop_duplicates()
    df['stock_usage'] = df['stock_usage'].astype(float)
    d = df[['store_code','material_code','stock_usage']]
    d = d.groupby(['store_code','material_code'])['stock_usage'].sum()
    dd = pd.merge(df,d,on=['store_code','material_code'],how='left')
    dd['rate'] = dd['stock_usage_x']/dd['stock_usage_y']
    return dd


for line in sys.stdin:
    v = line[:-1].split("\t")
    data.append(v)
    print("\t".join(data))
col = ['store_code', 'dish_unicode', 'dish_code', 'material_code', 'material_name', 'material_base_unit_code', 'stock_usage', 'stock_unit', 'stock_unit_code', 'unit_denominator', 'unit_molecule', 'calc_date']
df = pd.DataFrame(data,columns = col)
# df = fe(df)
# output(df)