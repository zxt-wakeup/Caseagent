-- https://dqc-cn-beijing.data.aliyun.com/?defaultProjectId=64010#/rule/list  看看这里面 dws_mbr_rfm_mf 的两个校验，就这样的，校验不通过报警
-- dws_mbr_belong_df   dws_mbr_bill_df   dws_mbr_score_growth_df dws_mbr_store_bill_mi.  dwd_mbr_score_detail_di
-- dws_mbr_belong_df
SELECT  COUNT(1)
FROM    edw_prd.dws_mbr_belong_df
WHERE   ds = MAX_PT('edw_prd.dws_mbr_belong_df')
;

SELECT  COUNT(1)
FROM    edw_prd.dws_mbr_belong_df
WHERE   ds = MAX_PT('edw_prd.dws_mbr_belong_df')
AND     (
            mbr_id IS NULL
            OR      mbr_id = ''
)
;

-- dws_mbr_bill_df
-- 数据量校验
SELECT  COUNT(1)
FROM    edw_prd.dws_mbr_bill_df
WHERE   ds = MAX_PT('edw_prd.dws_mbr_bill_df')
;

-- 空值校验
SELECT  COUNT(1)
FROM    edw_prd.dws_mbr_bill_df
WHERE   ds = MAX_PT('edw_prd.dws_mbr_bill_df')
AND     (
            mbr_id IS NULL
            OR      mbr_id = ''
)
;

-- dws_mbr_score_growth_df
-- 数据量校验
SELECT  COUNT(1)
FROM    edw_prd.dws_mbr_score_growth_df
WHERE   ds = MAX_PT('edw_prd.dws_mbr_score_growth_df')
;

-- 空值校验
SELECT  COUNT(1)
FROM    edw_prd.dws_mbr_score_growth_df
WHERE   ds = MAX_PT('edw_prd.dws_mbr_score_growth_df')
AND     (
            mbr_id IS NULL
            OR      mbr_id = ''
)
;


-- dws_mbr_store_bill_mi
-- 数据量校验
SELECT  COUNT(1)
FROM    edw_prd.dws_mbr_store_bill_mi
WHERE   ms = MAX_PT('edw_prd.dws_mbr_store_bill_mi')
;

-- 空值校验
SELECT  COUNT(1)
FROM    edw_prd.dws_mbr_store_bill_mi
WHERE   ms = MAX_PT('edw_prd.dws_mbr_store_bill_mi')
AND     (
            mbr_id IS NULL
            OR      mbr_id = ''
)
;

-- dwd_mbr_score_detail_di
-- 数据量校验
SELECT  COUNT(1)
FROM    edw_prd.dwd_mbr_score_detail_di
WHERE   ds = MAX_PT('edw_prd.dwd_mbr_score_detail_di')
;

-- 空值校验
SELECT  COUNT(1)
FROM    edw_prd.dwd_mbr_score_detail_di
WHERE   ds = MAX_PT('edw_prd.dwd_mbr_score_detail_di')
AND     (
            mbr_id IS NULL
            OR      mbr_id = ''
)
;