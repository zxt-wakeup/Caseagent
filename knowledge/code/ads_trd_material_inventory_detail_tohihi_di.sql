--@exclude_input=udi.ods_chain_scm_inventory_count_details_df
--@exclude_input=alg_prd.ads_jxc_material_grading_df
--@exclude_input=alg_prd.src_jxc_scm_stock_task_shop_new_df
--@exclude_input=alg_prd.src_jxc_scm_stock_task_new_df
--@exclude_input=udi.manual_no_check_store
--@exclude_output=alg_prd.ads_jxc_inventory_alarm_df_v2
--@exclude_input=udi.ods_chain_scm_material_category_rel_df
--odps sql 
--********************************************************************--
--创建时间:2024-08-29 16:38:15
--创建者:王旭-数据 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


with  store_basic as
(
     SELECT pos_store_id -- pos门店id
            ,store_code -- 门店名称
            ,store_name -- 门店编码
            ,manager_fmy_name -- 管理家族长姓名
            ,manager_region_name -- 管理大区姓名
            ,manager_name -- 店经理姓名
            ,store_status_code -- 营业状态
            ,city_name -- 城市名称
    FROM cmdm.dim_pub_store_basic  a  
    WHERE ds = '${bizdate1}'
        AND store_type = '大陆' 
        and  store_status_code='0'
)


,bom_dish as  
(
 ---------------bom biao------------------------
 SELECT
a.store_code,
store_name,
pos_store_id,
material_code,
--   dish_type_parent_name,
max(dish_code)  dish_code,
avg(dish_price) dish_price
--   a.dish_unicode,
--    standard_name,
--   is_sale,
--   is_delete,
--   ds
 FROM alg_prd.dwd_dish_status_df   a 
 left join  store_basic  c 
 on a.store_code=c.store_code
 left join  
 (
         SELECT
       -- mdm_dish_id,        --菜品主键
       store_code,
        dish_code,          --菜品统一编码
        dish_unicode,       --菜品短编码
        standard_name,      --规格名称
        dish_type_parent_name,
        max(dish_name) dish_name        --菜品名
        ,avg(dish_price) dish_price

       -- consumption_rate    --菜品税率
    FROM 
        cmdm.dim_itm_dish
    WHERE
     ds = max_pt('cmdm.dim_itm_dish')
     and is_sale='Y'
     and is_delete='N'
     group BY store_code,dish_code,dish_unicode,standard_name,dish_type_parent_name
 ) b  
on  a.dish_unicode=b.dish_unicode
and  a.store_code=b.store_code
WHERE ds =  MAX_PT("alg_prd.dwd_dish_status_df")
and is_sale='Y'
and is_delete='N'
and dish_type_parent_name like '%酒水%'
group by material_code,a.store_code,pos_store_id,
 store_name
)

,bom_quan as  
(
 ---------------bom biao 不区分门店获取价格------------------------
SELECT
a.store_code,
store_name,
pos_store_id,
material_code,
--   dish_type_parent_name,
max(dish_code)  dish_code,
avg(dish_price) dish_price
--   a.dish_unicode,
--    standard_name,
--   is_sale,
--   is_delete,
--   ds
 FROM alg_prd.dwd_dish_status_df   a 
 left join  store_basic  c 
 on a.store_code=c.store_code
 left join  
 (
         SELECT
       -- mdm_dish_id,        --菜品主键
    --    store_code,
        dish_code,          --菜品统一编码
        dish_unicode,       --菜品短编码
        standard_name,      --规格名称
        dish_type_parent_name,
        max(dish_name) dish_name        --菜品名
        ,avg(dish_price) dish_price

       -- consumption_rate    --菜品税率
    FROM 
        cmdm.dim_itm_dish a 
      join  store_basic  c  --加个大陆门店限制
      on a.store_code=c.store_code

    WHERE
     ds = max_pt('cmdm.dim_itm_dish')
     and is_sale='Y'
     and is_delete='N'
     group BY dish_code,dish_unicode,standard_name,dish_type_parent_name
 ) b  
on  a.dish_unicode=b.dish_unicode
-- and  a.store_code=b.store_code

WHERE ds =   MAX_PT("alg_prd.dwd_dish_status_df")
-- and is_sale='Y'
-- and is_delete='N'
and dish_type_parent_name like '%酒水%'
group by material_code,a.store_code,pos_store_id,
 store_name

)

, sheng_bei as 
(
SELECT 
 store_code,store_name,
 a.material_code,
material_name
--  ,a.dish_unicode
,avg(stock_usage) stock_usage
FROM 
 udi.src_aidish_pro_bom_stock_consume_df  a  
 join   
 (
        SELECT
        a.material_code,a.store_code,store_name,
        --   dish_type_parent_name,
        a. dish_unicode,
        dish_code,
        avg(dish_price) dish_price

        FROM alg_prd.dwd_dish_status_df   a 

        left join  
        (
                SELECT
            -- mdm_dish_id,        --菜品主键
                store_code,
                store_name,
                dish_code,          --菜品统一编码
                dish_unicode,       --菜品短编码
                standard_name,      --规格名称
                dish_type_parent_name,
                max(dish_name) dish_name        --菜品名
                ,avg(dish_price) dish_price

            -- consumption_rate    --菜品税率
            FROM 
                cmdm.dim_itm_dish
            WHERE
            ds = max_pt('cmdm.dim_itm_dish')
            and is_sale='Y'
            and is_delete='N'
            group BY dish_code,dish_unicode,standard_name,store_code,store_name,dish_type_parent_name
        ) b  
        on  a.dish_unicode=b.dish_unicode
        and  a.store_code=b.store_code

        WHERE ds =   MAX_PT("alg_prd.dwd_dish_status_df")
        and is_sale='Y'
        and is_delete='N'
        and dish_type_parent_name like '%酒水%'
        group by a.material_code,
        a. dish_unicode,a.store_code,store_name,dish_code
 )  b  
on a.dish_unicode=b.dish_unicode
and a.material_code=b.material_code
 WHERE 
ds = '${bizdate}' 
AND status = 'Y' AND dr ='N' 
-- and  a.material_code='4027826'
-- and a.material_code IN('4028846','4018490','4733334','4026907','4030353','4025630','4027826','4769583','4021261','4025632','4039133','4039716')
group by  store_code,store_name,
 a.material_code,
material_name
)

,sheng_bei_final  as 
(
 -- 计算门店盘盈盘亏数量总和------------------------------------------------------------------------
    SELECT temp.shop_id, temp.shop_name,temp.material_code,temp.material_name, temp.material_unit,is_ping
            ,temp.inventory_date,present_price price,stock_usage,present_price/stock_usage price_bei
            ,ROUND(SUM(CASE 
                    WHEN temp.total_change_amonut < 0 THEN total_change_amonut
                    ELSE 0
                 END),2) AS total_less_amonut -- 盘亏差异
            ,ROUND(SUM(CASE 
                    WHEN temp.total_change_amonut > 0 THEN total_change_amonut
                    ELSE 0
                 END),2) AS total_more_amonut -- 盘盈差异
            ,SUM(CASE 
                    WHEN temp.total_change_amonut < 0 THEN total_change_amonut
                    ELSE 0
                 END*nvl(present_price,0)) AS total_less_money -- 盘亏差异金额
            ,SUM(CASE 
                    WHEN temp.total_change_amonut > 0 THEN total_change_amonut
                    ELSE 0
                 END*nvl(present_price,0)) AS total_more_money -- 盘盈差异金额
            -- ,present_price  present_price_avg--平均单价
    FROM(
        SELECT shop_id, shop_name,case when b.material_code is not null then '升转瓶'  else '否' end  is_ping
                ,a.material_code,a.material_name, a.material_unit
                ,REPLACE(SUBSTR(inventory_date,1,10),'-','') AS inventory_date
                ,SUM(CAST(change_amount AS DOUBLE)*nvl(unit_denominator,1)/nvl(unit_molecule,1)) AS total_change_amonut -- 总盘亏盘盈(变化量)
        FROM udi.ods_chain_scm_inventory_count_details_df  a 
        left join  
        (   --修正 盘的是升但是按瓶卖的
            SELECT
            material_code,
            material_name,
            material_base_unit_code,
            material_base_unit_name,
            material_unit_code,
            material_unit_name,
            unit_denominator,
            unit_molecule
            -- ds
            FROM alg_prd.dwd_jxc_scm_stock_material_unit_df
            WHERE ds = '${bizdate}'
            and material_base_unit_name='公升'
            and material_unit_name='瓶'
        ) b 
        on a.material_code=b.material_code
        and a.material_unit_code=b.material_base_unit_code

        WHERE ds = MAX_PT('udi.ods_chain_scm_inventory_count_details_df')
            AND REPLACE(SUBSTR(inventory_date,1,10),'-','') = '${today}'
        GROUP BY shop_id, shop_name
                ,a.material_code,a.material_name, a.material_unit,case when b.material_code is not null then '升转瓶'  else '否' end
                ,REPLACE(SUBSTR(inventory_date,1,10),'-','')
    )temp
    INNER JOIN(
       -- 只关注酒水差异
       SELECT material_code
               ,parent_category_id
               ,parent_category_name
       FROM udi.ods_chain_scm_material_category_rel_df
       WHERE ds = max_pt('udi.ods_chain_scm_material_category_rel_df')
           AND parent_category_id = 'C25A97FCD00000008E0000000035700A'
        --    AND material_code  IN('4028846','4018490','4733334','4025630','4027826','4025632')
    )temp1                                   --4026907 ，4030353 ， 4769583 ，4039133
    ON temp.material_code = temp1.material_code

    LEFT OUTER JOIN(
            -- 添加匹配关系
            SELECT  shop_id,
            t_limit.material_code
            , bom.dish_code --物料可能对应多个菜品，只显示一个也行。。
            -- MAX(info.dish_name) AS dish_name
            , COALESCE(bom.dish_price,quan.dish_price) present_price--平均单价
  
            from (
                SELECT  material_code,shop_id, shop_name
                FROM udi.ods_chain_scm_inventory_count_details_df 
                WHERE ds = '${bizdate}'
                GROUP BY material_code,shop_id,shop_name
            )t_limit
            left join bom_dish bom   
            on  t_limit.material_code=bom.material_code
            and  t_limit.shop_id=bom.pos_store_id
            left join bom_quan quan
            on  t_limit.material_code=quan.material_code
            and  t_limit.shop_id=quan.pos_store_id
    

            GROUP BY shop_id ,t_limit.material_code
            ,bom.dish_code --物料可能对应多个菜品，只显示一个也行。。
            -- MAX(info.dish_name) AS dish_name
            , COALESCE(bom.dish_price,quan.dish_price)
        )t_info
        ON temp.shop_id = t_info.shop_id
        AND temp.material_code = t_info.material_code
        left join  sheng_bei  bei  
        on temp.shop_name=bei.store_name
        and temp.material_code=bei.material_code
where material_unit='升'  and  is_ping='否'
GROUP BY temp.shop_id, temp.shop_name,temp.inventory_date,temp.material_code,present_price,temp.material_name,temp.material_unit,is_ping,stock_usage
)


INSERT OVERWRITE TABLE alg_prd.ads_trd_material_inventory_detail_tohihi_di PARTITION (ds = '${bizdate1}')

SELECT
        UUID() AS data_id,
        main.pd_date  adb_time-- 业务日期
        ,main.store_name -- 门店名称
        ,main.store_code -- 门店编码
        -- ,main.manager_fmy_name -- 家族长
        ,main.manager_region_name -- 大区经理
        ,(CASE 
            WHEN inventory.inventory_material_list IS not  NULL THEN 'Y'
            when main.adb_time is  null then '无需盘点'
            ELSE 'N'
         END) AS is_check -- 是否进行了盘点
        ,(CASE 
            WHEN main.store_status_code = '0' AND table_num.buss_table_assess >= 20 
            THEN 'Y'
            ELSE 'N' 
         END) AS should_check -- 通过桌数判断+营业状态该门店是否应该盘点
        ,(CASE 
            WHEN manual.store_name IS NULL THEN 'Y'
            ELSE 'N'
         END) AS should_check_manual -- 是否配置该门店需要盘点
        ,cast(num.total_less_amonut as double) total_less_amonut-- 盘亏差异
        ,cast(num.total_more_amonut as double) total_more_amonut-- 盘盈差异
        ,cast(abs(num.total_less_amonut) + num.total_more_amonut as DOUBLE ) AS total_diff_amonut -- 盘盈盘亏总差异
        ,cast(num.total_less_money as double) total_less_money-- 盘亏差异金额
        ,cast(num.total_more_money as double) total_more_money-- 盘盈差异金额
        ,cast(abs(num.total_less_money)+num.total_more_money as double) total_diff_money-- 盘盈盘亏总差异金额
        ,GETDATE() AS etl_time
        -- ,main.store_status_code -- 门店营业状态
        ,main.city_name -- 城市名称
        -- ,TO_CHAR(DATEADD(TO_DATE(inventory.inventory_date,'yyyymmdd'),-1,'dd'),'yyyymmdd') AS adb_time -- 业务日期
FROM(
    -- 存储全量门店信息
    SELECT pos_store_id -- pos门店id
            ,store_code -- 门店名称
            ,store_name -- 门店编码
            ,manager_fmy_name -- 管理家族长姓名
            ,manager_region_name -- 管理大区姓名
            ,manager_name -- 店经理姓名
            ,store_status_code -- 营业状态
            ,city_name -- 城市名称
            ,adb_time
            ,'${today}' pd_date
    FROM cmdm.dim_pub_store_basic  a  
    left join  --任务
    (
        SELECT 
        b.shop_name,
        b.shop_id,
        REPLACE(SUBSTR(a.task_begin_time,1,10),'-','') AS adb_time -- 业务日期    
        FROM alg_prd.src_jxc_scm_stock_task_new_df AS a
        JOIN alg_prd.src_jxc_scm_stock_task_shop_new_df AS b
        ON b.ds = '${bizdate}'
        AND a.task_code = b.task_code
        AND b.task_status IN ('10','11') --6:未开始 7:进行中 11:已超时 10 完成
        JOIN alg_prd.ads_jxc_material_grading_df AS c
        ON b.own_category_id = c.parent_category_id
        AND c.ds = MAX_PT('alg_prd.ads_jxc_material_grading_df')
        WHERE a.task_type = '日常盘点'
        AND a.ds = '${bizdate}'
        AND REPLACE(SUBSTR(a.task_begin_time,1,10),'-','') = '${today}'
        and  own_category_name='酒水'
        group by   b.shop_name,b.shop_id,
        REPLACE(SUBSTR(a.task_begin_time,1,10),'-','') 
    ) b 
    on a.pos_store_id=b.shop_id

    WHERE ds = '${bizdate1}' --取最新 配合嗨嗨
    AND store_type = '大陆' 
    and  store_status_code='0'

)main
LEFT OUTER JOIN(
    -- 计算门店提交的盘点物料全集
    SELECT shop_id -- pos门店id
            ,REPLACE(SUBSTR(inventory_date,1,10),'-','') AS inventory_date --盘点日期
            ,MIN(inventory_date) AS inventory_date_early -- 盘点最早开始时间
            ,MAX(inventory_date) AS inventory_date_last -- 盘点最晚开始时间
            ,WM_CONCAT('#',temp.material_code) AS inventory_material_list -- 当日盘点物料集合
    FROM udi.ods_chain_scm_inventory_count_details_df AS temp
    INNER JOIN(
        -- 只关注酒水差异
        SELECT material_code
                ,parent_category_id
                ,parent_category_name
        FROM udi.ods_chain_scm_material_category_rel_df
        WHERE ds = max_pt('udi.ods_chain_scm_material_category_rel_df')
            AND parent_category_id = 'C25A97FCD00000008E0000000035700A'
            AND material_code NOT IN('4026907','4030353','4769583','4039133')
    )temp1             --- --4021261  ， 4039716
    ON temp.material_code = temp1.material_code
    WHERE ds = MAX_PT('udi.ods_chain_scm_inventory_count_details_df')
        AND REPLACE(SUBSTR(inventory_date,1,10),'-','') = '${today}' 
  
    GROUP BY shop_id,REPLACE(SUBSTR(inventory_date,1,10),'-','')
)inventory
ON main.pos_store_id = inventory.shop_id
and main.adb_time=inventory.inventory_date
LEFT OUTER JOIN(
    -- 计算门店盘盈盘亏数量总和
    SELECT temp.shop_id
            ,temp.inventory_date
            ,ROUND(SUM(CASE 
                    WHEN temp.total_change_amonut < 0 THEN total_change_amonut
                    ELSE 0
                 END),2) AS total_less_amonut -- 盘亏差异
            ,ROUND(SUM(CASE 
                    WHEN temp.total_change_amonut > 0 THEN total_change_amonut
                    ELSE 0
                 END),2) AS total_more_amonut -- 盘盈差异
            ,SUM(CASE 
                    WHEN temp.total_change_amonut < 0 THEN total_change_amonut
                    ELSE 0
                 END*if(nvl(price_bei,1)=1,nvl(present_price,0),price_bei)) AS total_less_money -- 盘亏差异金额
            ,SUM(CASE 
                    WHEN temp.total_change_amonut > 0 THEN total_change_amonut
                    ELSE 0
                 END*if(nvl(price_bei,1)=1,nvl(present_price,0),price_bei)) AS total_more_money -- 盘盈差异金额
            -- ,present_price  present_price_avg--平均单价
    FROM(
        SELECT shop_id
                ,a.material_code
                ,REPLACE(SUBSTR(inventory_date,1,10),'-','') AS inventory_date
                ,SUM(CAST(change_amount AS DOUBLE)*nvl(unit_denominator,1)/nvl(unit_molecule,1)) AS total_change_amonut -- 总盘亏盘盈(变化量)
        FROM udi.ods_chain_scm_inventory_count_details_df  a 
        left join  
        (   --修正 盘的是升但是按瓶卖的
            SELECT
            material_code,
            material_name,
            material_base_unit_code,
            material_base_unit_name,
            material_unit_code,
            material_unit_name,
            unit_denominator,
            unit_molecule
            -- ds
            FROM alg_prd.dwd_jxc_scm_stock_material_unit_df
            WHERE ds = '${bizdate}'
            and material_base_unit_name='公升'
            and material_unit_name='瓶'
        ) b 
        on a.material_code=b.material_code
        and a.material_unit_code=b.material_base_unit_code

        WHERE ds = MAX_PT('udi.ods_chain_scm_inventory_count_details_df')
            AND REPLACE(SUBSTR(inventory_date,1,10),'-','') = '${today}'
        GROUP BY shop_id
                ,a.material_code
                ,REPLACE(SUBSTR(inventory_date,1,10),'-','')
    )temp
    INNER JOIN(
       -- 只关注酒水差异
       SELECT material_code
               ,parent_category_id
               ,parent_category_name
       FROM udi.ods_chain_scm_material_category_rel_df
       WHERE ds = max_pt('udi.ods_chain_scm_material_category_rel_df')
           AND parent_category_id = 'C25A97FCD00000008E0000000035700A'
           AND material_code NOT IN('4026907','4030353','4769583','4039133')
    )temp1                                   --4021261  ， 4039716
    ON temp.material_code = temp1.material_code

    LEFT OUTER JOIN(
            -- 添加匹配关系
            SELECT  shop_id,
            t_limit.material_code
            , bom.dish_code --物料可能对应多个菜品，只显示一个也行。。
            -- MAX(info.dish_name) AS dish_name
            , COALESCE(bom.dish_price,quan.dish_price) present_price--平均单价
  
            from (
                SELECT  material_code,shop_id, shop_name
                FROM udi.ods_chain_scm_inventory_count_details_df 
                WHERE ds = '${bizdate}'
                GROUP BY material_code,shop_id,shop_name
            )t_limit
            left join bom_dish bom   
            on  t_limit.material_code=bom.material_code
            and  t_limit.shop_id=bom.pos_store_id
            left join bom_quan quan
            on  t_limit.material_code=quan.material_code
            and  t_limit.shop_id=quan.pos_store_id
    

            GROUP BY shop_id ,t_limit.material_code
            ,bom.dish_code --物料可能对应多个菜品，只显示一个也行。。
            -- MAX(info.dish_name) AS dish_name
            , COALESCE(bom.dish_price,quan.dish_price)
        )t_info
        ON temp.shop_id = t_info.shop_id
        AND temp.material_code = t_info.material_code
      left join  sheng_bei_final  bei  
       ON temp.shop_id = bei.shop_id
        AND temp.material_code = bei.material_code 
    GROUP BY temp.shop_id,temp.inventory_date

)num 
 ON main.pos_store_id = num.shop_id
AND  inventory.inventory_date = num.inventory_date
LEFT OUTER JOIN(
    -- 关联剔除不盘点门店配置信息
    SELECT store_name,no_check_date
    FROM udi.manual_no_check_store
    WHERE ds = '19700101' AND no_check_date >= '${bizdate}'  --这个是空
)manual
ON main.store_name = manual.store_name
AND  inventory.inventory_date = manual.no_check_date
LEFT OUTER JOIN
(
    SELECT store_code,adb_time,sum(buss_table_assess) AS buss_table_assess
    FROM edw_prd.dwt_trd_assess_daily_report_mi
    WHERE ms IN (SUBSTR('${bizdate}',1,6),SUBSTR('${yestdate}',1,6) )
      AND adb_time IN ('${bizdate}','${yestdate}') 
    GROUP BY store_code,adb_time
)table_num
ON main.store_code = table_num.store_code
AND inventory.inventory_date = TO_CHAR(DATEADD(TO_DATE(table_num.adb_time,'yyyymmdd'),1,'dd'),'yyyymmdd')