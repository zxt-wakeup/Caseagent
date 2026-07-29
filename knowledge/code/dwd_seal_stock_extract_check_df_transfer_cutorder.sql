insert OVERWRITE TABLE  alg_prd.dwd_seal_stock_extract_check_df_transfer partition(hs='${todayhh10}',type='cutorder')
SELECT    
    CASE 
        WHEN a.data_id LIKE '%_bak' THEN SUBSTRING(a.data_id, 1, LENGTH(a.data_id) - 4)
        ELSE a.data_id
    END AS data_id,
        business_type,
        source_code,
        status,
        CASE 
        WHEN a.version LIKE '%_bak' THEN SUBSTRING(a.version, 1, LENGTH(a.version) - 4)
        ELSE a.version
    END AS version,
        check_status,
        recommendnum1,
        recommendunit,
        deliver_date,
        '' as primary_cause,
        '' as secondary_cause,
        '' as is_sell_out,
        remark as notes,
        '' as check_result,
        '' as sheet_token,
        '' as sheet_id
FROM    alg_prd.src_inspected_seals_pull_back a 
WHERE   hs = '${todayhh10}' -- 应该是17点的分区
AND     SUBSTR(version,1,8) = '${bizdate}' 
--and version in (select max(version) from alg_prd.ads_algo_material_recommend_check_df b where b.ds= CONCAT('${bizdate}','14') GROUP BY version)
AND (
        -- 原始version匹配
        version IN (
            SELECT MAX(version) 
            FROM alg_prd.ads_algo_material_recommend_check_df b 
            WHERE b.ds = CONCAT('${today}', '14')
            GROUP BY version
        )
        OR 
        -- 处理version_bak格式：去掉后缀后匹配
        SUBSTRING(version, 1, LENGTH(version) - 4) IN (
            SELECT MAX(version) 
            FROM alg_prd.ads_algo_material_recommend_check_df b 
            WHERE b.ds = CONCAT('${today}', '14')
            GROUP BY version
        ) 
    )
;

--  SUBSTR(version,9,2) = '15'; --- 早截单前一天15点的版本 
-- 2.25修改为早截单前一天14点的版本

insert OVERWRITE TABLE  alg_prd_dev.dwd_seal_stock_extract_check_df_transfer partition(hs='${todayhh10}',type='cutorder')
SELECT    
    CASE 
        WHEN a.data_id LIKE '%_bak' THEN SUBSTRING(a.data_id, 1, LENGTH(a.data_id) - 4)
        ELSE a.data_id
    END AS data_id,
        business_type,
        source_code,
        status,
        CASE 
        WHEN a.version LIKE '%_bak' THEN SUBSTRING(a.version, 1, LENGTH(a.version) - 4)
        ELSE a.version
    END AS version,
        check_status,
        recommendnum1,
        recommendunit,
        deliver_date,
        '' as primary_cause,
        '' as secondary_cause,
        '' as is_sell_out,
        remark as notes,
        '' as check_result,
        '' as sheet_token,
        '' as sheet_id
FROM    alg_prd.src_inspected_seals_pull_back a 
WHERE   hs = '${todayhh10}' -- 应该是17点的分区
AND     SUBSTR(version,1,8) = '${bizdate}' 
AND (
        -- 原始version匹配
        version IN (
            SELECT MAX(version) 
            FROM alg_prd_dev.ads_algo_material_recommend_check_df b 
            WHERE b.ds = CONCAT('${today}', '99')
            GROUP BY version
        )
        OR 
        -- 处理version_bak格式：去掉后缀后匹配
        SUBSTRING(version, 1, LENGTH(version) - 4) IN (
            SELECT MAX(version) 
            FROM alg_prd_dev.ads_algo_material_recommend_check_df b 
            WHERE b.ds = CONCAT('${today}', '99')
            GROUP BY version
        ) 
    )
;
