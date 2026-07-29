--odps sql 
--********************************************************************--
--创建时间:2026-02-06 13:45:04
--创建者:童尧-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH real_data_channel AS 
    (
    SELECT
        a.busi_date AS data_time,
        b.ts_store_code AS store_code,
        b.store_name AS store_name,
        b.type AS type,
        a.order_channel AS order_channel,
        SUM(a.trade_num) AS real_order,
        a.ds AS ds
    FROM
        uds.ads_trd_krywm_store_bill_sum_di a
    LEFT JOIN (
                    select
                    t.*
                    from
                    (
                        select
                        *,
                        row_number() over (
                            partition by plat_code
                        ) as rn
                        from
                        uds.ads_feishu_manual_pub_store_map_info_df
                    ) t
                    where
                    t.rn = 1
                ) b 
    ON a.kry_store_id = b.plat_code
    WHERE a.ds>='${bizone}'
            AND a.ds<='${bizdate}'
            AND b.type IN ('大火锅','下饭菜','拌饭')
            AND NOT (
                        NVL(b.store_name, '-') = '-'
                        AND NVL(b.ts_store_code, '-') = '-'
                    )
            AND a.order_channel IN ('美团','京东','饿了么')
    GROUP BY a.ds, a.busi_date,b.store_name,b.ts_store_code, b.type, a.order_channel
)

,real_data_all AS 
    (
    SELECT
        a.busi_date AS data_time,
        b.ts_store_code AS store_code,
        b.store_name AS store_name,
        b.type AS type,
        '合计' AS order_channel,
        SUM(a.trade_num) AS real_order
        ,a.ds AS ds
    FROM
        uds.ads_trd_krywm_store_bill_sum_di a
    LEFT JOIN (
                    select
                    t.*
                    from
                    (
                        select
                        *,
                        row_number() over (
                            partition by plat_code
                        ) as rn
                        from
                        uds.ads_feishu_manual_pub_store_map_info_df
                    ) t
                    where
                    t.rn = 1
                ) b 
    ON a.kry_store_id = b.plat_code
    WHERE a.ds>='${bizone}'
            AND a.ds<='${bizdate}'
            AND b.type IN ('大火锅','下饭菜','拌饭')
            AND NOT (
                        NVL(b.store_name, '-') = '-'
                        AND NVL(b.ts_store_code, '-') = '-'
                    )
            AND a.order_channel IN ('美团','京东','饿了么')
    GROUP BY a.ds, a.busi_date,b.store_name,b.ts_store_code, b.type
)


,store_info AS 
    (
    SELECT DISTINCT
        stand_store_id AS store_code,
        store_name
    FROM udi.src_supply_td_shop_hf
    WHERE pt = (SELECT MAX(pt) FROM udi.src_supply_td_shop_hf)
)

,real_data_channel_new AS 
    (
    SELECT 
        a.data_time,
        NVL(a.store_code,b.store_code) AS store_code,
        a.store_name,
        a.type,
        a.order_channel,
        a.real_order,
        a.ds AS ds
    FROM 
        real_data_channel a
    LEFT JOIN store_info b
    ON a.store_name = b.store_name
)

,real_data_all_new AS 
    (
    SELECT 
        a.data_time,
        NVL(a.store_code,b.store_code) AS store_code,
        a.store_name,
        a.type,
        a.order_channel,
        a.real_order,
        a.ds AS ds
    FROM 
        real_data_all a
    LEFT JOIN store_info b
    ON a.store_name = b.store_name
)



INSERT OVERWRITE TABLE alg_prd.ods_forecast_takeout_basedata_di PARTITION (ds)
SELECT *
FROM real_data_channel_new
UNION ALL
SELECT *
FROM real_data_all_new
;

-- CREATE TABLE IF NOT EXISTS alg_prd_dev.ods_forecast_takeout_basedata_di
--             (
--                 data_time        STRING   COMMENT '营业日期',
--                 store_code       STRING   COMMENT '门店CODE',
--                 store_name       STRING   COMMENT '门店名称',
--                 type             STRING   COMMENT '业务类型',
--                 order_channel    STRING   COMMENT '订单渠道',
--                 real_order       DOUBLE   COMMENT '订单数'
--             ) 
-- COMMENT '外卖订单数据'
-- PARTITIONED BY(ds STRING);
