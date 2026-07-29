--@exclude_output=alg_prd.dwd_anticheat_staff_white_list_df
--@exclude_input=alg_prd_dev.dwd_anticheat_staff_white_list_df
--odps sql 
--********************************************************************--
--创建时间:2023-08-21 11:18:07
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.dwd_anticheat_staff_white_list_df PARTITION(ds=${bizdate},type = "2")
--加解密接口
SELECT  
a.create_time
,a.store_type
,a.store_name
,nvl(ENCRYPT_DECRYPT(a.moblie,'encrypt'),0) AS moblie
,nvl(a.mbr_id,b.mbr_id) AS mbr_id
,b.mbr_level_name
FROM alg_prd.dwd_anticheat_staff_white_list_df a 
LEFT JOIN 
(
SELECT  mbr_id
        ,mbr_level_name
        -- ,ENCRYPT_DECRYPT(mbr_mobile,'encrypt') AS mbr_mobile
        ,mbr_mobile
        ,mbr_name
        ,nick_name
FROM    cmdm.dim_mbr_basic
WHERE   ds = ${bizdate}
AND     mbr_status_code = '0'
-- AND     mbr_mobile  = 'CIp2QDQI51mL+9NbjxF0vA=='
) b 
ON nvl(ENCRYPT_DECRYPT(a.moblie,'encrypt'),0) = b.mbr_mobile
WHERE   a.ds = ${bizdate} AND a.type = "1"
