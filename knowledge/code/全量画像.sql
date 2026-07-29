--odps sql 
--********************************************************************--
--创建时间:2025-03-25 13:47:45
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;
SELECT
mbr_id,mbr_level_name,reg_time
,ENCRYPT_DECRYPT(mbr_mobile,'decrypt') AS mbr_mobile  
,mbr_status_name,mbr_discnt_name,
ROW_NUMBER() OVER(PARTITION BY mbr_mobile ORDER BY reg_time desc) AS reg_rn 
FROM cmdm.dim_mbr_basic  a 
WHERE ds='${bizdate}' and mbr_id='69AE88584693BEA8000163E35F0A5000'




SELECT
mbr_id,mbr_level_name,reg_time
,ENCRYPT_DECRYPT(mbr_mobile,'decrypt') AS mbr_mobile  
,mbr_status_name,mbr_discnt_name,ds
FROM cmdm.dim_mbr_basic  a 
WHERE ds='${bizdate}' 
and (mbr_id in ('n-115248750827328','n-123669263784640')
or ENCRYPT_DECRYPT(mbr_mobile,'decrypt')='13186828523')

SELECT COUNT(DISTINCT mbr_id)
from alg_prd.dwd_anticheat_feature_label_di
WHERE ds=MAX_PT('alg_prd.dwd_anticheat_feature_label_di')

SELECT COUNT(DISTINCT key)
FROM  alg_prd.dwd_anticheat_feature_di
WHERE ds='20250324' and type='mbr'

SELECT  b.mbr_id
        ,手机号
        ,异常手机号
        ,注册时间
        ,会员昵称
        ,折扣
        ,是否改名
        ,黑海养成周期
        ,近30天消费
        ,当天模型标签
        ,弹窗次数
        ,冻结次数
        ,是否黑历史
        ,是否换手机
        ,是否冻结中
        ,是否黑手机
        ,是否黑设备
        ,近30天是否模型标签
        ,MAX(IF(rn = 1,mbr_level,-1)) AS mbr_level
        ,MAX(IF(rn = 1,mbr_mobile,-1)) AS mbr_mobile
        ,CAST(SUM(pos_cnt) AS INT) AS pos_cnt
        ,NVL(ARRAY_MIN(ARRAY_REMOVE(SPLIT(GROUP_CONCAT(time_span),','),99999)),-1) AS min_time_span
        ,SUM(coupon_money) AS coupon_money
        ,SUM(bill_money) AS bill_money
        ,CAST(SUM(login_cnt) AS INT) AS login_cnt
        ,CAST(SUM(score_cnt) AS INT) AS score_cnt
        ,CAST(SUM(score_amt) AS INT) AS score_amt
        ,MAX(IF(rn = 1,mobile_mbr_cnt,-1)) AS mobile_mbr_cnt
        ,MAX(IF(rn = 1,mobile_cnt,-1)) AS mobile_cnt
        ,SIZE(ARRAY_REMOVE(ARRAY_DISTINCT(SPLIT(GROUP_CONCAT(consume_store),',')),"")) AS consume_store_cnt
        ,SIZE(ARRAY_REMOVE(ARRAY_DISTINCT(SPLIT(GROUP_CONCAT(consume_city),',')),"")) AS consume_city_cnt
        ,SIZE(ARRAY_REMOVE(ARRAY_DISTINCT(SPLIT(GROUP_CONCAT(login_city),',')),"")) AS login_city_cnt
        ,SUM(black_device_day_cnt) AS black_device_day_cnt
        ,CONCAT_WS(",",black_device_tag) AS black_device_tag
        ,MAX(IF(rn = 1,reg_time,"")) AS reg_time
        ,MAX(IF(rn = 1,belong_city_name,"")) AS belong_city_name
        ,MAX(IF(rn = 1,login_type,"")) AS login_type
FROM  
(
    SELECT  COUNT(DISTINCT mbr_id)
            -- *
            -- ,SPLIT(feature,"|")[1] 手机号
            -- ,SPLIT(feature,"|")[2] 异常手机号
            -- ,SPLIT(feature,"|")[3] 注册时间
            -- ,SPLIT(feature,"|")[4] 会员昵称
            -- ,SPLIT(feature,"|")[5] 折扣
            -- ,SPLIT(feature,"|")[6] 是否改名
            -- ,SPLIT(feature,"|")[7] 黑海养成周期
            -- ,SPLIT(feature,"|")[8] 近30天消费
            -- ,SPLIT(feature,"|")[9] 当天模型标签
            -- ,SPLIT(feature,"|")[10] 弹窗次数
            -- ,SPLIT(feature,"|")[11] 冻结次数
            -- ,SPLIT(feature,"|")[12] 是否黑历史
            -- ,SPLIT(feature,"|")[13] 是否换手机
            -- ,SPLIT(feature,"|")[14] 是否冻结中
            -- ,SPLIT(feature,"|")[15] 是否黑手机
            -- ,SPLIT(feature,"|")[16] 是否黑设备
            -- ,SPLIT(feature,"|")[17] 近30天是否模型标签
    FROM    alg_prd.dwd_anticheat_feature_label_di
    WHERE ds = MAX_PT('alg_prd.dwd_anticheat_feature_label_di')
LEFT JOIN   
(
            SELECT  mbr_id
                    ,NVL(feature[1],"") AS mbr_level
                    ,feature[2] AS mbr_mobile
                    ,NVL(feature[4],0) AS pos_cnt
                    ,NVL(feature[5],0.0) AS bill_money
                    ,NVL(feature[6],0.0) AS coupon_money
                    ,NVL(feature[7],"") AS consume_store
                    ,NVL(feature[8],"") AS consume_city
                    ,NVL(feature[10],"") AS time_span
                    ,NVL(feature[11],0) AS login_cnt
                    ,NVL(feature[13],0) AS login_city
                    ,NVL(feature[14],0) AS score_cnt
                    ,NVL(feature[15],0) AS score_amt
                    ,NVL(feature[18],1) AS mobile_mbr_cnt
                    ,NVL(feature[19],0) AS mobile_cnt
                    ,IF(SIZE(feature) > 37
                    AND     feature[38] > 0,1,0) AS black_device_day_cnt
                    ,IF(SIZE(feature) > 37,feature[39],"") AS black_device_tag
                    ,IF(SIZE(feature) > 40,feature[40],"") AS reg_time
                    ,IF(SIZE(feature) > 40,feature[41],"") AS belong_city_name
                    ,IF(SIZE(feature) > 40,feature[42],"") AS login_type
                    ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY adb_time DESC ) AS rn
            FROM    (
                        SELECT  key AS mbr_id
                                ,SPLIT(feature,'|') AS feature
                                ,adb_time
                        FROM    alg_prd.ads_anticheat_result_di
                        WHERE   ds>= and adb_time <= "${data_time}"
                        AND     data_time > DATE_SUB(STR_TO_DATE("${data_time}","%Y%m%d"),INTERVAL ${day_cnt} DAY)
                    ) a
        ) b



ON      b.mbr_id = c.mbr_id
GROUP BY b.mbr_id
         ,手机号
         ,异常手机号
         ,注册时间
         ,会员昵称
         ,折扣
         ,是否改名
         ,黑海养成周期
         ,近30天消费
         ,当天模型标签
         ,弹窗次数
         ,冻结次数
         ,是否黑历史
         ,是否换手机
         ,是否冻结中
         ,是否黑手机
         ,是否黑设备
         ,近30天是否模型标签




SELECT
   count(DISTINCT mbr_id)                      
FROM cmdm.dim_mbr_basic  a 
WHERE ds = ${bizdate}  and  mbr_status_code =0              
