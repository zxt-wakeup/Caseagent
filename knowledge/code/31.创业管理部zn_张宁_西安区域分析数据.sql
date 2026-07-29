-- 数据格式	日期	门店	会员级别	年龄	折扣	大学生	消费频次	说明
-- 1	202301-202307	西安门店			6.9折	大学生支付宝认证	至少消费1次	大学生
-- 2	202301-202307	西安门店	银海，红海	18-40岁			至少消费1次	上班族和家庭消费者
-- 3	202107-202307	西安门店	黑海，金海	18-40岁			两年总计的消费频次≤6次	
DROP TABLE IF EXISTS alg_prd_dev.xian_tmp_0814
;

CREATE TABLE alg_prd_dev.xian_tmp_0814
LIFECYCLE 10 AS
WITH store AS 
(
    SELECT  DISTINCT store_code
            ,province_name
            ,city_name
    FROM    cmdm.dim_pub_store_basic
    WHERE   ds = '${bizdate}'
    AND     city_name = '西安市'
)SELECT  *
FROM    (
            SELECT  pos.mbr_id
                    ,mbr_mobile
                    ,mbr_level_name
                    ,age
                    ,pos.pos_num AS 两年消费次数
                    ,pos_1.pos_num AS 今年来消费次数
                    ,CASE   WHEN mbr_cdp.mbr_id IS NOT NULL
                                AND pos_1.pos_num >= 1 THEN '大学生'
                            WHEN mbr.mbr_level_code IN (1,2)
                                AND age BETWEEN 18 AND 40
                                AND pos_1.pos_num >= 1 THEN '上班族和家庭消费者'
                            WHEN mbr.mbr_level_code IN (3,4)
                                AND age BETWEEN 18 AND 40
                                AND pos.pos_num <= 6 THEN 'other'
                    END mbr_type
                    ,CASE   WHEN mbr_cdp.mbr_id IS NOT NULL
                                AND pos_1.pos_num >= 1 THEN pos_1.pos_num
                            WHEN mbr.mbr_level_code IN (1,2)
                                AND age BETWEEN 18 AND 40
                                AND pos_1.pos_num >= 1 THEN pos_1.pos_num
                            WHEN mbr.mbr_level_code IN (3,4)
                                AND age BETWEEN 18 AND 40
                                AND pos.pos_num <= 6 THEN pos.pos_num
                    END consum_num
            FROM    (
                        SELECT  mbr_id
                                ,COUNT(DISTINCT pos_id) pos_num
                        FROM    edw_prd.dwd_trd_pos_bill_di pos
                        INNER JOIN store
                        ON      pos.store_code = store.store_code
                        WHERE   SUBSTR(ds,1,6) BETWEEN 202107 AND 202307
                        AND     pay_status = 2
                        AND     sales_mode = 1
                        AND     busi_table_cou > 0
                        GROUP BY mbr_id
                    ) pos
            LEFT JOIN   (
                            SELECT  mbr_id
                                    ,COUNT(DISTINCT pos_id) pos_num
                            FROM    edw_prd.dwd_trd_pos_bill_di pos
                            INNER JOIN store
                            ON      pos.store_code = store.store_code
                            WHERE   SUBSTR(ds,1,6) BETWEEN 202301 AND 202307
                            AND     pay_status = 2
                            AND     sales_mode = 1
                            AND     busi_table_cou > 0
                            GROUP BY mbr_id
                        ) pos_1
            ON      pos.mbr_id = pos_1.mbr_id
            LEFT JOIN   (
                            SELECT  DISTINCT mbr_id
                            FROM    uds.ads_cdp_mbr_basic_df
                            WHERE   ds = '${bizdate}'
                            AND     is_stu = '是'
                        ) mbr_cdp
            ON      pos.mbr_id = mbr_cdp.mbr_id
            LEFT JOIN   (
                            SELECT  DISTINCT mbr_id
                                    ,mbr_mobile
                                    ,mbr_level_code
                                    ,mbr_level_name
                                    ,(
                                                2023 - SUBSTR(birthday_solar,1,4)
                                    ) AS age
                            FROM    cmdm.dim_mbr_basic
                            WHERE   ds = '${bizdate}'
                            AND     mbr_status_code = 0
                        ) mbr
            ON      pos.mbr_id = mbr.mbr_id
        ) t
WHERE   mbr_type IS NOT NULL
ORDER BY mbr_type,consum_num DESC
;

SELECT  *
FROM    alg_prd_dev.xian_tmp_0814
WHERE   mbr_type IS NOT NULL
LIMIT   1000
;


SELECT  COUNT(*)
FROM    alg_prd_dev.xian_tmp_0814
;