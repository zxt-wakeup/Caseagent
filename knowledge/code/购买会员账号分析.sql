--odps sql 
--********************************************************************--
--创建时间:2023-07-25 09:57:15
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;

WITH mobile AS 
(
    SELECT  mbr_id
            ,mbr_level_name
            ,mbr_mobile
            ,mbr_discnt_name
            ,mbr_status_name
    FROM    cmdm.dim_mbr_basic
    WHERE   ds = MAX_PT("cmdm.dim_mbr_basic") --AND     mbr_status_code = '0'
    AND     mbr_mobile IN ("13025079487","13115826005","13296896117","17755547129","13581760411","18539385622","16639370107","17810316101","13119158083","17897510318","17857461692","19303970771","18502950938","15893297333","17603857273","18573533417","16639769739","13176543120","13582232833","17703939779","15662246499","17857465380","18368133647","13247794870","18843133928","18396205601","13164976193","17206541596","13115850786","13683035679","13042231154","13165874019","14759221129","17737235585","19503473767","13165873014","19548637114","19303970771","15306728234","17177760846","13453488082","13003910513","17579077631","15553028282","17320550095","19303970771","18695879333","17743129539","17301910885","17515165274","13517539516","15319462096","17603857273","15649057185","15092073910","18266222867","17836878190","13165870347","13383828878","13660616066","16713292410","13282787978","16571796728","17063330000","18668776115","13008917410","18969644131","13165870048","13007602331","13165871054","15915919300","18222217179","13025070043","13186789713","13025074029","18879600000","13203713333","13115892124","13066942287","17325902748","13008478283","18735865213","17857464883","19503473767","13250953832","16600350152","13915309785","13250953832")
)
,fr AS 
(
    SELECT  mbr_id
            ,mbr_level
            ,mbr_moblie
            ,createTime
            ,expireTime
    FROM    (
                SELECT  key AS mbr_id
                        ,SPLIT(feature,'\\|')[1] AS mbr_moblie
                        ,SPLIT(feature,'\\|')[0] AS mbr_level
                        ,GET_JSON_OBJECT(execute_msg,'$.createTime') AS createTime
                        ,GET_JSON_OBJECT(GET_JSON_OBJECT(execute_msg,'$.param'),'$.expireTime') AS expireTime
                        ,ROW_NUMBER() OVER (PARTITION BY key ORDER BY GET_JSON_OBJECT(execute_msg,'$.createTime') DESC ) AS rn
                FROM    alg_prd.dws_anticheat_rule_hi
                WHERE   type = 'mbr'
                AND     ds >= '20230508'
                AND     SUBSTRING(rule_code,1,2) IN ('fr','bn')
                AND     execute_code = '1'
            ) 
    WHERE   rn = 1
    AND     createtime <= '2023-07-25 00:00:00'
    AND     expireTime > GETDATE()
)
,device AS 
(
    SELECT  mbr_id
            ,device_id
    FROM    (
                SELECT
                        GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id') AS device_id
                        ,GET_JSON_OBJECT(value,'$.login_id') AS mbr_id
                        ,GET_JSON_OBJECT(value,'$.properties.all_platform') AS all_platform
                        ,GET_JSON_OBJECT(value,'$.properties.$city') AS city
                FROM    udi.src_shence_events_di
                WHERE   GET_JSON_OBJECT(value,'$.login_id') IN (
                            SELECT  mbr_id
                            FROM    mobile
                        ) 
                AND     CONCAT(ys,ms,ds) <= '${bizdate}'
                AND     GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id') IS NOT NULL
                AND     GET_JSON_OBJECT(value,'$.properties.all_platform') NOT IN ('门店点餐（iPad）','海外ipad') --AND     
            ) 
    GROUP BY mbr_id
             ,device_id
)
,device_mbr AS 
(
    SELECT  a.device_id
            ,b.mbr_id
    FROM    device a
    LEFT JOIN device b
    ON      a.device_id = b.device_id
    GROUP BY a.device_id
            ,b.mbr_id
)
,device_count AS 
(
    SELECT  a.device_id
            ,COUNT(*) AS mbr_cnt
    FROM    device a
    LEFT JOIN device b
    ON      a.device_id = b.device_id
    GROUP BY a.device_id
)
,mbr AS 
(
    SELECT  mbr_id
            ,mbr_level_name
            ,mbr_mobile
            ,mbr_discnt_name
            ,mbr_status_name
    FROM    cmdm.dim_mbr_basic
    WHERE   ds = MAX_PT("cmdm.dim_mbr_basic")
)
SELECT  mobile.mbr_id
        ,mobile.mbr_level_name
        ,mobile.mbr_mobile
        ,mobile.mbr_discnt_name
        ,mobile.mbr_status_name
        ,IF(fr.mbr_id IS NULL,"未冻结","冻结中") AS if_fr
        ,device.device_id AS device_id
        ,device_count.mbr_cnt AS mbr_cnt
        ,device_mbr.mbr_id AS device_mbr_id
        ,mbr.mbr_level_name AS device_mbr_level_name
        ,mbr.mbr_mobile AS device_mbr_mbr_mobile
        ,mbr.mbr_discnt_name AS device_mbr_discnt_name
        ,mbr.mbr_status_name AS device_mbr_status_name
        ,IF(frr.mbr_id IS NULL,"未冻结","冻结中") AS device_if_fr
FROM    mobile
LEFT JOIN fr
ON      mobile.mbr_id = fr.mbr_id
LEFT JOIN device
ON      mobile.mbr_id = device.mbr_id
LEFT JOIN device_count
ON      device.device_id = device_count.device_id
LEFT JOIN device_mbr
ON      device.device_id = device_mbr.device_id
LEFT JOIN mbr
ON      device_mbr.mbr_id = mbr.mbr_id
LEFT JOIN fr frr
ON      mbr.mbr_id = frr.mbr_id
WHERE mobile.mbr_id != device_mbr.mbr_id









SELECT 
a.mbr_id,a.device_id,b.mbr_id
FROM (
SELECT  mbr_id
        ,device_id
FROM    (
            SELECT
                    GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id') AS device_id
                    ,GET_JSON_OBJECT(value,'$.login_id') AS mbr_id
                    ,GET_JSON_OBJECT(value,'$.properties.all_platform') AS all_platform
                    ,GET_JSON_OBJECT(value,'$.properties.$city') AS city
            FROM    udi.src_shence_events_di
            WHERE   GET_JSON_OBJECT(value,'$.login_id') IN (
"13176543120"
,"17206541596"
,"19503473767"
,"13660616066"
,"16713292410"
,"17063330000"
,"13186789713"
,"13025074029"
,"13203713333"
,"18735865213"                ) 
            AND     CONCAT(ys,ms,ds) <= '${bizdate}'
            AND     GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id') IS NOT NULL
            AND     GET_JSON_OBJECT(value,'$.properties.all_platform') NOT IN ('门店点餐（iPad）','海外ipad') --AND     
        ) 
GROUP BY mbr_id
         ,device_id
) a  
LEFT JOIN 
(
SELECT  mbr_id
        ,device_id
FROM    (
            SELECT
                    GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id') AS device_id
                    ,GET_JSON_OBJECT(value,'$.login_id') AS mbr_id
                    ,GET_JSON_OBJECT(value,'$.properties.all_platform') AS all_platform
                    ,GET_JSON_OBJECT(value,'$.properties.$city') AS city
            FROM    udi.src_shence_events_di
            WHERE   GET_JSON_OBJECT(value,'$.login_id') IN (
"13176543120"
,"17206541596"
,"19503473767"
,"13660616066"
,"16713292410"
,"17063330000"
,"13186789713"
,"13025074029"
,"13203713333"
,"18735865213" ) 
            AND     CONCAT(ys,ms,ds) <= '${bizdate}'
            AND     GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id') IS NOT NULL
            AND     GET_JSON_OBJECT(value,'$.properties.all_platform') NOT IN ('门店点餐（iPad）','海外ipad') --AND     
        ) 
GROUP BY mbr_id 
         ,device_id
) b     
ON a.device_id = b.device_id