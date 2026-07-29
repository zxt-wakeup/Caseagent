--@exclude_input=cmdm.dim_pub_store_basic
--@exclude_input=udi.src_cust_info_collection_di
--odps sql 
--********************************************************************--
--创建时间:2022-08-25 16:13:49
--创建者:康乐 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
WITH all_data AS(

  SELECT * FROM
  alg_prd.dws_anticheat_blackwhite_list_hi
  WHERE ds = (select max(ds) from alg_prd.dws_anticheat_blackwhite_list_hi where hh in ('hourly_manual')) and hh in ('hourly_manual') and type in ('black','gray' )

  UNION ALL 
  SELECT 
  mbr_mobile,mbr_id,create_time,expire_time,rules,type,ds,hh
  FROM
  alg_prd.dws_anticheat_blackwhite_list_hi
  WHERE ds = (select max(ds) from alg_prd.dws_anticheat_blackwhite_list_hi where hh in ('white_list','white_list_highpro','white_list_temporary')) and hh in ('white_list','white_list_highpro','white_list_temporary')

  UNION ALL
  SELECT * FROM
  alg_prd.dws_anticheat_blackwhite_list_hi
  WHERE ds = (select max(ds) from alg_prd.dws_anticheat_blackwhite_list_hi where hh in ('hourly_rules')) and hh in ('hourly_rules')
  
  UNION ALL
  SELECT * FROM
  alg_prd.dws_anticheat_blackwhite_list_hi
  WHERE ds = (select max(ds) from alg_prd.dws_anticheat_blackwhite_list_hi where hh in ('daily_rules')) and hh in ('daily_rules')
),
pri_data AS (
    SELECT mbr_mobile,mbr_id,create_time,expire_time,rules,type,${today} as ds,hh
    FROM
    (
      select a.*,ROW_NUMBER() OVER (PARTITION BY mbr_mobile,mbr_id ORDER by prioity) as rn FROM
  (
    SELECT *,
    case 
    when hh in ('white_list','white_list_highpro','white_list_temporary') and type='white' then 1
    when hh='hourly_manual' and type='black' then 2
    when hh='hourly_manual' and type='gray' then 3
    when hh='hourly_rules' and type='black' then 4 
    when hh='daily_rules' and type='black' then 5
    when hh='hourly_rules' and type='gray' then 6
    when hh='daily_rules' and type='gray' then 7
    else 8 end as prioity
    FROM all_data
    ) a
) b  where rn = 1
)

INSERT OVERWRITE TABLE alg_prd.ads_anticheat_blackwhite_list_hi 
PARTITION (type,ds,hh)
SELECT 
    uuid() AS data_id
    ,a.mbr_mobile
    ,b.mbr_id
    ,create_time
    ,expire_time
    ,rules
    ,'${today}'   AS  adb_time
    ,TO_DATE('${today}','yyyymmdd') AS data_time
    ,getdate() AS etl_time
    ,type
    ,ds
    ,hh
FROM pri_data a
LEFT JOIN (
    SELECT  mbr_id
            ,ENCRYPT_DECRYPT(mbr_mobile, 'decrypt') mbr_mobile
    FROM    cmdm.dim_mbr_basic
    WHERE   ds = MAX_PT("cmdm.dim_mbr_basic")
    AND     mbr_status_code = 0
) b
ON a.mbr_mobile = b.mbr_mobile
