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
    if f["mall_order_mbr_cnt"] > 10 :
        ret.append(["bn000104","同收货手机商城收货账号大于10",get_feature_dtl(f,["mall_order_mbr_cnt"])])

    elif f["mall_order_mbr_cnt"] >5 and f["mall_score_order_cnt"] >= 0.9*f["mall_order_cnt"]:
        ret.append(["bn000204","同收货手机商城收货账号大于5,捞币兑换比例大于0.9",get_feature_dtl(f,["mall_order_mbr_cnt","mall_score_order_cnt","mall_order_cnt"])])


    return ret

list_features = []
dic_feature = {}
f_in = open("mall_feature_di.conf")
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

FEATURE_CNT = 8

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
