--odps sql 
--********************************************************************--
--创建时间:2023-04-13 09:57:44
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


------菜品标签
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
                                      AND store_name IN (SELECT store_name FROM uat.label_shidian_0412) --取出实验对照
                                      )
        )  AS itm 
        ON dc.dish_connect_stan_id = itm.mdm_dish_id
        GROUP BY REPLACE(SUBSTR(zd.bill_time,1,10),'-',''),itm.dish_type_parent_code,itm.dish_code,zd.pos_id,zd.store_name)
,tb2 AS 
--取出实际门店热门榜单内菜品
(SELECT * FROM uat.label_shidian_0412)
,tb3 AS 
--取出实际门店热门榜单内菜品
(SELECT store_name,shiyanzu FROM uat.label_shidian_0412 group by store_name,shiyanzu)

SELECT 
      CASE WHEN tb3.shiyanzu LIKE 'A%' 
                THEN '实验组'
            WHEN tb3.shiyanzu LIKE 'B%'
                THEN '对照组'
            ELSE NULL END AS "组别"
      ,tb3.shiyanzu
      ,'${bizdate}'
      ,tb.store_name
      ,count(distinct pos_id) AS "账单数量"
      ,SUM(qty) "下单菜品数量"
      ,count(distinct CASE WHEN EXISTS(SELECT 1 FROM tb2 WHERE tb.store_name = tb2.store_name AND CAST(tb2.dish_code AS INT) = CAST(tb.dish_code AS INT)) AND dish_code in ('09060100','03010019','10030298','10020560','90001093') THEN dish_code ELSE NULL END) "菜品标签涉及菜品数量"
      ,SUM(CASE WHEN EXISTS(SELECT 1 FROM tb2 WHERE tb.store_name = tb2.store_name AND CAST(tb2.dish_code AS INT) = CAST(tb.dish_code AS INT)) AND dish_code in ('09060100','03010019','10030298','10020560','90001093') THEN qty ELSE 0 END) "菜品标签下单菜品数量"
FROM tb 
JOIN tb3 on tb.store_name = tb3.store_name

GROUP BY tb.store_name,tb3.shiyanzu
;



SELECT *
FROM edw_prd.dwd_trd_order_di
WHERE store_name LIKE '西安十八店%'
  AND ds = 20190301
  ;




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
