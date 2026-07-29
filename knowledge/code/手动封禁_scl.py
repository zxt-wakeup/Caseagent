import requests
import json
from odps import options

from datetime import datetime
from dateutil.relativedelta import relativedelta

options.connect_timeout = 1200  # 修改连接超时，默认为120秒
options.read_timeout = 1200  # 修改读数据超时，默认为120秒

options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False

ds = args['today']


# 获取dataworks表数据
def get_data():
    sql = f"""
        WITH input_mbr AS (
    SELECT 'n-145360494074560' AS mbr_id
    UNION ALL SELECT 'n-172974716056768' AS mbr_id
    UNION ALL SELECT 'n-172977035994624' AS mbr_id
    UNION ALL SELECT 'n-176786455658688' AS mbr_id
    UNION ALL SELECT 'n-176685191374016' AS mbr_id
    UNION ALL SELECT 'n-175986767932512' AS mbr_id
    UNION ALL SELECT 'n-164485520299264' AS mbr_id
    UNION ALL SELECT 'n-173758846568928' AS mbr_id
    UNION ALL SELECT 'n-166952282034336' AS mbr_id
    UNION ALL SELECT 'n-170589327394528' AS mbr_id
    UNION ALL SELECT 'n-164535898742688' AS mbr_id
    UNION ALL SELECT 'n-167715644505312' AS mbr_id
    UNION ALL SELECT 'n-173769515427744' AS mbr_id
    UNION ALL SELECT 'n-166350282264576' AS mbr_id
    UNION ALL SELECT 'n-177010020899488' AS mbr_id
    UNION ALL SELECT 'n-165086711221504' AS mbr_id
    UNION ALL SELECT 'n-174739865876096' AS mbr_id
    UNION ALL SELECT 'n-125606480348480' AS mbr_id
    UNION ALL SELECT 'n-175003744643392' AS mbr_id
    UNION ALL SELECT 'n-172280894795104' AS mbr_id
    UNION ALL SELECT 'n-177752369981152' AS mbr_id
    UNION ALL SELECT 'n-176534687480736' AS mbr_id
    UNION ALL SELECT 'n-173135211432800' AS mbr_id
    UNION ALL SELECT 'n-174470317567456' AS mbr_id
    UNION ALL SELECT 'n-175601115981952' AS mbr_id
    UNION ALL SELECT 'n-165526545814144' AS mbr_id
    UNION ALL SELECT 'n-174551490302432' AS mbr_id
    UNION ALL SELECT 'n-163656002289984' AS mbr_id
    UNION ALL SELECT 'n-177549916087776' AS mbr_id
    UNION ALL SELECT 'n-175963006044320' AS mbr_id
    UNION ALL SELECT 'n-177640751104992' AS mbr_id
    UNION ALL SELECT 'n-178012552290464' AS mbr_id
    UNION ALL SELECT 'n-170474061211040' AS mbr_id
    UNION ALL SELECT 'n-178007372102784' AS mbr_id
    UNION ALL SELECT 'n-174393533415904' AS mbr_id
    UNION ALL SELECT 'n-130758513696032' AS mbr_id
    UNION ALL SELECT 'n-132621807914848' AS mbr_id
    UNION ALL SELECT 'n-178010557105088' AS mbr_id
    UNION ALL SELECT 'n-175553108864896' AS mbr_id
    UNION ALL SELECT 'n-174660356171424' AS mbr_id
)

SELECT
    i.mbr_id,
    ENCRYPT_DECRYPT(b.mbr_mobile, 'decrypt') AS mbr_mobile
FROM input_mbr i
LEFT JOIN cmdm.dim_mbr_basic b
    ON b.ds = MAX_PT('cmdm.dim_mbr_basic')
   AND b.mbr_id = i.mbr_id
;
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
    print(data)
    table = o.get_table('alg_prd.dws_anticheat_rule_hi')
    pt='type="mbr",ds='+ds+',hh=24'
    o.write_table('alg_prd.dws_anticheat_rule_hi', data, partition=pt, create_partition=True)
