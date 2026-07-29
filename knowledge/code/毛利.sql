--odps sql 
--********************************************************************--
--创建时间:2026-05-26 15:27:03
--创建者:吴兴宇-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



WITH date_scope AS (
    SELECT
        '20250424' AS start_date,
        '20250430' AS end_date,
        '20260520' AS yesterday,
        '20250424-20250430' AS date_range
),

dish_scope AS (
    SELECT dish_code
    FROM (
        SELECT '90001866' AS dish_code UNION ALL -- 鲜切吊龙
        SELECT '90001871' UNION ALL -- 鲜切嫩肉
        SELECT '90001872' UNION ALL -- 鲜切肥胼
        SELECT '90004293' UNION ALL -- 臻选鲜切牛肥胼
        SELECT '90004294' UNION ALL -- 精选鲜切牛吊龙
        SELECT '90004875' UNION ALL -- 臻选鲜切牛三拼
        SELECT '90004338' UNION ALL -- 畅享鲜切牛三拼
        SELECT '90005387' UNION ALL -- 尊萃鲜切牛三拼
        SELECT '90001875' UNION ALL -- 一次吃全牛肉拼盘

        SELECT '90007851' UNION ALL -- 鲜切肥牛
        SELECT '90007856' UNION ALL -- 窝蛋鲜牛肉
        SELECT '90008060' UNION ALL -- 木姜子鲜牛肉
        SELECT '90004292' UNION ALL -- 优选鲜切嫩牛肉
        SELECT '90008018' UNION ALL -- 双椒鲜牛肉
        SELECT '90007409' UNION ALL -- 孜然鲜切牛肉
        SELECT '90007424' UNION ALL -- 沙姜鲜切牛肉
        SELECT '90004669' UNION ALL -- 烤鲜牛肉串
        SELECT '90002013' UNION ALL -- 鲜牛肉丸
        SELECT '90002014' UNION ALL -- 鲜牛筋丸
        SELECT '90009342' UNION ALL -- 现煎鲜牛肉饼汉堡
        SELECT '90009343' UNION ALL -- 现煎鲜牛肉饼汉堡儿童餐
        SELECT '90007904' UNION ALL -- 现炖牛肉鲜蔬料理
        SELECT '90007905' UNION ALL -- 珍味心肝鲜蔬料理
        SELECT '90008392' UNION ALL -- 牛肉燕麦鲜蔬料理

        SELECT '90001868' UNION ALL -- 鲜切匙肉
        SELECT '90001870' UNION ALL -- 鲜切匙柄
        SELECT '90001874' UNION ALL -- 鲜切牛花趾
        SELECT '90001873' UNION ALL -- 精选鲜切牛雪花
        SELECT '90004495' UNION ALL -- 臻选鲜切牛雪花
        SELECT '90004499' UNION ALL -- 臻选鲜切牛匙柄
        SELECT '90004500' UNION ALL -- 臻选鲜切牛匙肉
        SELECT '90004496' UNION ALL -- 臻选鲜切牛花趾
        SELECT '90004497' UNION ALL -- 臻选鲜切胸口朥
        SELECT '70001216'          -- 鲜切胸口朥
    ) t
),

store_scope AS (
    SELECT store_name
    FROM (
        SELECT '北京七十二店' AS store_name
        UNION ALL SELECT '北京一百店'
        -- UNION ALL SELECT '北京新四十三店'
        -- UNION ALL SELECT '北京一百三十六店'
        -- UNION ALL SELECT '北京八十二店'
        -- UNION ALL SELECT '北京四十五店' 
    ) t
),

profit_base AS (
    SELECT
        store_name,
        dish_code,
        dish_name,
        standard_name,
        actual_cost_price AS unit_cost
    FROM uds.ads_itm_dish_rate_detail_di
    WHERE ds BETWEEN '20260310' AND  '20260525'--(SELECT yesterday FROM date_scope)
      AND actual_gross_profit_rate IS NOT NULL
      AND actual_dish_cost <> 0
      AND actual_cost_price > 0
      AND actual_cost_price < 240
    --and store_name = '北京七十二店'
    --   AND store_name IN (SELECT store_name FROM store_scope)
    --   AND dish_code IN (SELECT dish_code FROM dish_scope)
)
select * from profit_base;
,

profit_std AS (
    -- 门店 + 菜品 + 规格成本
    SELECT
        store_name,
        dish_code,
        standard_name,
        AVG(unit_cost) AS unit_cost
    FROM profit_base
    GROUP BY
        store_name,
        dish_code,
        standard_name
),

profit_dish AS (
    -- 门店 + 菜品成本兜底
    SELECT
        store_name,
        dish_code,
        AVG(unit_cost) AS unit_cost
    FROM profit_base
    GROUP BY
        store_name,
        dish_code
),

sale_detail AS (
    SELECT
        REPLACE(SUBSTR(busi_date, 1, 13), '-', '') AS busi_date,

        shop_id,
        shop_name,
        dish_code,
        dish_unicode,
        dish_name,
        standard_name,

        SUM(NVL(pay_quantity, 0)) AS pay_quantity,
        SUM(NVL(pay_money, 0))    AS pay_money
    FROM udi.ods_pos_rep_dish_sale_shop_df
    WHERE ds = (SELECT end_date FROM date_scope)
      AND REPLACE(SUBSTR(busi_date, 1, 13), '-', '')
          BETWEEN (SELECT start_date FROM date_scope)
              AND (SELECT end_date FROM date_scope)
      AND shop_name IN (SELECT store_name FROM store_scope)
      AND pay_money > 0
      AND dish_name NOT LIKE '%自选料台%'
      AND dish_parent_class <> '套餐'
      AND dish_code IN (SELECT dish_code FROM dish_scope)
    GROUP BY
        REPLACE(SUBSTR(busi_date, 1, 13), '-', ''),
        shop_id,
        shop_name,
        dish_code,
        dish_unicode,
        dish_name,
        standard_name
),

sale_with_cost AS (
    SELECT
        s.busi_date,
        s.shop_id,
        s.shop_name,
        s.dish_code,
        s.dish_unicode,
        s.dish_name,
        s.standard_name,

        s.pay_quantity,
        s.pay_money,

        CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE NULL
        END AS unit_cost,

        s.pay_quantity * CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE 0
        END AS total_cost,

        s.pay_money - s.pay_quantity * CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE 0
        END AS gross_profit_money
    FROM sale_detail s
    LEFT JOIN profit_std ps
        ON s.shop_name = ps.store_name
       AND s.dish_code = ps.dish_code
       AND s.standard_name = ps.standard_name
    LEFT JOIN profit_dish pd
        ON s.shop_name = pd.store_name
       AND s.dish_code = pd.dish_code
),

total_agg AS (
    SELECT
        SUM(pay_quantity) AS pay_quantity,
        SUM(pay_money) AS pay_money,
        SUM(total_cost) AS total_cost,
        SUM(gross_profit_money) AS gross_profit_money,

        CASE
            WHEN SUM(pay_money) = 0 THEN NULL
            ELSE ROUND(SUM(gross_profit_money) / SUM(pay_money), 4)
        END AS gross_profit_rate,

        -- 店日均毛利额 = 总毛利额 / 日期天数 / 门店数
        CASE
            WHEN COUNT(DISTINCT busi_date) = 0
              OR COUNT(DISTINCT shop_id) = 0
            THEN NULL
            ELSE ROUND(
                SUM(gross_profit_money)
                / COUNT(DISTINCT busi_date)
                / COUNT(DISTINCT shop_id),
                2
            )
        END AS avg_store_daily_gross_profit_money,

        COUNT(DISTINCT shop_id) AS shop_cnt,
        COUNT(DISTINCT dish_code) AS dish_cnt,
        COUNT(DISTINCT busi_date) AS day_cnt
    FROM sale_with_cost
)

SELECT
    (SELECT date_range FROM date_scope) AS date_range,  -- 时间区间

    pay_quantity,              -- 总付款数量 / 销量
    pay_money,                 -- 总付款金额 / 总销售额
    gross_profit_money,        -- 总毛利额
    gross_profit_rate,         -- 总毛利率 = 总毛利额 / 总付款金额

    avg_store_daily_gross_profit_money, -- 店日均毛利额 = 总毛利额 / 日期天数 / 门店数

    total_cost,                -- 总成本
    shop_cnt,                  -- 门店数
    dish_cnt,                  -- 菜品数
    day_cnt                    -- 日期天数

FROM total_agg;





select *   FROM uds.ads_itm_dish_rate_detail_di
    WHERE ds BETWEEN '20260410' AND  '20260525'
    and store_name = '北京七十二店'
    and dish_code in (SELECT '90001866' AS dish_code UNION ALL -- 鲜切吊龙
        SELECT '90001871' UNION ALL -- 鲜切嫩肉
        SELECT '90001872' UNION ALL -- 鲜切肥胼
        SELECT '90004293' UNION ALL -- 臻选鲜切牛肥胼
        SELECT '90004294' UNION ALL -- 精选鲜切牛吊龙
        SELECT '90004875' UNION ALL -- 臻选鲜切牛三拼
        SELECT '90004338' UNION ALL -- 畅享鲜切牛三拼
        SELECT '90005387' UNION ALL -- 尊萃鲜切牛三拼
        SELECT '90001875' UNION ALL -- 一次吃全牛肉拼盘

        SELECT '90007851' UNION ALL -- 鲜切肥牛
        SELECT '90007856' UNION ALL -- 窝蛋鲜牛肉
        SELECT '90008060' UNION ALL -- 木姜子鲜牛肉
        SELECT '90004292' UNION ALL -- 优选鲜切嫩牛肉
        SELECT '90008018' UNION ALL -- 双椒鲜牛肉
        SELECT '90007409' UNION ALL -- 孜然鲜切牛肉
        SELECT '90007424' UNION ALL -- 沙姜鲜切牛肉
        SELECT '90004669' UNION ALL -- 烤鲜牛肉串
        SELECT '90002013' UNION ALL -- 鲜牛肉丸
        SELECT '90002014' UNION ALL -- 鲜牛筋丸
        SELECT '90009342' UNION ALL -- 现煎鲜牛肉饼汉堡
        SELECT '90009343' UNION ALL -- 现煎鲜牛肉饼汉堡儿童餐
        SELECT '90007904' UNION ALL -- 现炖牛肉鲜蔬料理
        SELECT '90007905' UNION ALL -- 珍味心肝鲜蔬料理
        SELECT '90008392' UNION ALL -- 牛肉燕麦鲜蔬料理

        SELECT '90001868' UNION ALL -- 鲜切匙肉
        SELECT '90001870' UNION ALL -- 鲜切匙柄
        SELECT '90001874' UNION ALL -- 鲜切牛花趾
        SELECT '90001873' UNION ALL -- 精选鲜切牛雪花
        SELECT '90004495' UNION ALL -- 臻选鲜切牛雪花
        SELECT '90004499' UNION ALL -- 臻选鲜切牛匙柄
        SELECT '90004500' UNION ALL -- 臻选鲜切牛匙肉
        SELECT '90004496' UNION ALL -- 臻选鲜切牛花趾
        SELECT '90004497' UNION ALL -- 臻选鲜切胸口朥
        SELECT '70001216' );



select * from edw_prd.dws_itm_material_cost_detail_df
where ds = 20260525
and shop_name = '北京七十二店'
 and dish_code in (SELECT '90001866' AS dish_code UNION ALL -- 鲜切吊龙
        SELECT '90001871' UNION ALL -- 鲜切嫩肉
        SELECT '90001872' UNION ALL -- 鲜切肥胼
        SELECT '90004293' UNION ALL -- 臻选鲜切牛肥胼
        SELECT '90004294' UNION ALL -- 精选鲜切牛吊龙
        SELECT '90004875' UNION ALL -- 臻选鲜切牛三拼
        SELECT '90004338' UNION ALL -- 畅享鲜切牛三拼
        SELECT '90005387' UNION ALL -- 尊萃鲜切牛三拼
        SELECT '90001875' UNION ALL -- 一次吃全牛肉拼盘

        SELECT '90007851' UNION ALL -- 鲜切肥牛
        SELECT '90007856' UNION ALL -- 窝蛋鲜牛肉
        SELECT '90008060' UNION ALL -- 木姜子鲜牛肉
        SELECT '90004292' UNION ALL -- 优选鲜切嫩牛肉
        SELECT '90008018' UNION ALL -- 双椒鲜牛肉
        SELECT '90007409' UNION ALL -- 孜然鲜切牛肉
        SELECT '90007424' UNION ALL -- 沙姜鲜切牛肉
        SELECT '90004669' UNION ALL -- 烤鲜牛肉串
        SELECT '90002013' UNION ALL -- 鲜牛肉丸
        SELECT '90002014' UNION ALL -- 鲜牛筋丸
        SELECT '90009342' UNION ALL -- 现煎鲜牛肉饼汉堡
        SELECT '90009343' UNION ALL -- 现煎鲜牛肉饼汉堡儿童餐
        SELECT '90007904' UNION ALL -- 现炖牛肉鲜蔬料理
        SELECT '90007905' UNION ALL -- 珍味心肝鲜蔬料理
        SELECT '90008392' UNION ALL -- 牛肉燕麦鲜蔬料理

        SELECT '90001868' UNION ALL -- 鲜切匙肉
        SELECT '90001870' UNION ALL -- 鲜切匙柄
        SELECT '90001874' UNION ALL -- 鲜切牛花趾
        SELECT '90001873' UNION ALL -- 精选鲜切牛雪花
        SELECT '90004495' UNION ALL -- 臻选鲜切牛雪花
        SELECT '90004499' UNION ALL -- 臻选鲜切牛匙柄
        SELECT '90004500' UNION ALL -- 臻选鲜切牛匙肉
        SELECT '90004496' UNION ALL -- 臻选鲜切牛花趾
        SELECT '90004497' UNION ALL -- 臻选鲜切胸口朥
        SELECT '70001216' );
;

select * from edw_prd.dws_trd_dish_sale_shop_di
where ds >= 20260510
and store_name = '北京七十二店'
 and dish_code in (SELECT '90001866' AS dish_code UNION ALL -- 鲜切吊龙
        SELECT '90001871' UNION ALL -- 鲜切嫩肉
        SELECT '90001872' UNION ALL -- 鲜切肥胼
        SELECT '90004293' UNION ALL -- 臻选鲜切牛肥胼
        SELECT '90004294' UNION ALL -- 精选鲜切牛吊龙
        SELECT '90004875' UNION ALL -- 臻选鲜切牛三拼
        SELECT '90004338' UNION ALL -- 畅享鲜切牛三拼
        SELECT '90005387' UNION ALL -- 尊萃鲜切牛三拼
        SELECT '90001875' UNION ALL -- 一次吃全牛肉拼盘

        SELECT '90007851' UNION ALL -- 鲜切肥牛
        SELECT '90007856' UNION ALL -- 窝蛋鲜牛肉
        SELECT '90008060' UNION ALL -- 木姜子鲜牛肉
        SELECT '90004292' UNION ALL -- 优选鲜切嫩牛肉
        SELECT '90008018' UNION ALL -- 双椒鲜牛肉
        SELECT '90007409' UNION ALL -- 孜然鲜切牛肉
        SELECT '90007424' UNION ALL -- 沙姜鲜切牛肉
        SELECT '90004669' UNION ALL -- 烤鲜牛肉串
        SELECT '90002013' UNION ALL -- 鲜牛肉丸
        SELECT '90002014' UNION ALL -- 鲜牛筋丸
        SELECT '90009342' UNION ALL -- 现煎鲜牛肉饼汉堡
        SELECT '90009343' UNION ALL -- 现煎鲜牛肉饼汉堡儿童餐
        SELECT '90007904' UNION ALL -- 现炖牛肉鲜蔬料理
        SELECT '90007905' UNION ALL -- 珍味心肝鲜蔬料理
        SELECT '90008392' UNION ALL -- 牛肉燕麦鲜蔬料理

        SELECT '90001868' UNION ALL -- 鲜切匙肉
        SELECT '90001870' UNION ALL -- 鲜切匙柄
        SELECT '90001874' UNION ALL -- 鲜切牛花趾
        SELECT '90001873' UNION ALL -- 精选鲜切牛雪花
        SELECT '90004495' UNION ALL -- 臻选鲜切牛雪花
        SELECT '90004499' UNION ALL -- 臻选鲜切牛匙柄
        SELECT '90004500' UNION ALL -- 臻选鲜切牛匙肉
        SELECT '90004496' UNION ALL -- 臻选鲜切牛花趾
        SELECT '90004497' UNION ALL -- 臻选鲜切胸口朥
        SELECT '70001216' );



    ;



-- 更新表
WITH org_mapping AS (
    -- 门店编码映射：统一补充 pos_store_id
    SELECT
        store_code,
        store_old_code,
        pos_store_id,
        store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
),

dynamic_dish AS (
    SELECT
        t.ds,
        NVL(m1.pos_store_id, m2.pos_store_id) AS shop_id,
        t.store_code AS shop_code,
        MAX(COALESCE(m1.store_name, m2.store_name, t.store_name)) AS shop_name,

        t.dish_code,
        MAX(t.dish_name) AS dish_name,
        MAX(t.dish_unicode) AS dish_unicode,

        MAX(t.task_id) AS task_id,
        MAX(t.task_name) AS task_name,
        MAX(t.task_receive_time) AS task_receive_time,

        -- 动促菜品数量
        SUM(CAST(NVL(t.pay_quantity, 0) AS DOUBLE)) AS sell_num,

        -- 原 SQL 里的 dish_num；如果你想保留“任务量/库存量”口径，可改成 inventory 或 sale_quantity
        SUM(CAST(NVL(t.pay_quantity, 0) AS DOUBLE)) AS dish_num,

        -- 动促最终金额
        SUM(CAST(NVL(t.pay_money, 0) AS DOUBLE)) AS dynamic_promotion_price_money
    FROM edw_prd.dwt_trd_dish_sale_task_shop_di t
    LEFT JOIN org_mapping m1
        ON t.store_code = m1.store_code
    LEFT JOIN org_mapping m2
        ON t.store_code = m2.store_old_code
    WHERE t.ds <= '20260524'
      AND t.ds >= '20260518'
      AND busi_date = ds
      AND t.dish_code IN (
          '90001866','90001871','90001872','90004293','90004294','90004875',
          '90004338','90005387','90001875','90007851','90007856','90008060',
          '90004292','90008018','90007409','90007424','90004669','90002013',
          '90002014','90009342','90009343','90007904','90007905','90008392',
          '90001868','90001870','90001874','90001873','90004495','90004499',
          '90004500','90004496','90004497','70001216'
      )
    GROUP BY
        t.ds,
        NVL(m1.pos_store_id, m2.pos_store_id),
        t.store_code,
        t.dish_code
)

,

dish_result AS (
    SELECT
        ds,
        shop_id,
        shop_code,
        shop_name,
        dish_code,
        dish_name,
        dish_unicode,
        task_id,
        task_name,
        task_receive_time,
        dish_num,
        sell_num,
        dynamic_promotion_price_money
    FROM dynamic_dish
)
,

store_result AS (
    SELECT
        ds,
        shop_id,
        MAX(shop_name) AS shop_name,
        MAX(shop_code) AS shop_code,
        COUNT(DISTINCT dish_code) AS promotion_dish_cnt,
        SUM(dish_num) AS total_dish_num,
        SUM(sell_num) AS total_sell_num,
        SUM(dynamic_promotion_price_money) AS store_promotion_price_money
    FROM dish_result
    WHERE shop_id IN (
        --   '49E73CB00FC64452000163E32A49200E',  -- 北京一百店
        --   '683D24F9C82DB5DB000163E32A492010',  -- 北京新四十三店
		--   '6C48433B70A98302000163E32A492048',  -- 北京新八十六店
        --   'C133527B74000000A60000000016E000'   -- 北京二十二店
		  '6A6E7A27CCF8A7BE000163E32A49206E',  -- 北京一百三十六店
          '45E66B47D4F7EC3C000163E06011D03D',  -- 北京八十二店
          'E66F7658D00000008A0000000014B00C',  -- 北京四十五店
		  '490EF19730741771000163E32A49203F'  -- 北京八十七店
    )
    GROUP BY
        ds,
        shop_id
),

daily_result AS (
    SELECT
        ds,
        COUNT(DISTINCT shop_id) AS promotion_shop_cnt,
        SUM(promotion_dish_cnt) AS promotion_dish_cnt_sum,
        SUM(total_dish_num) AS total_dish_num,
        SUM(total_sell_num) AS total_sell_num,
        ROUND(SUM(store_promotion_price_money), 2) AS total_promotion_price_money,

        CASE
            WHEN COUNT(DISTINCT shop_id) = 0 THEN NULL
            ELSE ROUND(
                SUM(store_promotion_price_money) / COUNT(DISTINCT shop_id),
                2
            )
        END AS daily_avg_store_promotion_price_money
    FROM store_result
    WHERE shop_id IS NOT NULL
    GROUP BY
        ds
)

SELECT
    MIN(ds) AS start_ds,
    MAX(ds) AS end_ds,
    CONCAT(MIN(ds), '-', MAX(ds)) AS date_range,

    -- 店天均促销金额 = 周期总促销金额 / 周期累计促销门店天数
    CASE
        WHEN SUM(promotion_shop_cnt) = 0 THEN NULL
        ELSE ROUND(
            SUM(total_promotion_price_money) / SUM(promotion_shop_cnt),
            2
        )
    END AS avg_store_daily_promotion_price_money,

    COUNT(DISTINCT ds) AS day_cnt,
    SUM(promotion_shop_cnt) AS promotion_shop_day_cnt,
    SUM(promotion_dish_cnt_sum) AS promotion_dish_cnt_sum,
    SUM(total_dish_num) AS total_dish_num,
    SUM(total_sell_num) AS total_sell_num,
    ROUND(SUM(total_promotion_price_money), 2) AS total_promotion_price_money
FROM daily_result;