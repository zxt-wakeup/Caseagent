#!/usr/bin/env python
#-*-coding:utf-8-*-
import sys,json

def is_abnorm_mobile(s):
    if s[:3] in ["162","165","167","171","147"] or s[:4] in ["1700","1701","1702","1703","1705","1706","1707","1708","1709"]:
        return True
    return False

def is_in_whitelist(s):
    if s in ["15630444426","15300101026","17692283787","18515832591","18009169612","15110029765","18747455644","18601393944","17310335532","18510155969","19913142147","18500314693","18500314691","18501985667","18515876004","17310222520","13315939018","13260313003","18515164521","15011278612","18611644667","18003476866","18510571179"]:
        return True 
    return False

def get_feature_dtl(data,f):
    dic = {}
    for i in f:
        if i in dic_feature:
            dic[i] = data[i]
    rslt = json.dumps(dic)
    return rslt

def rule(f,begin_time):
    ret = []
    if f["in_whitelist"] == 1:
        return ret

    if f["manual_ban_time"] != "" and f["manual_ban_time"] >= begin_time:
        ret.append(["mb000101","运营手动封号",get_feature_dtl(f,["manual_ban_time"])])

    if f["pos_store_cnt"] >= 4 and f["last_pos_time"] != "" and f["last_pos_time"] >= begin_time:
       ret.append(["ss000101","一天不同门店结账≥4",get_feature_dtl(f,["pos_store_cnt","last_pos_time"])])

    if f["login_table_cnt"] > 20 and f["last_login_time"] != "" and f["last_login_time"] >= begin_time:
       ret.append(["fr002601","一天不同桌扫码>20",get_feature_dtl(f,["login_table_cnt","last_login_time"])])

    if f["login_table_cnt"] > 8 and f["last_login_time"] != "" and f["last_login_time"] >= begin_time:
       ret.append(["cp000201","一天不同桌扫码>8",get_feature_dtl(f,["login_table_cnt","last_login_time"])])

    if f["login_store_cnt"] >= 5 and f["last_login_time"] != "" and f["last_login_time"] >= begin_time:
        ret.append(["fr003001","一天不同店登录>=5",get_feature_dtl(f,["login_store_cnt","last_login_time"])])
    
    # if f["pos_store_cnt"] > 4 and f["last_pos_time"] != "" and f["last_pos_time"] >= begin_time:
    #    ret.append(["bn000301","一天内不同门店结账>4",get_feature_dtl(f,["pos_store_cnt","last_pos_time"])])
    # elif f["pos_store_cnt"] >= 4 and f["last_pos_time"] != "" and f["last_pos_time"] >= begin_time:
    #    ret.append(["ss000101","一天不同门店结账≥4",get_feature_dtl(f,["pos_store_cnt","last_pos_time"])])

    #if f["login_table_cnt"] > 30 and f["last_login_time"] != "" and f["last_login_time"] >= begin_time:
    #    ret.append(["fr000101","一天不同桌扫码>30",get_feature_dtl(f,["login_table_cnt","last_login_time"])])
    #elif f["login_table_cnt"] > 10 and f["last_login_time"] != "" and f["last_login_time"] >= begin_time:
    #    ret.append(["cp000101","一天不同桌扫码>10",get_feature_dtl(f,["login_table_cnt","last_login_time"])])
    
    if f["login_store_cnt"] >= 3 and f["last_login_time"] != "" and f["last_login_time"] >= begin_time:
        ret.append(["ht000101","一天不同店登录>=3",get_feature_dtl(f,["login_store_cnt","last_login_time"])])
    #恢复注册限制策略
    if f["mobile_logoff_cnt_1year"] > 2 and f["last_logoff_time"] != "" and f["last_logoff_time"] >= begin_time:
        f["mobile_logoff_cnt_1year"] += 1
        ret.append(["zc100101","一年内注销次数>3",get_feature_dtl(f,["mobile_logoff_cnt_1year","last_logoff_time"])])
    
    if f["mobile_logoff_cnt_1year"] > 2 and f["last_logoff_time"] != "" and f["last_logoff_time"] >= begin_time:
        # f["mobile_logoff_cnt_1year"] += 1
        # ret.append(["zc100101","一年内注销次数>3",get_feature_dtl(f,["mobile_logoff_cnt_1year","last_logoff_time"])])
        ret.append(["ht000701","一年内注销次数>3",get_feature_dtl(f,["mobile_logoff_cnt_1year","last_logoff_time"])])

    elif f["mobile_logoff_cnt_1year"] > 0 and f["last_logoff_time"] != "" and f["last_logoff_time"] >= begin_time:
        f["mobile_logoff_cnt_1year"] += 1
        ret.append(["mn000101","一年内注销次数>1",get_feature_dtl(f,["mobile_logoff_cnt_1year","last_logoff_time"])])
    
    # if f["score_cnt"] > 2 and f["last_score_time"] != "" and f["last_score_time"] >= begin_time:
    #     ret.append(["mn000201","当天积分补录次数>2",get_feature_dtl(f,["score_cnt","last_score_time"])])
    if f["score_cnt"] > 2 and f["last_score_time"] != "" and f["last_score_time"] >= begin_time:
        ret.append(["ht100104","当天积分补录次数>2",get_feature_dtl(f,["score_cnt","last_score_time"])])
    
    
    # if ("bn000103" in f["black_device_rule_code"] or "bn000203" in f["black_device_rule_code"] ):
    #     ret.append(["mn000701","会员设备多次异地消费",get_feature_dtl(f,["black_device_rule_code"])])
    elif "mn000103" in f["black_device_rule_code"]:
        ret.append(["mn000801","会员设备多次异地登录",get_feature_dtl(f,["black_device_rule_code"])])
    
    # if ("bl000103" in f["today_device_rule_code"]):#设备下的会员登陆桌台的城市
    #     ret.append(["mn001401","当天同一设备ID登录会员和城市大于15",get_feature_dtl(f,["today_device_rule_code"])])
    # elif ("bl000203" in f["today_device_rule_code"]):
    #     ret.append(["mn000801","当天同一设备ID登录会员和城市大于9",get_feature_dtl(f,["today_device_rule_code"])])
    # elif ("bl000303" in f["today_device_rule_code"]):
    #     ret.append(["mn000501","当天同一设备ID登录会员和城市大于5",get_feature_dtl(f,["today_device_rule_code"])])
    # elif ("bl000403" in f["today_device_rule_code"]):
    #     ret.append(["ht000301","当天同一设备ID登录会员和城市大于2",get_feature_dtl(f,["today_device_rule_code"])])
    if ("bl000103" in f["today_device_rule_code"]):#设备下的会员登陆桌台的城市
        ret.append(["ht100115","当天同一设备ID登录会员和城市大于15",get_feature_dtl(f,["today_device_rule_code"])])
    elif ("bl000203" in f["today_device_rule_code"]):
        ret.append(["ht100112","当天同一设备ID登录会员和城市大于9",get_feature_dtl(f,["today_device_rule_code"])])
    elif ("bl000303" in f["today_device_rule_code"]):
        ret.append(["ht100109","当天同一设备ID登录会员和城市大于5",get_feature_dtl(f,["today_device_rule_code"])])
    elif ("bl000403" in f["today_device_rule_code"]):
        ret.append(["ht000301","当天同一设备ID登录会员和城市大于2",get_feature_dtl(f,["today_device_rule_code"])])
    #当天同一设备ID登录会员和城市大于5叠加模型且30天消费2次
    # if ("bl000303" in f["today_device_rule_code"]) and f["model_code"] != "无" and f["pos_cnt_30day"] >= 2:
    #     ret.append(["fr100132","当天同一设备ID登录会员和城市大于5叠加模型且30天消费2次",get_feature_dtl(f,["today_device_rule_code"],f["model_code"],f["pos_cnt_30day"])])
    if "bl000303" in f["today_device_rule_code"]  and f["pos_cnt_30day"] >= 2 and f["model_code"] != "无" :
        ret.append(["fr100132","当天同一设备ID登录会员和城市大于5叠加模型且30天消费2次",get_feature_dtl(f,["today_device_rule_code","model_code","pos_cnt_30day"])])
    # if f["device_city_cnt"] > 15 and f["device_cnt"] > 15: #设备下的城市，换了火山埋点后city缺失策略自动失效×
    #     ret.append(["fr001501","当天同一会员绑定的设备ID和城市大于15",get_feature_dtl(f,["today_device_rule_code"])])
    # elif f["device_city_cnt"] > 9 and f["device_cnt"] > 9: 
    #     ret.append(["fr000901","当天同一会员绑定的设备ID和城市大于9",get_feature_dtl(f,["today_device_rule_code"])])
    # elif f["device_city_cnt"] > 5 and f["device_cnt"] > 5: 
    #     ret.append(["fr000601","当天同一会员绑定的设备ID和城市大于5",get_feature_dtl(f,["today_device_rule_code"])])
    elif f["device_city_cnt"] > 2 and f["device_cnt"] > 2: 
        ret.append(["ht000401","当天同一会员绑定的设备ID和城市大于2",get_feature_dtl(f,["today_device_rule_code"])])
 

    if f["pos_city_cnt"] >= 6 and f["last_pos_time"] != "" and f["last_pos_time"] >= begin_time: 
        ret.append(["fr001801","一天消费城市数量大于等于6",get_feature_dtl(f,["pos_city_cnt","last_pos_time"])])
    elif f["pos_city_cnt"] >= 4 and f["pos_city_cnt"] < 6 and f["last_pos_time"] != "" and f["last_pos_time"] >= begin_time:
        ret.append(["bn001701","一天消费城市数量大于等于4",get_feature_dtl(f,["pos_city_cnt","last_pos_time"])])
    elif f ["pos_city_cnt"] >= 3 and f["pos_cnt"] >= 4 and f["last_pos_time"] != "" and f["last_pos_time"] >= begin_time:
        if "fr001201" in f["history_rule_rslt"]:
            ret.append(["fr001601","消费次数>3,消费城市数>2,触发3次以上",get_feature_dtl(f,["pos_city_cnt","pos_cnt","last_pos_time"])])
        elif "fr000201" in f["history_rule_rslt"]:
            ret.append(["fr001201","消费次数>3,消费城市数>2,触发2次",get_feature_dtl(f,["pos_city_cnt","pos_cnt","last_pos_time"])])
        else: 
            ret.append(["fr000201","消费次数>3,消费城市数>2",get_feature_dtl(f,["pos_city_cnt","pos_cnt","last_pos_time"])])

    if ("bl000503" in f["today_device_rule_code"] and f["login_city_cnt_notpad"] >= 5 and f["last_login_time"] != "" and f["last_login_time"] >= begin_time ) :
        ret.append(["mn001601","当天同设备绑定手机号大于等于16且同一账号在大于等于5个不同城市有登录（排除门店pad）",get_feature_dtl(f,["today_device_rule_code","login_city_cnt_notpad"])])

    elif ("bl000603" in f["today_device_rule_code"] and f["login_city_cnt_notpad"] >= 3 and f["login_city_cnt_notpad"] < 5 and f["last_login_time"] != "" and f["last_login_time"] >= begin_time ) :
        ret.append(["mn001501","当天同设备绑定手机号大于等于11且同一账号在大于等于3个不同城市有登录（排除门店pad）",get_feature_dtl(f,["today_device_rule_code","login_city_cnt_notpad"])])

    # elif ("bl000703" in f["today_device_rule_code"] and f["login_city_cnt_notpad"] >= 2 and f["login_city_cnt_notpad"] < 3 and f["last_login_time"] != "" and f["last_login_time"] >= begin_time ) :
    #     ret.append(["mn001401","当天同设备绑定手机号大于等于6且同一账号在大于等于2个不同城市有登录（排除门店pad）",get_feature_dtl(f,["today_device_rule_code","login_city_cnt_notpad"])])
    elif ("bl000703" in f["today_device_rule_code"] and f["login_city_cnt_notpad"] >= 2 and f["login_city_cnt_notpad"] < 3 and f["last_login_time"] != "" and f["last_login_time"] >= begin_time ) :
        ret.append(["ht100116","当天同设备绑定手机号大于等于6且同一账号在大于等于2个不同城市有登录（排除门店pad）",get_feature_dtl(f,["today_device_rule_code","login_city_cnt_notpad"])])                                    
    
    #适用离线
    if "bl000503" in f["today_device_rule_code"] or "bl000603" in f["today_device_rule_code"] or "bl000703" in f["today_device_rule_code"] :
        if f["pos_citycnt_30day"] > 10 :
            ret.append(["fr002001","近30天消费城市数大于10且设备登录会员数大于5",get_feature_dtl(f,["today_device_rule_code","pos_citycnt_30day"])])
        elif f["pos_citycnt_30day"] > 5 and f["pos_citycnt_30day"] <= 9 :
            ret.append(["fr001901","近30天消费城市数大于5且设备登录会员数大于5",get_feature_dtl(f,["today_device_rule_code","pos_citycnt_30day"])])

    #实时之后就没用这条策略了
    if "bl000503" in f["today_device_rule_code"] or "bl000603" in f["today_device_rule_code"] or "bl000703" in f["today_device_rule_code"] :
        if f["login_cnt"] > 20 :
            ret.append(["fr002201","当天登录次数大于20且设备登录会员数大于5",get_feature_dtl(f,["today_device_rule_code","login_cnt"])])
        elif f["login_cnt"] > 10 and f["login_cnt"] <= 20 :
            ret.append(["fr002101","当天登录次数大于10且设备登录会员数大于5",get_feature_dtl(f,["today_device_rule_code","login_cnt"])])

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
        elif list_features[i][1] == "json":
            obj_features[list_features[i][0]]={} if v[i]=="" else json.loads(v[i])
    return obj_features

list_level = ["红海","银海","金海","黑海"]


# FEATURE_CNT = 37

FEATURE_CNT = 40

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
                print('\t'.join([v[0], v[1] , r[0] , r[1], r[2]]))
    except:
        pass
