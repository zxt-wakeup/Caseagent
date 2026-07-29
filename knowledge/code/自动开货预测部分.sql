--odps sql 
--********************************************************************--
--创建时间:2022-12-23 15:01:06
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH tb AS (SELECT a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                ,b.stock_unit_code,b.stock_unit --物料单位
                ,b.dish_unicode,b.standard_relate_id
            FROM 
                (SELECT 
                    bom_relate_id,dish_code
                    ,ROW_NUMBER() OVER(PARTITION BY dish_code ORDER BY area_type DESC) rn 
                FROM 
                    udi.src_aidish_pro_bom_area_df 
                WHERE
                    ds = '${bizdate}' AND change_status = "1" AND dr ='N'
                ) a 
            INNER JOIN 
                (SELECT 
                    bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                    ,stock_usage,stock_unit,stock_unit_code,dish_unicode
                FROM 
                    udi.src_aidish_pro_bom_stock_consume_df 
                WHERE 
                    ds = '${bizdate}' AND status = 'Y' AND dr ='N'
                ) b
            ON  a.bom_relate_id = b.bom_relate_id
            AND a.rn = 1)
SELECT a.*,tb.*
FROM alg_prd.ads_forecast_dish_sale_evaluation_di a 
left join tb 
 ON a.dish_unicode = tb.dish_unicode
WHERE a.ds = '${bizdate}'
AND a.model = 'final'
--AND a.store_code in ('101299','109581','101275','108350')
AND tb.stock_unit is null
AND a.dish_type_children_code IN ('4567','19999')
;

SELECT dish_unicode
 FROM alg_prd.ads_forecast_dish_sale_evaluation_di
where ds = 20221224
AND model = 'final'
AND dish_type_children_code = '4567'
group by dish_unicode
;



SELECT a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                ,b.stock_unit_code,b.stock_unit --物料单位
                ,b.dish_unicode,b.standard_relate_id
            FROM 
                (SELECT 
                    bom_relate_id,dish_code
                    ,ROW_NUMBER() OVER(PARTITION BY dish_code ORDER BY area_type DESC) rn 
                FROM 
                    udi.src_aidish_pro_bom_area_df 
                WHERE
                    ds = '${bizdate}' AND change_status = "1" AND dr ='N'
                ) a 
            INNER JOIN 
                (SELECT 
                    bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                    ,stock_usage,stock_unit,stock_unit_code,dish_unicode
                FROM 
                    udi.src_aidish_pro_bom_stock_consume_df 
                WHERE 
                    ds = '${bizdate}' AND status = 'Y' AND dr ='N'
                ) b
            ON  a.bom_relate_id = b.bom_relate_id
            AND a.rn = 1
WHERE EXISTS(SELECT 1 FROM alg_prd.ads_forecast_dish_sale_evaluation_di a 
            WHERE a.dish_unicode = b.dish_unicode
            AND a.ds = '${bizdate}'
            AND a.model = 'final' )
;


SELECT a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                ,b.stock_unit_code,b.stock_unit --物料单位
                ,b.dish_unicode,b.standard_relate_id
            FROM 
                (SELECT 
                    bom_relate_id,dish_code
                    ,ROW_NUMBER() OVER(PARTITION BY dish_code ORDER BY area_type DESC) rn 
                FROM 
                    udi.src_aidish_pro_bom_area_df 
                WHERE
                    ds = '${bizdate}' AND change_status = "1" AND dr ='N'
                ) a 
            INNER JOIN 
                (SELECT 
                    bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                    ,stock_usage,stock_unit,stock_unit_code,dish_unicode
                FROM 
                    udi.src_aidish_pro_bom_stock_consume_df 
                WHERE 
                    ds = '${bizdate}' AND status = 'Y' AND dr ='N'
                ) b
            ON  a.bom_relate_id = b.bom_relate_id
            AND a.rn = 1
WHERE b.dish_unicode IN ('1000224','1000614','97632')



SELECT ds,forecast_date 
FROM alg_prd.dwd_forecast_dish_calssify_model_di
WHERE ds >= 20221219
AND source = 'lgbm'
group by ds,forecast_date



-----交期
SELECT 
    DISTINCT 
    store_code
    --,a.dish_code
    ,b.material_code
    ,b.material_name
    ,b.stock_unit
    ,e.short_name
    ,c.dish_type_parent_code --大类编码
    ,c.dish_type_parent_name --大类名称
    ,NVL(NVL(g.arrival_period,h.arrival_period),i.arrival_period) AS arrival_period
FROM 
    (SELECT 
        bom_relate_id,dish_code
        ,ROW_NUMBER() OVER(PARTITION BY dish_code ORDER BY area_type DESC) rn 
    FROM 
        udi.src_aidish_pro_bom_area_df 
    WHERE
        ds = '${bizdate}' AND change_status = "1" AND dr ='N'
    ) a 
INNER JOIN 
    (SELECT 
        bom_relate_id,material_code,material_name,stock_unit
    FROM 
        udi.src_aidish_pro_bom_stock_consume_df 
    WHERE 
        ds = '${bizdate}' AND status = 'Y' AND dr ='N'
    GROUP BY 
        bom_relate_id,material_name,material_code,stock_unit
    ) b
ON  a.bom_relate_id = b.bom_relate_id
AND a.rn = 1
INNER JOIN
    (SELECT
        store_code,dish_code,dish_type_parent_code,dish_type_parent_name
        FROM cmdm.dim_itm_dish
        WHERE  
            is_delete = 'N' 
        AND ds = '${bizdate}'
        AND dish_type_parent_name = '酒水'
        GROUP BY 
            store_code,dish_code,dish_type_parent_code,dish_type_parent_name
        ) c 
ON a.dish_code = c.dish_code
INNER JOIN 
    (SELECT 
        source_code,sap_code
    FROM 
        udi_dev.gyl_t_product_sku_3
    WHERE 
        ds = '20221103'
    ) d 
ON  b.material_code = d.sap_code
INNER JOIN 
    (SELECT 
        sap_shop_code,ps_code
    FROM 
        udi.ods_aidish_td_shop_df
    WHERE ds = '${bizdate}'
    ) f 
ON  c.store_code = f.ps_code
INNER JOIN 
    (SELECT code,short_name,sap_code
    FROM udi_dev.src_gyl_t_base_organization_df 
    WHERE ds = '20221116'
    ) e 
ON  f.sap_shop_code = e.sap_code
LEFT JOIN 
    (SELECT 
        product_id,customer_id,arrival_period
    FROM 
        udi_dev.src_shuhai_t_customer_product_period_rel_df
    WHERE ds = '20221102'
    ) g 
ON  e.code = g.customer_id AND d.source_code = g.product_id
LEFT JOIN 
    (SELECT 
        shop_id,arrival_period
    FROM 
        udi_dev.src_shuhai_t_shop_df
    WHERE ds = '20221109'
    ) h 
ON  e.code = h.shop_id
LEFT JOIN 
    (SELECT 
        company_id,arrival_period
    FROM 
        udi_dev.src_shuhai_t_company_df
    WHERE ds = '20221109'
    ) i 
ON  e.code = i.company_id
-- WHERE --a.dish_code = '13040274'
-- --AND 
-- c.store_code = '107515'
;




SELECT calc_date,biz_date,COUNT(1)
FROM alg_prd.ads_forecast_dish_sale_data_di
WHERE ds = 20221224
GROUP BY calc_date,biz_date
;
SELECT calc_date,biz_date,COUNT(1)
FROM alg_prd.ads_forecast_dish_sale_data_di
WHERE ds = 20221225
GROUP BY calc_date,biz_date
;
SELECT calc_date,biz_date,COUNT(1)
FROM alg_prd.ads_forecast_dish_sale_data_di
WHERE ds = 20221226
GROUP BY calc_date,biz_date
;




SELECT * FROM alg_prd.ads_material_recommend_num_di
where ds = 20230110
;


CREATE TABLE IF NOT EXISTS alg_prd.algo_smartorder_order_task_hi(
	version STRING COMMENT '版本号',
	calc_date STRING COMMENT '计算日',
	calc_hour STRING COMMENT '计算小时',
	create_time DATETIME COMMENT '创建时间',
	finish_time DATETIME COMMENT '结束时间',
	status_code STRING COMMENT '状态编码',
	status_msg STRING COMMENT '状态结构',
	run_log STRING COMMENT '校验日志',
	order_cnt STRING COMMENT '取数范围',
	success_order_cnt INT COMMENT '成功数量',
	error_order_cnt INT COMMENT '失败数量',
	warning_order_cnt INT COMMENT '警告数量',
	`conf` STRING COMMENT '资源配置',
	order_conf STRING COMMENT '取数明细',
	source STRING COMMENT '状态'
) 
PARTITIONED BY (ds STRING,
	hh STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='自动开货任务状态');


SELECT *
FROM alg_prd.ads_znrs_forecast_table_evaluation_di
WHERE ds = 20230110
;



SELECT *
FROM alg_prd.algo_smartorder_order_task_hi
WHERE ds = 20230112
AND hh = '14'
;
SELECT *
FROM alg_prd.algo_smartorder_order_task_hi
WHERE ds = 20230112
AND hh = 'result'
;

SELECT *
FROM alg_prd_dev.task_test
WHERE ds = 20230110
AND hh = 10
;



drop table alg_prd_dev.task_test;



SELECT calc_date,biz_date
FROM alg_prd.ads_forecast_dish_sale_data_di
WHERE ds = 20230110
group by calc_date,biz_date



SELECT *
FROM alg_prd.algo_smartorder_order_task_hi
WHERE ds = 20230118
;

select * from alg_prd.ads_znrs_forecast_table_evaluation_di
where ds = 20230120
;

SELECT * 
FROM alg_prd.algo_smartorder_order_task_hi
WHERE ds = 20230130
;