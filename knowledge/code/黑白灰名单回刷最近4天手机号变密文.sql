--odps sql 
--********************************************************************--
--创建时间:2023-12-06 11:12:22
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--hi
SELECT  mbr_mobile
        ,mbr_id
        ,create_time AS ds
        ,expire_time AS ds
        ,rules AS rule_codes
        ,type
FROM    alg_prd.dws_anticheat_blackwhite_list_hi
WHERE   ds IN (
            SELECT  MAX(ds)
            FROM    alg_prd.dws_anticheat_blackwhite_list_hi
            WHERE   hh = 'daily_rules'
            AND     ds >= '{day3}'
        ) 
AND     hh = 'daily_rules'

--di
select
    mbr_mobile
    ,mbr_id
    ,create_time as ds
    ,expire_time as ds
    ,rules as rule_codes
    ,type
    FROM 
    alg_prd.dws_anticheat_blackwhite_list_hi
WHERE 
    ds = '{bizdate}' and hh in ('hourly_rules')
UNION ALL
select
    mbr_mobile
    ,mbr_id
    ,create_time as ds
    ,expire_time as ds
    ,rules as rule_codes
    ,type
    FROM 
    alg_prd.dws_anticheat_blackwhite_list_hi
WHERE 
    ds = '{yesterday}' and hh='daily_rules' 
    and concat(mbr_mobile,',',mbr_id) not in (
        select concat(mbr_mobile,',',mbr_id) from alg_prd.dws_anticheat_blackwhite_list_hi
        WHERE ds = '{bizdate}' and hh in ('hourly_rules')
    )


--备份
-- INSERT OVERWRITE TABLE alg_prd_dev.dws_anticheat_blackwhite_list_hi PARTITION (type,ds,hh)
-- SELECT  mbr_mobile
--         ,mbr_id
--         ,create_time
--         ,expire_time
--         ,rules
--         ,type
--         ,ds
--         ,hh
-- FROM    alg_prd.dws_anticheat_blackwhite_list_hi
-- WHERE   
--         ds >= '20231205'
-- AND     hh IN ( 'hourly_rules','daily_rules')



--回刷数据
-- INSERT OVERWRITE TABLE alg_prd.dws_anticheat_blackwhite_list_hi PARTITION (type,ds,hh)
SELECT  ENCRYPT_DECRYPT(mbr_mobile,'encrypt') AS mbr_mobile
        ,mbr_id
        ,create_time
        ,expire_time
        ,rules
        ,type
        ,ds
        ,hh
FROM    alg_prd.dws_anticheat_blackwhite_list_hi
WHERE   
        ds >= '20231205'
AND     hh IN ( 'hourly_rules','daily_rules')
