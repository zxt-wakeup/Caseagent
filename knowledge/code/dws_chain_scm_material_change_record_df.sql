--odps sql 
--********************************************************************--
--create time:2025-10-11 11:23:31
--********************************************************************--

set odps.sql.type.system.odps2 = true;



-----菜品BOM对应物料信息
WITH 
md AS (SELECT store_code,pos_store_id,store_name,NVL(city_code,1) AS city_id,1 AS cou
         FROM argo_2.ads_algo_gyl_base_organization_day_df
         where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
         and nation_code='CHN'
        )
------损耗率
,loss AS (SELECT dish_code,material_code,updated_time,use_rate
            FROM (
                SELECT dish_code,material_code,updated_time
                ,row_number() OVER (PARTITION BY dish_code,material_code ORDER BY updated_time DESC) AS rn
                ,ROUND(1 - loss_rate/100,4) AS use_rate
                FROM udi.ods_chain_pro_dish_loss_record_df
               WHERE ds = MAX_PT('udi.ods_chain_pro_dish_loss_record_df')
                 AND loss_rate > 0
                 AND dr = 'N'
                 --AND dish_code = '90002575'
                 --AND material_code = '4733427'
            )
            WHERE rn = 1
                )
,table2 as (SELECT
  id,
  relate_id,
  bom_relate_id,
  material_name,
  material_code,
  updated_name,
  updated_time,
  updated_code,
  dr,
  change_status,
  channel_code,
  taste_relate_id,
  bom_material_type,
  deduct_id,
  ds
 FROM udi.src_pos_pro_bom_material_df
 WHERE ds = '${bizdate}' 
 and dr = 'Y'
) 
,tb_fgd_old AS ( 
    SELECT tb_fgd.store_code,tb_fgd.shop_id,tb_fgd.dish_code,tb_fgd.material_code
                ,tb_fgd.material_name,tb_fgd.standard_name,tb_fgd.stock_usage
                ,tb_fgd.stock_unit_code,tb_fgd.stock_unit --物料单位
                ,tb_fgd.dish_unicode,tb_fgd.standard_relate_id
                ,tb_fgd.materia_relate_id
                ,tb_fgd.priority
                ,tb_fgd.bom_relate_id
                ,c.unit_denominator
                ,c.unit_molecule
            FROM (SELECT a.store_code,a.shop_id,a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                    ,b.stock_unit_code,b.stock_unit --物料单位
                    ,b.dish_unicode,b.standard_relate_id  ,materia_relate_id,priority
                    ,a.bom_relate_id
                    --,RANK() OVER(PARTITION BY a.store_code,dish_unicode,standard_relate_id,materia_relate_id,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
                FROM 
                    (
                        SELECT a.store_code,a.pos_store_id AS shop_id,a.bom_relate_id,a.dish_code
                        FROM argo_2.dwd_bom_relate_view_df a
                        where ds = MAX_PT('argo_2.dwd_bom_relate_view_df')
                    ) a 
                INNER JOIN 
                    (SELECT 
                        bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                        ,stock_usage,stock_unit,stock_unit_code,dish_unicode
                        ,priority
                        -- ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,materia_relate_id ORDER BY CAST (priority AS INT) DESC) rn1
                    FROM 
                        udi.src_aidish_pro_bom_stock_consume_df AS a
                    WHERE 
                        ds = MAX_PT('udi.src_aidish_pro_bom_stock_consume_df') AND status = 'Y' AND dr ='N'
                        --AND bom_relate_id = '6B3FE4B7165D0BAC0000000012178000'
                        --AND dish_unicode = '77908'
                        --下面口味
                        and not EXISTS  (
                        select 1 from table2
                        where a.materia_relate_id = table2.relate_id
                        )
                        --上面口味
                    ) b
                ON  a.bom_relate_id = b.bom_relate_id
                -- AND a.rn = 1
                -- AND b.rn = 1
                ) AS tb_fgd
                JOIN alg_prd.dwd_jxc_scm_stock_material_unit_df AS c --基本单位
                ON tb_fgd.material_code = c.material_code
                AND tb_fgd.stock_unit_code = c.material_unit_code
                AND c.ds = max_pt('alg_prd.dwd_jxc_scm_stock_material_unit_df')
  --WHERE rn1 = 1 
  --WHERE tb_fgd.store_code = '105798'
  --AND tb_fgd.material_code = '3727917' 
)
,tb_fgd_qc AS (
    SELECT tb_fgd.shop_id,tb_fgd.material_code,tb_fgd.dish_unicode
    FROM tb_fgd_old AS tb_fgd
    GROUP BY tb_fgd.shop_id,tb_fgd.material_code,tb_fgd.dish_unicode HAVING count(1) = 1
)
,tb_fgd AS (
    SELECT *
    FROM tb_fgd_old
    WHERE EXISTS(
        SELECT 1 
        FROM tb_fgd_qc
        WHERE tb_fgd_old.shop_id = tb_fgd_qc.shop_id
          AND tb_fgd_old.material_code = tb_fgd_qc.material_code
          AND tb_fgd_old.dish_unicode = tb_fgd_qc.dish_unicode
    )
)
,ods_chain_scm_material_change_record_df_new AS (
SELECT a.shop_id,
       a.material_code,
    a.material_unit,
    a.material_unit_code,
    change_type,
    a.dish_info,
    NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),',', 1),'xxxx') dish_code,
    REGEXP_EXTRACT(a.dish_info,'.*?\\((\\d+),(\\d+)\\).*',2) AS dish_unicode,
    a.dish_num,
    change_time,
    IF(a.dish_info NOT LIKE '%口味%',IF(NVL(CAST (a.dish_num / NVL(loss.use_rate,1) * NVL(tb_fgd.stock_usage,0) * IF(NVL(unit_denominator,0)=0,0,NVL(unit_molecule,0)/unit_denominator)AS FLOAT),0)<=0 
     ,ABS(change_amount)
     ,CAST (a.dish_num / NVL(loss.use_rate,1) * NVL(tb_fgd.stock_usage,0) * IF(NVL(unit_denominator,0)=0,0,NVL(unit_molecule,0)/unit_denominator)AS FLOAT))
     ,ABS(change_amount)
     ) AS change_amount
     ,a.dish_num / NVL(loss.use_rate,1) * NVL(tb_fgd.stock_usage,0) * IF(NVL(unit_denominator,0)=0,0,NVL(unit_molecule,0)/unit_denominator) AS xkj
     ,NVL(unit_molecule,0) AS "分子"
     ,unit_denominator AS "分母"
     ,NVL(loss.use_rate,1) AS "损耗"
     ,bom_relate_id
     ,NVL(tb_fgd.stock_usage,0) AS "扣减"
     ,change_amount AS ys_1,
    new_amount    
FROM udi.ods_chain_scm_material_change_record_df AS a
LEFT JOIN loss
 ON loss.dish_code = NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),',', 1),'xxxx')
AND loss.material_code = a.material_code
--AND loss.shop_id = a.shop_id
LEFT JOIN tb_fgd
  ON a.shop_id = tb_fgd.shop_id
 AND a.material_code = tb_fgd.material_code
 AND REGEXP_EXTRACT(a.dish_info,'.*?\\((\\d+),(\\d+)\\).*',2) = tb_fgd.dish_unicode
WHERE a.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
     AND a.change_time >= TO_DATE('${today-60}', 'yyyymmdd')
     --AND a.change_time <= TO_DATE('${bizdate}', 'yyyymmdd')
     AND a.change_type = 'REDUCE_SALE'
     AND NOT EXISTS
   (SELECT 1
            FROM (SELECT pos_store_id,
                         dish_code,
                         SUM(IF(is_sale = 'Y' AND is_delete = 'N', 1, 0)) AS dish_status
                    FROM cmdm.dim_itm_dish
                   WHERE ds = MAX_PT("cmdm.dim_itm_dish")
                   GROUP BY pos_store_id, dish_code
                   union 
                    select shop_id as pos_store_id,dish_code,
                        sum(if(eff_status=1 and state=1,1,0)) as dish_status
                    from argo_2.ads_yc_store_dish_df
                    where ds = max_pt('argo_2.ads_yc_store_dish_df')
                    group by shop_id,dish_code
                   ) d
           WHERE dish_status = 0
             AND a.shop_id = d.pos_store_id
             AND NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),
                                     ',',
                                     1),
                     'xxxx') = d.dish_code)
--AND a.shop_name = '南昌八店'
--AND a.material_code IN ('3724469','4032762')
  --AND NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),
  --                                   ',',
  --                                   1),
  --                   'xxxx') IN ('90001027','70001476','70000906','09040055','90005840')
)

,rl AS (
    SELECT 
    TO_CHAR(use_date, 'yyyymmdd') use_date
    ,week_day
    ,date_attribute
    ,sales_blacklist
    ,IF(sales_blacklist = 1,3,date_attribute) AS rl_type --3节假日 2低峰 1高峰
    ,1 AS lg
FROM 
    argo_2.ads_alg_ieos_marketing_calendar_df 
WHERE ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
)
,tb_new AS (
    --新品
SELECT pos_store_id AS shop_id 
      ,store_code
      ,dish_unicode
      ,'1' AS lg
FROM argo_2.dwd_dish_new_final_df
WHERE ds = MAX_PT('argo_2.dwd_dish_new_final_df')
  AND dish_unicode IS NOT NULL
GROUP BY pos_store_id
      ,store_code
      ,dish_unicode
)
--整理新品基础数据 
,tb_new_da AS (
    SELECT a.shop_id,
         a.material_code,
         a.material_unit,
         a.material_unit_code,
         b.manager_region_name, --大区
         a.dish_unicode,
         change_type,
         a.dish_code,
         IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd')) AS busi_date,
         ROUND(SUM(NVL(change_amount, 0)), 2) AS change_amount,   
         1 AS lg     
    FROM ods_chain_scm_material_change_record_df_new a
   INNER JOIN argo_2.ads_algo_gyl_base_organization_day_df b
      ON b.pos_store_id = a.shop_id
   JOIN tb_new
     ON a.dish_unicode = tb_new.dish_unicode
    AND a.shop_id = tb_new.shop_id
    where b.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
GROUP BY a.shop_id,
         a.material_code,
         a.material_unit,
         a.material_unit_code,
         b.manager_region_name,
         change_type,
         a.dish_code,
         a.dish_unicode, 
         IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd'))
)
  --新品到这就好了，营销品需要数据过滤后和新品基础数据合并，根据逻辑计算高低峰
,tb_new_da_t AS (
SELECT tb_new_da.shop_id,
       tb_new_da.material_code,
       tb_new_da.material_unit,
       tb_new_da.material_unit_code,
       tb_new_da.manager_region_name, --大区
       tb_new_da.dish_unicode,
       tb_new_da.change_type,
       tb_new_da.dish_code,
       tb_new_da.busi_date,
       tb_new_da.change_amount,   
       tb_new_da.lg,
       b.busi_date AS new_t
FROM tb_new_da
JOIN (
    SELECT shop_id,material_code,dish_unicode
          ,MIN(busi_date) AS busi_date --取到最小日期当作t日，t日之前的数据需要根据最新高低峰进行回刷
    FROM tb_new_da 
    WHERE tb_new_da.busi_date >= '${bizdate_14}'
    GROUP BY shop_id,material_code,dish_unicode
) AS b 
  ON tb_new_da.shop_id = b.shop_id
 AND tb_new_da.material_code = b.material_code
 AND tb_new_da.dish_unicode = b.dish_unicode
WHERE tb_new_da.busi_date >= '${bizdate_14}'
    AND NVL(change_amount, 0) > 0
)
,pg_tb AS (SELECT st.store_code
                  ,st.store_name
                  ,max_num   --最大点餐数量
                  ,c.shop_id --门店id
                  ,NVL(m.dish_unicode,m2.dish_unicode) AS dish_unicode  --关联菜品信息
                  ,dh.dish_code
                  ,dh.dish_name
                  ,dh.dish_type_children_code
                  ,dh.dish_type_children_name
                  ,b.name    --菜品类别
                  ,b.sort_no --关联菜品分组
                  ,a.dish_code AS pg_dish_code
                  ,a.dish_name AS pg_dish_name
            FROM (SELECT *
                    FROM udi.ods_ipms_pro_dish_group_detail_df AS c
                    WHERE c.ds = '${bizdate}'
                    AND c.dr = 'N') AS c  ---套餐菜品明细
            JOIN (SELECT name,sort_no,id,shop_id,dish_relate_id
                    FROM udi.ods_ipms_pro_dish_group_df 
                    WHERE ds = '${bizdate}'
                    AND dr = 'N') AS b  ---套餐分组
                ON b.id = c.group_relate_id
                AND b.shop_id = c.shop_id
            JOIN (SELECT dish_code,dish_name,relate_id,shop_id
                    FROM udi.ods_pcm_pro_dish_df
                    WHERE ds = '${bizdate}' 
                    AND dr = 'N'
                    AND dish_type = '4') AS a  ---套餐信息
                ON b.dish_relate_id = a.relate_id
                AND b.shop_id = a.shop_id
            LEFT JOIN (
                select t1.id,t1.shop_id,t2.dish_unicode
                from
                (
                    SELECT id,shop_id,dish_standard_relate_id
                    FROM udi.ODS_IPMS_PRO_POT_DISH_DF
                    WHERE ds = '${bizdate}'  
                    group by id,shop_id,dish_standard_relate_id
                ) t1
                left join (
                    SELECT shop_id,dish_unicode,relate_id
                        FROM udi.ods_pcm_pro_dish_standard_di
                        WHERE ds = '${bizdate}'  
                        GROUP BY shop_id,dish_unicode,relate_id
                ) t2
                on t1.shop_id = t2.shop_id and t1.dish_standard_relate_id = t2.relate_id) AS m 
                ON c.shop_id = m.shop_id
                -- AND c.dish_id = m.dish_id
                AND c.dish_standard_relate_id = m.id
            LEFT JOIN (SELECT shop_id,dish_unicode,relate_id
                        FROM udi.ods_pcm_pro_dish_standard_di
                        WHERE ds = '${bizdate}'  
                        GROUP BY shop_id,dish_unicode,relate_id) AS m2
                ON c.shop_id = m2.shop_id
                AND c.dish_standard_relate_id = m2.relate_id
            LEFT JOIN (SELECT store_code,store_name,pos_store_id
                        FROM cmdm.dim_pub_store_basic_lite
                        WHERE ds = max_pt('cmdm.dim_pub_store_basic_lite')
                        ) AS st
                ON c.shop_id = st.pos_store_id
            LEFT JOIN (SELECT pos_store_id,dish_code,dish_unicode,MAX(dish_name) AS dish_name
                            ,dish_type_children_code,dish_type_children_name
                        FROM cmdm.dim_itm_dish
                        WHERE ds = '${bizdate}' 
                        AND is_sale = 'Y'
                        AND is_delete = 'N'
                        GROUP BY pos_store_id,dish_code,dish_unicode,dish_type_children_code,dish_type_children_name
                        ) AS dh
                ON c.shop_id = dh.pos_store_id
                AND NVL(m.dish_unicode,m2.dish_unicode) = dh.dish_unicode
            )

,tb_yx_old AS ( --取出营销品数据
    SELECT GET_JSON_OBJECT(config_values_json,'$.configName') AS config --策略名称
        ,GET_JSON_OBJECT(config_values_json,'$.takeEffectBeginTime') AS begintime  --开始时间
        ,GET_JSON_OBJECT(config_values_json,'$.takeEffectEndTime') AS endtime  --结束时间
        ,GET_JSON_OBJECT(config_values_json,'$.typeOne') AS typeone  --类型
        ,GET_JSON_OBJECT(config_values_json,'$.timesNumber') AS timesnumber --倍数
        ,dish_id AS dish_unicode
        ,row_number() OVER (PARTITION BY dish_id,GET_JSON_OBJECT(config_values_json,'$.typeOne') ORDER BY GET_JSON_OBJECT(config_values_json,'$.takeEffectEndTime') DESC) AS rn
    FROM argo_2.src_scm_config_field_value_group_hf
    LATERAL VIEW EXPLODE(
        SPLIT(
            REGEXP_REPLACE(
                REGEXP_REPLACE(
                    GET_JSON_OBJECT(config_values_json, '$.dishShortDto'),
                    '^\\[|\\]$',''),'\"',''),',')
    ) exploded_table AS dish_id
    WHERE 
        ds = MAX_PT('argo_2.src_scm_config_field_value_group_hf')
        AND config_values_json LIKE '%yxppzcs%'
        AND GET_JSON_OBJECT(config_values_json,'$.typeOne') = '1'
)
,tb_yx AS (
    select pos_store_id,config,begintime,endtime,typeone,timesnumber,dish_unicode,lg,
        row_number() over(partition by pos_store_id,dish_unicode ORDER BY typeone desc) rn
    from (
        select pos_store_id,config,begintime,endtime,typeone,timesnumber,dish_unicode,lg
        from (
            SELECT config --策略名称
                    ,REPLACE(SUBSTR(begintime,1,10),'-','') AS begintime  --开始时间
                    ,REPLACE(SUBSTR(endtime,1,10),'-','') AS endtime  --结束时间
                    ,typeone  --类型
                    ,timesnumber --倍数
                    ,dish_unicode
                    ,'2' AS lg  --类别 2 营销
                    ,'X' as flag
            FROM tb_yx_old
            WHERE rn = 1
        ) a 
        inner join (
            select pos_store_id,'X' as flag
            from argo_2.ads_algo_gyl_base_organization_day_df
            where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
        ) b
        on a.flag = b.flag
        union all
        select pos_store_id,config,begintime,endtime,typeone,timesnumber,dish_unicode,lg
        from (
            select pg_tb.shop_id as pos_store_id,config,REPLACE(SUBSTR(begintime,1,10),'-','') AS begintime,REPLACE(SUBSTR(endtime,1,10),'-','') AS endtime
                ,typeone,timesnumber,pg_tb.dish_unicode,'2' AS lg
                ,row_number() OVER (PARTITION BY pg_tb.shop_id,pg_tb.dish_unicode,typeone ORDER BY endtime DESC) AS rn
            from (
            SELECT GET_JSON_OBJECT(config_values_json,'$.configName') AS config --策略名称
                    ,GET_JSON_OBJECT(config_values_json,'$.takeEffectBeginTime') AS begintime  --开始时间
                    ,GET_JSON_OBJECT(config_values_json,'$.takeEffectEndTime') AS endtime  --结束时间
                    ,GET_JSON_OBJECT(config_values_json,'$.typeOne') AS typeone  --类型
                    ,GET_JSON_OBJECT(config_values_json,'$.timesNumber') AS timesnumber --倍数
                    ,pg_dish_id AS pg_dish_id
                FROM argo_2.src_scm_config_field_value_group_hf
                LATERAL VIEW EXPLODE(
                    SPLIT(
                        REGEXP_REPLACE(
                            REGEXP_REPLACE(
                                GET_JSON_OBJECT(config_values_json, '$.combinationDishDtos'), ----------------------todo:换成套餐字段
                                '^\\[|\\]$',''),'\"',''),',')
                ) exploded_table AS pg_dish_id
                WHERE 
                    ds = MAX_PT('argo_2.src_scm_config_field_value_group_hf')
                    AND config_values_json LIKE '%yxppzcs%'
                    AND GET_JSON_OBJECT(config_values_json,'$.typeOne') = '2'
            ) a
            left join pg_tb
            on a.pg_dish_id = pg_tb.pg_dish_code
        )
        where rn = 1
    )
)

--整理营销品基础数据 补充大区
,yx_da AS (
    SELECT a.shop_id,
         a.material_code,
         a.material_unit,
         a.material_unit_code,
         b.manager_region_name || NVL(dc.area,'无大仓信息') AS manager_region_name, --大区
         a.dish_unicode,
         change_type,
         a.dish_code,
         IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd')) AS busi_date,
         ROUND(SUM(NVL(change_amount, 0)), 2) AS change_amount,   
         tb_yx.begintime,  --开始时间
         tb_yx.endtime,  --结束时间
         tb_yx.typeone,  --类型
         tb_yx.timesnumber, --倍数
         1 AS lg     
    FROM ods_chain_scm_material_change_record_df_new a
   INNER JOIN argo_2.ads_algo_gyl_base_organization_day_df b
     on b.pos_store_id = a.shop_id
   left JOIN tb_yx
     ON a.dish_unicode = tb_yx.dish_unicode
     and a.shop_id = tb_yx.pos_store_id
     and tb_yx.rn = 1
    LEFT JOIN udi.ods_chain_scm_white_shop_list_receive_df AS dc 
      ON a.shop_id = dc.shop_id
     AND dc.ds = MAX_PT('udi.ods_chain_scm_white_shop_list_receive_df')
    WHERE change_amount > 0
    and b.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
GROUP BY a.shop_id,
         a.material_code,
         a.material_unit,
         a.material_unit_code,
         b.manager_region_name || NVL(dc.area,'无大仓信息'),
         change_type,
         a.dish_code,
         a.dish_unicode, 
         tb_yx.begintime,  --开始时间
         tb_yx.endtime,  --结束时间
         tb_yx.typeone,  --类型
         tb_yx.timesnumber, --倍数
         IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd'))
)

,dq_h AS (--大区合计
    SELECT 
       yx_da.manager_region_name, --大区
       rl.rl_type, --3节假日 2低峰 1高峰
       yx_da.material_code,
       yx_da.material_unit,
       yx_da.material_unit_code,
       yx_da.change_type,
       yx_da.dish_unicode,
       yx_da.dish_code,
       yx_da.busi_date,
       yx_da.begintime,  --开始时间
       yx_da.endtime,  --结束时间
       yx_da.typeone,  --类型
       yx_da.timesnumber, --倍数
       SUM(yx_da.change_amount) AS change_amount --变更数量
FROM yx_da
JOIN rl 
  ON yx_da.busi_date = rl.use_date
WHERE yx_da.busi_date <= yx_da.endtime
GROUP BY  yx_da.manager_region_name, --大区
       rl.rl_type, --3节假日 2低峰 1高峰
       yx_da.material_code,
       yx_da.material_unit,
       yx_da.material_unit_code,
       yx_da.change_type,
       yx_da.dish_unicode,
       yx_da.dish_code,
       yx_da.busi_date,
       yx_da.begintime,  --开始时间
       yx_da.endtime,  --结束时间
       yx_da.typeone,  --类型
       yx_da.timesnumber --倍数
)
,st_h AS (--门店合计
    SELECT 
       yx_da.manager_region_name, --大区
       yx_da.shop_id,
       rl.rl_type, --3节假日 2低峰 1高峰
       yx_da.material_code,
       yx_da.material_unit,
       yx_da.material_unit_code,
       yx_da.change_type,
       yx_da.dish_unicode,
       yx_da.dish_code,
       yx_da.busi_date,
       yx_da.begintime,  --开始时间
       yx_da.endtime,  --结束时间
       yx_da.typeone,  --类型
       yx_da.timesnumber, --倍数
       SUM(yx_da.change_amount) AS change_amount --变更数量
FROM yx_da
JOIN rl 
  ON yx_da.busi_date = rl.use_date
WHERE yx_da.busi_date <= yx_da.endtime
GROUP BY  yx_da.manager_region_name, --大区
       yx_da.shop_id,
       rl.rl_type, --3节假日 2低峰 1高峰
       yx_da.material_code,
       yx_da.material_unit,
       yx_da.material_unit_code,
       yx_da.change_type,
       yx_da.dish_unicode,
       yx_da.dish_code,
       yx_da.begintime,  --开始时间
       yx_da.endtime,  --结束时间
       yx_da.typeone,  --类型
       yx_da.timesnumber, --倍数
       yx_da.busi_date
)
,st_t AS ( --确定门店T日
SELECT st_h.manager_region_name, --大区
       st_h.shop_id,
       st_h.rl_type, --3节假日 2低峰 1高峰
       st_h.material_code,
       st_h.dish_unicode,
       st_h.dish_code,
       st_h.busi_date,
       st_h.begintime,  --开始时间
       st_h.endtime,  --结束时间
       st_h.typeone,  --类型
       st_h.timesnumber, --倍数
       st_h.change_amount --变更数量
,CASE WHEN st_h.rl_type = 2 
                AND st_h.busi_date >= st_h.begintime
                AND st_h.busi_date <= st_h.endtime
                AND st_h.change_amount 
                    > AVG(change_amount) OVER (
                    PARTITION BY shop_id,material_code,dish_unicode,st_h.rl_type
                    ORDER BY busi_date ASC
                    ROWS BETWEEN 3 PRECEDING AND 1 PRECEDING
                    )*st_h.timesnumber THEN 1 --高于 近三次平均的n倍 低峰判断
      WHEN st_h.rl_type = 1
                AND st_h.busi_date >= st_h.begintime
                AND st_h.busi_date <= st_h.endtime
                AND st_h.change_amount 
                    > AVG(change_amount) OVER (
                    PARTITION BY shop_id,material_code,dish_unicode,st_h.rl_type
                    ORDER BY busi_date ASC
                    ROWS BETWEEN 2 PRECEDING AND 1 PRECEDING
                    )*st_h.timesnumber THEN 1
      ELSE 0 --高于 近两次平均的n倍 高峰判断
    END AS up_t
FROM st_h
)
,dq_t AS (
    SELECT 
       dq_h.manager_region_name, --大区
       dq_h.rl_type, --3节假日 2低峰 1高峰
       dq_h.material_code,
       dq_h.dish_unicode,
       dq_h.dish_code,
       dq_h.busi_date,
       dq_h.begintime,  --开始时间
       dq_h.endtime,  --结束时间
       dq_h.typeone,  --类型
       dq_h.timesnumber, --倍数
       dq_h.change_amount --变更数量
    ,CASE WHEN dq_h.rl_type = 2 
                    AND dq_h.busi_date >= dq_h.begintime
                    AND dq_h.busi_date <= dq_h.endtime
                    AND dq_h.change_amount 
                        > AVG(change_amount) OVER (
                        PARTITION BY material_code,dish_unicode,dq_h.rl_type
                    ORDER BY busi_date ASC
                    ROWS BETWEEN 3 PRECEDING AND 1 PRECEDING
                        )*dq_h.timesnumber THEN 1 --高于 近三次平均的n倍 低峰判断
           WHEN dq_h.rl_type = 1
                    AND dq_h.busi_date >= dq_h.begintime
                    AND dq_h.busi_date <= dq_h.endtime
                    AND dq_h.change_amount 
                        > AVG(change_amount) OVER (
                        PARTITION BY material_code,dish_unicode,dq_h.rl_type
                    ORDER BY busi_date ASC
                    ROWS BETWEEN 2 PRECEDING AND 1 PRECEDING
                        )*dq_h.timesnumber THEN 1 --高于 近两次平均的n倍 高峰判断
        ELSE 0 END  as up_t 
FROM dq_h
)
,marketing_t AS (
--营销品取出最终T日数据
SELECT st_t.manager_region_name, --大区
       st_t.shop_id,
       st_t.material_code,
       st_t.dish_unicode,
       MIN(st_t.busi_date) AS busi_date
FROM st_t
JOIN dq_t
  ON dq_t.up_t = 1
 AND st_t.busi_date >= dq_t.busi_date
 AND st_t.manager_region_name = dq_t.manager_region_name
WHERE st_t.up_t = 1
GROUP BY st_t.manager_region_name, --大区
       st_t.shop_id,
       st_t.material_code,
       st_t.dish_unicode
)
,table_avg AS ( --统计桌数
    SELECT shop_id
          ,AVG(IF(rl_type = 1,real_qty,NULL)) AS up_real_qty --1高峰
          ,AVG(IF(rl_type = 2,real_qty,NULL)) AS low_real_qty --2低峰
          ,AVG(IF(rl_type = 3,real_qty,NULL)) AS ho_real_qty --3节假日
    FROM (
        SELECT COALESCE(b.pos_store_id,b1.pos_store_id) AS shop_id,a.ds,SUM(real_qty) AS real_qty
          ,rl.rl_type
        FROM alg_prd.ods_forecast_sale_table_basedata_di AS a 
        left JOIN argo_2.ads_algo_gyl_base_organization_day_df AS b 
        ON a.store_code = b.store_code
        AND b.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
        left join argo_2.ads_algo_gyl_base_organization_day_df b1
        on a.store_code = b1.store_old_code
        AND b1.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
        JOIN rl
        ON rl.use_date = a.ds
        WHERE a.ds >= '${today-21}'
        and COALESCE(b.pos_store_id,b1.pos_store_id) is not null
        GROUP BY COALESCE(b.pos_store_id,b1.pos_store_id),a.ds,rl.rl_type
        union
        select t1.pos_store_id as shop_id,busi_date as ds,sum(real_qty) real_qty
            ,rl.rl_type
        from
        (
            select busi_date,b.pos_id as pos_store_id,sum(table_num_in) as real_qty 
            from uds.ads_trd_second_brand_bus_report_di a 
            left join argo_2.src_yc_shop_hf b 
            on a.shop_id = b.third_party_shop
            where  a.ds>=TO_CHAR(DATE_SUB(TO_DATE('${today}', 'yyyymmdd'), 21),
                                        'yyyymmdd')
            and brand_name = '焰请烤肉'
            AND b.ds = MAX_PT('argo_2.src_yc_shop_hf')
            GROUP BY busi_date,b.pos_id
        ) t1
        join argo_2.ads_algo_gyl_base_organization_day_df t2
        on t1.pos_store_id = t2.pos_store_id
        and t2.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
        JOIN rl
        ON rl.use_date = t1.busi_date
        group by t1.pos_store_id,busi_date,rl.rl_type
    )
    GROUP BY shop_id    
)


,out_a AS ( --将营销品&新品t日后的数据组合起来，组合后，需要出高低峰数据    
SELECT 
       st_h.shop_id,
       st_h.rl_type, --3节假日 2低峰 1高峰
       st_h.material_code,
       st_h.material_unit,
       st_h.material_unit_code,
       st_h.manager_region_name, --大区
       st_h.dish_unicode,
       st_h.change_type,
       st_h.dish_code,
       st_h.busi_date,
       st_h.change_amount, --变更数量
       2 AS lg,
       marketing_t.busi_date AS new_t
FROM st_h
JOIN marketing_t
  ON st_h.shop_id = marketing_t.shop_id
 AND st_h.material_code = marketing_t.material_code
 AND st_h.dish_unicode = marketing_t.dish_unicode
 AND st_h.busi_date >= marketing_t.busi_date
WHERE NOT EXISTS(
     SELECT 1
     FROM tb_new_da_t
     WHERE st_h.shop_id = tb_new_da_t.shop_id
       AND st_h.dish_unicode = tb_new_da_t.dish_unicode
 )
UNION 
SELECT tb_new_da_t.shop_id,
       rl.rl_type, --3节假日 2低峰 1高峰
       tb_new_da_t.material_code,
       tb_new_da_t.material_unit,
       tb_new_da_t.material_unit_code,
       tb_new_da_t.manager_region_name, --大区
       tb_new_da_t.dish_unicode,
       tb_new_da_t.change_type,
       tb_new_da_t.dish_code,
       tb_new_da_t.busi_date,
       tb_new_da_t.change_amount,   
       tb_new_da_t.lg,
       tb_new_da_t.new_t
FROM tb_new_da_t
JOIN rl 
  ON tb_new_da_t.busi_date = rl.use_date
)
,tp_day AS (--按门店，菜品，物料维度统计高低峰、节假日天数
SELECT out_a.shop_id,
       out_a.material_code,
       out_a.dish_unicode,
       MAX(out_a.material_unit) AS material_unit,
       MAX(out_a.material_unit_code) AS material_unit_code,
       MAX(out_a.change_type) AS change_type, 
       MAX(out_a.dish_code) AS dish_code,
       MIN(new_t) AS new_t, --T日，变更日
       SUM(IF(out_a.rl_type = 1,1,0)) AS up_day, --1高峰天数
       AVG(b.up_real_qty) AS up_day_table, --1高峰桌均
       AVG(IF(out_a.rl_type = 1,out_a.change_amount,NULL)) AS up_day_amount, --1高峰均销
       SUM(IF(out_a.rl_type = 2,1,0)) AS low_day, --2低峰天数
       AVG(b.low_real_qty) AS low_day_table, --2低峰桌均
       AVG(IF(out_a.rl_type = 2,out_a.change_amount,NULL)) AS low_day_amount, --2低峰均销
       SUM(IF(out_a.rl_type = 3,1,0)) AS ho_day, --3节假日天数
       AVG(b.ho_real_qty) AS ho_day_table, --3节假日桌均
       AVG(IF(out_a.rl_type = 3,out_a.change_amount,NULL)) AS ho_day_amount --3节假日均销
FROM out_a
JOIN table_avg AS b
  ON out_a.shop_id = b.shop_id
GROUP BY out_a.shop_id,
       out_a.material_code,
       out_a.dish_unicode
)
,gd_new AS (    
---高低峰计算
SELECT tp_day.shop_id,
       tp_day.material_code,
       tp_day.dish_unicode,
       tp_day.new_t,
       tp_day.material_unit,
       tp_day.material_unit_code,
       tp_day.change_type, 
       tp_day.dish_code,
       CASE 
        WHEN up_day = 0 AND low_day = 0 AND ho_day > 0 --1. 均位于节假日
            THEN low_day_table/ho_day_table*ho_day_amount -- 低峰销量=低峰桌数均值/节假日桌数均值*节假日高峰销量均值
        WHEN up_day > 0 AND low_day = 0 AND ho_day = 0 -- 2. 均位于非节假日高峰
            THEN low_day_table/up_day_table*up_day_amount -- 低峰销量=低峰桌数均值/非节假日高峰桌数均值*非节假日高峰销量均值
        WHEN up_day = 0 AND low_day > 0 AND ho_day = 0 -- 3. 均位于非节假日低峰
            THEN low_day_amount -- 低峰销量=低峰销量均值
        WHEN up_day > 0 AND low_day = 0 AND ho_day > 0 -- 4. 既存在节假日高峰日又存在非节假日高峰日，需要剔除节假日销量
            THEN low_day_table/up_day_table*up_day_amount -- 低峰销量=非节假日低峰桌数均值/非节假日高峰桌数均值*非节假日高峰销量均值
        WHEN up_day = 0 AND low_day > 0 AND ho_day > 0 -- 5. 既存在节假日高峰日又存在非节假日低峰日，需要剔除节假日销量
            THEN low_day_amount -- 低峰销量=低峰销量均值
        WHEN up_day > 0 AND low_day > 0 AND ho_day = 0 -- 6.1 既存在非节假日高峰日又存在非节假日低峰日，需要剔除节假日销量
             AND up_day_amount >= low_day_amount --  i if(非节假日高峰销量均值>=非节假日低峰销量)
            THEN low_day_amount -- 低峰销量=非节假日低峰销量均值
        WHEN up_day > 0 AND low_day > 0 AND ho_day = 0 -- 6.2 既存在非节假日高峰日又存在非节假日低峰日，需要剔除节假日销量
             AND up_day_amount < low_day_amount -- ii if(非节假日高峰销量均值<非节假日低峰销量)
            THEN low_day_amount -- 低峰销量=非节假日低峰销量均值
        ELSE low_day_amount
        END AS low_sale, --低峰均销
       CASE 
        WHEN up_day = 0 AND low_day = 0 AND ho_day > 0 --1. 均位于节假日
            THEN up_day_table/ho_day_table*ho_day_amount -- 高峰销量=高峰桌数均值/节假日桌数均值*节假日高峰销量均值
        WHEN up_day > 0 AND low_day = 0 AND ho_day = 0 -- 2. 均位于非节假日高峰
            THEN up_day_amount -- 高峰销量=高峰销量均值
        WHEN up_day = 0 AND low_day > 0 AND ho_day = 0 -- 3. 均位于非节假日低峰
            THEN up_day_table/low_day_table*low_day_amount -- 高峰销量=高峰桌数均值/非节假日低峰桌数均值*非节假日低峰销量均值
        WHEN up_day > 0 AND low_day = 0 AND ho_day > 0 -- 4. 既存在节假日高峰日又存在非节假日高峰日，需要剔除节假日销量
            THEN up_day_amount -- 高峰销量=非节假日高峰销量均值
        WHEN up_day = 0 AND low_day > 0 AND ho_day > 0 -- 5. 既存在节假日高峰日又存在非节假日低峰日，需要剔除节假日销量
            THEN up_day_table/low_day_table*low_day_amount -- 高峰销量=高峰桌数均值/非节假日低峰桌数均值*非节假日低峰销量均值
        WHEN up_day > 0 AND low_day > 0 AND ho_day = 0 -- 6.1 既存在非节假日高峰日又存在非节假日低峰日，需要剔除节假日销量
             AND up_day_amount >= low_day_amount --  i if(非节假日高峰销量均值>=非节假日低峰销量)
            THEN up_day_amount -- 高峰销量=非节假日高峰销量均值
        WHEN up_day > 0 AND low_day > 0 AND ho_day = 0 -- 6.2 既存在非节假日高峰日又存在非节假日低峰日，需要剔除节假日销量
             AND up_day_amount < low_day_amount -- ii if(非节假日高峰销量均值<非节假日低峰销量)
            THEN up_day_table/low_day_table*low_day_amount -- 高峰销量=非节假日高峰桌数均值/非节假日低峰桌数均值*非节假日低峰销量均值
        ELSE up_day_amount
        END AS up_sale --高峰均销
        ,1 AS lg
FROM tp_day
--WHERE tp_day.shop_id = '4010F6F09A77ACE2000163E06628F014'
--  AND tp_day.material_code = '4056771'
)
,rl_qz AS ( --补充历史消耗
    SELECT gd_new.shop_id, 
           gd_new.material_code,
           gd_new.dish_unicode,
           gd_new.material_unit,
           gd_new.material_unit_code,
           gd_new.change_type, 
           gd_new.dish_code,
           rl.use_date AS busi_date,
           IF(rl.rl_type = 2,low_sale,up_sale) AS change_amount
FROM gd_new
JOIN rl
  ON rl.use_date >= '${today-60}'
 AND rl.use_date < new_t
 AND gd_new.lg = rl.lg
)

,replace_material AS 
    (SELECT
        material_code,material_group_id AS material_replace_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
    FROM argo_2.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT ('argo_2.src_jxc_scm_material_group_relation_df')
    AND dr = 'N'
    )
,material_change_base_old AS(
 SELECT a.shop_id,
         a.material_code,
         a.material_unit,
         a.material_unit_code,
         change_type,
         a.dish_code,
         a.dish_unicode,
         IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd')) AS busi_date,
         ROUND(SUM(NVL(change_amount, 0)), 2) AS change_amount,
         ROUND(SUM(NVL(new_amount, 0)), 2) AS new_amount         
    FROM ods_chain_scm_material_change_record_df_new a
   INNER JOIN argo_2.ads_algo_gyl_base_organization_day_df b
      ON  b.pos_store_id = a.shop_id
      where b.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
--WHERE a.shop_id = 'D39B36023C0000008800000000140020'
--AND a.material_code = '3727917'
   GROUP BY a.shop_id,
            a.material_code,
            a.material_unit,
            a.material_unit_code,
            change_type,
            a.dish_code,
            a.dish_unicode,
            IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
               TO_CHAR(change_time, 'yyyymmdd'),
               TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd')))
,material_change_base AS (
        SELECT a.shop_id,
            a.material_code,
            a.material_unit,
            a.material_unit_code,
            change_type,
            a.dish_code,
            a.busi_date,
            a.change_amount,
            a.new_amount         
        FROM material_change_base_old AS a 
        WHERE NOT EXISTS(
                    SELECT 1
                    FROM rl_qz
                    WHERE a.shop_id = rl_qz.shop_id
                    AND a.material_code = rl_qz.material_code
                    AND a.dish_unicode = rl_qz.dish_unicode
                    AND a.busi_date <= rl_qz.busi_date
                )
        --AND shop_id = '4010F6F09A77ACE2000163E06628F014'
        --AND material_code = '4056771'
        UNION
        SELECT a.shop_id,
            a.material_code,
            a.material_unit,
            a.material_unit_code,
            change_type,
            a.dish_code,
            a.busi_date,
            a.change_amount,
            0 AS new_amount         
        FROM rl_qz AS a
        --WHERE shop_id = '4010F6F09A77ACE2000163E06628F014'
        --AND material_code = '4056771'
)



,material_change AS (
    SELECT 
        a.shop_id,d.store_name AS shop_name,a.material_code,a.material_unit AS material_unit,a.material_unit_code,a.change_type
        ,c.material_replace_code,a.busi_date,a.dish_code,loss.use_rate
        ,(a.change_amount * NVL(loss.use_rate,1)) AS change_amount
        ,(a.new_amount * NVL(loss.use_rate,1)) AS new_amount
        ,c.conversion_scale
        ,a.change_amount AS "原始扣减"
        ,NVL(loss.use_rate,1) AS "损耗率"
    FROM 
        material_change_base a 
    LEFT JOIN loss
      ON a.material_code = loss.material_code AND a.dish_code = loss.dish_code
    LEFT JOIN 
        replace_material c 
    ON a.material_code = c.material_code
    LEFT JOIN 
        (SELECT * FROM argo_2.ads_algo_gyl_base_organization_day_df WHERE ds = MAX_PT ('argo_2.ads_algo_gyl_base_organization_day_df')) d 
    ON a.shop_id = d.pos_store_id
),
--- A,B 为可替换物料，A有销量。
--- B有销量，B替换物料集销量的损耗率取B有销量菜品损耗率最大值
loss_1 AS (
    SELECT shop_id,material_code,MAX(use_rate) use_rate
    FROM material_change 
    GROUP BY shop_id,material_code
),
--- B无销量，B所对应菜品有销量，则取有销量菜品损耗率最大值
loss_2 AS (
    SELECT  
        shop_id,material_code,MAX(a.use_rate) use_rate
    FROM loss a
    INNER JOIN 
        (SELECT shop_id,dish_code,MAX(use_rate) use_rate
        FROM material_change 
        GROUP BY shop_id,dish_code) b
    ON a.dish_code=b.dish_code
    GROUP BY material_code,shop_id
),
--- B无销量，B所对应菜品无销量，菜品在售，取B对应所有在售菜品损耗率最大值。
loss_3 AS (
    SELECT  
        shop_id,material_code,MAX(use_rate) use_rate
    FROM loss a
    INNER JOIN 
        (SELECT pos_store_id shop_id,
                dish_code
        FROM cmdm.dim_itm_dish
        WHERE ds = MAX_PT("cmdm.dim_itm_dish") and is_sale = 'Y' AND is_delete = 'N'
        GROUP BY pos_store_id, dish_code
        union 
        select shop_id,dish_code
        from argo_2.ads_yc_store_dish_df
        where ds = max_pt('argo_2.ads_yc_store_dish_df')
        and eff_status=1 and state=1
        group by shop_id,dish_code
        ) b
    ON a.dish_code=b.dish_code
    GROUP BY material_code,shop_id
)
INSERT OVERWRITE TABLE argo_2.dws_chain_scm_material_change_record_df PARTITION (ds = '${bizdate}')
-- 非替换物理集物料
SELECT 
    UUID(),shop_id,shop_name,material_code,material_unit,material_unit_code,material_replace_code
    ,busi_date,change_type,sum(change_amount) change_amount,0 new_amount
FROM 
    material_change
WHERE NVL(material_replace_code,'X') = 'X'
GROUP BY shop_id,shop_name,material_code,material_unit,material_unit_code,material_replace_code
    ,busi_date,change_type
UNION ALL 
-- 替换物料集物料
SELECT 
    UUID(),a.shop_id,a.shop_name,b.material_code,b.sap_unit_name AS material_base_unit_name,b.sap_unit_code AS material_base_unit_code,a.material_replace_code
    ,a.busi_date,a.change_type
    ,ROUND(a.change_amount / b.conversion_scale/if(
        loss_1.use_rate is NOT NULL,loss_1.use_rate,
        if(loss_2.use_rate is NOT NULL,loss_2.use_rate,
            if(loss_3.use_rate is NOT NULL,loss_3.use_rate,
                1
            )
        )
    ),2) AS change_amount
    ,0 AS new_amount
FROM 
    (SELECT 
        a.shop_id,a.shop_name,a.material_replace_code
        ,a.busi_date,a.change_type
        ,SUM(NVL(a.change_amount*a.conversion_scale,0)) AS change_amount
        ,SUM(NVL(a.new_amount*a.conversion_scale,0)) AS new_amount
    FROM 
        material_change a 
    WHERE NVL(a.material_replace_code,'X') <> 'X'
    GROUP BY 
        a.shop_id,a.shop_name,a.material_replace_code
        ,a.busi_date,a.change_type
    ) a 
LEFT JOIN 
    replace_material b  
ON  a.material_replace_code = b.material_replace_code
LEFT JOIN loss_1
ON b.material_code = loss_1.material_code and a.shop_id = loss_1.shop_id
LEFT JOIN loss_2
ON b.material_code = loss_2.material_code and a.shop_id = loss_2.shop_id
LEFT JOIN loss_3
ON b.material_code = loss_3.material_code and a.shop_id = loss_3.shop_id
;




-- CREATE TABLE IF NOT EXISTS argo_2_dev.dws_chain_scm_material_change_record_df(
-- 	data_id STRING COMMENT 'data_id',
-- 	 shop_id STRING COMMENT '门店id',
-- 	 shop_name STRING COMMENT '门店名称',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 material_unit_name STRING COMMENT '物料单位',
-- 	 material_unit_code STRING COMMENT '物料单位编码',
-- 	 material_replace_code STRING COMMENT '物料集编码',
-- 	 busi_date STRING COMMENT '业务日期',
-- 	 change_type STRING COMMENT '变化类型',
-- 	 change_amount DOUBLE COMMENT '数量',
-- 	 new_amount DOUBLE COMMENT '变更后数量'
-- ) 
-- PARTITIONED BY (ds STRING) ROW FORMAT SERDE 'com.aliyun.apsara.serde.AliOrcSerDe' 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='库存流水天级别汇总（替换物料处理加和）') 
-- LIFECYCLE 7;