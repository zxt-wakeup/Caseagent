--odps sql 
--********************************************************************--
--创建时间:2024-08-07 13:21:19
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


-- 看下每个benefit_name的核销率
select benefit_name,sum(if(is_hx='Y',1,0))/count(benefit_name),count(benefit_name) from edw_prd.dwd_mbr_new_coupon_record_df a where  
TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20220801' and ds = MAX_PT("edw_prd.dwd_mbr_new_coupon_record_df")  AND (template_type='满减券' or template_type='折扣券') and channel='人群投放' GROUP BY benefit_name;


select  remark,count(remark),sum(if(is_hx='Y',1,0))/count(benefit_name) from edw_prd.dwd_mbr_new_coupon_record_df a where  
TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20220801' and ds = MAX_PT("edw_prd.dwd_mbr_new_coupon_record_df")  AND (template_type='满减券' or template_type='折扣券') and channel='人群投放' and remark like "%唤醒%" GROUP BY remark;


SELECT DISTINCT template_type from  edw_prd.dwd_mbr_new_coupon_record_df a where  ds = MAX_PT("edw_prd.dwd_mbr_new_coupon_record_df") and  remark LIKE '%菜品券%';

SELECT *  from  edw_prd.dwd_mbr_new_coupon_record_df a where  ds = MAX_PT("edw_prd.dwd_mbr_new_coupon_record_df") and  template_id='h601123988113874944';