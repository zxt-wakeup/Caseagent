--odps sql 
--********************************************************************--
--创建时间:2025-03-07 14:35:50
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


INSERT OVERWRITE TABLE alg_prd.ads_jxc_scm_shop_intelligence_df PARTITION (ds = '${bizdate}')
SELECT id,
        type,
        keyword,
        context,
        province,
        city,
        address,
        occurrence_date,
        shop_id,
        create_time
FROM (
    SELECT id,
        type,
        keyword,
        context,
        province,
        city,
        address,
        occurrence_date,
        shop_id,
        create_time
        ,ROW_NUMBER() OVER (PARTITION BY SUBSTR(occurrence_date,1,10),city,address,keyword ORDER BY city DESC,address DESC) rn
    FROM alg_prd.src_jxc_scm_shop_intelligence_df
    WHERE ds = '${bizdate}'
    AND shop_id IS NOT NULL
    AND shop_id <> ''
    AND replace(SUBSTR(create_time,1,10),'-','') <= '${bizdate}'
    AND replace(SUBSTR(create_time,1,10),'-','') = replace(SUBSTR(occurrence_date,1,10),'-','')
)
WHERE rn = 1
UNION 
SELECT id,
       type,
       keyword,
       context,
       province,
       city,
       address,
       occurrence_date,
       shop_id,
       create_time
FROM alg_prd.src_jxc_scm_shop_intelligence_df
WHERE ds = '${bizdate}'
  AND replace(SUBSTR(create_time,1,10),'-','') > '${bizdate}'
    AND shop_id IS NOT NULL
    AND shop_id <> ''
;