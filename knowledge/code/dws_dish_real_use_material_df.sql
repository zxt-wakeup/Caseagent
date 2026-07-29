--odps sql 
--********************************************************************--
--创建时间:2023-09-28 10:47:41
--创建者:刘杰 
--所属主题：算法 - 毛利率计算
--功能说明：计算每个菜品每天使用的物料
--加工逻辑： 2.实际出库 使用物料实际出库,根据物料zh
--影响说明：会有一个菜一天对多个物料的情况，在下一层做汇总
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--菜品使用物料用量
WITH stock_usage AS 
    (SELECT * FROM alg_prd.dwd_dish_bom_deal_df WHERE ds = MAX_PT ('alg_prd.dwd_dish_bom_deal_df'))
--菜品销量
,dish_sale AS 
    (SELECT 
    a.adb_time,a.store_code,dish_code,a.dish_unicode,a.dish_price,NVL(d.zshl,0) AS zshl,a.sale_quantity + NVL(c.sale_quantity,0) AS sale_quantity,a.pay_money + NVL(c.pay_money,0) AS sale_money
FROM 
    (SELECT
	    adb_time,store_code,dish_code,dish_unicode,dish_price,sale_quantity,pay_money								
    FROM uds.ads_itm_dish_sale_shop_mi
    WHERE ms = '${bizmon}'
    AND adb_time = '${bizdate}'
    ) a 
LEFT JOIN  
    (SELECT store_code,dish_unicode,MAX(standard_name) AS standard_name,store_name FROM cmdm.dim_itm_dish WHERE ds = '${bizdate}' AND dish_type = '1' GROUP BY store_code,dish_unicode,store_name) b  
ON  a.store_code = b.store_code AND a.dish_unicode = b.dish_unicode 
LEFT JOIN 
    (SELECT
        adb_time,store_code,convert_dish_code,standard_name,SUM(sale_quantity) AS sale_quantity,SUM(pay_money) AS pay_money
    FROM uds.ads_itm_dish_combo_detail_mi
    WHERE ms = '${bizmon}'
    AND adb_time = '${bizdate}' 
    GROUP BY 
        adb_time,store_code,convert_dish_code,standard_name
    ) c    
ON  a.adb_time = c.adb_time AND a.store_code = c.store_code AND a.dish_code = c.convert_dish_code AND b.standard_name = c.standard_name
LEFT JOIN 
    (SELECT
        zcpbm,zcpmc,zgg,zmdmc,zshl,zpfl
    FROM udi.src_caiwu_view_dpmll_mdfgg_mi
    WHERE ms = '202308'
    ) d 
ON  b.store_name = d.zmdmc AND a.dish_code = d.zcpbm AND b.standard_name = d.zgg
 )
--物料实际出库，包含所有类型
,real_use AS 
    (SELECT  
        shop_id
        ,material_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT) >= 8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(DATEADD(change_time,-1,'dd'),'yyyymmdd')) AS busi_date
        ,ROUND(ABS(SUM(NVL(change_amount,0))),2) AS change_amount
        ,MAX(material_unit) AS material_unit
        ,MAX(material_unit_code) AS material_unit_code
    FROM    udi.ods_chain_scm_material_change_record_df
    WHERE   ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
    AND change_amount < 0
    AND change_type_name <> '销售预占'
    AND IF(CAST(SUBSTR(change_time,12,2) AS BIGINT) >= 8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(DATEADD(change_time,-1,'dd'),'yyyymmdd')) = '${bizdate}'
    GROUP BY 
        shop_id
         ,material_code
         ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT) >= 8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(DATEADD(change_time,-1,'dd'),'yyyymmdd'))
    )
,store AS
    (SELECT  store_code,pos_store_id
    FROM    cmdm.dim_pub_store_basic 
    WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
    )

INSERT OVERWRITE TABLE alg_prd.dws_dish_real_use_material_df PARTITION (ds = '${bizdate}')
SELECT 
    a.adb_time,a.store_code,a.dish_code,a.dish_unicode
    ,CAST(a.dish_price AS DOUBLE)
    ,CAST(a.sale_quantity AS DOUBLE)
    ,CAST(ROUND(a.sale_money,2) AS DOUBLE) AS sale_money
    ,b.material_code
    ,CAST(ROUND((a.sale_quantity * b.stock_usage)/(1-a.zshl),2) AS DOUBLE) AS material_quantity
    ,CAST(ROUND(SUM((a.sale_quantity * b.stock_usage)/(1-a.zshl)) OVER(PARTITION BY a.store_code,b.material_code ),2) AS DOUBLE) AS sum_material_quantity
    ,CAST(ROUND((a.sale_quantity * b.stock_usage)/(1-a.zshl) / SUM((a.sale_quantity * b.stock_usage)/(1-a.zshl)) OVER(PARTITION BY a.store_code,b.material_code ),2) AS DOUBLE) AS Proportion
    ,CAST(d.change_amount AS DOUBLE) AS sum_real_material_quantity
    ,CAST(ROUND(d.change_amount * ((a.sale_quantity * b.stock_usage)/(1-a.zshl) / SUM((a.sale_quantity * b.stock_usage)/(1-a.zshl)) OVER(PARTITION BY a.store_code,b.material_code )),2) AS DOUBLE) AS real_material_quantity
    ,material_unit
    ,material_unit_code
FROM 
    dish_sale a 
INNER JOIN 
    stock_usage b  
ON  a.store_code = b.store_code AND a.dish_unicode = b.dish_unicode
INNER JOIN 
    store c  
ON  a.store_code = c.store_code
INNER JOIN 
    real_use d 
ON c.pos_store_id = d.shop_id AND b.material_code = d.material_code
WHERE 
    NVL(a.sale_quantity,0) <> 0 AND NVL(b.stock_usage,0) <> 0
;
