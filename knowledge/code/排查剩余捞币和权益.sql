--odps sql 
--********************************************************************--
--创建时间:2023-09-12 13:58:28
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

----第一层和BI报表上一致

SELECT  
tag
,COUNT( a.mbr_id) AS mbr_cnt
,SUM(coupou) AS 用券金额
,SUM(lb) AS 剩余捞币
,SUM(qy) AS 剩余权益
FROM    (
            SELECT  mbr_id
                    ,tag
                    ,tag_log
                    ,tag_type
                    ,ds
            FROM    alg_prd.ads_anticheat_tag_di --标签层
            WHERE   ds BETWEEN '20230814' AND '20230827'  AND tag_type = "anticheat_level"
        ) a
JOIN   (
                SELECT  key
                        ,feature
                        ,SPLIT(feature,"\\|")[5] AS coupou --coupon_money
                        ,SPLIT(feature,"\\|")[26] AS lb --current_score
                        ,SPLIT(feature,"\\|")[33] AS qy --current_coupon
                        ,code
                        ,rule_code
                        ,ds
                FROM    alg_prd.dwd_anticheat_feature_di
                WHERE   ds BETWEEN '20230814' AND '20230827'
                AND     type = 'mbr'
            ) b
ON      a.mbr_id = b.key
AND     a.ds = b.ds
GROUP BY tag




----第二层'20230814' AND '20230827'


SELECT  
tag
,COUNT( a.mbr_id) AS mbr_cnt
-- ,SUM(current_score) AS 剩余捞币
,SUM(current_coupon) AS 剩余权益
,SUM(quan_cnt) AS 剩余券数量
FROM    (
            SELECT  mbr_id
                    ,tag
                    ,tag_log
                    ,tag_type
                    ,ds
            FROM    alg_prd.ads_anticheat_tag_di --标签层
            WHERE   ds BETWEEN '20230814' AND '20230827'  AND tag_type = "anticheat_level"
        ) a
JOIN   (
                SELECT  key
                        ,feature
                        ,SPLIT(feature,"\\|")[5] AS coupou --coupon_money
                        ,SPLIT(feature,"\\|")[26] AS lb --current_score
                        ,SPLIT(feature,"\\|")[33] AS qy --current_coupon
                        ,code
                        ,rule_code
                        ,ds
                FROM    alg_prd.dwd_anticheat_feature_di
                WHERE   ds BETWEEN '20230814' AND '20230827'
                AND     type = 'mbr'
            ) b
ON      a.mbr_id = b.key
AND     a.ds = b.ds
LEFT JOIN   (

--   SELECT 
--     mbr_id
--     ,gain_score_total
--     ,pay_score_total
--     ,loss_score_total
--     ,current_score
--     ,gain_coupon_total
--     ,pay_coupon_total
--     ,loss_coupon_total
--     ,current_coupon
--     ,score_coupon_total
--     ,pay_score_coupon_total
--     ,current_score_coupon
--     ,ds
--   FROM
--     alg_prd.dwd_anticheat_mbr_score_coupon_df 
--   WHERE 
--     ds BETWEEN '20230814' AND '20230827' 

SELECT 
    a.mbr_id,a.ds
    ,SUM(a.discount_price) AS gain_coupon_total
    ,SUM(IF(a.is_hx='Y',a.discount_price,0)) AS pay_coupon_total
    ,SUM(IF(a.is_hx='N' and a.is_available='N',a.discount_price,0)) AS loss_coupon_total
    ,SUM(IF(a.is_hx='N' and a.is_available='Y',c.actual_discount_price,0)) AS current_coupon
    ,COUNT(IF(a.is_hx='N' and a.is_available='Y',c.actual_discount_price,NULL)) AS quan_cnt
    ,SUM(IF(b.id IS NOT NULL and (a.channel = '捞币商城'),a.discount_price,0)) AS score_coupon_total
    ,SUM(IF(b.id IS NOT NULL and (a.channel = '捞币商城') and a.is_hx='Y',a.discount_price,0)) AS pay_score_coupon_total
    ,SUM(IF(b.id IS NOT NULL and (a.channel = '捞币商城') and a.is_hx='N' and a.is_available='Y',c.actual_discount_price,0)) AS current_score_coupon
FROM
(
    SELECT mbr_id,discount_price,is_hx,is_available,channel,activity_id,ds FROM
        edw_prd.dwd_mbr_coupon_record_df
    WHERE 
    ds BETWEEN '20230814' AND '20230827' 
) a LEFT OUTER JOIN (
    SELECT
        id,name as activity_name,ds
    FROM
        udi.ods_marketing_activity_df
    WHERE 
    ds BETWEEN '20230814' AND '20230827' 
    AND channel = 6 and (name not like '%银行%' and name not like '%广发%')
) b ON a.activity_id = b.id
AND a.ds = b.ds
LEFT OUTER JOIN (
    select activity_id,ds,round(avg(discount_price),1) as actual_discount_price FROM edw_prd.dwd_mbr_coupon_record_df
    WHERE 
    ds BETWEEN '20230814' AND '20230827' 
    and is_hx='Y' and is_available='N' and discount_price is not null group by activity_id,ds
) c ON a.activity_id = c.activity_id AND a.ds = c.ds
GROUP BY a.mbr_id,a.ds


            ) c
ON      b.key = c.mbr_id
AND     b.ds = c.ds
GROUP BY tag


--'20230828' AND '20230910'


SELECT  
tag
,COUNT( a.mbr_id) AS mbr_cnt
-- ,SUM(current_score) AS 剩余捞币
,SUM(current_coupon) AS 剩余权益
,SUM(quan_cnt) AS 剩余券数量
FROM    (
            SELECT  mbr_id
                    ,tag
                    ,tag_log
                    ,tag_type
                    ,ds
            FROM    alg_prd.ads_anticheat_tag_di --标签层
            WHERE   ds BETWEEN '20230828' AND '20230910'  AND tag_type = "anticheat_level"
        ) a
JOIN   (
                SELECT  key
                        ,feature
                        ,SPLIT(feature,"\\|")[5] AS coupou --coupon_money
                        ,SPLIT(feature,"\\|")[26] AS lb --current_score
                        ,SPLIT(feature,"\\|")[33] AS qy --current_coupon
                        ,code
                        ,rule_code
                        ,ds
                FROM    alg_prd.dwd_anticheat_feature_di
                WHERE   ds BETWEEN '20230828' AND '20230910'
                AND     type = 'mbr'
            ) b
ON      a.mbr_id = b.key
AND     a.ds = b.ds
LEFT JOIN   (

--   SELECT 
--     mbr_id
--     ,gain_score_total
--     ,pay_score_total
--     ,loss_score_total
--     ,current_score
--     ,gain_coupon_total
--     ,pay_coupon_total
--     ,loss_coupon_total
--     ,current_coupon
--     ,score_coupon_total
--     ,pay_score_coupon_total
--     ,current_score_coupon
--     ,ds
--   FROM
--     alg_prd.dwd_anticheat_mbr_score_coupon_df 
--   WHERE 
--     ds BETWEEN '20230814' AND '20230827' 

SELECT 
    a.mbr_id,a.ds
    ,SUM(a.discount_price) AS gain_coupon_total
    ,SUM(IF(a.is_hx='Y',a.discount_price,0)) AS pay_coupon_total
    ,SUM(IF(a.is_hx='N' and a.is_available='N',a.discount_price,0)) AS loss_coupon_total
    ,SUM(IF(a.is_hx='N' and a.is_available='Y',c.actual_discount_price,0)) AS current_coupon
    ,COUNT(IF(a.is_hx='N' and a.is_available='Y',c.actual_discount_price,NULL)) AS quan_cnt
    ,SUM(IF(b.id IS NOT NULL and (a.channel = '捞币商城'),a.discount_price,0)) AS score_coupon_total
    ,SUM(IF(b.id IS NOT NULL and (a.channel = '捞币商城') and a.is_hx='Y',a.discount_price,0)) AS pay_score_coupon_total
    ,SUM(IF(b.id IS NOT NULL and (a.channel = '捞币商城') and a.is_hx='N' and a.is_available='Y',c.actual_discount_price,0)) AS current_score_coupon
FROM
(
    SELECT mbr_id,discount_price,is_hx,is_available,channel,activity_id,ds FROM
        edw_prd.dwd_mbr_coupon_record_df
    WHERE 
    ds BETWEEN '20230828' AND '20230910' 
) a LEFT OUTER JOIN (
    SELECT
        id,name as activity_name,ds
    FROM
        udi.ods_marketing_activity_df
    WHERE 
    ds BETWEEN '20230828' AND '20230910' 
    AND channel = 6 and (name not like '%银行%' and name not like '%广发%')
) b ON a.activity_id = b.id
AND a.ds = b.ds
LEFT OUTER JOIN (
    select activity_id,ds,round(avg(discount_price),1) as actual_discount_price FROM edw_prd.dwd_mbr_coupon_record_df
    WHERE 
    ds BETWEEN '20230828' AND '20230910' 
    and is_hx='Y' and is_available='N' and discount_price is not null group by activity_id,ds
) c ON a.activity_id = c.activity_id AND a.ds = c.ds
GROUP BY a.mbr_id,a.ds


            ) c
ON      b.key = c.mbr_id
AND     b.ds = c.ds
GROUP BY tag



