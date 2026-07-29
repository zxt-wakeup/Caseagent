import requests
import json
from odps import options

from datetime import datetime
from dateutil.relativedelta import relativedelta

options.connect_timeout = 1200  # 修改连接超时，默认为120秒
options.read_timeout = 1200  # 修改读数据超时，默认为120秒

options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False

ds = args['bizdate']

BLOCK_THRES = {"fr": 300, "ht": 500}
dic_rule = {}
dic_today_blocked_mbr = {"bn": {}, "fr": {}, "ht": {}, "zc": {}}

def get_today_block_mbr():
    sql = '''
        select key as mbr_id,substring(rule_code,1,2) as rule_type
        from alg_prd.dws_anticheat_rule_hi 
        where ((ds={today} and hh<"24") or (ds={bizdate} and hh=24)) and type="mbr" and substring(rule_code,1,2) in ("bn","fr","ht")
        and rule_code!="fr100001"
        and execute_code=1 group by substring(rule_code,1,2),key
    '''.format(today = today, bizdate = bizdate)
    
    with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
        df = reader.to_pandas()
    
    for v in df.values.tolist():
        if v[1] in dic_today_blocked_mbr:
            dic_today_blocked_mbr[v[1]][v[0]] = 1


# 获取dataworks表数据
def get_data():
    sql = f"""WITH mbr_info AS
 (SELECT a.mbr_id,
         a.mbr_name,
         ENCRYPT_DECRYPT(a.mbr_mobile, 'decrypt') AS mbr_mobile
    FROM cmdm.dim_mbr_basic a
   WHERE a.ds = '{ds}'
     AND ENCRYPT_DECRYPT(a.mbr_mobile, 'decrypt') RLIKE
   '^1((6[2,5,7])|(7[0,1])|(92))\\d*'),
mbr_pos AS
 (SELECT DISTINCT a.mbr_id
    FROM edw_prd.dwd_trd_pos_bill_di a
   WHERE a.ds >= TO_CHAR(DATE_SUB(GETDATE(), 360), 'yyyymmdd')
     AND a.pay_status = '2'
     AND a.mbr_id IS NOT NULL),
order_info AS
 (SELECT a.customer_key AS mbr_id,
         a.contact_name,
         TO_CHAR(a.gmt_create, 'yyyymmdd') AS order_date,
         a.store_id,
         a.store_name,
         a.order_id,
         a.status,
         a.order_type,
         a.gmt_create,
         a.dinning_time
    FROM udi.ods_tydc_order_maininfo_di a
   WHERE a.ds = '{ds}'
     AND TO_CHAR(a.gmt_create, 'yyyymmdd') = '{ds}'
     AND a.order_type IN (1, 3)
     AND TRIM(a.market_type) <> '0'
     AND a.store_name IS NOT NULL
     AND a.store_name <> ''
     AND a.order_id LIKE 'S%'),
mbr_order_info AS
 (SELECT a.mbr_id,
         a.mbr_name,
         c.contact_name,
         a.mbr_mobile,
         c.order_date,
         c.store_id,
         c.store_name,
         c.order_id,
         c.status,
         c.order_type,
         c.gmt_create,
         c.dinning_time
    FROM mbr_info a
    LEFT ANTI
    JOIN mbr_pos b
      ON b.mbr_id = a.mbr_id
   INNER JOIN order_info c
      ON c.mbr_id = a.mbr_id),
store_num AS
 (SELECT a.mbr_id,
         a.order_date,
         a.order_type,
         COUNT(DISTINCT a.store_id) AS store_num
    FROM mbr_order_info a
   GROUP BY a.mbr_id, a.order_date, a.order_type),
order_num AS
 (SELECT a.mbr_id,
         a.order_date,
         a.store_id,
         a.order_type,
         COUNT(DISTINCT a.order_id) AS order_num
    FROM mbr_order_info a
   GROUP BY a.mbr_id, a.order_date, a.store_id, a.order_type),
name_num AS
 (SELECT a.mbr_id, COUNT(DISTINCT a.contact_name) AS name_num
    FROM mbr_order_info a
   WHERE a.contact_name NOT LIKE '捞粉儿%'
   GROUP BY a.mbr_id)

SELECT a.mbr_id, a.mbr_mobile, MIN(a.order_type) AS order_type
  FROM mbr_order_info a
  LEFT JOIN store_num b
    ON b.mbr_id = a.mbr_id
   AND b.order_date = a.order_date
   AND b.order_type = a.order_type
  LEFT JOIN order_num c
    ON c.mbr_id = a.mbr_id
   AND c.order_date = a.order_date
   AND c.order_type = a.order_type
   AND c.store_id = a.store_id
  LEFT JOIN name_num d
    ON d.mbr_id = a.mbr_id
 WHERE b.store_num > 1
    OR c.order_num > 1
    OR d.name_num > 1
 GROUP BY a.mbr_id, a.mbr_mobile"""
    
    with o.execute_sql(sql).open_reader() as reader:
        df = reader.to_pandas()
    df.columns = ["mbr_id", "mbr_mobile", "order_type"]
    
    return df
    

def call_api(x,dic_data,dic_ret):
    # url = "https://superapp-inner.hdltest.com/api/gateway/member/api/member/center/bi/black/add"
    # url = "https://superapp-inner.hdltest.com/api/gateway/login/center/bi/add"
    url = "https://superapp-inner.kiwa-tech.com/api/gateway/login/center/bi/add"
    header = {
        "content-type": "application/json; charset=utf-8"
    }
    data = json.dumps(dic_data)
    r = requests.request("POST", url, headers=header, data=data)
    r = json.loads(r.text)
    
    dic_ret["ret"] = r
    dic_ret["param"] = data
    
    log = json.dumps(dic_ret)
    ret = "2"
    if "success" in r:
        ret = "1" if r["success"] == True else "2"
    x["execute_code"] = ret
    x["execute_msg"] = log
    return x


def manual_block(x):
    cur_dt = datetime.strptime(ds + " 00:00:00","%Y%m%d %H:%M:%S")
    x["key"] = x["mbr_id"]
    x["feature"] = "0|" + str(x["mbr_mobile"])
    # x["rule_code"] = "bn100134" if x["order_type"] == 1 else "bn100135"
    x["rule_code"] = "ht100134" if x["order_type"] == 1 else "ht100135"
    x["rule_text"] = "订座异常" if x["order_type"] == 1 else "排号异常"
    x["rule_feature"] = "{}"
    
    span = relativedelta(days=1)
    expire_time = cur_dt + span
    
    dic_ret = {"createTime": str(cur_dt)}
    dic_data = {
        # "type": 1,
        "type": 8,
        "score": 3,
        "code": x["rule_code"],
        "mobile": x["mbr_mobile"],
        "memberId": x["mbr_id"],
        "priority": 1,
        "expireTime": "2099-12-31 23:59:59"
    }
    
    x = call_api(x, dic_data, dic_ret)
    
    x["if_success"] = "成功" if int(x["execute_code"]) == 1 else "失败"
    x["operate"] = datetime.now().strftime("%Y-%m-%d %H:%M:%S") 
    x["operator"] = "系统"

    return x


class rule_conf:
    def __init__(self,v):
        self.rule_text = v[1]
        self.level = v[3]
        self.expire = v[2]
        self.level_name = v[4]
        self.rule_tag = v[5]
        self.valid_prop = int(v[6])

def get_rule_conf():
    dic = {}
    f_in = o.open_resource('rule_v3.conf', mode='r')
 
    for line in f_in:
        v = line[:-1].split("\t")
        rc = rule_conf(v)
        dic[v[0]] = rc
    return dic

# get_today_block_mbr()
# for i in dic_today_blocked_mbr:
#     print(i,len(dic_today_blocked_mbr[i]))

dic_rule = get_rule_conf()

df = get_data()

if df.shape[0] > 0:
    df = df.apply(manual_block, axis=1)
    df = df[["key","feature","rule_code","rule_text","rule_feature","execute_code","execute_msg"]]
    # print(df)

    data = df.values.tolist()
    table = o.get_table('alg_prd.dws_anticheat_rule_hi')
    pt='type="mbr",ds='+ds+',hh=24'
    # table.delete_partition(pt, if_exists=True)  # 存在的时候才删除
    # 预测结果写到目标表
    o.write_table('alg_prd.dws_anticheat_rule_hi', data, partition=pt, create_partition=True)
