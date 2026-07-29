--@exclude_input=cmdm.dim_date_ya
--@exclude_input=cmdm.dim_pub_store_basic
--odps sql 
--********************************************************************--
--创建时间:2025-06-26 10:24:59
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with tb AS (
    SELECT t1.sale_date -- 销售日期
      ,t1.shop_code  -- 门店id
      ,t1.shop_name  -- 门店id
      --,t1.pos_store_id  -- 门店id
      --,t1.store_code    -- 门店编码
      --,t1.store_name    -- 门店名称
      ,CASE 
        WHEN t1.order_channel = '点单小程序(支付宝)' THEN '云徙支付宝小程序'
        WHEN t1.order_channel = '抖音小程序' THEN '抖音'
        WHEN t1.order_channel = '美团外卖(品牌商)' THEN '美团'
        WHEN t1.order_channel = '点单小程序' THEN '云徙微信小程序'
        WHEN t1.order_channel = '饿了么(品牌商)' THEN '饿了么'
        ELSE t1.order_channel
       END AS order_channel -- 订单渠道
      ,t1.item_type -- 商品类型
      ,t1.item_code
      ,t1.sku_code
      ,t1.item_spec --规格名称
      ,t1.item_name -- 商品名称
      ,sale_type    -- 售卖类型
      ,t1.total_amount  -- 销售数量
      ,t1.actaul_amount --实收金额
	  ,case when t1.tenant_id = 1354135729021061996 and b.parent_id = -1 then b.shop_code
            when t1.tenant_id = 1354135729021061996 and b.parent_id != -1 then c.shop_code
            when t1.tenant_id = 2523104481219807842 then f.third_party_shop_code end as imps_shop_code
      ,t3.channel_item_code --dish_code
      ,t5.channel_sku_code  --dish_unicode
FROM udi.src_yx_ads_mcht_hdl_item_sale_detail_di AS t1 -- 菜品销售明细报表(关键字段 item_code sku_code tenant_id)
LEFT JOIN udi.src_yx_dim_itm_item_df t2 -- 商品维表（关键字段 item_code itm_item_id tenant_id）
    ON t1.tenant_id = t2.tenant_id
   AND t1.item_code = t2.item_code
   AND t2.dr = 0
   AND t2.ds = '${bizdate}'
LEFT JOIN udi.src_yx_dim_itm_r_item_channel_df t3 -- SPU 映射表 (关键字段 item_id channel_item_code channel_item_name channel_code = 'hdl_iPMS' tenant_id)
    ON t2.tenant_id = t3.tenant_id
   AND t2.itm_item_id = t3.item_id
   AND t3.channel_code = 'hdl_iPMS'
   AND t3.dr = 0   -- 取出 t3.channel_item_code 为 hdl_iPMS 商品编码
   AND t3.ds = '${bizdate}'
LEFT JOIN udi.src_yx_dim_itm_item_sku_df t4 -- sku 商品规格表(关键字段 sku_id item_id code tenant_id)
    ON t1.tenant_id = t4.tenant_id
   AND t2.itm_item_id = t4.item_id
   AND t1.sku_code = t4.code
   AND t4.dr = 0  
   AND t4.ds = '${bizdate}'
LEFT JOIN udi.src_yx_dim_itm_r_sku_channel_df t5 -- SKU映射表(关键字段 item_id sku_id channel_code = 'hdl_iPMS' channel_name channel_sku_code channel_sku_name tenant_id)
    ON t4.tenant_id = t5.tenant_id
   AND t4.item_id = t5.item_id
   AND t4.sku_id = t5.sku_id
   AND t5.channel_code = 'hdl_iPMS'
   AND t5.dr = 0  -- 取出的 t5.channel_sku_code 为 hdl_iPMS 的规格编码
   AND t5.ds = '${bizdate}'
LEFT JOIN udi.src_yx_dim_mcht_shop_df AS b
    ON t1.shop_code = b.shop_code
   AND t1.tenant_id = b.tenant_id 
   AND b.ds = MAX_PT('udi.src_yx_dim_mcht_shop_df')
   and b.dr = 0
LEFT join udi.src_yx_dim_mcht_shop_df AS c
    ON b.parent_id = c.shop_id
   AND b.tenant_id = c.tenant_id
   AND c.ds = MAX_PT('udi.src_yx_dim_mcht_shop_df')
   and c.dr = 0
LEFT JOIN udi.src_yx_dim_mcht_shop_df AS e
      ON t1.shop_code = e.shop_code
     AND t1.tenant_id = e.tenant_id 
     AND e.ds = MAX_PT('udi.src_yx_dim_mcht_shop_df')
     and e.dr = 0
LEFT JOIN udi.ods_yx_dim_mcht_sc_shop_pos_df AS f
       ON f.tenant_id = e.tenant_id
      AND f.shop_id= e.shop_id
      AND f.pos_code = 'order_sale_channel-hdl_sap' 
	  AND f.ds = MAX_PT('udi.ods_yx_dim_mcht_sc_shop_pos_df')
      and f.dr = 0
WHERE t1.ds = '${bizdate}'
)
,sale AS (
    SELECT st.store_code
      ,st.store_name
      ,d.day_of_week
      ,a.dish_code
      ,a.dish_short_code AS dish_unicode
      ,l.dish_type
      ,l.dish_category_code
      ,dish_name
      ,channel
      ,SUM(sale_quantity) AS sale_quantity
      ,l.tax_rate
FROM (SELECT a.shop_id
      ,a.ds
      ,a.dish_code
      ,a.dish_short_code
      ,a.dish_name
      ,channel
      ,NVL(b.sale_quantity,0) AS sale_quantity
        FROM (
            SELECT shop_id
                    ,'${bizdate}' AS ds
                    ,dish_code
                    ,dish_short_code
                    ,MAX(dish_name) AS dish_name
                FROM alg_prd.src_takeaway_scm_pos_order_consume_di
                WHERE ds = '${bizdate}'
                  AND dish_short_code <> '1'
                GROUP BY shop_id
                        ,dish_code
                        ,dish_short_code
        ) AS a
        JOIN (SELECT shop_id
                    ,ds
                    ,dish_code
                    ,dish_short_code
                    ,channel    -- 外卖(take-out)、堂食(hall)、自提(self_lifting)
                    ,MAX(dish_name) AS dish_name
                    ,SUM(consume_num) AS sale_quantity
            FROM alg_prd.src_takeaway_scm_pos_order_consume_di
            WHERE ds = '${bizdate}'
            GROUP BY shop_id
                    ,dish_code
                    ,dish_short_code
                    ,channel
                    ,ds
            ) AS b
            ON a.shop_id = b.shop_id
        AND a.dish_short_code = b.dish_short_code
      ) AS a 
LEFT JOIN cmdm.dim_pub_store_basic AS st
       ON a.shop_id = st.pos_store_id
      AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
LEFT JOIN (
    SELECT
        to_char(date_time,"yyyymmdd") as ds,
        day_of_week
    from cmdm.dim_date_ya
    ) d 
ON a.ds = d.ds
LEFT JOIN (SELECT a.dish_code
                 ,a.dish_type
                 ,a.dish_category_code
                 ,MAX(b.tax_rate) AS tax_rate
            FROM alg_prd.src_ipms_third_party_dish_df AS a
            LEFT JOIN alg_prd.src_ipms_dish_tax_rate_df AS b 
             ON a.tax_type_code = b.tax_type_code
             AND b.ds = MAX_PT('alg_prd.src_ipms_dish_tax_rate_df')
            WHERE a.ds = '${bizdate}'
            AND a.dr = 'N'
            GROUP BY a.dish_code
                    ,a.dish_type
                    ,a.dish_category_code
        ) AS l 
      ON a.dish_code = l.dish_code 
      --where st.store_name = '杭州四十四店'
    GROUP BY st.store_code
      ,st.store_name
      ,d.day_of_week
      ,a.dish_code
      ,a.dish_short_code 
      ,l.dish_type
      ,l.dish_category_code
      ,dish_name 
      ,channel
      ,l.tax_rate
)
,tb1 AS (
    SELECT t.pos_store_id  -- 门店id
      ,t.store_code    -- 门店编码
      ,SUM(tb.total_amount) AS total_amount --销售额
      ,SUM(tb.actaul_amount) AS actaul_amount  --实收金额
      ,tb.channel_item_code AS dish_code
      ,tb.channel_sku_code  AS dish_unicode
      ,tb.order_channel
      ,MAX(item_spec) AS item_spec
    FROM tb 
    JOIN cmdm.dim_pub_store_basic AS t  
      ON tb.imps_shop_code = t.sap_store_id
     AND t.ds = MAX_PT('cmdm.dim_pub_store_basic')
     --WHERE t.store_name = '杭州四十四店'
     GROUP BY t.pos_store_id  -- 门店id
      ,t.store_code    -- 门店编码
      ,tb.channel_item_code
      ,tb.channel_sku_code
      ,tb.order_channel
)
INSERT OVERWRITE TABLE alg_prd.dwd_takeaway_dish_sale_di PARTITION (ds = '${bizdate}')
select sale.store_code  -- 门店code
      ,tb1.pos_store_id -- 门店id
      ,sale.store_name  -- 门店名称
      ,sale.day_of_week -- 星期
      ,sale.dish_code   -- 菜品code
      ,sale.dish_unicode    -- 菜品unicode
      ,sale.dish_type   -- 菜品类型
      ,sale.dish_category_code  -- 菜品分类code
      ,sale.dish_name   -- 菜品名称
      ,sale.channel -- 渠道
      ,sale.sale_quantity   -- 销售量
      ,sale.tax_rate    -- 税率
      ,tb1.actaul_amount --实收金额
      ,tb1.item_spec    -- 规格名称
      ,tb1.total_amount -- 销售额
from sale
LEFT JOIN tb1 
       ON sale.store_code = tb1.store_code
      AND sale.dish_unicode = tb1.dish_unicode
      AND sale.channel = tb1.order_channel
--where sale.store_name = '杭州四十四店'
;

