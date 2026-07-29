--odps sql 
--********************************************************************--
--创建时间:2023-04-07 13:42:55
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT *
FROM udi.ods_chain_scm_white_shop_list_receive_df
WHERE ds = 20230419;


-------常点标签
WITH 
--会员在昨天账单中的菜品
tb AS (SELECT zd.mbr_id	--会员id
      ,REPLACE(SUBSTR(zd.bill_time,1,10),'-','') AS bill_time
      --,bill_no
      ,zd.pos_id
      ,store_name
      ,itm.dish_type_parent_code
      ,itm.dish_code
      ,SUM(dc.quantity * itm.dish_price) AS dish_price
      ,SUM(dc.quantity) AS qty
FROM (SELECT mbr_id
                    ,bill_time
                    ,pos_id
                    --,is_empl_dining 
                    --,discount_rate  
                    --,bill_no
                    ,pay_status
                    ,ds
                    ,store_name
                FROM edw_prd.dwd_trd_pos_bill_di  --支付账单事实表
                WHERE mbr_id IS NOT NULL
                  AND (is_empl_dining=0 or discount_rate >80) --去除员工餐
                  AND pay_status='2'
                  AND ds = '${bizdate}'
        ) AS zd
        JOIN (SELECT pos_id
                    ,dish_connect_stan_id
                    ,quantity
                FROM edw_prd.dwd_trd_order_di--点餐下单表
                WHERE ds = '${bizdate}'
        ) AS dc 
        ON dc.pos_id = zd.pos_id
        JOIN (SELECT mdm_dish_id
                    ,dish_type_parent_code
                    ,dish_code
                    ,dish_price
                    ,ds
                FROM cmdm.dim_itm_dish --菜品维度表
               WHERE ds = '${bizdate}' --取前天
               AND store_code IN (SELECT store_code 
                                    FROM cmdm.dim_pub_store_basic_lite 
                                    WHERE ds = '${bizdate}' 
                                      AND store_type = '大陆'
                                      AND store_name in ('西安十八店','西安五十八店','西安二十四店','西安十五店','西安四十二店'
                                                        ,'西安二十七店','西安三十一店','西安三十八店','西安二十六店','西安三十二店'
                                                        ,'西安十店','西安十九店','西安六店','西安四十五店','西安九店'
                                                        ,'西安二十三店','西安二十八店','西安二十九店','西安二店','西安三十三店')
                                      )
        )  AS itm 
        ON dc.dish_connect_stan_id = itm.mdm_dish_id
        GROUP BY zd.mbr_id, REPLACE(SUBSTR(zd.bill_time,1,10),'-',''),itm.dish_type_parent_code,itm.dish_code,zd.pos_id,zd.store_name)
, -----找出当日会员常点榜单内菜品
tb2 AS (SELECT mbr_id,dish_code,adb_time 
        FROM (SELECT mbr_id,dish_code,adb_time
                ,row_number() OVER (PARTITION BY adb_time,mbr_id ORDER BY CAST(sales_qty AS INT) DESC,CAST(dish_price AS INT) DESC,dish_code DESC) AS rn
            FROM alg_prd.ads_dish_recommend_constant_label_log_di AS a
            WHERE ds = '${bizdate}'
            --AND mbr_id = '0100000051167313'
            ) AS a
        WHERE rn <= 15)
SELECT CASE WHEN store_name in ('西安十八店','西安五十八店','西安二十四店','西安十五店'
                                ,'西安四十二店','西安二十七店','西安三十一店','西安三十八店'
                                ,'西安二十六店','西安三十二店') 
                                        THEN '实验组'
            WHEN store_name in ('西安十店','西安十九店','西安六店','西安四十五店','西安九店'
                                ,'西安二十三店','西安二十八店','西安二十九店','西安二店','西安三十三店')
                                        THEN '对照组'
        ELSE NULL END AS "组别"
      ,'${bizdate}'
      ,store_name
      ,count(distinct pos_id) AS "账单数量"
      ,SUM(CASE WHEN EXISTS(SELECT 1 FROM tb2 WHERE tb.mbr_id = tb2.mbr_id) THEN qty ELSE 0 END) "下单菜品数量"
      ,SUM(CASE WHEN EXISTS(SELECT 1 FROM tb2 WHERE tb.mbr_id = tb2.mbr_id AND tb2.dish_code = tb.dish_code) THEN qty ELSE 0 END) "常点榜单内菜品数量"
FROM tb 
group by store_name
;


------热卖榜单
WITH 
--昨天账单中的菜品
tb AS (SELECT REPLACE(SUBSTR(zd.bill_time,1,10),'-','') AS bill_time
      --,bill_no
      ,zd.pos_id
      ,store_name
      ,itm.dish_type_parent_code
      ,itm.dish_code
      ,SUM(dc.quantity * itm.dish_price) AS dish_price
      ,SUM(dc.quantity) AS qty
FROM (SELECT bill_time
                    ,pos_id
                    --,is_empl_dining 
                    --,discount_rate  
                    --,bill_no
                    ,pay_status
                    ,ds
                    ,store_name
                FROM edw_prd.dwd_trd_pos_bill_di  --支付账单事实表
                WHERE mbr_id IS NOT NULL
                  AND (is_empl_dining=0 or discount_rate >80) --去除员工餐
                  AND pay_status='2'
                  AND ds = '${bizdate}'
        ) AS zd
        JOIN (SELECT pos_id
                    ,dish_connect_stan_id
                    ,quantity
                FROM edw_prd.dwd_trd_order_di--点餐下单表
                WHERE ds = '${bizdate}'
        ) AS dc 
        ON dc.pos_id = zd.pos_id
        JOIN (SELECT mdm_dish_id
                    ,dish_type_parent_code
                    ,dish_code
                    ,dish_price
                    ,ds
                FROM cmdm.dim_itm_dish --菜品维度表
               WHERE ds = '${bizdate}' --取前天
               AND store_code IN (SELECT store_code 
                                    FROM cmdm.dim_pub_store_basic_lite 
                                    WHERE ds = '${bizdate}' 
                                      AND store_type = '大陆'
                                      AND store_name IN ('武汉九店','武汉二十六店','武汉三店','武汉七店','武汉四十八店','武汉十五店','武汉四十三店','武汉五十五店','武汉一店','武汉二十四店','武汉十二店','武汉二十八店','武汉五店','武汉十店','武汉三十二店','武汉十三店',
                                '武汉四十四店','武汉五十店','武汉二十九店','武汉三十一店')
                                      )
        )  AS itm 
        ON dc.dish_connect_stan_id = itm.mdm_dish_id
        GROUP BY REPLACE(SUBSTR(zd.bill_time,1,10),'-',''),itm.dish_type_parent_code,itm.dish_code,zd.pos_id,zd.store_name)
,tb2 AS 
--取出实际门店热门榜单内菜品
(SELECT a.store_code,a.store_name,a.dish_code
FROM (SELECT a.store_code,a.store_name,a.dish_code
            ,row_number() OVER (PARTITION BY a.store_code,a.store_name ORDER BY b.rn ASC) AS rn
        FROM (SELECT store_code,store_name,dish_code 
                FROM cmdm.dim_itm_dish 
                WHERE ds = '${bizdate}'
                AND is_sale = 'Y'
                AND is_delete = 'N'
                AND store_name IN ('武汉九店','武汉二十六店','武汉三店','武汉七店','武汉四十八店','武汉十五店','武汉四十三店','武汉五十五店','武汉一店','武汉二十四店','武汉十二店','武汉二十八店','武汉五店','武汉十店','武汉三十二店','武汉十三店',
                                '武汉四十四店','武汉五十店','武汉二十九店','武汉三十一店')
            GROUP BY store_code,store_name,dish_code 
                ) AS a
        JOIN (SELECT dish_code,rn
            FROM alg_prd.ads_dish_recommend_hot_list_di
            WHERE ds = '${bizdate}') AS b
        ON a.dish_code = b.dish_code) AS a
WHERE rn <= 15)
SELECT CASE WHEN store_name in ('武汉九店','武汉二十六店','武汉三店','武汉七店','武汉四十八店',
                                '武汉十五店','武汉四十三店','武汉五十五店','武汉一店','武汉二十四店') 
                THEN '实验组'
            WHEN store_name in ('武汉十二店','武汉二十八店','武汉五店','武汉十店','武汉三十二店','武汉十三店',
                                '武汉四十四店','武汉五十店','武汉二十九店','武汉三十一店') 
                THEN '对照组'
            ELSE NULL END AS "组别"
      ,'${bizdate}'
      ,store_name
      ,count(distinct pos_id) AS "账单数量"
      ,SUM(qty) "下单菜品数量"
      ,SUM(CASE WHEN EXISTS(SELECT 1 FROM tb2 WHERE tb.store_name = tb2.store_name AND tb2.dish_code = tb.dish_code) THEN qty ELSE 0 END) "热门榜单内菜品数量"
FROM tb 
GROUP BY store_name
;



---限时抢购

SELECT *
FROM cmdm.dim_itm_dish AS a
JOIN tb 
  ON a.dish_id = tb.dish_id
 AND a.store_name = tb.store_name
WHERE a.ds = 20230409
;

SELECT *
FROM alg_prd.ads_dish_recommend_buried_point_di
WHERE event_name IN ('shop_cartRecommendExpo')
  AND ds LIKE '20230419%'
;

sourceCard
---限时抢购
---有动促埋点
WITH tb AS (--菜品列表页购物车操作 菜品详情页购物车操作
            SELECT GET_JSON_OBJECT(value,'$.properties.storeInternalName') AS store_name
                ,GET_JSON_OBJECT(value,'$.properties.dishId') AS dish_id
                --,GET_JSON_OBJECT(value,'$.properties.dishName') AS dishName
            from udi.src_shence_events_di
            where concat(ys,ms,ds) >= '${bizdate}'
            AND GET_JSON_OBJECT(value,'$.properties.$app_name') = '海底捞点餐'
            --AND value LIKE '%dishList%' 
            --AND GET_JSON_OBJECT(value,'$.event') = 'shop_dishDtlCart' shop_dishListCart （菜品列表页购物车操作）
            AND GET_JSON_OBJECT(value,'$.event') IN ( 'shop_dishListCart' --菜品列表页购物车操作 shop_dishDtlCart
                                                        --,'shop_ChafingCart'  shop_historyCart 
                                                        ,'shop_dishDtlCart'  --菜品详情页购物车操作 shop_dishDtlCart
                                                        --,'shop_recommendCart' 
                                                        --,'shop_boardCart'
                                                        --,'shop_cart'
                                                    )
            AND GET_JSON_OBJECT(value,'$.properties.discountPrice') < GET_JSON_OBJECT(value,'$.properties.price')
            AND GET_JSON_OBJECT(value,'$.properties.sourcePage') IN ('菜品列表页','榜单页')
            --AND GET_JSON_OBJECT(value,'$.properties.storeInternalName') 
            --        IN ('上海十三店','上海四十九店','上海五十七店','上海六十二店'
            --        ,'上海四十二店','上海九十七店','上海八十七店','上海一百一十二店'
            --        ,'上海三十五店','上海二十八店')
            --AND GET_JSON_OBJECT(value,'$.properties.billNo') = '2023030700009'
            --AND GET_JSON_OBJECT(value,'$.properties.storeInternalName') LIKE '上海%'
            group by GET_JSON_OBJECT(value,'$.properties.storeInternalName')
                    ,GET_JSON_OBJECT(value,'$.properties.dishId')
            UNION
            SELECT GET_JSON_OBJECT(value,'$.properties.storeInternalName') AS store_name
                ,GET_JSON_OBJECT(value,'$.properties.dishId') AS dish_id
                --,GET_JSON_OBJECT(value,'$.properties.dishName') AS dishName
            from udi.src_shence_events_di
            where concat(ys,ms,ds) >= '${bizdate}'
            AND GET_JSON_OBJECT(value,'$.properties.$app_name') = '海底捞点餐'
            --AND value LIKE '%dishList%' 
            --AND GET_JSON_OBJECT(value,'$.event') = 'shop_dishDtlCart' shop_dishListCart （菜品列表页购物车操作）
            AND GET_JSON_OBJECT(value,'$.event') IN ( 'shop_recommendCart'
                                                    )
            AND GET_JSON_OBJECT(value,'$.properties.discountPrice') < GET_JSON_OBJECT(value,'$.properties.price')
            --AND GET_JSON_OBJECT(value,'$.properties.sourcePage') IN ('菜品列表页','榜单页')
            --AND GET_JSON_OBJECT(value,'$.properties.billNo') = '2023030700009'
            AND GET_JSON_OBJECT(value,'$.properties.source') IN ('限时抢购','超值换购')
            --AND GET_JSON_OBJECT(value,'$.properties.storeInternalName') 
            --        IN ('上海十三店','上海四十九店','上海五十七店','上海六十二店'
            --        ,'上海四十二店','上海九十七店','上海八十七店','上海一百一十二店'
            --        ,'上海三十五店','上海二十八店')
            group by GET_JSON_OBJECT(value,'$.properties.storeInternalName')
                    ,GET_JSON_OBJECT(value,'$.properties.dishId')
)
,tb3 AS (SELECT  store_name
                ,COUNT(DISTINCT pos_id) AS "帐单数"
                ,COUNT(DISTINCT CASE WHEN EXISTS(SELECT 1 
                                                FROM tb 
                                               WHERE a.dish_id = tb.dish_id
                                                 --AND a.store_name = tb.store_name 
                                                 ) 
                                     THEN dish_connect_stan_id ELSE 0 END) AS "折扣菜品数量" --菜品id
                ,SUM(quantity) AS  "菜品下单数量"
                ,SUM(CASE WHEN EXISTS(SELECT 1 
                                                FROM tb 
                                               WHERE a.dish_id = tb.dish_id 
                                                 --AND a.store_name = tb.store_name
                                                 ) THEN quantity ELSE 0 END) AS  "折扣菜品下单数量"
                    FROM edw_prd.dwd_trd_order_di AS a
                    where ds = '${bizdate}'
                    and (is_combo_detail IS NULL OR is_combo_detail = 'N')
                    AND dish_type IN ('1', '3', '4')
                    AND store_name LIKE '上海%'
                    --有动促埋点
                    --AND store_name IN ('上海十三店','上海四十九店','上海五十七店','上海六十二店'
                    --,'上海四十二店','上海九十七店','上海八十七店','上海一百一十二店'
                    --,'上海三十五店','上海二十八店')
                    --无动促埋点
                    --AND store_name IN ('上海五十八店','上海八十二店','上海二十六店','上海八十六店'
                    --                  ,'上海二十二店','上海四十五店','上海二十五店','上海二十七店'
                    --                  ,'上海一百零六店','上海十二店')
            GROUP BY store_name)
SELECT tb3.store_name,tb3.帐单数,tb3.菜品下单数量,tb3.折扣菜品数量,tb3.折扣菜品下单数量
FROM tb3 
;


---无动促埋点 不从埋点看动促信息
WITH tb2 AS (SELECT  store_code
                    ,store_name
                    ,ds
                    ,COUNT(DISTINCT dish_unicode) AS "折扣菜品数量"
                    ,SUM(real_dish_cnt) AS "折扣菜品售卖数量"
                FROM edw_prd.dwd_trd_order_task_di 
                WHERE ds >= '${bizdate}'
                group by store_code
                    ,store_name
                    ,ds)
,tb3 AS (SELECT  store_name,ds
                ,COUNT(DISTINCT pos_id) AS "帐单数"
                ,COUNT(DISTINCT CASE WHEN dish_discount_money > 0 THEN dish_connect_stan_id ELSE 0 END) AS "折扣菜品数量" --菜品id
                ,SUM(CASE WHEN dish_discount_money > 0 THEN quantity ELSE 0 END) AS  "折扣菜品下单数量"
                ,COUNT(DISTINCT dish_connect_stan_id) AS "整体菜品数量"
                ,SUM(quantity) AS "菜品下单数量"
                ,SUM(dish_discount_money)/SUM(dish_price) AS "折扣率"
                    FROM edw_prd.dwd_trd_order_di 
                    where ds >= '${bizdate}'
                    and (is_combo_detail IS NULL OR is_combo_detail = 'N')
                    AND dish_type IN ('1', '3', '4')
                    AND store_name LIKE '上海%'
                    --AND store_name IN ('上海五十八店','上海八十二店','上海二十六店','上海八十六店'
                    --                  ,'上海二十二店','上海四十五店','上海二十五店','上海二十七店'
                    --                  ,'上海一百零六店','上海十二店')
                    --有动促埋点
                    AND store_name IN ('上海十三店','上海四十九店','上海五十七店','上海六十二店'
                    ,'上海四十二店','上海九十七店','上海八十七店','上海一百一十二店'
                    ,'上海三十五店','上海二十八店')
            GROUP BY store_name,ds)
SELECT tb3.ds,tb3.store_name,tb3.帐单数,tb3.整体菜品数量,tb3.菜品下单数量,tb2.折扣菜品数量,tb2.折扣菜品售卖数量
FROM tb3 
LEFT JOIN tb2
       ON tb3.store_name = tb2.store_name
      AND tb3.ds = tb2.ds
;


--菜品标签  --北京
uat.label_shidian_0412




--购物车曝光
shop_cartRecommendExpo
--菜品详情曝光
shop_dishDtlExpo

SELECT concat(ys,ms,ds) AS ds
      ,GET_JSON_OBJECT(value,'$.properties.storeInternalName')
      ,GET_JSON_OBJECT(value,'$.properties.dishId')
      ,value
from udi.src_shence_events_di
where concat(ys,ms,ds) >= '${bizdate}'
  AND GET_JSON_OBJECT(value,'$.properties.$app_name') = '海底捞点餐'
  --AND value LIKE '%dishList%' 
    AND GET_JSON_OBJECT(value,'$.event') IN ('shop_cartRecommendExpo')
    --AND GET_JSON_OBJECT(value,'$.properties.billNo') = '2023030700009'
    AND value LIKE '%限时抢购%'
limit 10;



---------------------------------


-----限时抢购
WITH tb AS (SELECT GET_JSON_OBJECT(value,'$.properties.storeInternalName') AS store_name,concat(ys,ms,ds) AS ds
                            ,GET_JSON_OBJECT(value,'$.properties.dishId') AS dish_id,count(1) AS cs
                            --,GET_JSON_OBJECT(value,'$.properties.dishName') AS dishName
                        from udi.src_shence_events_di
                        where concat(ys,ms,ds) >= '${bizdate}'
                        AND GET_JSON_OBJECT(value,'$.properties.$app_name') = '海底捞点餐'
                        --AND value LIKE '%dishList%' 
                        --AND GET_JSON_OBJECT(value,'$.event') = 'shop_dishDtlCart' shop_dishListCart （菜品列表页购物车操作）
                        AND GET_JSON_OBJECT(value,'$.event') IN ( 'shop_dishListCart' --菜品列表页购物车操作 shop_dishDtlCart
                                                                    --,'shop_ChafingCart'  shop_historyCart 
                                                                    ,'shop_dishDtlCart'  --菜品详情页购物车操作 shop_dishDtlCart
                                                                    --,'shop_recommendCart' 
                                                                    --,'shop_boardCart'
                                                                    --,'shop_cart'
                                                                )
                        --AND GET_JSON_OBJECT(value,'$.properties.discountPrice') < GET_JSON_OBJECT(value,'$.properties.price')
                        AND GET_JSON_OBJECT(value,'$.properties.sourcePage') IN ('菜品列表页','榜单页')
                        --AND GET_JSON_OBJECT(value,'$.properties.storeInternalName') 
                        --        IN ('上海十三店','上海四十九店','上海五十七店','上海六十二店'
                        --        ,'上海四十二店','上海九十七店','上海八十七店','上海一百一十二店'
                        --        ,'上海三十五店','上海二十八店')
                        --AND GET_JSON_OBJECT(value,'$.properties.billNo') = '2023030700009'
                        --AND GET_JSON_OBJECT(value,'$.properties.storeInternalName') LIKE '上海%'
                        group by GET_JSON_OBJECT(value,'$.properties.storeInternalName'),concat(ys,ms,ds)
                                ,GET_JSON_OBJECT(value,'$.properties.dishId')
                        UNION
                        SELECT GET_JSON_OBJECT(value,'$.properties.storeInternalName') AS store_name,concat(ys,ms,ds) AS ds
                            ,GET_JSON_OBJECT(value,'$.properties.dishId') AS dish_id,count(1) AS cs
                            --,GET_JSON_OBJECT(value,'$.properties.dishName') AS dishName
                        from udi.src_shence_events_di
                        where concat(ys,ms,ds) >= '${bizdate}'
                        AND GET_JSON_OBJECT(value,'$.properties.$app_name') = '海底捞点餐'
                        --AND value LIKE '%dishList%' 
                        --AND GET_JSON_OBJECT(value,'$.event') = 'shop_dishDtlCart' shop_dishListCart （菜品列表页购物车操作）
                        AND GET_JSON_OBJECT(value,'$.event') IN ( 'shop_recommendCart'
                                                                )
                        --AND GET_JSON_OBJECT(value,'$.properties.discountPrice') < GET_JSON_OBJECT(value,'$.properties.price')
                        --AND GET_JSON_OBJECT(value,'$.properties.sourcePage') IN ('菜品列表页','榜单页')
                        --AND GET_JSON_OBJECT(value,'$.properties.billNo') = '2023030700009'
                        AND GET_JSON_OBJECT(value,'$.properties.source') IN ('限时抢购','超值换购')
                        --AND GET_JSON_OBJECT(value,'$.properties.storeInternalName') 
                        --        IN ('上海十三店','上海四十九店','上海五十七店','上海六十二店'
                        --        ,'上海四十二店','上海九十七店','上海八十七店','上海一百一十二店'
                        --        ,'上海三十五店','上海二十八店')
                        group by GET_JSON_OBJECT(value,'$.properties.storeInternalName'),concat(ys,ms,ds)
                                ,GET_JSON_OBJECT(value,'$.properties.dishId'))
SELECT store_name AS "门店名称",ds AS "业务日期",COUNT(DISTINCT dish_id) AS "涉及菜数",SUM(cs) AS "次数"
FROM tb
WHERE store_name LIKE '%北京%' OR store_name LIKE '%西安%' OR store_name LIKE '%武汉%' OR store_name LIKE '%上海%'
GROUP BY store_name,ds
;








----------------0621热卖榜单结项调研数据
试点后：20230323-20230522 
试点前：20230221-20230322
------热卖榜单
WITH 
--昨天账单中的菜品
tb AS (SELECT REPLACE(SUBSTR(zd.bill_time,1,10),'-','') AS bill_time
      --,bill_no
      ,zd.pos_id
      ,store_name
      ,itm.dish_type_parent_code
      ,itm.dish_code
      ,SUM(dc.quantity * itm.dish_price) AS dish_price
      ,SUM(dc.quantity) AS qty
      ,zd.ds
FROM (SELECT bill_time
                    ,pos_id
                    --,is_empl_dining 
                    --,discount_rate  
                    --,bill_no
                    ,pay_status
                    ,ds
                    ,store_name
                FROM edw_prd.dwd_trd_pos_bill_di  --支付账单事实表
                WHERE mbr_id IS NOT NULL
                  AND (is_empl_dining=0 or discount_rate >80) --去除员工餐
                  AND pay_status='2'
                  AND ds >= 20230221
                  AND ds <= 20230522
        ) AS zd
        JOIN (SELECT pos_id,ds
                    ,dish_connect_stan_id
                    ,quantity
                FROM edw_prd.dwd_trd_order_di--点餐下单表
                WHERE ds >= 20230221
                  AND ds <= 20230522
        ) AS dc 
        ON dc.pos_id = zd.pos_id
        AND dc.ds = zd.ds
        JOIN (SELECT mdm_dish_id
                    ,dish_type_parent_code
                    ,dish_code
                    ,dish_price
                    ,ds
                FROM cmdm.dim_itm_dish --菜品维度表
               WHERE ds >= 20230221
                  AND ds <= 20230522
               AND store_code IN (SELECT store_code 
                                    FROM cmdm.dim_pub_store_basic_lite 
                                    WHERE ds = '${bizdate}' 
                                      AND store_type = '大陆'
                                      AND store_name IN ('武汉九店','武汉二十六店','武汉三店','武汉七店','武汉四十八店','武汉十五店','武汉四十三店','武汉五十五店','武汉一店','武汉二十四店','武汉十二店','武汉二十八店','武汉五店','武汉十店','武汉三十二店','武汉十三店',
                                '武汉四十四店','武汉五十店','武汉二十九店','武汉三十一店')
                                      )
        )  AS itm 
        ON dc.dish_connect_stan_id = itm.mdm_dish_id
       AND dc.ds = itm.ds
        GROUP BY REPLACE(SUBSTR(zd.bill_time,1,10),'-',''),itm.dish_type_parent_code,itm.dish_code,zd.pos_id,zd.store_name,zd.ds)
,tb2 AS 
--取出实际门店热门榜单内菜品
(SELECT a.store_code,a.store_name,a.dish_code,ds
FROM (SELECT a.store_code,a.store_name,a.dish_code,a.ds
            ,row_number() OVER (PARTITION BY a.store_code,a.store_name,a.ds ORDER BY b.rn ASC) AS rn
        FROM (SELECT store_code,store_name,dish_code,ds
                FROM cmdm.dim_itm_dish 
                WHERE ds >= 20230221
                  AND ds <= 20230522
                AND is_sale = 'Y'
                AND is_delete = 'N'
                AND store_name IN ('武汉九店','武汉二十六店','武汉三店','武汉七店','武汉四十八店','武汉十五店','武汉四十三店','武汉五十五店','武汉一店','武汉二十四店','武汉十二店','武汉二十八店','武汉五店','武汉十店','武汉三十二店','武汉十三店',
                                '武汉四十四店','武汉五十店','武汉二十九店','武汉三十一店')
            GROUP BY store_code,store_name,dish_code,ds
                ) AS a
        JOIN (SELECT dish_code,rn,ds
            FROM alg_prd.ads_dish_recommend_hot_list_di
            WHERE ds >= 20230221
                  AND ds <= 20230522) AS b
        ON a.dish_code = b.dish_code
       AND a.ds = b.ds
        ) AS a
WHERE rn <= 15)
SELECT CASE WHEN store_name in ('武汉九店','武汉二十六店','武汉三店','武汉七店','武汉四十八店',
                                '武汉十五店','武汉四十三店','武汉五十五店','武汉一店','武汉二十四店') 
                THEN '实验组'
            WHEN store_name in ('武汉十二店','武汉二十八店','武汉五店','武汉十店','武汉三十二店','武汉十三店',
                                '武汉四十四店','武汉五十店','武汉二十九店','武汉三十一店') 
                THEN '对照组'
            ELSE NULL END AS "组别"
      ,ds
      ,store_name
      ,count(distinct pos_id) AS "账单数量"
      ,SUM(qty) "下单菜品数量"
      ,SUM(CASE WHEN EXISTS(SELECT 1 FROM tb2 WHERE tb.store_name = tb2.store_name AND tb2.dish_code = tb.dish_code AND tb2.ds = tb.ds) THEN qty ELSE 0 END) "热门榜单内菜品数量"
FROM tb 
GROUP BY store_name,ds
;