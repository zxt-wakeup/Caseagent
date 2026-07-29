-- create table if not exists ads_mbr_tripartite_coupon_activity_df (
--     range_type                  STRING COMMENT '日期维度',
--     range_date                  DATETIME COMMENT '日期值',
--     range_value                 STRING COMMENT '日期分区值，天维度格式为yyyymmdd',
--     channel                     STRING COMMENT '渠道',
--     etl_time                    DATETIME COMMENT '数据更新时间',
--     update_status               STRING COMMENT '是否更新',

--     activity_name               STRING COMMENT '活动名称原始值',
--     activity_org                STRING COMMENT '活动归属组织，例如增长中心-品牌营销部-运营组',
--     activity_type               STRING COMMENT '活动类型或报名方式，例如门店报名',
--     activity_detail             STRING COMMENT '具体活动名称，例如抖音-170抵200工作日闲时代金券',

--     store_code                  STRING COMMENT '映射后的当前门店编码',
--     pos_store_id                STRING COMMENT 'POS门店ID',
--     store_name                  STRING COMMENT '映射表门店名称',

--     country_name                STRING COMMENT '国家',
--     province_name               STRING COMMENT '省份',
--     city_name                   STRING COMMENT '城市',
--     store_nickname              STRING COMMENT '店铺别名',
--     store_no                    STRING COMMENT '店铺ID',
--     store_city_name             STRING COMMENT '门店名称中城市',
 
--     template_id                 STRING COMMENT '券模板ID/三方券模板ID',
--     template_type               STRING COMMENT '券模板类型，当前筛选为兑换券',
--     effective_start_date        STRING COMMENT '券模板有效开始日期/yyyymmdd',
--     effective_end_date          STRING COMMENT '券模板有效结束日期/yyyymmdd',
--     is_in_coupon_valid_period   STRING COMMENT '是否在券有效期内',

--     package_dish_code           STRING COMMENT '套餐商品编码',
--     package_dish_name           STRING COMMENT '套餐商品名称',
--     package_relate_id           STRING COMMENT '套餐关联ID',
--     sell_price                  DOUBLE COMMENT '售价',
--     origin_price                DOUBLE COMMENT '原价',

--     coupon_num                  BIGINT COMMENT '核销券数',
--     pos_actual_bill_money       DOUBLE COMMENT '账单实付金额',
--     pos_origin_bill_money       DOUBLE COMMENT '账单原始金额',
--     hx_mbr_num                  BIGINT COMMENT '核销用户数',
--     hx_pos_num                  BIGINT COMMENT '核销订单数',
--     hx_new_mbr                  BIGINT COMMENT '核销新客',

--     ch_person_num_30days        BIGINT COMMENT '30天促活人数',
--     ch_person_num_30_90days     BIGINT COMMENT '30到90天促活人数',
--     ch_person_num_90_180days    BIGINT COMMENT '90到180天促活人数',
--     ch_person_num_180days       BIGINT COMMENT '180天以上促活人数'
-- )
-- PARTITIONED BY (ds STRING)
-- STORED AS ALIORC
-- TBLPROPERTIES (
--     'columnar.nested.type'='true',
--     'comment'='用增品牌营销三方券营销活动明细表'
-- );

SET odps.sql.type.system.odps2 = true;

WITH valid_template_product AS (
    -- 查询区间内有效的兑换券模板商品映射，粒度：template_id + item_code
    SELECT DISTINCT
        template_id,
        template_type,
        item_code,
        item_name,
        TO_CHAR(effective_start_time, 'yyyymmdd') AS effective_start_date,
        TO_CHAR(effective_end_time, 'yyyymmdd') AS effective_end_date
    FROM uds.ads_mbr_dish_coupon_template_info_df
    WHERE ds = max_pt('uds.ads_mbr_dish_coupon_template_info_df')
      AND TO_CHAR(effective_start_time, 'yyyymmdd') <= '${bizdate}'
      AND TO_CHAR(effective_end_time, 'yyyymmdd') >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -${month_cnt}, 'mm'), 'yyyymmdd')
      AND channel <> '其他'
      AND template_type = '兑换券'
),



org_mapping AS (
    -- 门店编码映射：用于给三方券主表补充 pos_store_id
    SELECT
        store_code,
        store_old_code,
        pos_store_id,
        store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
),

coupon_base AS (
    -- 三方券营销活动核销明细
    SELECT
        a.range_type,
        TO_DATE(a.range_value, 'yyyymmdd') AS range_date,
        a.range_value,
        a.channel,
        a.etl_time,
        IF(
            TO_CHAR(a.etl_time, 'yyyymmdd') = TO_CHAR(current_date(), 'yyyymmdd'),
            '已更新',
            '未更新'
        ) AS update_status,

        a.activity_name,
        SPLIT(a.activity_name, '->')[0] AS activity_org,
        SPLIT(a.activity_name, '->')[1] AS activity_type,
        SPLIT(a.activity_name, '->')[2] AS activity_detail,

        NVL(m1.store_code, m2.store_code) AS store_code,
        NVL(m1.pos_store_id, m2.pos_store_id) AS pos_store_id,
        NVL(m1.store_name, m2.store_name) AS store_name,
        a.template_id,
        a.sell_price,
        a.origin_price,
        a.coupon_num,
        a.pos_actual_bill_money,
        a.pos_origin_bill_money,
        a.hx_mbr_num,
        a.hx_pos_num,
        a.hx_new_mbr,
        a.ch_person_num_30days,
        a.ch_money_30days,
        a.ch_person_num_30_90days,
        a.ch_money_30_90days,
        a.ch_person_num_90_180days,
        a.ch_money_90_180days,
        a.ch_person_num_180days,
        a.ch_money_180days,
        a.busi_table_num_weight,
        a.table_num_assess_weight,
        a.busi_table_cou_weight
    FROM uds.ads_mbr_tripartite_coupon_df a
    LEFT JOIN org_mapping m1
        ON a.store_code = m1.store_code
    LEFT JOIN org_mapping m2
        ON a.store_code = m2.store_old_code
    WHERE a.ds = max_pt('uds.ads_mbr_tripartite_coupon_df')
      AND a.range_type = '天维度'
      AND a.range_value <= '${bizdate}'
      AND a.range_value >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -${month_cnt}, 'mm'), 'yyyymmdd')
      AND a.activity_name IS NOT NULL
      AND TRIM(a.activity_name) <> ''
      AND NVL(m1.pos_store_id, m2.pos_store_id) <> '\N'
      AND a.activity_name LIKE '%增长中心-品牌营销部-运营组%'
      AND a.channel <> '非三方渠道'
      AND EXISTS (SELECT 1 FROM valid_template_product v WHERE a.template_id = v.template_id)
),

grant_store AS (
    -- 门店授权 / 管理信息
    SELECT
        pos_store_id,
        store_code,
        country_name,
        province_name,
        city_name,
        store_nickname,
        store_no,
        manager_id,
        manager_name,
        store_city_name,
        manager_region_id,
        manager_region_name
    FROM uds.ads_pub_grant_store_df
    WHERE ds = max_pt('uds.ads_pub_grant_store_df')
),

package_dish AS (
    -- 套餐 / 商品包信息：shop_id = pos_store_id，dish_code = item_code
    SELECT
        shop_id,
        dish_code AS package_dish_code,
        dish_name AS package_dish_name,
        relate_id AS package_relate_id
    FROM udi.ods_pcm_pro_dish_df
    WHERE ds = '${bizdate}'
      AND dr = 'N'
      AND dish_type = '4'
      AND dish_code IN (
          SELECT item_code
          FROM valid_template_product
      )
    GROUP BY
        shop_id,
        dish_code,
        dish_name,
        relate_id
)

INSERT OVERWRITE TABLE argo_2.ads_mbr_tripartite_coupon_activity_df PARTITION (ds='${bizdate}')

SELECT
    cb.range_type,                  -- 日期维度，当前筛选为天维度
    cb.range_date,                  -- 日期值，date 类型，由 range_value 转换而来
    cb.range_value,                 -- 日期分区值，格式 yyyymmdd
    cb.channel,                     -- 三方券渠道
    cb.etl_time,                    -- 源数据更新时间
    cb.update_status,               -- 数据更新状态：已更新 / 未更新

    cb.activity_name,               -- 活动名称原始值
    cb.activity_org,                -- 活动归属组织，
    cb.activity_type,               -- 活动类型 / 报名方式，
    cb.activity_detail,             -- 具体活动名称，

    cb.store_code,                  -- 门店编码，已通过新旧门店编码映射处理
    cb.pos_store_id,                -- POS 门店 ID，用于关联门店及套餐商品信息
    cb.store_name,                  -- 门店名称，来自组织映射表

    gr.country_name,                -- 国家
    gr.province_name,               -- 省份
    gr.city_name,                   -- 城市
    gr.store_nickname,              -- 门店简称 / 店铺别名
    gr.store_no,                    -- 店铺 ID / 门店编号
    gr.store_city_name,             -- 门店名称中的城市信息

    cb.template_id,                 -- 券模板 ID / 三方券模板 ID
    tp.template_type,               -- 券模板类型，当前筛选为兑换券
    tp.effective_start_date,        -- 券模板有效开始日期，格式 yyyymmdd
    tp.effective_end_date,          -- 券模板有效结束日期，格式 yyyymmdd
    CASE 
        WHEN cb.range_value BETWEEN tp.effective_start_date AND tp.effective_end_date 
        THEN '1' 
        ELSE '0' 
    END AS is_in_coupon_valid_period, -- 是否在券有效期内
    pd.package_dish_code,           -- 套餐商品编码，对应模板表 item_code / 套餐表 dish_code
    pd.package_dish_name,           -- 套餐商品名称
    pd.package_relate_id,           -- 套餐关联 ID，来自套餐商品表 relate_id

    cb.sell_price,                  -- 售价
    cb.origin_price,                -- 原价
    cb.coupon_num,                  -- 核销券数，可用于模型标签或目标变量
    cb.pos_actual_bill_money,       -- POS 账单实付金额
    cb.pos_origin_bill_money,       -- POS 账单原始金额
    cb.hx_mbr_num,                  -- 核销会员数 / 核销用户数
    cb.hx_pos_num,                  -- 核销 POS 订单数
    cb.hx_new_mbr,                  -- 核销新会员数 / 新客数
    cb.ch_person_num_30days,        -- 30 天内促活人数
    cb.ch_person_num_30_90days,     -- 30 到 90 天促活人数
    cb.ch_person_num_90_180days,    -- 90 到 180 天促活人数
    cb.ch_person_num_180days        -- 180 天以上促活人数

FROM coupon_base cb

-- 通过 template_id 补三方商品映射
LEFT JOIN valid_template_product tp
    ON cb.template_id = tp.template_id

-- 通过 pos_store_id 补门店管理信息
LEFT JOIN grant_store gr
    ON cb.pos_store_id = gr.pos_store_id

INNER JOIN package_dish pd
    ON cb.pos_store_id = pd.shop_id
   AND tp.item_code = pd.package_dish_code
;

