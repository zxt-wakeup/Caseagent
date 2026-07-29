select mbr_id from alg_prd_dev.hzy_wechat_three_forecast1_250122 ;



---- 
SELECT * FROM  edw_prd.dwd_mbr_new_coupon_record_df e1
                WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and  send_time>'2025-01-23 00:00:00'  and send_time<'2025-01-25 00:00:00'
                            and remark not like "%算法%" and mbr_id in (select mbr_id from alg_prd_dev.hzy_wechat_three_forecast1_250122);


---- edw_prd.dws_mbr_pos_bill_di
drop table hzy_ana_uplift_trend_0207a;
CREATE TABLE hzy_ana_uplift_trend_0207a as 
select a.mbr_id,if(b.mbr_id is not null,1,0) treatment,if(c.mbr_id is not null,1,0) as is_consum from alg_prd_dev.hzy_wechat_three_forecast1_250122 a
left JOIN (SELECT * FROM  edw_prd.dwd_mbr_new_coupon_record_df e1
                WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and  send_time>'2025-01-23 00:00:00'  and send_time<'2025-01-25 00:00:00' 
                and activity_parent_type='精准投放'
                             ) b ON a.mbr_id = b.mbr_id
LEFT JOIN (select * from edw_prd.dws_mbr_pos_bill_di where ds>=20250123) c ON a.mbr_id  = c.mbr_id;

select count(1),SUM(treatment),sum(is_consum) from hzy_ana_uplift_trend_0207a;
