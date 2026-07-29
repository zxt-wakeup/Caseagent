--odps sql 
--********************************************************************--
--创建时间:2023-09-07 15:51:25
--创建者:临时账户-13 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;

SELECT  *
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds = 20230803
AND     pos_id = '5DA67544761F3C680F0D4E2EC7E3C000'
;

SELECT  *
FROM    edw_prd.dwd_mbr_new_coupon_record_df
WHERE   ds = 20230808
AND     check_code = '5DA67544761F3C680F0D4E2EC7E3C000'
;

SELECT  *
FROM    udi.ods_pos_pro_table_bill_df
WHERE   ds = 20230803
AND     id = '5DA67544761F3C680F0D4E2EC7E3C000'
;