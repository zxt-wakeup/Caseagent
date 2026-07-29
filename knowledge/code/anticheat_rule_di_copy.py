#!/usr/bin/env python
#-*-coding:utf-8-*-
import sys,json

def is_abnorm_mobile(s):
    if s[:3] in ["162","165","167","171","147"] or s[:4] in ["1700","1701","1702","1703","1705","1706","1707","1708","1709"]:
        return True
    return False

def get_feature_dtl(data,f):
    dic = {}
    for i in f:
        if i in dic_feature:
            dic[i] = data[i]
    rslt = json.dumps(dic)
    return rslt

def rule(f):
    ret = [] 
    if f["in_whitelist"] == 1:
        return ret
    
    if f["score_cnt_30day"] > 10 and f["score_amt_30day"] > 10000:
        ret.append(["mn000301","30天内补录次数大于10次或补录金额大于1万",get_feature_dtl(f,["score_cnt_30day","score_amt_30day"])])

    if f["score_cnt_30day"] > 3 and f["score_amt_30day"] > 800 * f["score_cnt_30day"]:
        ret.append(["mn000601","30天内补录次数大于3次且单均补录金额大于800",get_feature_dtl(f,["score_cnt_30day","score_amt_30day"])])
    
    if f["score_cnt_7day"] > 5:
        ret.append(["mn000501","7天内补录次数大于5次",get_feature_dtl(f,["score_cnt_7day"])])
    
    if f["login_cnt_7day"] > 100:
        ret.append(["mn000401","7天内登录次数大于100次",get_feature_dtl(f,["login_cnt_7day"])])
    
    if f["pos_citycnt_1day"] >= 2 and f["min_pos_time_span_1day"] < 180 :
        ret.append(["mn000501","一天不同城市结账≥2,时间间隔小于3小时",get_feature_dtl(f,["pos_citycnt_1day","min_pos_time_span_1day"])])
    
    if f["pos_daycnt_7day"] > 5 and f["pos_storecnt_7day"] > 5:
        ret.append(["db000101","7天内消费次数大于5次,消费门店数大于5个",get_feature_dtl(f,["pos_daycnt_7day","pos_storecnt_7day"])])

    if f["pos_cnt_30day"] > 100 and f["pos_storecnt_30day"] > 5:
        ret.append(["db000201","30天内消费次数大于100次,消费门店数大于5个",get_feature_dtl(f,["pos_cnt_30day","pos_storecnt_30day"])])
    #收紧策略 叠加消费城市数
    if f["mobile_reg_cnt"] > 9 and f["pos_citycnt_7day"]> 3:
        ret.append(["fr001301","手机号历史注册的累积次数大于9次且近7天消费城市数量大于3",get_feature_dtl(f,["mobile_reg_cnt","pos_citycnt_7day"])])
    if f["mobile_reg_cnt"] > 5 and ("fr000701" not in f["history_rule_rslt"]) and ("fr000401" not in f["history_rule_rslt"]):
        # ret.append(["fr000701","手机号历史注册的累积次数大于5次",get_feature_dtl(f,["mobile_reg_cnt"])])
        ret.append(["mn001701","手机号历史注册的累积次数大于5次",get_feature_dtl(f,["mobile_reg_cnt"])])
    elif f["mobile_reg_cnt"] > 3:
        ret.append(["mn001301","手机号历史注册的累积次数大于3次",get_feature_dtl(f,["mobile_reg_cnt"])])

    if f["pos_citycnt_7day"] >= 6:
        ret.append(["fr002501","近7天消费城市数量大于等于6",get_feature_dtl(f,["pos_citycnt_7day"])])
    elif f["pos_citycnt_30day"] >= 15:
        ret.append(["fr002401","近30天消费城市数量大于等于15",get_feature_dtl(f,["pos_citycnt_30day"])])

   
    if f["mobile_banned_cnt"] > 4:
        ret.append(["mn000701","手机号历史封禁次数>4次",get_feature_dtl(f,["mobile_banned_cnt"])])

    if f["mobile_cnt"] > 10:
        ret.append(["mn000801","会员更改手机号次数>9次",get_feature_dtl(f,["mobile_cnt"])])
    elif f["mobile_cnt"] > 6:
        ret.append(["mn001001","会员更改手机号次数>5次",get_feature_dtl(f,["mobile_cnt"])])
    #近7天消费次数≥12次且消费门店数≥6个  增加特征   24年4月16号迭代改成大于6个门店，4-23号 改回原策略上线
    if f["pos_cnt_7day"] >= 12 and f["pos_storecnt_7day"] >= 6:
        ret.append(["fr100101","近7天消费次数≥12次且消费门店数>=6个",get_feature_dtl(f,["pos_cnt_7day","pos_storecnt_7day"])])
    #近7天消费城市数等于5且会员手机号是异常号段
    if f["pos_citycnt_7day"] == 5 and f["mbr_mobile_virtual"] == '异常号段':
        ret.append(["fr100102","近7天消费城市数等于5且会员手机号是异常号段",get_feature_dtl(f,["pos_citycnt_7day","mbr_mobile"])])
    #商城锁单出借次数大于2＋近七天消费城市数大于等于2
    if f["pos_citycnt_7day"] > 2 and f["order_lend_cnt"] > 2:
        ret.append(["fr100103","商城锁单出借次数大于2且近七天消费城市数大于2",get_feature_dtl(f,["pos_citycnt_7day","order_lend_cnt"])])
     # 收货地址虚假＋近三月有商城订单＋近七天消费城市数大于等于４
    if f["pos_citycnt_7day"] >= 4 and f["is_valid_address"] == 1 and f["mall_orders_90"] >= 1:
        ret.append(["fr100104","收货地址虚假且近三月有商城订单且近七天消费城市数大于等于４",get_feature_dtl(f,["pos_citycnt_7day","is_valid_address","mall_orders_90"])])    
     #模型叠加消费城市5
    if f["pos_citycnt_7day"] >= 5 and f["model_code"] == 'sm000001':
        ret.append(["fr100105","有监督模型识别黑产且近七天消费城市数大于等于４",get_feature_dtl(f,["pos_citycnt_7day","model_code"])])
    #异常号段+近七天城市数≥2+黑金海+模型
    if f["pos_citycnt_7day"] >= 2 and f["model_code"] == 'sm000001' and f["mbr_mobile_virtual"] == '异常号段' and f['mbr_level_code'] in ('4','3'):
        ret.append(["fr100106","有监督模型识别黑产且近七天消费城市数大于等于2+异常号段+黑金等级会员",get_feature_dtl(f,["pos_citycnt_7day","model_code","mbr_mobile_virtual","mbr_level_code"])])
    #整体无实物发货订单＋无实物发货订单大于1＋近七天消费城市数大于等于5
    if f["is_sentorder"] == 1 and f["no_sent_entity_order"] > 1 and f["pos_citycnt_7day"] == 5:
        ret.append(["fr100107","整体无实物发货订单＋无实物发货订单大于1＋近七天消费城市数大于等于5",get_feature_dtl(f,["is_sentorder","no_sent_entity_order","pos_citycnt_7day"])])
    #实物订单退款关闭的数量大于2＋退款占比大于60%＋近七天消费城市数大于等于4
    if f["pos_citycnt_7day"] >= 4 and f["order_entity_saleafter_counts"] > 2 and f["entityorder_saleafter_present"] > 0.6:
        ret.append(["fr100108","实物订单退款关闭的数量大于2＋退款占比大于60%＋近七天消费城市数大于等于4",get_feature_dtl(f,["pos_citycnt_7day","order_entity_saleafter_counts","entityorder_saleafter_present"])])
    #收货地址是3个以上＋订单3个以上＋退货3个以上+近七天消费城市数大于等于3
    if f["pos_citycnt_7day"] >= 3 and f["mall_orders_90"] > 3 and f["after_sale_orders"] > 3 and f['vail_address_cout'] > 3:
        ret.append(["fr100109","收货地址是3个以上＋订单3个以上＋退货3个以上+近七天消费城市数大于等于3",get_feature_dtl(f,["pos_citycnt_7day","mall_orders_90","after_sale_orders","vail_address_cout"])])
    #异常号段+近七天城市数≥2+银海+模型
    if f["pos_citycnt_7day"] >= 2 and f["model_code"] == 'sm000001' and f["mbr_mobile_virtual"] == '异常号段' and f['mbr_level_code'] in ('2'):
        ret.append(["fr100110","有监督模型识别黑产且近七天消费城市数大于等于2+异常号段+银海等级会员",get_feature_dtl(f,["pos_citycnt_7day","model_code","mbr_mobile_virtual","mbr_level_code"])])
    return ret

# list_features = [ [mbr_level_code,str],]
# dic_feature = {mbr_level_code: 会员等级}
list_features = []
dic_feature = {}
# f_in = open("feature_di.conf")
f_in = open("feature_di_copy.conf")
for line in f_in:
    v = line[:-1].split("\t")
    list_features.append([v[0],v[1]])
    dic_feature[v[0]] = v[2]

#obj_features = {mbr_level_code：1，mbr_mobile：11221}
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

# 增加特征要修改这个值, 这个特征字段顺序要保持一致
# FEATURE_CNT = 30
# FEATURE_CNT = 31
FEATURE_CNT = 37
# FEATURE_CNT = 27
# FEATURE_CNT = 26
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
                # print('\t'.join([v[0], str_feature , r[0] , r[1]]))
    except:
        pass
