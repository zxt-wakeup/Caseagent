#!/usr/bin/env python
#-*-coding:utf-8-*-
import sys

def is_abnorm_mobile(s):
    if s[:3] in ["162","165","167","171","147"] or s[:4] in ["1700","1701","1702","1703","1705","1706","1707","1708","1709"]:
        return True
    return False

def get_feature_dtl(data,f):
    return ','.join([dic_feature[i]+":"+str(data[i]) for i in f if i in dic_feature])

def rule(f,begin_time):
    ret = []
    if f["mobile_mbr_cnt"] > 15 and f["login_cnt_30day"] > 3000 and is_abnorm_mobile(f["mbr_mobile"]) and f["pos_city_cnt"] > 3 and f["last_pos_time"] != "" and f["last_pos_time"] >= begin_time:
        ret.append(["bn000101","历史注册超过15次,30天扫码>3000,异常号段,当天消费城市数>3",get_feature_dtl(f,["mobile_mbr_cnt","login_cnt_30day","mbr_mobile","pos_city_cnt","last_pos_time"])])
    
    if f["pos_city_cnt"] > 10 and f["pos_cnt"] > 10 and f["last_pos_time"] != "" and f["last_pos_time"] >= begin_time:
        ret.append(["bn000201","消费次数>10,消费城市数>10",get_feature_dtl(f,["pos_city_cnt","pos_cnt","last_pos_time"])])

    if f["pos_store_cnt"] >= 8 and f["last_pos_time"] != "" and f["last_pos_time"] >= begin_time:
        ret.append(["bn000301","一天内不同门店结账≥8",get_feature_dtl(f,["pos_store_cnt","last_pos_time"])])
    #elif f["pos_store_cnt"] >= 5 and f["last_pos_time"] != "" and f["last_pos_time"] >= begin_time:
    #    ret.append(["ss000101","一天不同门店结账≥5",get_feature_dtl(f,["pos_store_cnt","last_pos_time"])])

    if f["login_table_cnt"] > 30 and f["last_login_time"] != "" and f["last_login_time"] >= begin_time:
        ret.append(["fr000101","一天不同桌扫码>30",get_feature_dtl(f,["login_table_cnt","last_login_time"])])
    elif f["login_table_cnt"] > 10 and f["last_login_time"] != "" and f["last_login_time"] >= begin_time:
        ret.append(["ht000101","一天不同桌扫码>10",get_feature_dtl(f,["login_table_cnt","last_login_time"])])
      
    
    if f["mobile_logoff_cnt_1year"] > 2 and f["last_logoff_time"] != "" and f["last_logoff_time"] >= begin_time:
        f["mobile_logoff_cnt_1year"] += 1
        ret.append(["bl000102","一年内注销次数>3",get_feature_dtl(f,["mobile_logoff_cnt_1year","last_logoff_time"])])
    elif f["mobile_logoff_cnt_1year"] > 0 and f["last_logoff_time"] != "" and f["last_logoff_time"] >= begin_time:
        f["mobile_logoff_cnt_1year"] += 1
        ret.append(["mn000101","一年内注销次数>1",get_feature_dtl(f,["mobile_logoff_cnt_1year","last_logoff_time"])])
    
    if f["score_cnt"] > 2 and f["last_score_time"] != "" and f["last_score_time"] >= begin_time:
        ret.append(["mn000201","当天积分补录次数>2",get_feature_dtl(f,["score_cnt","last_score_time"])])
        
    return ret

list_features = []
dic_feature = {}
f_in = open("feature_hi.conf")
for line in f_in:
    v = line[:-1].split("\t")
    list_features.append([v[0],v[1]])
    dic_feature[v[0]] = v[2]
    
def parse_feature(v):
    obj_features = {}
    for i in range(FEATURE_CNT):
        if list_features[i][1] == "str":
            obj_features[list_features[i][0]]=v[i]
        elif list_features[i][1] == "int":
            obj_features[list_features[i][0]]=int(v[i])
        elif list_features[i][1] == "float":
            obj_features[list_features[i][0]]=float(v[i])
    return obj_features

list_level = ["红海","银海","金海","黑海"]

def gen_output_feature(s,f):
    level = list_level[int(f["mbr_level_code"])-1] if f["mbr_level_code"] in ["1","2","3","4"] else "未知"
    return '|'.join([s,f["mbr_mobile"],level,f["mbr_discount_name"]])

FEATURE_CNT = 28

begin_time = sys.argv[1]

for line in sys.stdin:
    v = line[:-1].split("\t")
    features = v[1].split("|")
    
    try:     
        if len(features) < FEATURE_CNT:
            continue
        obj_features = parse_feature(features)
        
        ret = rule(obj_features,begin_time)
        if len(ret) > 0:
            for r in ret:
                print('\t'.join([v[0], gen_output_feature(r[2],obj_features) , r[0] ,r[1]]))
    except:
        pass
