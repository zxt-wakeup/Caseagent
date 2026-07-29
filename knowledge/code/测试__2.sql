----核查表中的盘点数据更改为：近两次盘点日的盘差加和、最近一次盘点的日期

,inventory_count_two AS (
    SELECT
    t1.shop_id,MAX(t1.inventory_date) AS inventory_date,t1.material_code,sum(change_amount) as change_amount
    FROM
    (
        SELECT 
        shop_id,inventory_date,material_code
        FROM 
        (SELECT 
            shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8) AS inventory_date,material_code
            ,ROW_NUMBER() OVER (PARTITION BY shop_id,material_code ORDER BY SUBSTR(REPLACE(inventory_date,'-',''),1,8) DESC) rn 
        FROM 
            udi.ods_chain_scm_inventory_count_details_df
        WHERE 
            ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
          --AND shop_id = 'C13352589C000000A60000000016E000'
          AND shop_name = '北京新四店'
          AND material_code = '4024178'
        )
        WHERE rn <= 2
    ) t1
    JOIN 
    (
        SELECT 
            shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8) AS inventory_date,material_code,change_amount
        FROM 
            udi.ods_chain_scm_inventory_count_details_df
        WHERE 
            ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
    ) t2
    ON  t1.shop_id=t2.shop_id and t1.inventory_date=t2.inventory_date and t1.material_code=t2.material_code
    group by t1.shop_id,t1.material_code 
)


CREATE TABLE IF NOT EXISTS alg_prd_dev.src_feishu_dish_bom_not_df(
	txzt_text STRING COMMENT '填写数据'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='菜品BOM缺失白名单');
CREATE TABLE IF NOT EXISTS alg_prd.src_feishu_dish_bom_not_df(
	txzt_text STRING COMMENT '填写数据'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='菜品BOM缺失白名单');