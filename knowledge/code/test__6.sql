--odps sql 
--********************************************************************--
--创建时间:2023-11-13 10:46:09
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--- 算法运营开货偏移量
WITH algo_recommend AS 
    (SELECT 
        orderdate,shopname,material_code,material_name,store_code
        --,NVL(round(GET_JSON_OBJECT(calc_log,'$.fc_inv.inventory'),2),'0') - NVL(round(GET_JSON_OBJECT(calc_log,'$.fc_inv.overdue_calc_qty'),2),'0') AS inventory
        ,NVL(round(GET_JSON_OBJECT(calc_log,'$.fc_inv.inventory'),2),'0') AS inventory
        ,NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.trans_inventory_all'),'-') AS trans_inventory
        ,recommendnum
    FROM 
        (SELECT 
            shopid,shopname,material_code,material_name,store_code
            ,ds,recommendnum,recommendunit,recommendunitcode,version,status,calc_log,orderdate
            ,ROW_NUMBER() OVER(PARTITION BY shopid,material_code,ds ORDER BY version DESC) rn 
        FROM 
            alg_prd.ads_material_recommend_num_di 
       WHERE
            ds >= '20231104'
        AND ds <= '20231110'  
        AND version LIKE ds||'20%' 
        AND shopname IN ('北京二十七店') 
        AND status IN (0,3)
        AND GET_JSON_OBJECT(calc_log,'$.route_categories') IN ('成品菜') 
        )
     WHERE rn = 1 
    )
,real_recommend AS 
    (SELECT 
    d.sap_code          -- sap门店编码
    ,d.customer_code    -- 客户编码
    ,f.store_code       -- 门店编码 
    ,f.pos_store_id AS shopId   -- pos门店id
    ,d.sap_product_code AS material_code    -- 物料编码
    ,d.create_date                    
    ,sum(nvl(d.real_ship_num,0))as onTheWayNum  -- 在途数量
FROM (
    SELECT 
        c.sap_code          -- sap门店编码
        ,c.short_name       -- 门店简称
        ,a.customer_code    -- 客户编码
        ,b.sap_product_code -- 物料编码
        ,a.create_date    -- 交货日期
        ,b.real_ship_num    -- 实发数量
        ,b.unit_no          -- 物料开货单位编码
    FROM (
        SELECT  
            order_code      -- 订单编码
            ,customer_code  -- 顾客编码
            ,TO_CHAR(create_time,'yyyymmdd')  AS create_date
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds=MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df')
        AND hh=(SELECT MAX(hh) FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds=MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df'))
        AND create_time >= TO_DATE('20230731','yyyymmdd') 
        ) a 
    INNER JOIN (
        SELECT  
            order_code          -- 订单编码
            ,sap_product_code   -- 物料编码
            ,item_status        -- 物料状态
            ,nvl(real_ship_num,order_num) as real_ship_num  -- 实收数量
            ,unit_no            -- 物料开货单位编码
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE  ds=MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df')
        AND hh=(SELECT MAX(hh) FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds=MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df'))
        ) b 
    ON a.order_code = b.order_code
    INNER JOIN (
        SELECT  
            code            -- 顾客编码
            ,sap_code       -- sap门店编码
            ,short_name     -- 门店简称
            ,level          -- 门店级别
        FROM  udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds=MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
        AND hh=(SELECT MAX(hh) FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds=MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df'))
        ) c 
    ON a.customer_code = c.code
    ) d 
INNER JOIN (
    SELECT 
        pos_store_id    -- pos门店id
        ,store_code     -- 门店编码
        ,store_name     -- 门店名称
        ,sap_store_id   -- sap门店id
    FROM cmdm.dim_pub_store_basic 
    WHERE ds = MAX_PT('cmdm.dim_pub_store_basic ')
    ) f 
ON d.sap_code = f.sap_store_id
GROUP BY 
    d.sap_code
    ,d.customer_code
    ,f.store_code
    ,f.pos_store_id
    ,d.sap_product_code
    ,d.create_date
)
,sale AS 
    (SELECT
    d.material_code,(saleQuantity * switch_num) AS forecast_qty,order_dish_time_ex,busi_date,store_code
FROM    (
            SELECT  dish_connect_stan_id
                    ,ds
                    ,store_code
                    ,busi_date
                    ,quantity AS saleQuantity
                    ,order_dish_time_ex
            FROM    edw_prd.dwd_trd_order_di
            WHERE   ds >= '20230731'
            AND     dish_type IN ('1','3','4')
            AND     NVL(dish_abnormal_status,'X') <> 'retreat'
            AND     pos_id IN (
                        SELECT  pos_id
                        FROM    edw_prd.dwd_trd_pos_bill_di
                        WHERE   ds >= '20230731'
                        AND     pay_status = '2'
                    ) 
        ) a
INNER JOIN  (
                SELECT  mdm_dish_id
                        ,dish_unicode
                FROM    cmdm.dim_itm_dish
                WHERE   ds = MAX_PT('cmdm.dim_itm_dish')
                GROUP BY mdm_dish_id
                         ,dish_unicode
            ) b
ON      a.dish_connect_stan_id = b.mdm_dish_id
INNER JOIN  (
                SELECT  code
                        ,standard_code
                        ,switch_num
                FROM    udi.ods_ikms_dish_standard_df
                WHERE   ds = MAX_PT('udi.ods_ikms_dish_standard_df')
                AND     dept_id = '109763'
                AND     enable = 'Y'
                AND     del_flag = '0'
                AND     standard_code IN (
                            SELECT  dish_unicode
                            FROM    (
                                        SELECT  a.dish_code
                                                ,a.dish_name
                                                ,b.dish_unicode
                                        FROM    (
                                                    SELECT  code
                                                            ,dish_name
                                                            ,dish_code
                                                            ,pos_shop_code
                                                    FROM    udi.ods_ikms_dish_standard_df
                                                    WHERE   ds = MAX_PT('udi.ods_ikms_dish_standard_df')
                                                    AND     pos_shop_code = '102244'
                                                    AND     switch_num = 1
                                                    AND     del_flag = 0
                                                    AND     `enable` = 'Y'
                                                    AND     finished_goods = 'Y'
                                                ) a
                                        INNER JOIN  (
                                                        SELECT  store_code
                                                                ,dish_code
                                                                ,dish_unicode
                                                        FROM    cmdm.dim_itm_dish
                                                        WHERE   ds = MAX_PT('cmdm.dim_itm_dish')
                                                        AND     is_sale = 'Y'
                                                        AND     is_delete = 'N'
                                                        GROUP BY store_code
                                                                 ,dish_code
                                                                 ,dish_unicode
                                                    ) b
                                        ON      a.pos_shop_code = b.store_code
                                        AND     a.dish_code = b.dish_code
                                    ) 
                        ) 
            ) c
ON      b.dish_unicode = c.code
INNER JOIN 
    (SELECT
		b.material_code,
        material_name,
		b.CODE,
		b.dept_id,
		b.factory_code,
		b.flag 
	FROM
		(
		SELECT
			a.material_code,
            material_name,
			a.CODE,
			a.dept_id,
			a.factory_code,
			a.flag,
			ROW_NUMBER ( ) OVER ( PARTITION BY a.CODE, dept_id ORDER BY flag ASC ) rn 
		FROM
			(
			SELECT
				material_code,
                material_name,
				CODE,
				factory_code,
				dept_id,
				1 AS flag 
			FROM
                udi.ods_ikms_dish_standard_rel_df
            WHERE 
                ds = MAX_PT ('udi.ods_ikms_dish_standard_rel_df')
			AND 	del_flag = '0' UNION ALL
			SELECT
				material_code,
                material_name,
				CODE,
				a1.factory_code,
				a2.dept_id,
				2 AS flag 
			FROM    
                udi.ods_ikms_dish_material_rel_df a1
            LEFT JOIN ( SELECT factory_code, dept_id FROM udi.ods_ikms_dish_standard_rel_df  WHERE ds = MAX_PT ('udi.ods_ikms_dish_standard_rel_df') GROUP BY factory_code, dept_id ) a2 ON a1.factory_code = a2.factory_code 
            WHERE 
                ds = MAX_PT ('udi.ods_ikms_dish_standard_rel_df')
			AND
				del_flag = '0' 
			) a 
		WHERE
			a.dept_id = '109763' 
			--AND a.CODE IN ('40018','41076','41072','20014','98127','40160','78510','86617','42406','1001631')
		) b 
	WHERE
		rn = 1 
    ) d 
ON  c.standard_code = d.CODE
    )
SELECT 
    a.orderdate
    ,TO_CHAR(DATEADD(TO_DATE(a.orderdate,'yyyymmdd'),2,'dd'),'yyyymmdd') AS currdate
    ,a.shopname
    ,a.material_code
    ,a.material_name
    ,a.inventory
    ,a.trans_inventory
    ,a.recommendnum
    ,NVL(b.onTheWayNum,0) AS real_order
    ,SUM(NVL(c.forecast_qty,0)) AS sale
    ,a.inventory + a.trans_inventory + a.recommendnum - SUM(NVL(c.forecast_qty,0)) AS 仿真是否售罄
    ,a.inventory + a.trans_inventory + NVL(b.onTheWayNum,0) - SUM(NVL(c.forecast_qty,0)) AS 实际是否售罄
FROM 
    algo_recommend a
LEFT JOIN 
    real_recommend b 
ON  a.store_code = b.store_code AND a.material_code = b.material_code AND a.orderdate = b.create_date 
LEFT JOIN 
    sale c 
ON  a.store_code = c.store_code AND a.material_code = c.material_code 
AND c.order_dish_time_ex >= DATEADD(TO_DATE(a.orderdate,'yyyymmdd'),22,'hh')
AND c.order_dish_time_ex <= DATEADD(DATEADD(TO_DATE(a.orderdate,'yyyymmdd'),8,'hh'),3,'dd')
GROUP BY
    a.orderdate
    ,a.shopname
    ,a.material_code
    ,a.material_name
    ,a.inventory
    ,a.trans_inventory
    ,a.recommendnum
    ,NVL(b.onTheWayNum,0) 
;