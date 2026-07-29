--odps sql 
--********************************************************************--
--创建时间:2025-04-25 19:05:40
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
WITH InvoiceStats AS (
    SELECT 
        t0.*,
        t1.invoice_amt,
        t2.gmf_mc
    FROM 
        (
            -- 账单交易表，筛选出相关字段和条件
            SELECT 
                a.*, 
                b.store_no
            FROM 
                (
                    SELECT DISTINCT 
                        ds,
                        store_code,
                        store_name,
                        mbr_id,
                        bill_no,
                        time_region,
                        pos_id,
                        NVL(person_cou, 0) AS person_cou -- 如果 person_cou 为空，返回 0
                    FROM edw_prd.dwd_trd_pos_bill_di
                    WHERE 
                        ds >= '20250101'
                        AND pay_status = '2' -- 支付状态为 2，表示成功支付
                        AND store_type = '大陆' -- 仅限大陆的门店
                        AND busi_table_cou > 0 -- 限制账单锅底数
                ) a
            JOIN 
                (
                    -- 门店基本信息表，获取门店相关信息
                    SELECT DISTINCT 
                        store_code,
                        store_name,
                        city_name,
                        manager_region_name,
                        store_no
                    FROM cmdm.dim_pub_store_basic 
                    WHERE ds = MAX_PT('cmdm.dim_pub_store_basic') -- 获取最新的有效门店数据
                ) b 
            ON a.store_code = b.store_code -- 通过门店代码连接
        ) t0 
    JOIN 
        (
            -- 发票数据，选择最近的开票数据
            SELECT 
                id,
                store_id,
                bill_no, --账单编码
                expense_id,
                receipt_amt,
                invoice_amt, -- 开票金额
                REPLACE(SUBSTR(settle_date, 1, 10), '-', '') AS ds_new
            FROM udi.ods_trade_invoice_bill_df
            WHERE 
                ds = '20250424'
                AND dr = 0 -- 数据有效
                AND REPLACE(SUBSTR(settle_date, 1, 10), '-', '') >= '20250101' -- 选择指定日期后的开票数据
        ) t1 
    ON t0.store_no = t1.store_id AND t0.bill_no = t1.bill_no -- 通过 store_no 和 bill_no 关联
    JOIN 
        (
            -- 发票抬头信息，筛选出企业类型发票数据
            SELECT DISTINCT 
                store_id,
                expense_id,
                status,
                title_type,
                CASE 
                    WHEN title_type = 0 THEN '企业' -- 发票抬头类型 0 表示企业
                    WHEN title_type = 1 THEN '个人' -- 发票抬头类型 1 表示个人
                    ELSE '其他' -- 其他类型
                END AS 发票抬头类型,
                gmf_mc, -- 购买方名称
                gmf_nsrsbh -- 购买方纳税人识别号
                amount -- 开票金额
            FROM udi.ods_trade_pad_invoice_head_df
            WHERE 
                ds = '20250424'
                AND status = 1 -- 只考虑开票成功的记录
                AND dr = 0 -- 数据有效
                AND title_type = 0 -- 发票抬头类型为企业
        ) t2  
    ON t1.expense_id = t2.expense_id -- 通过 expense_id 关联
)
SELECT 
    gmf_mc,count(distinct a.mbr_id) mbr_id_cnt
FROM InvoiceStats a
-- INNER JOIN alg_prd_dev.ods_alg_test_user b 
-- ON a.mbr_id = b.mbr_id
-- WHERE b.ds=MAX_PT('alg_prd_dev.ods_alg_test_user')
GROUP BY gmf_mc
HAVING mbr_id_cnt>30

-- SELECT 
--     a.mbr_id,count(distinct gmf_mc) gmf_mc_cnt
-- FROM InvoiceStats a
-- INNER JOIN alg_prd_dev.ods_alg_test_user b 
-- ON a.mbr_id = b.mbr_id
-- WHERE b.ds=MAX_PT('alg_prd_dev.ods_alg_test_user')
-- GROUP BY a.mbr_id
-- HAVING gmf_mc_cnt>5

-- CREATE TABLE IF NOT EXISTS alg_prd_dev.ods_alg_test_user(
-- 	mbr_id STRING COMMENT ''
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='');