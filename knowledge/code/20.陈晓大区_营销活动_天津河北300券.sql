--odps sql 
--********************************************************************--
--创建时间:2023-07-25 10:32:35
--创建者:临时账户-13 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = TRUE
;

DROP TABLE IF EXISTS belong_store_pos_num_0725_temp
;

CREATE TABLE belong_store_pos_num_0725_temp
LIFECYCLE 10 AS
SELECT  belong_province_name
        ,belong.belong_store_name
        ,belong.mbr_level_name
        ,pos.pos_num
        ,ROW_NUMBER() OVER (PARTITION BY belong.belong_store_name,belong.mbr_level_code ORDER BY pos.pos_num DESC ) AS ROW_NUM
        ,belong.mbr_id
        ,belong.mbr_mobile
        ,belong.mbr_level_code
FROM    (
            SELECT  DISTINCT belong_store_name
                    ,t1.mbr_id
                    ,belong_store_code
                    ,mbr.mbr_level_code
                    ,mbr.mbr_level_name
                    ,mbr.mbr_mobile
                    ,belong_province_name
            FROM    edw_prd.dws_mbr_belong_df t1
            INNER JOIN  (
                            SELECT  DISTINCT mbr_id
                                    ,mbr_mobile
                                    ,mbr_level_name
                                    ,mbr_level_code
                            FROM    cmdm.dim_mbr_basic
                            WHERE   ds = '${bizdate}'
                            AND     mbr_status_code = 0
                            AND     mbr_level_code IN (1,2,3,4)
                        ) mbr
            ON      t1.mbr_id = mbr.mbr_id
            WHERE   ds = '${bizdate}'
            AND     belong_province_name IN ('天津','河北')
        ) belong
INNER JOIN  (
                SELECT  mbr_id
                        ,store_code
                        ,COUNT(DISTINCT pos_id) AS pos_num
                FROM    edw_prd.dwd_trd_pos_bill_di
                WHERE   ds BETWEEN '20230601' AND '20230720'
                AND     pay_status = '2'
                AND     store_type = '大陆'
                AND     sales_mode = 1
                AND     busi_table_cou > 0
                AND     (
                            mbr_id IS NOT NULL
                            AND     mbr_id != ''
                )
                AND     (
                            is_empl_dining = 0
                            OR      discount_rate > 80
                )
                GROUP BY mbr_id
                         ,store_code
            ) pos
ON      belong.belong_store_code = pos.store_code
AND     belong.mbr_id = pos.mbr_id
ORDER BY belong.belong_store_name,belong.mbr_level_code,pos.pos_num DESC
;

-- result
SELECT  *
FROM    alg_prd_dev.belong_store_pos_num_0725_temp
ORDER BY belong_store_name,mbr_level_name,pos_num DESC
;

-- 需要给河北天津区域内门店的会员发放菜品8折券，每个门店发放300张，
-- 选取维度：1、排除有折扣低于菜品8折的顾客；2、按照顾客到店次数进行排名，需要黑海50名，金海50名，银海100名，红海100名
SELECT  *
FROM    (
            SELECT  belong_province_name
                    ,belong_store_name
                    ,mbr_level_name
                    ,pos_num
                    ,ROW_NUM
                    ,CASE   WHEN (
                                        mbr_level_code = 4
                                            AND ROW_NUM <= 50
                            ) THEN mbr_id
                            WHEN (
                                        mbr_level_code = 3
                                            AND ROW_NUM <= 50
                            ) THEN mbr_id
                            WHEN (
                                        mbr_level_code = 2
                                            AND ROW_NUM <= 100
                            ) THEN mbr_id
                            WHEN (
                                        mbr_level_code = 1
                                            AND ROW_NUM <= 100
                            ) THEN mbr_id
                            ELSE NULL
                    END AS mbr_id_new
                    ,mbr_mobile
                    ,mbr_level_code
            FROM    alg_prd_dev.belong_store_pos_num_0725_temp
        ) 
WHERE   mbr_id_new IS NOT NULL
ORDER BY belong_store_name,mbr_level_code DESC,pos_num DESC
;

-- 对数 
SELECT  DISTINCT belong_store_name
        ,t1.mbr_id
        ,belong_store_code
        ,mbr.mbr_level_code
        ,mbr.mbr_level_name
        ,mbr.mbr_mobile
        ,belong_province_name
FROM    edw_prd.dws_mbr_belong_df t1
INNER JOIN  (
                SELECT  DISTINCT mbr_id
                        ,mbr_mobile
                        ,mbr_level_name
                        ,mbr_level_code
                FROM    cmdm.dim_mbr_basic
                WHERE   ds = '${bizdate}'
                AND     mbr_status_code = 0
                AND     mbr_level_code IN (4)
            ) mbr
ON      t1.mbr_id = mbr.mbr_id
WHERE   ds = '${bizdate}'
AND     belong_store_name IN ('天津八店')
;

-- 部分门店黑海会员太少了,根本不够50
-- 黑海不够

-- 保定四店
-- 邯郸五店
-- 石家庄三店
-- 唐山六店
-- 天津八店
-- 天津二十九店
-- 天津二十一店
-- 天津三十二店
-- 天津三十一店
-- 天津十三店
-- 天津十四店
-- 燕郊四店
-- 张家口一店
-- 保定五店
-- 张家口二店

SELECT  *
FROM    (
            SELECT  belong_province_name
                    ,belong_store_name
                    ,mbr_level_name
                    ,pos_num
                    ,ROW_NUM
                    ,mbr_id
                    ,mbr_mobile
                    ,mbr_level_code
                    ,ROW_NUMBER() OVER (PARTITION BY belong_store_name ORDER BY mbr_level_code DESC,pos_num DESC ) rk1
            FROM    alg_prd_dev.belong_store_pos_num_0725_temp
            WHERE   belong_store_name IN ('保定四店','邯郸五店','石家庄三店','唐山六店','天津八店','天津二十九店','天津二十一店','天津三十二店','天津三十一店','天津十三店','天津十四店','燕郊四店','张家口一店','保定五店','张家口二店')
            AND     mbr_level_code IN (4,3)
        ) 
WHERE   rk1 <= 100
ORDER BY belong_store_name,mbr_level_code DESC,pos_num DESC
;



-- 金海不够
-- 保定五店 38  101-162
-- 张家口二店 45
-- 天津八店 97         取银:101-103

SELECT  belong_province_name
        ,belong_store_name
        ,mbr_level_name
        ,pos_num
        ,ROW_NUM
        ,mbr_id
        ,mbr_mobile
        ,mbr_level_code
        ,ROW_NUMBER() OVER (PARTITION BY belong_store_name ORDER BY mbr_level_code DESC,pos_num DESC ) rk1
FROM    alg_prd_dev.belong_store_pos_num_0725_temp
WHERE   belong_store_name IN ('天津八店')
AND     mbr_level_code IN (2)
AND     ROW_NUM BETWEEN 101 AND 103
;
