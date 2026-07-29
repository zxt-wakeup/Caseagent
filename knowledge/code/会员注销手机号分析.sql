--odps sql 
--********************************************************************--
--创建时间:2023-12-19 09:41:22
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT 
    member_id AS mbr_id,
    count(1) AS mobile_cnt
FROM
    udi.ods_mbr_opt_log_mobile_df
WHERE 
    ds=${bizdate}
GROUP BY member_id


    SELECT 
*
    FROM
        udi.ods_mbr_opt_log_mobile_df
    WHERE 
        ds=${bizdate}
        AND member_id = '0100000057351676'

















