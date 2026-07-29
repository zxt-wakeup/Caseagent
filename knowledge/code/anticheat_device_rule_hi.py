#!/usr/bin/env python
#-*-coding:utf-8-*-
import sys,json


def get_feature_dtl(data,f):
    dic = {}
    for i in f:
        if i in dic_feature:
            dic[i] = data[i]
    rslt = json.dumps(dic)
    return rslt

def rule(f):
    ret = [] 
    if f["login_city_cnt"] >= 16 and f["mbr_cnt"] >= 16 :
        ret.append(["bl000103","同设备登录账号和城市数大于等于16",get_feature_dtl(f,["login_city_cnt","mbr_cnt"])])
    
    elif f["login_city_cnt"] >=11 and f["login_city_cnt"] <=15 and f["mbr_cnt"] >=11 and f["mbr_cnt"] <=15 :
        ret.append(["bl000203","同设备登录账号和城市数大于等于11",get_feature_dtl(f,["login_city_cnt","mbr_cnt"])])

    elif f["login_city_cnt"] >=6 and f["login_city_cnt"] <=10 and f["mbr_cnt"] >=6 and f["mbr_cnt"] <=10 :
        ret.append(["bl000303","同设备登录账号和城市数大于等于6",get_feature_dtl(f,["login_city_cnt","mbr_cnt"])])

    elif f["login_city_cnt"] >=3 and f["login_city_cnt"] <=5 and f["mbr_cnt"] >=3 and f["mbr_cnt"] <=5 :
        ret.append(["bl000403","同设备登录账号和城市数大于等于3",get_feature_dtl(f,["login_city_cnt","mbr_cnt"])])

    if f["mbr_cnt"] >=16:
        ret.append(["bl000503","同设备绑定手机号大于等于16个",get_feature_dtl(f,["mbr_cnt"])])

    elif f["mbr_cnt"] >=11 and f["mbr_cnt"] <=15 :
        ret.append(["bl000603","同设备绑定手机号大于等于11个",get_feature_dtl(f,["mbr_cnt"])])

    elif f["mbr_cnt"] >=6 and f["mbr_cnt"] <=10 :
        ret.append(["bl000703","同设备绑定手机号大于等于6个",get_feature_dtl(f,["mbr_cnt"])])

    return ret

list_features = []
dic_feature = {}
f_in = open("device_feature_hi.conf")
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

FEATURE_CNT = 3

for line in sys.stdin:
    v = line[:-1].split("\t")
    features = v[1:]
    
    try:     
        if len(features) < FEATURE_CNT:
            continue
        obj_features = parse_feature(features)
        
        ret = rule(obj_features)
        if len(ret) > 0:
            str_feature = '|'.join([str(i) for i in features])
            for r in ret:

                print('\t'.join([v[0], str_feature , r[0] , r[1], r[2]]))
    except:
        pass
