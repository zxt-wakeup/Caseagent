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
    # #测试弹窗保护功能
    # if 'ht000301' in f["code7"] :
    #     ret.append(["mn100000","30天内补录次数大于10次或补录金额大于1万",get_feature_dtl(f,["code7"])])

    if f["score_cnt_30day"] > 3 and f["score_amt_30day"] > 800 * f["score_cnt_30day"]:
        ret.append(["mn000601","30天内补录次数大于3次且单均补录金额大于800",get_feature_dtl(f,["score_cnt_30day","score_amt_30day"])])
    
    if f["score_cnt_7day"] > 5:
        ret.append(["mn000501","7天内补录次数大于5次",get_feature_dtl(f,["score_cnt_7day"])])
    
    if f["login_cnt_7day"] > 100:
        ret.append(["mn000401","7天内登录次数大于100次",get_feature_dtl(f,["login_cnt_7day"])])
    
    # if f["pos_citycnt_1day"] >= 2 and f["min_pos_time_span_1day"] < 180 :
    #     ret.append(["mn000501","一天不同城市结账≥2,时间间隔小于3小时",get_feature_dtl(f,["pos_citycnt_1day","min_pos_time_span_1day"])])
    if f["pos_citycnt_1day"] >= 2 and f["min_pos_time_span_1day"] < 180 :
        ret.append(["ht100108","一天不同城市结账≥2,时间间隔小于3小时",get_feature_dtl(f,["pos_citycnt_1day","min_pos_time_span_1day"])])    
    
    # if f["pos_daycnt_7day"] > 5 and f["pos_storecnt_7day"] > 5:
    #     ret.append(["db000101","7天内消费次数大于5次,消费门店数大于5个",get_feature_dtl(f,["pos_daycnt_7day","pos_storecnt_7day"])])
    if f["pos_daycnt_7day"] > 5 and f["pos_storecnt_7day"] > 5 and f["pos_cnt_1day"]>0 and 'ht100102' not in f["code7"]:
        ret.append(["ht100102","7天内消费次数大于5次,消费门店数大于5个",get_feature_dtl(f,["pos_daycnt_7day","pos_storecnt_7day","code7"])])

    # if f["pos_cnt_30day"] > 100 and f["pos_storecnt_30day"] > 5:
    #     ret.append(["db000201","30天内消费次数大于100次,消费门店数大于5个",get_feature_dtl(f,["pos_cnt_30day","pos_storecnt_30day"])])
    if f["pos_cnt_30day"] > 15 and f["pos_storecnt_30day"] > 10 and f["pos_cnt_1day"]>0 and 'ht100103' not in f["code30"]:
        ret.append(["ht100103","30天内消费次数大于15次,消费门店数大于10个",get_feature_dtl(f,["pos_cnt_30day","pos_storecnt_30day","code30"])])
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
        ret.append(["ht100137","近7天消费次数≥12次且消费门店数>=6个",get_feature_dtl(f,["pos_cnt_7day","pos_storecnt_7day"])])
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
        ret.append(["fr100105","有监督模型识别黑产且近七天消费城市数大于４",get_feature_dtl(f,["pos_citycnt_7day","model_code"])])
    #异常号段+近七天城市数≥2+黑金海+模型
    if f["pos_citycnt_7day"] >= 2 and f["model_code"] == 'sm000001' and f["mbr_mobile_virtual"] == '异常号段' and f['mbr_level_code'] in ('4','3'):
        ret.append(["fr100106","有监督模型识别黑产且近七天消费城市数大于等于2+异常号段+黑金等级会员",get_feature_dtl(f,["pos_citycnt_7day","model_code","mbr_mobile_virtual","mbr_level_code"])])
    #异常号段+近七天城市数≥2+银海+模型
    if f["pos_citycnt_7day"] >= 2 and f["model_code"] == 'sm000001' and f["mbr_mobile_virtual"] == '异常号段' and f['mbr_level_code'] in ('2'):
        ret.append(["fr100110","有监督模型识别黑产且近七天消费城市数大于等于2+异常号段+银海等级会员",get_feature_dtl(f,["pos_citycnt_7day","model_code","mbr_mobile_virtual","mbr_level_code"])])
    #整体无实物发货订单＋无实物发货订单大于1＋近七天消费城市数大于等于5
    if f["is_sentorder"] == 1 and f["no_sent_entity_order"] > 1 and f["pos_citycnt_7day"] == 5:
        ret.append(["fr100107","整体无实物发货订单＋无实物发货订单大于1＋近七天消费城市数大于等于5",get_feature_dtl(f,["is_sentorder","no_sent_entity_order","pos_citycnt_7day"])])
    #实物订单退款关闭的数量大于2＋退款占比大于60%＋近七天消费城市数大于等于4
    if f["pos_citycnt_7day"] >= 4 and f["order_entity_saleafter_counts"] > 2 and f["entityorder_saleafter_present"] > 0.6:
        ret.append(["fr100108","实物订单退款关闭的数量大于2＋退款占比大于60%＋近七天消费城市数大于等于4",get_feature_dtl(f,["pos_citycnt_7day","order_entity_saleafter_counts","entityorder_saleafter_present"])])
    #收货地址是3个以上＋订单3个以上＋退货3个以上+近七天消费城市数大于等于3
    if f["pos_citycnt_7day"] >= 3 and f["mall_orders_90"] > 3 and f["after_sale_orders"] > 3 and f['vail_address_cout'] > 3:
        ret.append(["fr100109","收货地址是3个以上＋订单3个以上＋退货3个以上+近七天消费城市数大于等于3",get_feature_dtl(f,["pos_citycnt_7day","mall_orders_90","after_sale_orders","vail_address_cout"])])
    #异常号段+近七天城市数≥2+红海+模型+近七天消费次数大于等于3
    if f["pos_citycnt_7day"] >= 2 and f["pos_cnt_7day"] >= 3 and f["model_code"] == 'sm000001' and f["mbr_mobile_virtual"] == '异常号段' and f['mbr_level_code'] in ('1'):
        ret.append(["fr100111","有监督模型识别黑产且近七天消费城市数大于等于2+异常号段+红海等级会员+近七天消费次数大于等于3",get_feature_dtl(f,["pos_citycnt_7day","pos_cnt_7day","model_code","mbr_mobile_virtual","mbr_level_code"])])
    if f["pos_citycnt_30day"] >= 11:
        ret.append(["fr100112","近30天消费城市数量大于等于11",get_feature_dtl(f,["pos_citycnt_30day"])])
    #下探到10有露出，先上弹窗策略。
    if f["pos_citycnt_30day"] == 10 and 'ht100118' not in f["code30"]:
        ret.append(["ht100118","近30天消费城市数量等于10",get_feature_dtl(f,["pos_citycnt_30day","code30"])])
     # 收货地址虚假＋近三月有商城订单＋模型+城市数大于等于2    灰测没通过改成弹窗
    # if f["pos_citycnt_7day"] >= 2 and f["is_valid_address"] == 1 and f["mall_orders_90"] >= 1 and f["model_code"] == 'sm000001':
    #     ret.append(["fr100113","收货地址虚假且近三月有商城订单且近七天消费城市数大于等于2加模型",get_feature_dtl(f,["pos_citycnt_7day","model_code","is_valid_address","mall_orders_90"])])  
    # 收货地址虚假＋近三月有商城订单＋模型+城市数大于等于2, 这个模型每天跑 不用加限制
    if f["pos_citycnt_7day"] >= 2 and f["is_valid_address"] == 1 and f["mall_orders_90"] >= 1 and f["model_code"] == 'sm000001' and 'ht100101' not in f["code30"] :
        ret.append(["ht100101","收货地址虚假且近三月有商城订单且近七天消费城市数大于等于2加模型",get_feature_dtl(f,["pos_citycnt_7day","model_code","is_valid_address","mall_orders_90","code30"])])  
    # 昨天有弹窗+历史累计弹窗次数超10次
    if f["ht_count"] >= 101 and f["today_ht_count"] >= 1:
        ret.append(["fr100116","昨天有弹窗+历史累计弹窗次数超100次",get_feature_dtl(f,["ht_count"])])  
    elif f["ht_count"] >= 51 and f["today_ht_count"] >= 1:
        ret.append(["fr100115","昨天有弹窗+历史累计弹窗次数超50次",get_feature_dtl(f,["ht_count"])])    
    elif f["ht_count"] >= 31 and f["today_ht_count"] >= 1:
         ret.append(["fr100114","昨天有弹窗+历史累计弹窗次数超30次",get_feature_dtl(f,["ht_count"])])  
    elif f["ht_count"] >= 11 and f["today_ht_count"] >= 1:
        ret.append(["fr100113","昨天有弹窗+历史累计弹窗次数超10次",get_feature_dtl(f,["ht_count"])])    
      #   黑海排号场景5次+近七天城市2 加黑历史和近期无改手机号 
    if f["pos_citycnt_7day"] >= 5 and f["blacksea_counts_30day"] >= 8 and f["is_blackhistory"] >= 1 and f["is_black_device"] >= 1  and f["is_changemobile"] == 0:
        ret.append(["ht100117","黑海排号场景5次+近七天城市2加黑历史黑设备和近期无改手机号",get_feature_dtl(f,["pos_citycnt_7day","blacksea_counts_30day","is_blackhistory","is_changemobile","is_black_device"])]) 
     #   排号相关策略 
    if f["pos_citycnt_7day"] >= 1 and f["count_1days"] >= 5 and f["is_blackhistory"] >= 1 and f["is_changemobile"] == 0:
        ret.append(["ht100121","单日排号5次+近七天城市1加黑历史",get_feature_dtl(f,["pos_citycnt_7day","count_1days","is_blackhistory"])]) 
    if f["pos_citycnt_7day"] >= 1 and f["count_7days"] >= 3 and f["is_blackhistory"] >= 1 and f["is_changemobile"] == 0:
        ret.append(["ht100120","近七天3次+近七天城市1加黑历史",get_feature_dtl(f,["pos_citycnt_7day","count_7days","is_blackhistory"])]) 
    if f["pos_storecnt_7day"] >= 2 and f["countday_7days"] >= 3 and f["is_blackhistory"] >= 1 and f["is_changemobile"] == 0:
        ret.append(["fr100119","近七天3天+近七天消费门店2加黑历史",get_feature_dtl(f,["pos_citycnt_7day","countday_7days","is_blackhistory"])]) 
    if f["pos_citycnt_7day"] >= 1 and f["countcity_7days"] >= 3 and f["is_blackhistory"] >= 1 and f["is_changemobile"] == 0:
        ret.append(["ht100151","近七天3城市+近七天城市1加黑历史",get_feature_dtl(f,["pos_citycnt_7day","countcity_7days","is_blackhistory"])]) 
     #   同城策略近七天消费7次且消费门店数4个，叠加黑设备模型以及手机号未改动
    if f["pos_cnt_7day"] >= 7 and f["pos_storecnt_7day"] >= 4 and f["is_blackhistory"] >= 1 and f["is_black_device"] >= 1  and f["is_changemobile"] == 0:
        ret.append(["ht100122","近七天消费7次且消费门店数4个加黑历史黑设备和近期无改手机号",get_feature_dtl(f,["pos_cnt_7day","pos_storecnt_7day","is_blackhistory","is_changemobile","is_black_device"])]) 
    #   近30天 消费城市数9-10个叠加模型，叠加黑设备
    if f["pos_citycnt_30day"] in (9,10)  and f["model_code"] == 'sm000001' and f["is_black_device"] >= 1  :
        ret.append(["fr100123","近30天消费城市数9-10个叠加模型叠加黑设备",get_feature_dtl(f,["pos_citycnt_30day","model_code","is_black_device"])])         
    #   近30天 消费城市数9-10个叠加模型
    if f["pos_citycnt_30day"] in (9,10)  and f["model_code"] == 'sm000001' and f["is_black_device"] == 0 and 'ht100119' not in f["code30"] :
        ret.append(["ht100119","近30天消费城市数9-10个叠加模型",get_feature_dtl(f,["pos_citycnt_30day","model_code","is_black_device","code30"])])      
    #   近30天 消费门店数13个叠加模型，叠加黑设备
    if f["pos_storecnt_30day"] >=13  and f["model_code"] == 'sm000001' and f["is_black_device"] >= 1  :
        ret.append(["fr100124","近30天消费门店数13个叠加模型叠加黑设备",get_feature_dtl(f,["pos_storecnt_30day","model_code","is_black_device"])])  
  #   异常号段+黑设备+近7天消费城市2
    if f["pos_storecnt_7day"] >=2  and f["mbr_mobile_virtual"] == '异常号段' and f["is_black_device"] >= 1  :
        ret.append(["fr100125","异常号段+黑设备+近7天消费门店2",get_feature_dtl(f,["pos_storecnt_7day","mbr_mobile_virtual","is_black_device"])])
    #   异常号段+模型且非黑设备+近7天消费门店2    
    if f["pos_storecnt_7day"] >=2  and f["mbr_mobile_virtual"] == '异常号段' and f["is_black_device"] == 0 and f["model_code"] == 'sm000001' :
        ret.append(["fr100126","异常号段+模型且非黑设备+近7天消费门店2",get_feature_dtl(f,["pos_storecnt_7day","mbr_mobile_virtual","is_black_device","model_code"])])   

    if f["pos_storecnt_7day"] >=4  and f["mbr_mobile_virtual"] <> '异常号段' and f["is_black_device"] == 1 and f["model_code"] == 'sm000001' :
        ret.append(["fr100127","非异常号段+模型且黑设备+近7天消费门店4",get_feature_dtl(f,["pos_storecnt_7day","mbr_mobile_virtual","is_black_device","model_code"])]) 
  #异常号段＋黑设备＋近３０天消费门店4个
    if f["pos_storecnt_30day"] >=4  and f["mbr_mobile_virtual"] == '异常号段' and f["is_black_device"] == 1  :
        ret.append(["fr100128","异常号段＋黑设备＋近３０天消费门店4个",get_feature_dtl(f,["pos_storecnt_30day","mbr_mobile_virtual","is_black_device"])])         
  #近七天嗨卡团伙超20人且近30天消费3单
    if f["pos_cnt_30day"] >=3  and f["is_black_hika"] == '1'  :
        ret.append(["fr100129","近七天嗨卡团伙超20人且近30天消费3单",get_feature_dtl(f,["pos_cnt_30day","is_black_hika"])])  
#  #商城收货手机号虚假且近七天消费门店3个
#     if f["pos_storecnt_7day"] >=3  and f["is_valid_mobile"] == '1'  :
#         ret.append(["ht100130","商城收货手机号虚假且近七天消费门店3个",get_feature_dtl(f,["pos_storecnt_7day","is_valid_mobile"])])         
    #商城近60天订单收货手机号虚假且近七天消费门店3个  (更新上一条)
    if f["pos_storecnt_7day"] >=3  and f["not_valid_phone_number"] == '1'  :
        ret.append(["ht100130","商城近60天订单收货手机号虚假且近七天消费门店3个",get_feature_dtl(f,["pos_storecnt_7day","not_valid_phone_number"])])    
    #商城收货地址虚假且手机号非虚假且近七天消费门店3个
    if f["is_valid_address"] == 1  and f["is_valid_mobile"] == '0' and f["pos_storecnt_7day"] >=3   :
        ret.append(["ht100131","商城收货地址虚假且手机号非虚假且近七天消费门店3个",get_feature_dtl(f,["is_valid_address", "is_valid_mobile", "pos_storecnt_7day"])])
    #同一会员的商城收货地址超3个且黑设备和模型命中且近30天消费3次
    if f["vail_address_cout"] >=4 and f["is_black_device"] == 1 and f["model_code"] == 'sm000001' and f["pos_cnt_30day"] >=3:
        ret.append(["fr100133","同一会员的商城收货地址超3个且黑设备和模型命中且近30天消费3次",get_feature_dtl(f,["vail_address_cout","is_black_device","model_code","pos_cnt_30day"])]) 
    
    #同一商城收货地址超3个会员且黑设备和模型命中且近30天消费3次
    # if f["address_cout"] >=4 and f["is_black_device"] == 1 and f["model_code"] == 'sm000001' and f["pos_cnt_30day"] >=3:
    #     ret.append(["fr100134","同一商城收货地址超3个会员且黑设备和模型命中且近30天消费3次",get_feature_dtl(f,["address_cout","is_black_device","model_code","pos_cnt_30day"])]) 
    return ret

# list_features = [ [mbr_level_code,str],]
# dic_feature = {mbr_level_code: 会员等级}
list_features = []
dic_feature = {}
f_in = open("feature_di.conf")
# f_in = open("feature_di_copy.conf")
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
# FEATURE_CNT = 49
# FEATURE_CNT = 50
# FEATURE_CNT = 51
# FEATURE_CNT = 52
FEATURE_CNT = 53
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
