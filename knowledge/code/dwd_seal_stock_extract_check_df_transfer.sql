--@exclude_input=argo_2.dwd_algo_material_recommend_check_df
--odps sql 
--********************************************************************--
--创建时间:2026-01-12 14:19:45
--创建者:李杰-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- CREATE TABLE IF NOT EXISTS argo_2.dwd_seal_stock_extract_check_df_transfer(
-- 	data_id STRING COMMENT '主键',
-- 	 bussiness_type STRING COMMENT '是否直送',
-- 	 source_code STRING COMMENT '蜀海sku',
-- 	 `status` STRING COMMENT '状态码',
-- 	 `version` STRING COMMENT '版本号',
-- 	 check_status STRING COMMENT '核查状态',
-- 	 recommend STRING COMMENT '最终值',
-- 	 recommend_unit STRING COMMENT '推荐单位',
-- 	 deliver_date STRING COMMENT '预计交货日期',
-- 	 primary_cause STRING COMMENT '一级原因',
-- 	 secondary_cause STRING COMMENT '二级原因',
-- 	 is_sell_out STRING COMMENT '是否售罄',
-- 	 notes STRING COMMENT '备注',
-- 	 check_result STRING COMMENT '核查结果',
-- 	 sheet_token STRING,
-- 	 sheet_id STRING
-- ) 
-- PARTITIONED BY (ds STRING,
-- 	 `type` STRING)
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='海豹数据回抽后，转成该标准数据');


insert OVERWRITE TABLE argo_2.dwd_seal_stock_extract_check_df_transfer partition(ds='${todayhh17}',type='experiment01')
SELECT
    CASE 
        WHEN a.data_id LIKE '%_bak' THEN SUBSTRING(a.data_id, 1, LENGTH(a.data_id) - 4)
        ELSE a.data_id
    END AS data_id,
    business_type,
    source_code,
    status,
    -- 处理version字段：如果后缀有_bak则删除
    CASE 
        WHEN a.version LIKE '%_bak' THEN SUBSTRING(a.version, 1, LENGTH(a.version) - 4)
        ELSE a.version
    END AS version,
    check_status,
    recommendnum1,
    recommendunit,
    deliver_date,
    '' AS primary_cause,
    '' AS secondary_cause,
    '' AS is_sell_out,
    remark AS notes,
    '' AS check_result,
    '' AS sheet_token,
    '' AS sheet_id
FROM argo_2.src_inspected_seals_pull_back_df a
WHERE 
    ds = '${todayhh17}'  -- 17点的分区
    AND (
        -- 原始version匹配
        version IN (
            SELECT MAX(version) 
            FROM argo_2.dwd_algo_material_recommend_check_df b 
            WHERE b.ds = CONCAT('${today}', '11')
            GROUP BY version
        )
        OR 
        -- 处理version_bak格式：去掉后缀后匹配
        SUBSTRING(version, 1, LENGTH(version) - 4) IN (
            SELECT MAX(version) 
            FROM argo_2.dwd_algo_material_recommend_check_df b 
            WHERE b.ds = CONCAT('${today}', '11')
            GROUP BY version
        ) 
    );



























