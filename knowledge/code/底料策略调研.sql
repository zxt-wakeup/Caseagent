--odps sql 
--********************************************************************--
--创建时间:2023-05-15 13:39:36
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--物料出库
WITH TABLE AS 
    (SELECT  
        shop_id
        ,material_code
        ,material_name
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT) >= 8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(DATEADD(change_time,-1,'dd'),'yyyymmdd')) AS busi_date
        ,material_unit
        ,ABS(ROUND(SUM(NVL(change_amount,0)),2)) AS sale_quantity
        ,change_type
        ,change_type_name
    FROM    udi.ods_chain_scm_material_change_record_df
    WHERE   ds = MAX_PT("udi.ods_chain_scm_material_change_record_df") 
    --AND change_type = 'REDUCE_SALE' 
    AND     change_time >= '2023-04-01 08:00:00' 
    AND     shop_name = '北京二十六店'
    AND material_code IN (SELECT  material_code FROM udi.ods_chain_scm_material_category_rel_df WHERE ds = '20230513' AND category_id IN ('11501') GROUP BY material_code)
    GROUP BY shop_id
            ,material_code
            ,material_name
            ,material_unit
            ,change_type
            ,change_type_name
            ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT) >= 8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(DATEADD(change_time,-1,'dd'),'yyyymmdd'))
    )
,inventory AS 
    (SELECT 
        shop_id,material_code,available_stock,ds
    FROM 
        udi.src_seal_stock_scm_inventory_hf
    WHERE 
        ds >= '20230401'
    )
SELECT 
    a.material_name,
    a.material_code,
    a.material_unit,a.busi_date
    ,f.available_stock AS 期初库存
    ,NVL(a.sale_quantity,0) AS 订单销售出库
    ,NVL(b.sale_quantity,0) AS 开货收货入库
    ,NVL(c.sale_quantity,0) AS 领用
    ,NVL(d.sale_quantity,0) AS 盘亏出库
    ,NVL(e.sale_quantity,0) AS 盘盈入库
FROM 
    (SELECT * FROM table where change_type_name = '订单销售出库') a 
LEFT JOIN 
    (SELECT * FROM table where change_type_name = '开货收货入库') b
ON  a.material_code = b.material_code AND a.busi_date = b.busi_date AND a.material_unit = b.material_unit
LEFT JOIN 
    (SELECT material_name,material_code,material_unit,busi_date,SUM(sale_quantity) AS sale_quantity FROM table where change_type_name IN ('领用-外卖领用','领用-其他') GROUP BY material_name,material_code,material_unit,busi_date) c
ON  a.material_code = c.material_code AND a.busi_date = c.busi_date AND a.material_unit = c.material_unit
LEFT JOIN 
    (SELECT * FROM table where change_type_name IN ('盘亏出库')) d
ON  a.material_code = d.material_code AND a.busi_date = d.busi_date AND a.material_unit = d.material_unit
LEFT JOIN 
    (SELECT * FROM table where change_type_name IN ('盘盈入库')) e
ON  a.material_code = e.material_code AND a.busi_date = e.busi_date AND a.material_unit = e.material_unit
LEFT JOIN 
    inventory f 
ON  a.material_code = f.material_code AND a.busi_date = f.ds AND a.shop_id = f.shop_id

;



WITH tb AS (
SELECT bom_relate_id,dish_code,material_code,material_name,standard_name,stock_usage
    ,stock_unit_code,stock_unit --物料单位
    ,dish_unicode,standard_relate_id,priority,materia_relate_id
FROM (SELECT a.bom_relate_id,a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
        ,b.stock_unit_code,b.stock_unit --物料单位
        ,b.dish_unicode,b.standard_relate_id,priority,materia_relate_id
        ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
    FROM 
        (SELECT 
            bom_relate_id,dish_code
            ,ROW_NUMBER() OVER(PARTITION BY dish_code ORDER BY area_type DESC) rn 
        FROM 
            udi.src_aidish_pro_bom_area_df --BOM区域
        WHERE
            ds = '${bizdate}' AND change_status = "1" AND dr ='N' 
        AND dish_code = '90000258'
        ) a 
    INNER JOIN 
        (SELECT 
            bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
            ,stock_usage,stock_unit,stock_unit_code,dish_unicode,priority
        FROM 
            udi.src_aidish_pro_bom_stock_consume_df 
        WHERE 
            ds = '${bizdate}' AND status = 'Y' AND dr ='N'
        AND material_code IN (SELECT  material_code FROM udi.ods_chain_scm_material_category_rel_df WHERE ds = '20230527' AND category_id IN ('11501') GROUP BY material_code)
        ) b
    ON  a.bom_relate_id = b.bom_relate_id
    AND a.rn = 1
    --WHERE dish_unicode = '86564'
    )
    WHERE rn1 = 1)
SELECT * FROM tb
;




SELECT * 
FROM udi.src_ipms_pro_bom_material_df WHERE ds = 20230515
AND bom_relate_id = '550F48012D686F59000163E163B6C000'
;


SELECT  * FROM udi.ods_chain_scm_material_category_rel_df WHERE ds = '20230520' AND parent_category_name IN ('火锅底料')
;



SELECT
            --dish_unicode,dish_code
        *
        FROM cmdm.dim_itm_dish
        WHERE  
            dish_type IN ('1','2')
        AND is_delete = 'N' 
        AND 
            ds = MAX_PT ('cmdm.dim_itm_dish')
        AND store_name = '西安十一店'