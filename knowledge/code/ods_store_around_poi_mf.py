import pandas as pd
import sys,os
from odps import options
from statsmodels.tsa.holtwinters import ExponentialSmoothing
from odps import ODPS                                                                                                           
from odps import options
import requests
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False
#链接odps                         

sql = "select store_code,store_name,longitude,latitude from uat.liuj_store_temp_01 where rn = '20230208' and store_status_name = '营业'"
reader = o.execute_sql(sql).open_reader()
data = [] 
for record in reader:
    data.append([record[i] for i in range(len(record))])

df = pd.DataFrame(data)
df.columns = ["store_code","store_name","longitude","latitude"]
df["longitude"]=df["longitude"]
df["latitude"]=df["latitude"]
df["store_name"] = df["store_name"]
df["key"] = df["store_code"]
keys = list(df["key"].unique())
print(df.shape[0])
print(df)

#==============================================================================
def get_value(list,key):
    try:
        if list[key]==[]:
            return ''
        else:
            return list[key]
    except:
        return ''
    
def get_geo_from_amap(_key,_store_name,_lng,_lat,_types,_radius):

    url='https://restapi.amap.com/v3/place/around?key=b86c9261940616d2cfa9ca63f24fa77d&location={lng},{lat}&keywords=&types={types}&radius={radius}&offset=25&page={page}&extensions=all'

    result_1=list()


    for pages in range(1,50):
        url_format=url.format(key=_key, store_name=_store_name, lng=_lng, lat=_lat,types=_types,radius=_radius,page=pages)

        response = requests.get(url_format,timeout=30)

        if response.status_code==200:
            result=response.json()
            poi=result['pois']
            count=result['count']
            if poi ==None or len(poi)==0:
                break
            for index in range(0,len(poi)):
                this=poi[index]
                biz_ext=get_value(this,'biz_ext')
                indoor_data=get_value(this,'indoor_data')
                photos=get_value(this,'photos')  
                type=get_value(this,'type')
                poi_id=get_value(this,'id')
                name=get_value(this,'name')
                tag=get_value(this,'tag')
                address=get_value(this,'address')
                location=get_value(this,'location')
                distance=get_value(this,'distance')
                tel=get_value(this,'tel')
                postcode=get_value(this,'postcode')
                website=get_value(this,'website')
                email=get_value(this,'email')
                parking_type=get_value(this,'parking_type')
                floor=get_value(indoor_data,'truefloor')
                rating=get_value(biz_ext,'rating')
                cost=get_value(biz_ext,'cost')
                business_area=get_value(this,'business_area')

                result_1.append([key,store_name,type,poi_id,name,tag,address,location,distance,tel,postcode,website,email,parking_type
                                 ,floor,rating,cost,business_area])

    return result_1
types = ['010000','020000','030000','040000','050000','060000','070000','080000','090000',100000,110000,120000,130000,140000,150000,160000,170000,180000,190000,200000,220000,970000,990000]
result = []
a=0
for key in keys:
    for type in types:
        gaode_lnt =( df[df["key"]==key].reset_index())["longitude"].loc[0]
        gaode_lat =( df[df["key"]==key].reset_index())["latitude"].loc[0]
        store_name =( df[df["key"]==key].reset_index())["store_name"].loc[0]
        try:
            poi = get_geo_from_amap(key,store_name,gaode_lnt,gaode_lat,type,'1000')
        except:
            poi = []
        result = result + poi
    a+=1
    print(a)
#
print(result)
o.write_table('alg_prd.ods_store_around_poi_mf', result, partition='ds=20220817', create_partition=True)



