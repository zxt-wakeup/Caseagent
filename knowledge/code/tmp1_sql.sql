DROP TABLE alg_prd_dev.2023_annual_1231_all_crm
;



-- test
-- ALTER TABLE alg_prd_dev.2023_annual_1231_all_crm_02  RENAME TO 2023_annual_1231_all_crm;

DROP TABLE alg_prd_dev.2023_annual_1231_all_crm;
CREATE TABLE alg_prd_dev.2023_annual_1231_all_crm AS
WITH tmp_rank_wl_1220 AS 
(
    SELECT  会员id
            ,ROW_NUMBER() OVER (ORDER BY 本年消费金额 DESC,NVL(本年消费次数,0) DESC,会员id DESC ) AS 全国排名
            ,归属省份
            ,ROW_NUMBER() OVER (PARTITION BY 归属省份 ORDER BY 本年消费金额 DESC,NVL(本年消费次数,0) DESC,会员id DESC ) AS 省份排名
            ,归属城市
            ,ROW_NUMBER() OVER (PARTITION BY 归属城市 ORDER BY 本年消费金额 DESC,NVL(本年消费次数,0) DESC,会员id DESC ) AS 城市排名
            ,mbr_num_total
    FROM    (
                SELECT  'A' id
                        ,会员id
                        ,归属省份
                        ,归属城市
                        ,本年消费金额
                        ,本年消费次数
                FROM    uat.c_xiao_dou_20231218_02 t1
                LEFT OUTER JOIN (
                                    SELECT  mbr_id -- 会员ID
                                    FROM    cmdm.dim_mbr_basic
                                    WHERE   ds = MAX_PT('cmdm.dim_mbr_basic')
                                    AND     mbr_status_name IN ('有效','潜在','禁用','作废')
                                    AND     is_emp = 'Y'
                                ) t2
                ON      t1.会员id = t2.mbr_id
                WHERE   本年消费金额 > 0 AND t2.mbr_id is NULL 
            ) t1
    LEFT OUTER JOIN (
                        SELECT  'A' AS id
                                ,COUNT(DISTINCT mbr_id) mbr_num_total
                        FROM    cmdm.dim_mbr_basic
                        WHERE   ds = MAX_PT('cmdm.dim_mbr_basic')
                        AND     mbr_status_code NOT IN ('1','2')
                    ) t2
    ON      t1.id = t2.id
)SELECT  t1.会员id
        ,注册时间
        ,第多少位会员
        ,陪伴天数
        ,历史消费次数
        ,本年消费次数
        ,历史消费金额
        ,本年消费金额
        ,t2.全国排名
        ,t1.归属省份
        ,t2.省份排名
        ,t1.归属城市
        ,t2.城市排名
        ,CONCAT(REGEXP_EXTRACT((1 - (全国排名 / t2.mbr_num_total)) * 100,'([0-9]*.[0-9])',1),'%') 全国打败比例
        ,平均就餐人数
        ,消费省份数
        ,海底捞有门店的省份数
        ,CONCAT(REGEXP_EXTRACT(有门店省份占比 * 100,'([0-9]*.[0-9])',1),'%') 有门店省份占比
        ,消费城市数
        ,消费门店数
        ,最多消费门店名
        ,最高一次消费金额
        ,最晚消费时间
        ,最晚消费时间段
        ,消费时间段内的消费次数
        ,NVL(特殊节日均消费会员数,0) 特殊节日均消费会员数
        ,会员生日消费人数
        ,第一季度最爱菜品
        ,第二季度最爱菜品
        ,第三季度最爱菜品
        ,第四季度最爱菜品
        ,全年最爱菜品
        ,全年最爱菜品的消费次数
        ,新品尝鲜过的前五
        ,平均账单金额
        ,'藤椒千丝牛肉' AS 最高销售新品名称
        ,12144577 AS 最高新品售出多少份
FROM    uat.c_xiao_dou_20231218_02 t1
LEFT OUTER JOIN tmp_rank_wl_1220 t2
ON      t1.会员id = t2.会员id
;