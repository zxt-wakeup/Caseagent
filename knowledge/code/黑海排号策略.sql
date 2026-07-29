--@exclude_output=alg_prd.dws_anticheat_rule_hi
--@exclude_input=alg_prd.dws_anticheat_blackwhite_list_hi
--@exclude_input=alg_prd.ads_alg_user_profile
--@exclude_output=alg_prd.dwd_anticheat_rule_hit_di
--odps sql 
--********************************************************************--
--创建时间:2025-04-24 18:47:46
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--


with base as 
(
    SELECT 
        member_id,
        COUNT(a.member_id) cnt1,
        COUNT(b.mbr_id) cnt2
    FROM    
    (
        SELECT *
        FROM 
        uds.ads_trd_store_blacksea_row_num_details_di
        WHERE ds > TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-15,'dd'),'yyyymmdd')
        and number_status=2 AND member_id ='n-143860735334944'
    )a 
    LEFT JOIN 
    (   select * from edw_prd.dwd_trd_pos_bill_di  
        where ds > TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-15,'dd'),'yyyymmdd')
    )b
    ON a.member_id=b.mbr_id and a.ds=b.ds
    GROUP BY a.member_id
    HAVING cnt1>=10 and cnt2<=3
)

INSERT INTO TABLE alg_prd.dws_anticheat_rule_hi PARTITION (type='mbr',ds=${bizdate},hh='24') 
SELECT 
    t1.member_id as key,
    '{}' feature,
    'fr100142' as rule_code,
    '黑海排号策略' as rule_text,
    TO_JSON(named_struct('黑海排号次数', cnt1,
        '排号当天有消费次数', cnt2)) rule_feature,
    '0' execute_code,
    '' execute_msg
   FROM base t1
   LEFT JOIN  (
       select mbr_id,encrypt_decrypt(mbr_mobile,'decrypt') mbr_mobile,ds
       from cmdm.dim_mbr_basic
        where ds=MAX_PT('cmdm.dim_mbr_basic') 
        AND mbr_status_code=0
   ) t2
   ON t1.member_id = t2.mbr_id
   left anti join (
    select mbr_mobile
    from alg_prd.dws_anticheat_blackwhite_list_hi 
    where type='white' and hh in ('white_list', 'white_list_highpro') 
        and ds=${bizdate}
    group by mbr_mobile
    union 
    select 
    mbr_mobile
    from  alg_prd.dws_anticheat_blackwhite_list_hi
    where type = "white" 
    and ds=${bizdate}
    and  hh = "white_list_temporary"
    and expire_time>=CURRENT_TIMESTAMP()
    group by mbr_mobile
)t4 on t2.mbr_mobile=t4.mbr_mobile
   WHERE t2.ds=MAX_PT('alg_prd.ads_alg_user_profile')
;
 