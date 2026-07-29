--odps sql 
--********************************************************************--
--创建时间:2024-12-09 15:01:48
--创建者:王旭-数据 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
--@exclude_output=alg_prd_dev.ads_anticheat_white_list_df
--@exclude_input=alg_prd.dws_anticheat_blackwhite_list_hi
--@exclude_input=cmdm.dim_mbr_basic
--odps sql 
--********************************************************************--
--创建时间:2023-11-29 10:29:39
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


INSERT OVERWRITE TABLE alg_prd.ads_anticheat_white_listhigh_df PARTITION (ds="${bizdate}")
SELECT  UUID() AS data_id
        ,b.mbr_id
        ,GETDATE() AS etl_time
        ,'${bizdate}' AS adb_time
FROM    (
            SELECT  ENCRYPT_DECRYPT(mbr_mobile,'encrypt') AS mbr_mobile
            FROM    alg_prd.dws_anticheat_blackwhite_list_hi
            WHERE   type = 'white'
            AND     hh = 'white_list_highpro'
            AND     ds = '${bizdate}'
        ) a
LEFT JOIN   (
                SELECT  mbr_id
                        ,mbr_mobile
                FROM    cmdm.dim_mbr_basic
                WHERE   ds = MAX_PT("cmdm.dim_mbr_basic")
                AND     mbr_status_code = 0
            ) b
ON      a.mbr_mobile = b.mbr_mobile
WHERE   b.mbr_id IS NOT NULL




-- SELECT count(*) from alg_prd.ads_anticheat_white_list_df WHERE ds = '20231214'




--测试
-- SELECT  UUID() AS data_id
--         ,'n-68563456'
--         ,GETDATE() AS etl_time
--         ,'${bizdate}' AS adb_time
-- UNION 
-- SELECT  UUID() AS data_id
--         ,'n-46587419'
--         ,GETDATE() AS etl_time
--         ,'${bizdate}' AS adb_time


-- DROP TABLE alg_prd_dev.ads_anticheat_white_list_df;

-- CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_anticheat_white_listhigh_df(
-- 	data_id STRING COMMENT 'uid',
-- 	mbr_id STRING COMMENT '会员id',
--     etl_time STRING COMMENT '写入时间',
-- 	adb_time STRING COMMENT '数据日期'
-- ) comment ''
-- PARTITIONED BY (ds STRING) 

-- SELECT * FROM 
-- alg_prd_dev.ads_anticheat_white_list_df
-- WHERE ds > 0


