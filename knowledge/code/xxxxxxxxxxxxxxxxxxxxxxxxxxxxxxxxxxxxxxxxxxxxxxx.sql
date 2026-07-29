
SELECT 
mbr_id
,count(1) as pos_cnt
,count(distinct store_code) as pos_store_cnt
,count(distinct city_name) as pos_city_cnt
FROM
(
SELECT member_id as mbr_id,shop_id ,from_unixtime(int(bill_time/1000)) as bill_time
FROM udi.src_pos_pro_table_bill_hi
WHERE ds = ${yesterday} --这里有个坑，这个小时级别的账单表，当天的数据更新到了前一天的分区
AND pay_status=2
AND from_unixtime(int(bill_time/1000))<="${ftoday} ${lasthour}:59:59"
AND from_unixtime(int(bill_time/1000))>="${ftoday} 00:00:00"
AND member_id IS NOT NULL AND member_id <> ''
) a
JOIN (
    SELECT pos_store_id,store_code,city_name
    FROM cmdm.dim_pub_store_basic
    WHERE ds= MAX_PT("cmdm.dim_pub_store_basic") and store_status_code=0
) b on a.shop_id = b.pos_store_id
group by mbr_id
HAVING count(distinct city_name)>=2


SELECT  mbr_mobile
        ,mbr_id
        ,create_time AS ds
        ,expire_time AS ds
        ,rules AS rule_codes
        ,type
FROM    alg_prd.dws_anticheat_blackwhite_list_hi
WHERE   ds = '20231120'
AND     hh IN ('hourly_rules')


SELECT ENCRYPT_DECRYPT('15847845760','encrypt')
UNION 
SELECT ENCRYPT_DECRYPT('4GE2SuEUp88ultQZos72vA==','decrypt')
UNION 
SELECT ENCRYPT_DECRYPT('17620136926','encrypt')
UNION 
SELECT ENCRYPT_DECRYPT('qgVqqXW3VbfjREZLEruVFg==','decrypt')
UNION 
SELECT ENCRYPT_DECRYPT('qgVqqXW3VbfjREZLEruVFg==','dwecrypt')


SELECT 
key
,rule_code
,split(feature,'\\|')[12] AS  pos_cnt
,split(feature,'\\|')[14] AS  pos_city_cnt
FROM 
alg_prd.dwd_anticheat_feature_hi
WHERE 
ds='20230607'



select *
from alg_prd.dws_anticheat_blackwhite_list_hi 
where type='white' and hh='white_list' and ds ='${today}'
group by mbr_mobile



SELECT mbr_id FROM alg_prd.dwd_anticheat_staff_white_list_df WHERE ds=${bizdate} AND type = "2" GROUP BY mbr_id


SELECT *
FROM cmdm_dev.dim_mbr_basic
WHERE ds = '20231207';


SELECT
  mbr_id,
  reg_time,
  mbr_mobile,
  encrypt_decrypt(mbr_mobile,'decrypt') AS mbr_mobile_de
FROM cmdm.dim_mbr_basic
WHERE ds = '20231208'
LIMIT 1000;










WITH yesterday_mbr AS (
  SELECT
           mbr_id,mbr_level_code,reg_time,mbr_mobile,reg_channel,nvl(mbr_discnt_name,"") AS mbr_discnt_name
  FROM
  cmdm.dim_mbr_basic
  WHERE ds=MAX_PT("cmdm.dim_mbr_basic")
),
today_mbr AS (
    select a.mbr_id,level as mbr_level_code,reg_time,
    mbr_mobile
    ,reg_channel,mbr_discnt_name
    from
    (SELECT
    id as mbr_id,cipher_mobile as mbr_mobile,'' as reg_channel,
    gmt_create AS reg_time,
    if(discnt IS NULL OR discnt =0,"无",concat(cast(discnt as STRING),"折")) as mbr_discnt_name
    FROM
    udi.src_mbr_basic_hi --改手机
    WHERE
    ds = ${today} and to_char(gmt_create,'YYYYmmdd') = '${today}'
) a join (
        select
        member_id as mbr_id,level
        from
        udi.src_mbr_level_hi
        WHERE
        ds = ${today}
    ) b on a.mbr_id=b.mbr_id
left join (select mbr_id from yesterday_mbr) c  on a.mbr_id = c.mbr_id
WHERE c.mbr_id IS NULL
)
    -- SELECT *
    -- FROM 
    --     yesterday_mbr
    -- UNION ALL 
SELECT *
FROM today_mbr