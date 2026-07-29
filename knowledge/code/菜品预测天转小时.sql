

---- 
SELECT
    c.dish_code,
    c.dish_unicode,
    a.pos_store_id,
    a.store_code,
    replace(a.busi_date,'-','') as busi_date,
       cast(SUBSTR(a.order_dish_time_ex,12,2) as INT) as hh,
    sum(a.quantity) as sale_quantity
FROM edw_prd.dwd_trd_order_di AS a
left join (
	select mdm_dish_id,dish_code,standard_id,standard_name,dish_unicode,store_name
        ,CASE
            WHEN store_name RLIKE '香港|澳门' THEN 0
            WHEN store_name RLIKE '台湾' THEN 5
            ELSE consumption_rate
        END AS consumption_rate
		,ds
    from cmdm.dim_itm_dish
    -- where ds='${bizdate}'
	where substr(ds,1,6)=substr('${bizdate}',1,6)
) c
on a.dish_connect_stan_id=c.mdm_dish_id
and a.ds = c.ds
    WHERE SUBSTR(a.ds,1,6)=SUBSTR('${bizdate}',1,6)
	    AND (is_combo_detail IS NULL OR is_combo_detail = 'N') --剔除套餐明细数据
	    AND dish_type IN ('1', '3', '4')
        GROUP BY    c.dish_code,
    c.dish_unicode,
    a.pos_store_id,
    a.store_code,
    a.busi_date,
    SUBSTR(a.order_dish_time_ex,12,2)
;

---
SELECT
    replace(busi_date,'-','') as busi_date,
   cast(SUBSTR(a.order_dish_time_ex,12,2) as INT )
FROM edw_prd.dwd_trd_order_di AS a
left join (
	select mdm_dish_id,dish_code,standard_id,standard_name,dish_unicode,store_name
        ,CASE
            WHEN store_name RLIKE '香港|澳门' THEN 0
            WHEN store_name RLIKE '台湾' THEN 5
            ELSE consumption_rate
        END AS consumption_rate
		,ds
    from cmdm.dim_itm_dish
    -- where ds='${bizdate}'
	where substr(ds,1,6)=substr('${bizdate}',1,6)
) c
on a.dish_connect_stan_id=c.mdm_dish_id
and a.ds = c.ds
    WHERE SUBSTR(a.ds,1,6)=SUBSTR('${bizdate}',1,6)
	    AND (is_combo_detail IS NULL OR is_combo_detail = 'N') --剔除套餐明细数据
	    AND dish_type IN ('1', '3', '4') 
        GROUP BY    SUBSTR(a.order_dish_time_ex,12,2),
        replace(busi_date,'-','')
;


--
SELECT *
        FROM alg_prd.ods_forecast_dish_sale_statistics_fix_di AS a
        WHERE ds >= '${bizdate}' and dish_unicode='1000001329';
---
with st AS (--门店
        SELECT store_code 
              ,dish_unicode
              ,date_type
              ,SUM(sale_quantity) AS dish_qty
              ,SUM(IF(NVL(sale_quantity,0) = 0,0,real_qty)) AS table_qty
        FROM alg_prd.ods_forecast_dish_sale_statistics_fix_di AS a
        WHERE ds >= '${bizdate_21}'
        --AND store_code = '100644'
        AND EXISTS(SELECT 1 FROM dish WHERE a.store_code = dish.store_code AND a.dish_unicode = dish.dish_unicode)
        GROUP BY store_code,dish_unicode,date_type )
,dc AS (--大仓合计
        SELECT a.area
            ,dish_unicode
            ,date_type
            ,SUM(dish_qty) AS dish_qty
            ,SUM(table_qty) AS table_qty
        FROM udi.ods_chain_scm_white_shop_list_receive_df AS a
        LEFT JOIN(
                SELECT store_code,pos_store_id AS shop_id,store_name
                FROM cmdm.dim_pub_store_basic_lite 
                WHERE ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
            ) AS conn
        ON conn.shop_id = a.shop_id
        LEFT JOIN (SELECT store_code --门店
                        ,dish_unicode
                        ,date_type
                        ,dish_qty
                        ,table_qty
                    FROM st) AS c
                ON c.store_code = conn.store_code
        WHERE a.ds = MAX_PT('udi.ods_chain_scm_white_shop_list_receive_df')
        GROUP BY a.area
            ,dish_unicode
            ,date_type)
 SELECT a.area
              ,a.dish_unicode
              ,a.date_type
              ,a.dish_qty
              ,a.table_qty
              ,conn.store_code
              ,c.table_qty/a.table_qty AS st_ro
        FROM dc AS a
        JOIN udi.ods_chain_scm_white_shop_list_receive_df AS aa
          ON a.area = aa.area
         AND aa.ds = MAX_PT('udi.ods_chain_scm_white_shop_list_receive_df');


---
SELECT
  store_code,
  dish_unicode,
  real_qty,
  ds
 FROM alg_prd.dwd_pg_regularly_task_di
 WHERE ds = '20260427';

 
 --
 SELECT store_code 
              ,date_type
              ,real_qty
              ,ds
        FROM alg_prd.ods_forecast_dish_sale_statistics_fix_di AS a
        WHERE ds >= '${bizdate_21}'
GROUP BY store_code 
              ,date_type
              ,real_qty
              ,ds;