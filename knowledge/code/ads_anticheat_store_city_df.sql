--odps sql 
--********************************************************************--
--创建时间:2024-03-12 09:44:53
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


INSERT OVERWRITE TABLE alg_prd.ads_anticheat_store_city_df PARTITION (ds="${bizdate}")
SELECT  UUID() AS data_id
        ,city_name
        ,pos_store_id
        ,GETDATE() AS etl_time
FROM    (
            SELECT  MAX(city_name) AS city_name
                    ,pos_store_id
            FROM    cmdm.dim_pub_store_basic_simple
            WHERE   ds = '${bizdate}'
            AND     pos_store_id IS NOT NULL
            AND     store_type = "大陆"
            GROUP BY pos_store_id
        ) 


-- DROP TABLE alg_prd_dev.ads_anticheat_store_city_df;
-- CREATE TABLE IF NOT EXISTS alg_prd.ads_anticheat_store_city_df(
--     data_id STRING COMMENT 'uid',
--     city_name STRING COMMENT '城市名称',
-- 	pos_store_id STRING COMMENT '门店pos_id',
--     etl_time STRING COMMENT '数据日期'
-- ) comment '门店维表flink用'
-- PARTITIONED BY (ds STRING) 


SELECT store_code,city_name
FROM cmdm.dim_pub_store_basic
WHERE ds=${bizdate}


SELECT  MAX(city_name) AS city_name
        ,pos_store_id
-- FROM    cmdm.dim_pub_store_basic_simple
FROM    cmdm.dim_pub_store_basic
WHERE   ds = '${bizdate}'
-- AND     pos_store_id IS NOT NULL
-- AND     store_type = "大陆"
GROUP BY pos_store_id