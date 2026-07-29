--odps sql 
--********************************************************************--
--创建时间:2023-07-13 16:47:29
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

-- 会员权益核销周报
SELECT  *
FROM    uds.ads_cdp_mbr_marketing_action_record_di
where ds > '20230701'
-- and mbr_level='黑海'
-- and activity_name like '%新人礼%'
and activity_name like '%升级礼%'
LIMIT   100
;

-- tb
uds.ads_cdp_mbr_marketing_action_record_di
uds.ads_mbr_marketing_coupon_record_allinfo_di
edw_prd.dwd_mbr_new_coupon_record_df
;


SELECT * from uds.ads_mbr_marketing_coupon_record_allinfo_di where ds ='20230712' limit 200;

SELECT DISTINCT mbr_level from uds.ads_mbr_marketing_coupon_record_allinfo_di where ds ='20230712' limit 200;


SELECT * from uds.ads_mbr_marketing_coupon_record_allinfo_di where ds ='20230712' and mbr_level is null limit 200;

SELECT  cur_mbr_level_name
        ,activity_type
        ,COUNT(DISTINCT CASE WHEN mbr_level = '黑海' THEN member_id ELSE NULL END) 黑海常客礼领取人数
        ,COUNT(DISTINCT CASE WHEN mbr_level = '黑海' THEN coupon_code ELSE NULL END) 黑海常客礼领取张数
        ,(
                    COUNT(DISTINCT CASE WHEN mbr_level = '黑海' THEN member_id ELSE NULL END) / 0
        ) 黑海常客礼领取率
        ,(
                    COUNT(DISTINCT CASE WHEN mbr_level = '黑海' THEN coupon_code ELSE NULL END) / COUNT(DISTINCT CASE WHEN mbr_level = '黑海' THEN member_id ELSE NULL END)
        ) 黑海常客礼人均领取张数
        ,COUNT(DISTINCT CASE WHEN (mbr_level = '黑海' AND coupon_pos_id IS NOT NULL) THEN member_id ELSE NULL END) 黑海常客礼核销人数
        ,COUNT(DISTINCT CASE WHEN (mbr_level = '黑海' AND coupon_pos_id IS NOT NULL) THEN coupon_code ELSE NULL END) 黑海常客礼核销张数
        ,(
                    COUNT(DISTINCT CASE WHEN (mbr_level = '黑海' AND coupon_pos_id IS NOT NULL) THEN coupon_code ELSE NULL END) / COUNT(DISTINCT CASE WHEN mbr_level = '黑海' THEN coupon_code ELSE NULL END)
        ) 黑海常客礼的核销率 --（核销张数/领取张数）,
        ,(
                    COUNT(DISTINCT CASE WHEN (mbr_level = '黑海' AND coupon_pos_id IS NOT NULL) THEN coupon_code ELSE NULL END) / COUNT(DISTINCT CASE WHEN mbr_level = '黑海' THEN member_id ELSE NULL END)
        ) 黑海常客礼人均核销张数
FROM    uds.ads_mbr_marketing_coupon_record_allinfo_di
WHERE   ds ='20230712' and activity_type IN ('常客') --,'升级','生日','商城兑换','转赠'
GROUP BY cur_mbr_level_name
         ,activity_type
;


select ds,
       mbr_level,
       activity_type,
       count(distinct member_id) as receive_people_nums,
       count(distinct coupon_code) as receive_sheet_nums,
       count(distinct CASE WHEN coupon_pos_id IS NOT NULL THEN member_id ELSE NULL END ) as used_people_nums,
       count(distinct CASE WHEN coupon_pos_id IS NOT NULL THEN coupon_code ELSE NULL END ) as used_people_nums
from uds.ads_mbr_marketing_coupon_record_allinfo_di
where ds = '20230712'
  and mbr_level = '黑海'
  and activity_type IN ('常客')
group by ds, mbr_level, activity_type
;




select ds,
       activity_type,
       mbr_level,
       count(distinct member_id)                                                          as receive_people_nums,
       count(distinct coupon_code)                                                        as receive_sheet_nums,
       count(distinct CASE
                          WHEN coupon_pos_id IS NOT NULL THEN member_id
                          ELSE NULL END)                                                  as used_people_nums,
       count(distinct CASE WHEN coupon_pos_id IS NOT NULL THEN coupon_code ELSE NULL END) as used_sheet_nums
from uds.ads_mbr_marketing_coupon_record_allinfo_di
where ds = '20230716'
    and mbr_level is not null
  and activity_type IN ('常客')
  and mbr_level IN ('黑海')
group by ds, activity_type, mbr_level
;



ads_mbr_member_control_detail_di