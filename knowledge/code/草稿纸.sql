-- 
CREATE TABLE IF NOT EXISTS alg_prd.ai_markting_auto_update_activity(
	    send_time STRING COMMENT '发送时间',
    strategy_name STRING COMMENT '策略名称',
    channel STRING COMMENT '渠道',
    group_name STRING COMMENT '分组',
    crowd_package_id STRING COMMENT '人群包ID',
    activity_id STRING COMMENT '活动ID',
    coupon_id STRING COMMENT '券ID',
    store_reason STRING COMMENT '到店理由') 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('columnar.nested.type'='true',
         'comment'='私域活动数据') 
LIFECYCLE 365;


---
select * from uat.ai_markting_auto_linshi1 where ds='20251107';

---
WITH ai_sale_advertising_A0922 AS (
    SELECT  
        mbr_id,
        ds,
        id
    FROM (
        SELECT  
            a.id,
            COALESCE(b.mbr_id, a.mbr_id) AS mbr_id, -- 优先取关联后的mbr_id
            a.ds
        FROM (
            SELECT  
                di.id,
                di.mbr_id,
                di.ds
            FROM udi.ods_cdp_segmentations_detail_di_new di
            WHERE di.ds = 20251106
                AND di.id IN (1019557, 1019558, 1019559, 1019560, 1019578)
        ) a
        LEFT JOIN (
            SELECT  
                mbr_id,
                unionid
            FROM cmdm.dim_mbr_private_basic
            WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
            GROUP BY mbr_id, unionid -- 确保唯一性
        ) b ON a.mbr_id = b.unionid
    ) 
    GROUP BY mbr_id, ds, id
),
table1 AS (
    SELECT  
        a.mbr_id,
        a.ds,
        a.id,
        SUM(IF(c.mbr_id IS NOT NULL, 1, 0)) AS consume_times
    FROM ai_sale_advertising_A0922 a
    LEFT JOIN (
        SELECT *
        FROM edw_prd.dws_mbr_pos_bill_di
        WHERE ds > 20251104
    ) c ON a.mbr_id = c.mbr_id
        AND TO_DATE(c.ds, 'yyyymmdd') >= TO_DATE(a.ds, 'yyyymmdd') -- 发券日开始
        AND TO_DATE(c.ds, 'yyyymmdd') <= DATEADD(TO_DATE(a.ds, 'yyyymmdd'), 6, 'dd')
    GROUP BY a.mbr_id, a.ds, a.id
)
SELECT  
    ds,
    id,
    SUM(consume_times) as consume_time,
    SUM(IF(consume_times != 0, 1, 0)) as consume_human,
    round(SUM(consume_times) / SUM(IF(consume_times != 0, 1, 0)),3) as 人均,
    COUNT(1) as 总人数,
    ROUND(SUM(consume_times) / COUNT(1), 6) as 召回率单,
    ROUND(SUM(IF(consume_times != 0, 1, 0)) / COUNT(1), 6) as 召回率人
FROM table1
GROUP BY ds, id;