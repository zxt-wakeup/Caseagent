--odps sql 
--********************************************************************--
--创建时间:2022-08-15 10:02:40
--创建者:刘杰  
--所属主题：桌数预测
--功能说明：霍尔特模型
--加工逻辑：
--影响说明：
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
set odps.sql.type.system.odps2 = true;
SET odps.pypy.enabled = FALSE;
SET odps.isolation.session.enable=true;
SET odps.sql.python.version=cp37;
WITH table_data as (
SELECT 
    store_code
    ,time_region
    ,store_table_cou
    FROM 
    (
        SELECT 
        a.store_code 
        ,b.time_region
        ,REGEXP_REPLACE(
        CONCAT_WS(
        ',',
        SORT_ARRAY(
            COLLECT_LIST(CONCAT_WS(':', a.ds, NVL(b.real_qty,'0')))
        )
        ),
        '\\d{8}:',
        ''
        ) AS store_table_cou
        ,SUM(NVL(b.real_qty,'0')) sum_tab
    FROM 
        (SELECT 
            ds,store_code 
        FROM 
            cmdm.dim_pub_store_basic 
        WHERE 
            ds >= '${ds_begin}' AND ds <= '${ds_end}'
        ) a 
    LEFT JOIN 
        (SELECT 
            ds
            ,store_code
            ,if(time_region!="22:00-(次)07:59","day","night") AS time_region
            ,SUM(real_qty) AS real_qty                                           
        FROM      
            alg_prd.ods_forecast_table_basedata_fix_di a                            
        WHERE    
            ds >= '${ds_begin}' AND ds <= '${ds_end}'        
        GROUP BY 
            ds
            ,store_code
            ,if(time_region!="22:00-(次)07:59","day","night")
        ) b
    ON a.ds = b.ds 
    AND a.store_code = b.store_code
    GROUP BY 
        a.store_code
        ,b.time_region
    ) tab
WHERE 
    tab.sum_tab > 0
),
pred_data as (
SELECT
store_code,time_region,hw_pred(store_table_cou) as pred_qty_list
FROM table_data
)，
pred_split_data as (
SELECT
store_code,time_region,pred_qty,ROW_NUMBER() OVER (PARTITION by store_code,time_region) as rn
FROM
(SELECT
store_code,time_region,pred_qty
FROM pred_data LATERAL VIEW EXPLODE(split(pred_qty_list,',')) col1 as pred_qty
) a
)
INSERT OVERWRITE TABLE alg_prd.dwd_forecast_table_model_di
PARTITION (ds='${ds_end}',source='hw')
SELECT 
    store_code
    ,time_region
    ,to_char(dateadd(to_date('${ds_end}','yyyymmdd'), rn+1, 'dd'),'yyyymmdd') AS pred_date
    ,int(round(pred_qty)) as pred_qty
    ,'' as calc_log
    ,'' as version
FROM pred_split_data
;

