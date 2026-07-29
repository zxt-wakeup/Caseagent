--odps sql 
--********************************************************************--
--创建时间:2022-11-07 13:57:11
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with time_slot_tmp AS (
    SELECT 
        time_slot
    FROM (SELECT "0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23" as aaa)
    LATERAL VIEW EXPLODE (split(aaa,",")) time_slot as time_slot
    )
INSERT OVERWRITE TABLE alg_prd.ods_forecast_hh_person_cou_ratio_basedata_di PARTITION (ds = '${bizdate}')
SELECT 
    a.store_code
    ,a.area_city_id
    ,a.area_level
    ,a.pro_id
    ,a.is_mj
    ,e.day_of_week
    ,a.time_slot
    ,a.ds as busi_date
    ,nvl(b.person_cou,0) as person_cou
    ,GETDATE()
FROM(
    SELECT 
        /* + mapjoin(b) */
        store_code,
        area_level,
        if(mj_store_id is not null,1,0) as is_mj,
        pro_id,
        area_city_id,
        store_status_code,
        time_slot,
        ds
    FROM cmdm.dim_pub_store_basic a 
    LEFT JOIN time_slot_tmp b 
    WHERE ds = '${bizdate}' 
    AND store_type = '大陆'
    ) a
LEFT JOIN (
    SELECT 
        store_code
        ,busi_date
        ,time_slot
        ,ds
        ,SUM(nvl(person_cou,0)) as person_cou
    FROM edw_prd.dwd_trd_pos_bill_di  
    WHERE ds = '${bizdate}'
    and pay_status = '2'
    GROUP BY 
        store_code
        ,busi_date
        ,time_slot
        ,ds
    ) b 
ON b.ds = a.ds
AND b.store_code = a.store_code
AND b.time_slot = a.time_slot
LEFT JOIN cmdm.dim_date_ya e 
ON a.ds = to_char(e.date_time,'yyyymmdd')
order by 
    a.store_code
    ,a.time_slot
    ,a.ds;
