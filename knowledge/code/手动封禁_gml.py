import requests
import json
from odps import options

from datetime import datetime
from dateutil.relativedelta import relativedelta

options.connect_timeout = 1200  # 修改连接超时，默认为120秒
options.read_timeout = 1200  # 修改读数据超时，默认为120秒

options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False

bizdate = str(args['bizdate']).strip()
src_ds = bizdate
ds = (datetime.strptime(bizdate, "%Y%m%d") + relativedelta(days=1)).strftime("%Y%m%d")

# 本脚本用于AI自动化反作弊封禁用户，未来会迁移至中台会员域，暂时放这里，勿动，勿动，勿动！
# 获取dataworks表数据
def get_data():
    sql = f"""
        SELECT b.mbr_id, ENCRYPT_DECRYPT(b.mbr_mobile, 'decrypt') AS mbr_mobile
        FROM udi_dev.src_mbr_manual_ban_list_di a
        LEFT JOIN cmdm.dim_mbr_basic b
            ON b.ds = MAX_PT('cmdm.dim_mbr_basic')
        AND b.mbr_id = a.mbr_id
        where a.ds = '{src_ds}'
        """
    # sql = """
    #  select 'n-146127651523840' as mbr_id,'18399937216' as mbr_mobile
    # """
    print(sql)
    with o.execute_sql(sql).open_reader() as reader:
        df = reader.to_pandas()
    df.columns = ["mbr_id", "mbr_mobile"]
    # print(df)
    return df

def call_api(x, dic_data, dic_ret):
    # url = "https://superapp-inner.hdltest.com/api/gateway/member/api/member/center/bi/black/add"
    # url = "https://superapp-inner.hdltest.com/api/gateway/login/center/bi/add"
    url = "https://superapp-inner.kiwa-tech.com/api/gateway/login/center/bi/add"
    header = {
        "content-type": "application/json; charset=utf-8"
    }
    data = json.dumps(dic_data)
    r = requests.request("POST",url, headers=header, data=data)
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
    # x["rule_code"] = "fr100144"
    # x["rule_text"] = "收件地址异常"
    # code是和业务约定好的，不能随便动，text自定义的没有意义，可以看着改
    x["rule_code"] = "mb000101"
    x["rule_text"] = "设备关联"
    # x["rule_code"] = "mb000138"
    # x["rule_text"] = "财务反馈的黑产"
    x["rule_feature"] = "{}"
    
    dic_ret = {"createTime": str(cur_dt)}
    dic_data = {
        "type": 1,
        "score": 10,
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


df = get_data()

if df.shape[0] > 0:
    df = df.apply(manual_block, axis=1)
    df = df[["key", "feature", "rule_code", "rule_text", "rule_feature", "execute_code", "execute_msg"]]
    
    data = df.values.tolist()
    # print(data)
    table = o.get_table('alg_prd.dws_anticheat_rule_hi')
    pt='type="mbr",ds='+ds+',hh=24'
    o.write_table('alg_prd.dws_anticheat_rule_hi', data, partition=pt, create_partition=True)
