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

options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False
options.allow_antique_date = True 

# 链接odps
o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd',  # 登陆账号
         secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB',  # 登陆密码
         project='alg_prd',  # odps上的项目名称
         endpoint='http://service.cn-beijing.maxcompute.aliyun-inc.com/api'
        #  endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api'
        )  # 官方提供的接口

# bizdate = "20250821"
bizdate = args['bizdate']

print(f"version:{bizdate}")

def get_base_date(bizdate, sql_base_data):
    sql_base_data = sql_base_data.format(bizdate=bizdate)
    with o.execute_sql(sql_base_data).open_reader() as reader:
        data = reader.to_pandas()
    df = pd.DataFrame(data)
    return df


shumei_sql = f"""
select * from alg_prd.ads_alg_anticheat_rule_shumei_df 
    where ds = max_pt('alg_prd.ads_alg_anticheat_rule_shumei_df')
    and rule_score>=0

"""
shumei_df = get_base_date(bizdate, shumei_sql)
rule_dict = shumei_df.set_index('rule_id')['rule_score'].to_dict()

base_sql = f"""
select * from alg_prd.src_crm_member_offline_risk_record_df where ds = '{bizdate}'
"""

base_df = get_base_date(bizdate, base_sql)
print(f"base_df:{base_df.shape}")

res_all = []
for index, row in base_df.iterrows():
    # print(f"----------------------------{index}-----------------------------------")
    member_id = row["member_id"]
    cipher_mobile = row["cipher_mobile"]
    valid = row["valid"]
    start_time = row["start_time"]
    end_time = row["end_time"]
    risk_handle_strategy_code = row["risk_handle_strategy_code"]
    score = row["score"]
    handle_strategy_id = row["handle_strategy_id"]
    prompt = row["prompt"]
    status = row["status"]
    type = row["type"]
    source_type = row["source_type"]
    risk_info = row["risk_info"]
    handle_flag = row["handle_flag"]
    gmt_create = row["gmt_create"]
    gmt_modified = row["gmt_modified"]
    is_rule_valid = 0

    if gmt_modified=='\\N':
        # print(f"row : {row}")
        gmt_modified = None 

    handle_process=risk_info_data=dic_ret=handle_process=rule_feature = "{}"
    handle_fr_punishment=handle_2plus=code =""

    if risk_info is not None and len(str(risk_info))>2:
        if isinstance(risk_info, str):
            risk_info = json.loads(risk_info)

        if source_type=='shumei':
            riskTokenDetails = risk_info.get("riskTokenDetails")
            if riskTokenDetails is not None and len(str(riskTokenDetails))>2:
                if isinstance(riskTokenDetails, str):
                    riskTokenDetails = json.loads(risk_info["riskTokenDetails"])
                riskTokenScenes = riskTokenDetails.get("riskTokenScenes")
                if isinstance(riskTokenScenes, str):
                    riskTokenScenes = json.loads(riskTokenDetails["riskTokenScenes"])

                for riskTokenScene in riskTokenScenes:
                    riskTokenScene_name = riskTokenScene.get("riskTokenScene")
                    riskTokenReasons = riskTokenScene.get("riskTokenReasons")
                    if riskTokenReasons is not None and len(str(riskTokenReasons))>2:
                        if isinstance(riskTokenReasons, str):
                            riskTokenReasons = json.loads(riskTokenScene["riskTokenReasons"])
                        for riskTokenReason in riskTokenReasons:
                            reasonRiskScore = riskTokenReason.get("reasonRiskScore")
                            code = riskTokenReason.get("model")
                            if reasonRiskScore is None:
                                reasonRiskScore = rule_dict.get(code)
                                if reasonRiskScore is None:
                                    reasonRiskScore = 0
                                    is_rule_valid = 0
                            reasonRiskScore = int(reasonRiskScore)
                            rule_feature = riskTokenReason.get("description")
                            extra = {"riskTokenScene_name":riskTokenScene_name}
                            
                            if score == reasonRiskScore and valid==1:
                                is_rule_valid = 1
                                res_all.append({
                                    "member_id": member_id,
                                    "cipher_mobile": cipher_mobile,
                                    "valid": valid,
                                    "start_time": start_time,
                                    "end_time": end_time,
                                    "risk_handle_strategy_code": risk_handle_strategy_code,
                                    "score": score,
                                    "handle_strategy_id": handle_strategy_id,
                                    "prompt": prompt,
                                    "status": status,
                                    "type": type,
                                    "source_type": source_type,
                                    "risk_info": risk_info,
                                    "handle_flag": handle_flag,
                                    "gmt_create": gmt_create,
                                    "gmt_modified": gmt_modified,
                                    "code": code,
                                    "rule_feature": rule_feature,
                                    "is_rule_valid": is_rule_valid,
                                    "handle_process": "{}",
                                    "extra": json.dumps(extra)
                                })
                                is_rule_valid=0
                                valid=0
                            else:
                                res_all.append({
                                    "member_id": member_id,
                                    "cipher_mobile": cipher_mobile,
                                    "valid": 0,
                                    "start_time": start_time,
                                    "end_time": end_time,
                                    "risk_handle_strategy_code": risk_handle_strategy_code,
                                    "score": reasonRiskScore,
                                    "handle_strategy_id": handle_strategy_id,
                                    "prompt": prompt,
                                    "status": status,
                                    "type": type,
                                    "source_type": source_type,
                                    "risk_info": risk_info,
                                    "handle_flag": handle_flag,
                                    "gmt_create": gmt_create,
                                    "gmt_modified": gmt_modified,
                                    "code": code,
                                    "rule_feature": rule_feature,
                                    "is_rule_valid": 0,
                                    "handle_process": "{}",
                                    "extra": json.dumps(extra)
                                })
            else:
                print(f"shumei :riskTokenDetails:{riskTokenDetails}")
        else:
            code = risk_info.get("code")
            if risk_info.get("riskInfo") is not None and len(str(risk_info.get("riskInfo"))) > 2:
                risk_info_data = json.loads(risk_info["riskInfo"])
                rule_feature = risk_info_data.get("rule_feature")
                reason = risk_info_data.get("reason")
                rule_feature = rule_feature if rule_feature is not None and len(str(rule_feature)) > 2 else reason
                dic_ret = risk_info_data.get("dic_ret")
                if dic_ret is not None and len(str(dic_ret)) > 2:
                    if isinstance(risk_info_data.get("dic_ret"), str):
                        dic_ret = json.loads(risk_info_data["dic_ret"])
                    handle_fr_punishment = dic_ret.get("handle_fr_punishment")
                    handle_2plus = dic_ret.get("handle_2plus")
                    handle_process = {"handle_fr_punishment": handle_fr_punishment, "handle_2plus": handle_2plus}

            res_all.append({
                "member_id": member_id,
                "cipher_mobile": cipher_mobile,
                "valid": valid,
                "start_time": start_time,
                "end_time": end_time,
                "risk_handle_strategy_code": risk_handle_strategy_code,
                "score": score,
                "handle_strategy_id": handle_strategy_id,
                "prompt": prompt,
                "status": status,
                "type": type,
                "source_type": source_type,
                "risk_info": risk_info,
                "handle_flag": handle_flag,
                "gmt_create": gmt_create,
                "gmt_modified": gmt_modified,
                "code": code,
                "rule_feature": rule_feature,
                "is_rule_valid": valid,
                "handle_process": json.dumps(handle_process),
                "extra": '{}'
            })
    else:
        res_all.append({
            "member_id": member_id,
            "cipher_mobile": cipher_mobile,
            "valid": valid,
            "start_time": start_time,
            "end_time": end_time,
            "risk_handle_strategy_code": risk_handle_strategy_code,
            "score": score,
            "handle_strategy_id": handle_strategy_id,
            "prompt": prompt,
            "status": status,
            "type": type,
            "source_type": source_type,
            "risk_info": risk_info,
            "handle_flag": handle_flag,
            "gmt_create": gmt_create,
            "gmt_modified": gmt_modified,
            "code": code,
            "rule_feature": rule_feature,
            "is_rule_valid": valid,
            "handle_process": json.dumps(handle_process),
            "extra": '{}'
        })

res_df = pd.DataFrame(res_all)
print(f"res_df:{res_df.shape}")

data=res_df.values.tolist()

table = o.get_table('alg_prd.ods_alg_anticheat_member_offline_risk_record_df')
pt=f'ds={bizdate}'
table.delete_partition(pt, if_exists=True)  # 存在的时候才删除
#预测结果写到目标表
o.write_table('alg_prd.ods_alg_anticheat_member_offline_risk_record_df', data, partition=pt, create_partition=True)