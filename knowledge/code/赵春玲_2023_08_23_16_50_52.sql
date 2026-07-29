--odps sql 
--********************************************************************--
--创建时间:2023-08-23 16:50:56
--创建者:赵春玲-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
select count(if(to_char(verifi_time,'yyyymm') ='202308',coupon_code,null)),
count(if(to_char(send_time,'yyyymm') ='202308',coupon_code,null))
    from edw_prd.dwd_mbr_new_coupon_record_df 
    where ds = '20230831'
    and activity_parent_type in ('会员权益','商城兑换','私域','门店')