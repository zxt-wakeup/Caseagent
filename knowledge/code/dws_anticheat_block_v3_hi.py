'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://help.aliyun.com/document_detail/90481.html
'''
import requests
import json
import pandas as pd
from odps import ODPS
from odps import options
import datetime

# 链接odps
o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd',  # 登陆账号
         secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB',  # 登陆密码
         project='alg_prd',  # odps上的项目名称
         endpoint='http://service.cn-beijing.maxcompute.aliyun-inc.com/api'
        #  endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api'
        )  # 官方提供的接口


bizdate = args['bizdate']
today = args['today']
hh = args['last_hour']

print(f"version:{today} hh:{hh}")

def get_base_date(bizdate, sql_base_data):
    sql_base_data = sql_base_data.format(bizdate=bizdate)
    with o.execute_sql(sql_base_data).open_reader() as reader:
        data = reader.to_pandas()
    df = pd.DataFrame(data)
    return df


def handle_fr_punishment(x, dic_ret):
    # 增加判断,加重处罚fr的
    # 增加历史封禁的特征
    rule_score = x['rule_score']
    dic_ret["original_rule_score"] = rule_score
    dic_ret["history_frdays_sum"] = x["fr_days_sum"]
    dic_ret["history_360time"] = x["360time"]

    if int(x["360time"]) >= 2:  # 判断永久封禁 历史上两次
        x['rule_score'] = 10
        x['type'] = 1
        dic_ret["handle_fr_punishment"] = "permanent"
    elif int(x["360time"]) == 1 and rule_score == 9:  # 本次加历史一次 满足两次
        x['rule_score'] = 10
        x['type'] = 1
        dic_ret["handle_fr_punishment"] = "permanent"
    else:
        if int(x["fr_days_sum"]) >= 60:
            if rule_score == 10:
                x['type'] = 1
                dic_ret["handle_fr_punishment"] = "permanent"
            else:
                if (rule_score + 2) >= 10:
                    x['rule_score'] = 10
                    x['type'] = 1
                else :
                    x['rule_score'] = rule_score + 2
                dic_ret["handle_fr_punishment"] = "add1"
    return x, dic_ret


def handle_2plus_mbr(x, dic_ret):
    if int(x['black_cnt_fr_90']) < 1:
        x['rule_score'] = 3
        x['type'] = 8
        dic_ret["handle_2plus"] = '2plus_ht'
    elif int(x['black_cnt_fr_90']) == 1:
        x['rule_score'] = 5
        dic_ret["handle_2plus"] = '2plus_7'
    elif int(x['black_cnt_fr_90']) == 2:
        x['rule_score'] = 7
        dic_ret["handle_2plus"] = '2plus_30'
    elif int(x['black_cnt_fr_90']) >= 3:
        x['rule_score'] = 8
        dic_ret["handle_2plus"] = '2plus_180'
    return x, dic_ret


def get_type(act):
    type = 0
    if act == "bn":
        type = 1
    elif act == "fr":
        type = 7
    elif act == "ht":
        type = 8
    elif act == "cp":
        type = 9
    elif act == "ss":
        type = 2
    elif act == "zc":
        type = 4
    return type

def get_expireTime(x):
    now = datetime.datetime.now()
    cur_dt = now.strftime("%Y-%m-%d") + " 23:59:59"
    rule_score = x['rule_score']
    if rule_score == 10:
        x['expireTime'] = "2099-12-31 23:59:59"
    elif rule_score == 9:
        cur_dt_plus_365 = now + datetime.timedelta(days=360)
        x['expireTime'] = cur_dt_plus_365.strftime("%Y-%m-%d") + " 23:59:59"
    elif rule_score == 8:
        cur_dt_plus_365 = now + datetime.timedelta(days=180)
        x['expireTime'] = cur_dt_plus_365.strftime("%Y-%m-%d") + " 23:59:59"
    elif rule_score == 7:
        cur_dt_plus_365 = now + datetime.timedelta(days=90)
        x['expireTime'] = cur_dt_plus_365.strftime("%Y-%m-%d") + " 23:59:59"
    elif rule_score == 6:
        cur_dt_plus_365 = now + datetime.timedelta(days=30)
        x['expireTime'] = cur_dt_plus_365.strftime("%Y-%m-%d") + " 23:59:59"
    elif rule_score == 5:
        cur_dt_plus_365 = now + datetime.timedelta(days=7)
        x['expireTime'] = cur_dt_plus_365.strftime("%Y-%m-%d") + " 23:59:59"
    elif rule_score == 4:
        cur_dt_plus_365 = now + datetime.timedelta(days=1)
        x['expireTime'] = cur_dt_plus_365.strftime("%Y-%m-%d") + " 23:59:59"
    else:
        x['expireTime'] = cur_dt
    return x

def add_one_second(time_str):
    fmt = "%Y-%m-%d %H:%M:%S"
    dt = datetime.datetime.strptime(time_str, fmt)
    dt_plus_one = dt + datetime.timedelta(seconds=1)
    result = dt_plus_one.strftime(fmt)
    return result

def get_block_data(x, dic_ret, rule_dict):
    code = x["rule_code"]
    member_id = x["key"]
    act = code[:2]

    features = x["feature"].split("|")
    mobile = features[37]

    if code in rule_dict.keys():
        rule_score = int(rule_dict[code]['rule_score'])
        x['rule_score'] = rule_score
        x['type'] = get_type(act)

        if act == 'fr':
            x, dic_ret  = handle_fr_punishment(x, dic_ret)

            if x['is_2plus'] == 1:
                x, dic_ret = handle_2plus_mbr(x, dic_ret)

        x = get_expireTime(x)

        nextRegisterTime = add_one_second(x['expireTime'])

        riskInfo = {}
        riskInfo['rule_feature'] = x["rule_feature"]
        riskInfo['dic_ret'] = dic_ret

        dic_data = {
            "code": code,
            "type": x['type'],
            "score": x['rule_score'],
            "mobile": mobile,
            "memberId": member_id,
            "expireTime": x['expireTime'],
            "riskInfo": json.dumps(riskInfo),
            "nextRegisterTime":nextRegisterTime
        }

        return dic_data, dic_ret
    else:
        print(f"rule_code : {code} is not online")
        return {}, dic_ret

def if_fr(memberId):
    url = "https://superapp-inner.kiwa-tech.com/api/gateway/member/api/member/center/bi/black/getMemberBlackStatus"
    data = {"memberId": memberId, "type": "1"}

    r = requests.post(url, json=data)
    response = r.json()
    print("response:"+str(response))

    if "code" in response and response["code"] == "ok":
        if response["data"] is None:
            memberId = ''
            expireTime = ''
        elif response["data"]["expireTime"] is None:
            memberId = ''
            expireTime = ''
        else:
            expireTime = response["data"]["expireTime"]
            expireTime = datetime.datetime.strptime(expireTime, "%Y-%m-%d %H:%M:%S")
            current_time = datetime.datetime.now()

            if expireTime >= current_time:
                memberId = response["data"]["memberId"]
                expireTime = response["data"]["expireTime"]

    else:
        memberId = ''
        expireTime = ''

    return memberId, expireTime

def check_exist_rule(x, dic_ret):
    ret = True
    memberId = x["key"]
    memberId, expireTime = if_fr(memberId)
    if memberId != '' and expireTime != '':
        ret = False
    return ret, dic_ret

def get_ht_history(ds):
    sql = """
    select member_id 
    from 
    alg_prd.ads_alg_anticheat_crm_black_record_df
    where ds='{bizdate}'
    and gmt_create_dt>TO_CHAR(DATE_SUB(TO_DATE('{bizdate}', 'yyyymmdd'), 15), 'yyyymmdd') 
    and gmt_create_dt<='{bizdate}'
    and (type=8 or SUBSTR(rule_code,1,2)='ht')
    GROUP BY member_id""".format(bizdate=ds)

    with o.execute_sql(sql).open_reader() as reader:
        df = reader.to_pandas()
        ht_history_lst = list(df['member_id'].unique())
    return ht_history_lst


def get_random_key(code,key):
    k = str(bizdate) + "-" + code + "-" + key
    import hashlib
    digest = hashlib.md5(k.encode(encoding='utf-8')).hexdigest()
    rest = int(digest,16) % 1000
    return digest,rest

def check_rule_prop(code,member_id,valid_prop,dic_ret):
    digest,rest = get_random_key(code,member_id)
    dic_ret["digest"] = digest
    dic_ret["rest"] = rest
    dic_ret["valid_prop"] = valid_prop
    ret = False if rest > 10 * valid_prop else True
    dic_ret["random_valid"] = ret
    return ret,dic_ret


def call_api(x, dic_data, dic_ret):
    # url = "https://superapp-inner.hdltest.com/api/gateway/member/api/member/center/bi/black/add"
    # url = "https://superapp-inner.hdltest.com/api/gateway/login/center/bi/add"   #先用测试跑
    url = "https://superapp-inner.kiwa-tech.com/api/gateway/login/center/bi/add"  # 正式
    header = {
        "content-type": "application/json; charset=utf-8"
    }

    print(dic_data)
    data = json.dumps(dic_data)
    r = requests.request("POST", url, headers=header, data=data)
    r = json.loads(r.text)

    dic_ret["ret"] = r
    dic_ret["param"] = data

    ret = "2"
    if "success" in r:
        ret = "1" if r["success"] == True else "2"
    x["execute_code"] = ret
    x["execute_msg"] = json.dumps(dic_ret)
    return x

now = datetime.datetime.strftime(datetime.datetime.now(), "%Y-%m-%d %H:%M:%S")
base_sql = f"""
    select a.mbr_id as key,feature,rule_feature,rule_code,rule_text,execute_code,execute_msg
    ,nvl(history_rule_status,"") history_rule_status
    ,nvl(history_rule_code,"") history_rule_code
    ,nvl(hr_create_time,"") hr_create_time
    ,nvl(hr_expire_time,"") hr_expire_time
    ,nvl(frcount,0) frcount
    ,nvl(set_frday,"") set_frdays
    ,nvl(dr_days,0) fr_days_sum
    ,nvl(360time,0) 360time
    ,if(e.mbr_id is NOT NULL ,1,0) is_2plus
    ,nvl(black_cnt_fr_90,0) black_cnt_fr_90
    from
    (
        select key as mbr_id,feature,rule_code,rule_text,rule_feature,execute_code,execute_msg
        from alg_prd.dws_anticheat_rule_hi 
        where ds={today} and hh={hh} and type="mbr"
    ) a left outer join (
        select mbr_id,rule_status as history_rule_status
        ,rule_code as history_rule_code
        ,create_time as hr_create_time
        ,expire_time as hr_expire_time 
        from alg_prd.dws_anticheat_rule_status_hf where ds=max_pt("alg_prd.dws_anticheat_rule_status_hf")
        and expire_time>"{now}" and create_time<"{now}"
    ) b on a.mbr_id = b.mbr_id
    left outer join (
        SELECT
        member_id mbr_id,
        sum(case when rule_code LIKE '%fr%' then  1 else 0 end ) frcount,
        concat_ws('_',COLLECT_list(case when rule_code LIKE '%fr%' then cast(black_days+1 as varchar(255))end )) set_frday ,
        sum(case when rule_code LIKE '%fr%' then black_days+1 end) dr_days,
        sum( case when  black_days+1>300 and  black_days+1<400 then 1 else 0 end  ) 360time
        FROM    alg_prd.ads_alg_anticheat_crm_black_record_df  a
        WHERE   ds = {bizdate}
        and gmt_create>='2024-01-01 00:00:00'
        AND (rule_code LIKE '%fr%' )
        and  rule_code  not in  ('fr001301','fr000701','mn001301','fr000401')
        group by member_id
    ) c on a.mbr_id = c.mbr_id
    LEFT ANTI JOIN (
        select mbr_id
        from alg_prd.dws_anticheat_blackwhite_list_hi 
        where type='white' and hh in ('white_list', 'white_list_highpro') 
            and ds={bizdate}
        group by mbr_id
        union 
        select 
        mbr_id
        from  alg_prd.dws_anticheat_blackwhite_list_hi
        where type = "white" 
        and ds={bizdate}
        and  hh = "white_list_temporary"
        and expire_time>=CURRENT_TIMESTAMP()
        group by mbr_id
    )d on a.mbr_id=d.mbr_id
    LEFT JOIN (
        select mbr_id, black_cnt_fr_90
        from 
        alg_prd.ads_alg_anticheat_mbr_2plus_df
        where ds={bizdate}
        and (
            (store_last_30_day_bill_count>=4 and store_bill_ratio>=0.5) OR 
            (store_last_60_day_bill_count>=8 and store_bill_ratio>=0.5) OR 
            (store_last_180_day_bill_count>=24 and store_bill_ratio>=0.5) 
        )
    )e on a.mbr_id=e.mbr_id
"""


rule_sql = """
SELECT rule_id,max(rule_score) rule_score,max(rule_type) rule_type,max(rule_desc) rule_desc,max(rule_action) rule_action,max(valid_prop) valid_prop
FROM alg_prd.ads_alg_anticheat_rule_df
where ds=MAX_PT('alg_prd.ads_alg_anticheat_rule_df')
group by rule_id
"""


#------------------------------------main----------------------------------
BLOCK_THRES = {"fr":400,"ht":500}
dic_today_blocked_mbr = {"bn":{},"fr":{},"ht":{}}

df = get_base_date(bizdate, base_sql)
print(df.head())

if df.shape[0] > 0:
    rule_df = get_base_date(bizdate, rule_sql)
    rule_dict = rule_df.set_index('rule_id').to_dict('index')

    res_all = []
    ht_history_lst = get_ht_history(bizdate)

    for i, x in df.iterrows():
        if str(x["execute_code"]) == "1":
            print(f"execute_code=1")
        else:
            current_time = datetime.datetime.now()
            dic_ret = {"createTime": current_time.strftime("%Y-%m-%d %H:%M:%S")}

            dic_data, dic_ret = get_block_data(x, dic_ret, rule_dict)

            res_dict = {}

            if dic_data:
                check_ret, dic_ret = check_exist_rule(x, dic_ret)

                code = x['rule_code']
                rule = rule_dict[x['rule_code']]
                valid_prop = int(rule['valid_prop'])
                act = code[:2]
                score = int(dic_data['score'])

                if not check_ret:  # 已处于冻结状态
                    x['execute_code'] = "4"
                    x['execute_msg'] = json.dumps(dic_ret)
                elif score==3 and dic_data["memberId"] in ht_history_lst:  # 弹窗保护期
                    x['execute_code'] = "4"
                    x['execute_msg'] = json.dumps(dic_ret)
                else:
                    check_ret, dic_ret = check_rule_prop(code, dic_data["memberId"], valid_prop, dic_ret)
                    if not check_ret or (act in BLOCK_THRES and len(dic_today_blocked_mbr[act]) >= BLOCK_THRES[act]):
                        x['execute_code'] = "3"
                        x['execute_msg'] = json.dumps(dic_ret)
                    else:
                        x = call_api(x, dic_data, dic_ret)
                        print("call_api:" + str(dic_data))
            else:
                x['execute_code'] = 0
                x["execute_msg"] = json.dumps(dic_ret)
                print(res_dict)

        res_all.append({
            'key': x['key'],
            'feature': x['feature'],
            'rule_code': x['rule_code'],
            'rule_text': x['rule_text'],
            'rule_feature': x['rule_feature'],
            'execute_code': x['execute_code'],
            'execute_msg': x['execute_msg']
        })

    res_df = pd.DataFrame(res_all)

    data=res_df.values.tolist()

    table = o.get_table('alg_prd.dws_anticheat_rule_hi')
    pt='type="mbr",ds='+today+',hh='+hh
    table.delete_partition(pt, if_exists=True)  # 存在的时候才删除
    #预测结果写到目标表
    o.write_table('alg_prd.dws_anticheat_rule_hi', data, partition=pt, create_partition=True)