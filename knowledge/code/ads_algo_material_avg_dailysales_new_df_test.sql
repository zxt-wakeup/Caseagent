--odps sql 
--********************************************************************--
--创建时间:2023-08-23 19:28:08
--创建者:孙文润 
--所属主题：(算法域)
--功能说明：（门店物料七日均销数据+替换物料合并）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH sale_out_first_old AS  --最近28天数据 剔除掉黑名单
    (SELECT 
        shop_id
        ,a.material_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
        AS busi_date
        ,IF (DATEDIFF(TO_DATE('${today}','yyyymmdd'),IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,change_time,dateadd(change_time,-1,'dd')))>=8,2,1) AS type
        ,ABS(ROUND(SUM(NVL((change_amount* b.unit_molecule) / b.unit_denominator,0)),2)) AS sale_quantity
        ,b.material_base_unit_name,b.material_base_unit_code
        ,material_replace_code
        ,WEEKDAY(TO_DATE(IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd')),'yyyymmdd')) AS week_day     --星期
    FROM udi.ods_chain_scm_material_change_record_df a 
    LEFT JOIN 
        (SELECT 
            material_unit_code,material_code,unit_denominator,unit_molecule,material_base_unit_code,unit_name AS material_base_unit_name 
        FROM 
            alg_prd.dwd_jxc_scm_stock_material_unit_df a 
        LEFT JOIN 
            (SELECT 
                msehi AS unit_code -- 单位编码
                ,MAX(mseht) AS unit_name -- 单位名称
            FROM udi.ods_caiwu_t006a_df 
            WHERE ds = MAX_PT('udi.ods_caiwu_t006a_df')
            AND spras = '1'
            GROUP BY msehi
            ) b 
        ON  a.material_base_unit_code = b.unit_code
        WHERE 
            ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
        ) b
    ON a.material_unit_code = b.material_unit_code
    AND a.material_code = b.material_code
    INNER JOIN 
        (SELECT
            material_code AS material_code_c,MAX(material_group_id) AS material_replace_code
            FROM alg_prd.src_jxc_scm_material_group_relation_df
            WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
            AND dr = 'N'
            GROUP BY material_code
        ) c  
    ON a.material_code = c.material_code_c
    WHERE ds = MAX_PT ("udi.ods_chain_scm_material_change_record_df")
    AND change_type = 'REDUCE_SALE' 
    AND change_time 
    BETWEEN CONCAT(TO_CHAR(TO_DATE('${today-28}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    AND CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    --AND shop_name = '北京四十五店'
    AND NOT EXISTS(SELECT 1 --日期/日期+门店
                    FROM alg_prd.ods_black_list_day b                    
                    where IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd')) = b.ds
                      and b.source in ('manual','low_sale','cp')
                      AND (b.store_code = '*' AND b.category = '*' AND b.dish_code = '*')
                      )
    GROUP BY 
        shop_id
        ,a.material_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
        ,IF (DATEDIFF(TO_DATE('${today}','yyyymmdd'),IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,change_time,dateadd(change_time,-1,'dd')))>=8,2,1)  
        ,b.material_base_unit_name,b.material_base_unit_code
        ,material_replace_code
    )
,sale_out_first_old_1 AS ( --取出最近非黑名单替换
    SELECT 
        shop_id
        ,material_code
        ,busi_date
        ,type
        ,sale_quantity
        ,material_base_unit_name
        ,material_base_unit_code
        ,material_replace_code
        ,week_day     --星期
        ,ROW_NUMBER() OVER(PARTITION BY shop_id,material_code,week_day,type ORDER BY busi_date DESC) AS rn 
FROM sale_out_first_old
    )
,sale_out_first_new AS 
    (SELECT 
        shop_id
        ,a.material_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
        AS busi_date
        ,IF (DATEDIFF(TO_DATE('${today}','yyyymmdd'),IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,change_time,dateadd(change_time,-1,'dd')))>=8,2,1) AS type
        ,ABS(ROUND(SUM(NVL((change_amount* b.unit_molecule) / b.unit_denominator,0)),2)) AS sale_quantity
        ,b.material_base_unit_name,b.material_base_unit_code
        ,material_replace_code
        ,WEEKDAY(TO_DATE(IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd')),'yyyymmdd')) AS week_day     --星期
    FROM udi.ods_chain_scm_material_change_record_df a 
    LEFT JOIN 
        (SELECT 
            material_unit_code,material_code,unit_denominator,unit_molecule,material_base_unit_code,unit_name AS material_base_unit_name 
        FROM 
            alg_prd.dwd_jxc_scm_stock_material_unit_df a 
        LEFT JOIN 
            (SELECT 
                msehi AS unit_code -- 单位编码
                ,MAX(mseht) AS unit_name -- 单位名称
            FROM udi.ods_caiwu_t006a_df 
            WHERE ds = MAX_PT('udi.ods_caiwu_t006a_df')
            AND spras = '1'
            GROUP BY msehi
            ) b 
        ON  a.material_base_unit_code = b.unit_code
        WHERE 
            ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
        ) b
    ON a.material_unit_code = b.material_unit_code
    AND a.material_code = b.material_code
    INNER JOIN 
        (SELECT
            material_code AS material_code_c,MAX(material_group_id) AS material_replace_code
            FROM alg_prd.src_jxc_scm_material_group_relation_df
            WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
            AND dr = 'N'
            GROUP BY material_code
        ) c  
    ON a.material_code = c.material_code_c
    WHERE ds = MAX_PT ("udi.ods_chain_scm_material_change_record_df")
    AND change_type = 'REDUCE_SALE' 
    AND change_time 
    BETWEEN CONCAT(TO_CHAR(TO_DATE('${today-14}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    AND CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    --AND shop_name = '北京四十五店'
    GROUP BY 
        shop_id
        ,a.material_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
        ,IF (DATEDIFF(TO_DATE('${today}','yyyymmdd'),IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,change_time,dateadd(change_time,-1,'dd')))>=8,2,1)  
        ,b.material_base_unit_name,b.material_base_unit_code
        ,material_replace_code
    )
,sale_out_first AS ( --最近14天数据 标注黑名单
    SELECT 
         a.shop_id
        ,a.material_code
        ,a.busi_date
        ,a.type
        ,CASE WHEN b1.flag IS NULL OR c.sale_quantity IS NULL THEN a.sale_quantity ELSE c.sale_quantity END AS sale_quantity
        ,a.material_base_unit_name
        ,a.material_base_unit_code
        ,a.material_replace_code
        ,a.week_day     --星期    
    FROM sale_out_first_new AS a
    LEFT JOIN 
        (SELECT DISTINCT ds AS flag 
        FROM alg_prd.ods_black_list_day b
        WHERE store_code = '*' AND category = '*' AND dish_code = '*'
        AND b.source in ('manual','low_sale','cp')
        ) b1 
    ON  a.busi_date = b1.flag
    LEFT JOIN 
        sale_out_first_old_1 c
    ON  a.shop_id = c.shop_id 
    AND a.material_code = c.material_code 
    AND a.type = c.type
    AND c.rn = 1
    AND a.week_day = c.week_day
)
,main_material_code AS 
    (SELECT 
        * 
    FROM 
        (SELECT 
        material_replace_code,material_code,shop_id,material_base_unit_code,material_base_unit_name,recommendnum,store_name AS shop_name,material_name
        ,ROW_NUMBER() OVER (PARTITION BY shop_id,material_replace_code ORDER BY recommendnum DESC ) rn 
    FROM 
        alg_prd_dev.ads_algo_material_recommend_check_df
    WHERE
        ds = '${todayhh}' 
    AND STATUS IN (0,3) AND NVL(material_replace_code,'X') <> 'X')
    WHERE rn = 1
    )
,unit AS 
    (SELECT 
        material_unit_code,c.unit_name AS material_unit_name,material_code,unit_denominator ,unit_molecule,material_base_unit_code,b.unit_name 
    FROM 
        alg_prd.dwd_jxc_scm_stock_material_unit_df a 
    LEFT JOIN 
        (SELECT 
            msehi AS unit_code -- 单位编码
            ,MAX(mseht) AS unit_name -- 单位名称
        FROM udi.ods_caiwu_t006a_df 
        WHERE ds = '${bizdate}'
        AND spras = '1'
        GROUP BY msehi
        ) b 
    ON  a.material_base_unit_code = b.unit_code
    LEFT JOIN 
        (SELECT 
            msehi AS unit_code -- 单位编码
            ,MAX(mseht) AS unit_name -- 单位名称
        FROM udi.ods_caiwu_t006a_df 
        WHERE ds = '${bizdate}'
        AND spras = '1'
        GROUP BY msehi
        ) c 
    ON  a.material_unit_code = c.unit_code
    WHERE 
        ds = '${bizdate}'
    )
,sale_out AS 
    (SELECT 
        a.shop_id
        ,a.material_code
        ,b.busi_date
        ,b.type
        ,SUM(NVL((b.sale_quantity * unit_denominator / unit_molecule),0)) AS sale_quantity
        ,a.material_base_unit_name
        ,a.material_base_unit_code
    FROM 
        main_material_code a 
    INNER JOIN 
        sale_out_first b  
    ON  a.material_replace_code = b.material_replace_code
    AND a.shop_id = b.shop_id
    LEFT JOIN 
        unit c 
    ON  b.material_code = c.material_code AND a.material_base_unit_name = c.material_unit_name
    GROUP BY 
        a.shop_id
        ,a.material_code
        ,b.busi_date
        ,b.type
        ,a.material_base_unit_name
        ,a.material_base_unit_code
    )
, sale_out1 AS 
    (SELECT 
        shop_id,material_code,busi_date,sale_quantity,type,material_base_unit_name,material_base_unit_code
        ,ROW_NUMBER() OVER (PARTITION By shop_id,material_code,type ORDER BY sale_quantity) rn 
    FROM 
        sale_out
    )
, sale_out2 AS 
    (SELECT 
        shop_id,material_code,busi_date,sale_quantity,type,material_base_unit_name,material_base_unit_code
        ,ROW_NUMBER() OVER (PARTITION By shop_id,material_code,type ORDER BY sale_quantity DESC) rn 
    FROM 
        sale_out
    )
INSERT OVERWRITE TABLE alg_prd_dev.ads_algo_material_avg_dailysales_new_df PARTITION (ds = '${bizdate}')
SELECT 
    a.shop_id
    ,a.shop_name
    ,a.material_name
    ,a.material_code
    ,ROUND(NVL(SUM(IF(b.type=1,b.sale_quantity,0))/SUM(IF(b.type=1,1,0)),0),2) AS avg_dailysales_7
    ,b.material_base_unit_name
    ,b.material_base_unit_code
    ,CAST(TO_CHAR(GETDATE(),'yyyymmddhhmiss') AS BIGINT ) AS version
    ,ROUND(SUM(IF(c.rn<=3,CASE WHEN a.material_code = '1700015' THEN c.sale_quantity*1 ELSE c.sale_quantity END,0))/6,2) AS avg_dailysales_high
    ,ROUND(SUM(IF(b.rn<=4,CASE WHEN a.material_code = '1700015' THEN b.sale_quantity*1 ELSE b.sale_quantity END,0))/8,2) AS avg_dailysales_low
FROM 
    main_material_code a 
INNER JOIN
    sale_out1 b
ON a.shop_id = b.shop_id
AND a.material_code = b.material_code
INNER JOIN 
    sale_out2 c
ON a.shop_id = c.shop_id
AND a.material_code = c.material_code
AND b.rn = c.rn 
AND b.type = c.type
GROUP BY 
    a.shop_id
    ,a.shop_name
    ,a.material_name
    ,a.material_code
    ,b.material_base_unit_name
    ,b.material_base_unit_code
;
