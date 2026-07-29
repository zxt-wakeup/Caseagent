#!/usr/bin/env python
#-*-coding:utf-8-*-
import sys,json
list_feature = []
dic_feature = {}
conf_file = sys.argv[1]
f_in = open(conf_file)
idx = 0
for line in f_in:
    v = line[:-1].split("\t")
    if len(v)==3:
        list_feature.append(v[0])
        dic_feature[v[0]] = [v[1],v[2],idx]
        idx += 1


def get_rule_feature_text(o):
    l = []
    for i in o:
        if i in dic_feature:
            l.append(dic_feature[i][1]+":"+str(o[i]))
    return ";".join(l)
    
list_level = ["红海","银海","金海","黑海"]
for line in sys.stdin:
    v = line[:-1].split("\t")
    ds = v[0]
    key = v[1]
    feature = v[2]
    features = feature.split("|")
    mobile = ""
    level = ""
    discount_name = ""
    if len(features) > 1:
        mobile = features[dic_feature["mbr_mobile"][2]]
        level = features[dic_feature["mbr_level_code"][2]]
        level = list_level[int(level)-1] if int(level)>0 else "未知"
    if len(features) > 10:
        discount_name = features[dic_feature["mbr_discount_name"][2]] if "mbr_discount_name" in dic_feature else ""
    arrival_store_count = v[8]
    total_consumption = v[9]
    cur_score = v[10]
    
    rule_feature = v[5] #replace("\"\"","\"")[1:-1]
    rule_feature_text = v[5]
    if rule_feature[0] == "{":
        obj_rule_feature = json.loads(rule_feature)
        rule_feature_text = get_rule_feature_text(obj_rule_feature)
    ret_feature = "|".join([str(i) for i in [rule_feature_text,mobile,level,discount_name,arrival_store_count,total_consumption,cur_score]])
    ret = '\t'.join([str(i) for i in [ds, key, ret_feature, v[3], v[4], v[6], v[7]]])
    print(ret)