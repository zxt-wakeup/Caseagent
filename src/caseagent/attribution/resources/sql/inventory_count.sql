-- ============================================================
-- 参数说明
-- ${start_date}    ：盘点开始日期，格式 YYYYMMDD
-- ${end_date}      ：盘点结束日期，格式 YYYYMMDD
-- ${shop_filter}   ：门店过滤条件，例如 shop_name = '深圳六十二店'
-- ${material_code} ：物料编码，例如 4059720
-- ============================================================

SELECT
    shop_code,             -- 门店编码
    shop_id,               -- POS门店ID
    shop_name,             -- 门店名称
    material_code,         -- 物料编码
    material_name,         -- 物料名称
    inventory_date,        -- 盘点日期及时间
    create_time,           -- 盘点记录创建/首次提交时间
    sorting_inventory,     -- 实际盘点库存数量
    available_stock,       -- 盘点前可用库存数量
    change_amount,         -- 盘差：盘点数量与盘点前可用库存的差额
    material_unit          -- 物料库存单位
FROM udi.ods_chain_scm_inventory_count_details_df
WHERE ds = MAX_PT(
          'udi.ods_chain_scm_inventory_count_details_df'
      )                    -- 读取盘点明细表的最新数据分区
  AND REPLACE(
          SUBSTR(inventory_date, 1, 10),
          '-',
          ''
      ) BETWEEN '${start_date}' AND '${end_date}'
                           -- 按盘点日期查询闭区间
  AND (${shop_filter})     -- 按门店名称或门店编码过滤
  AND material_code = '${material_code}'
                           -- 按物料编码过滤
ORDER BY
    inventory_date DESC,   -- 盘点时间从近到远排序
    shop_code,             -- 相同时间按门店编码排序
    material_code          -- 相同门店按物料编码排序
LIMIT 20;                  -- 最多返回20条盘点记录
