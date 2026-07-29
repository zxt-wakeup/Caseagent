--odps sql 
--********************************************************************--
--创建时间:2026-04-17 10:23:10
--创建者:童尧-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH check_material_ext AS 
    (
    SELECT  
        CASE 
            WHEN a.data_id LIKE '%_bak' THEN SUBSTRING(a.data_id, 1, LENGTH(a.data_id) - 4)
            ELSE a.data_id
        END AS data_id,
        check_id,
        business_type,
        source_code,
        CASE 
            WHEN a.version LIKE '%_bak' THEN SUBSTRING(a.version, 1, LENGTH(a.version) - 4)
            ELSE a.version
        END AS version,
        status,
        check_status,
        recommendnum1,
        recommendunit,
        deliver_date,
        turnover_days
    FROM argo_2.src_ieos_order_recommend_check_material_ext_df a
    WHERE ds = CONCAT('${today}', '23')
    -- WHERE ds = MAX_PT('argo_2.src_ieos_order_recommend_check_material_ext_df')
        AND a.version LIKE '${today}110000%'

)


,business_version AS 
    (
    SELECT 
        id
        ,business_version
    FROM argo_2.src_ieos_order_recommend_check_df
    WHERE ds = CONCAT('${today}', '23')
)

,result AS
    (
    SELECT 
        a.data_id,
        a.check_id,
        a.business_type,
        a.source_code,
        a.version,
        a.status,
        a.check_status,
        a.recommendnum1,
        a.recommendunit,
        a.deliver_date,
        a.turnover_days,
        b.business_version
    FROM check_material_ext a
    LEFT JOIN business_version b
    ON a.check_id = b.id
)

INSERT OVERWRITE TABLE argo_2.dwd_seal_stock_check_trans_df PARTITION (ds = '${todayhh}')
SELECT *
FROM result
;

-- CREATE TABLE IF NOT EXISTS argo_2.dwd_seal_stock_check_trans_df
--             (
--                 data_id        STRING   COMMENT '唯一主键',
--                 check_id       BIGINT   COMMENT '核查ID',
--                 business_type      STRING   COMMENT '是否直送',
--                 source_code        STRING   COMMENT '蜀海SKU',
--                 version        STRING   COMMENT '版本号',
--                 status         BIGINT   COMMENT '数据状态 0:无问题、1:缺少上游必要数据、2:没算出来，但是是正常的、3:缺上游入参但是不影响计算',
--                 check_status       BIGINT   COMMENT '核查状态 0:待核查、2:已核查',
--                 recommendnum1      DECIMAL(38,18)   COMMENT '推荐数量',
--                 recommendunit      STRING   COMMENT '推荐单位',
--                 deliver_date       STRING   COMMENT '预计交货日期',      
--                 turnover_days      DECIMAL(38,18)  COMMENT '周转天数',
--                 business_version   BIGINT   COMMENT '版本类型 1：VERSION_1（开货工作台），2：VERSION_2（核查工作台）'          
--             ) 
-- COMMENT '海豹回抽的核查数据（包含运营核查和中台核查）'
-- PARTITIONED BY(ds STRING);


