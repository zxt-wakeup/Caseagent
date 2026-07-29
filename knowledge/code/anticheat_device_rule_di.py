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
    if f["pos_city_cnt"] >=10 :
        ret.append(["bn000103","同设备消费城市数大于9",get_feature_dtl(f,["pos_city_cnt"])])

    elif f["pos_city_cnt"] >=5 and f["coupon_pos_cnt"] >= 0.5*f["pos_cnt"]:
        ret.append(["bn000203","同设备消费城市数大于4,用券账单比例大于0.5",get_feature_dtl(f,["pos_city_cnt","coupon_pos_cnt"])])

    
    if f["login_city_cnt"] >=20 :
        ret.append(["mn000103","同设备登录城市数大于19",get_feature_dtl(f,["login_city_cnt"])])


    return ret

list_features = []
dic_feature = {}
f_in = open("device_feature_di.conf")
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

FEATURE_CNT = 13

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
