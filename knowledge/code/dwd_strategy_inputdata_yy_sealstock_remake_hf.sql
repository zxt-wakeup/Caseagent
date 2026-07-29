--odps sql 
--********************************************************************--
--create time:2025-09-29 17:41:03
--********************************************************************--

-- 配置系数1：目标库存系数：最大最小目标库存、计算系数，主要为酒水，少部分为冷冻
with base as (
    select 
        get_json_object(config_values_json, '$.c12') as c12,
        get_json_object(config_values_json, '$.categotyDtos') as categotyDtos,
        get_json_object(config_values_json, '$.materialDtos') as materialDtos,
        get_json_object(config_values_json, '$.priority') as priority,
        get_json_object(config_values_json, '$.effective') as effective,
        get_json_object(config_values_json, '$.maxTargetInventory') as maxTargetInventory,
        get_json_object(config_values_json, '$.minTargetInventory') as minTargetInventory,
        get_json_object(config_values_json, '$.a1') as a1,
        get_json_object(config_values_json, '$.a2') as a2,
        get_json_object(config_values_json, '$.a3') as a3,
        get_json_object(config_values_json, '$.a4') as a4,
        get_json_object(config_values_json, '$.b11') as b11,
        get_json_object(config_values_json, '$.b12') as b12,
        get_json_object(config_values_json, '$.b21') as b21,
        get_json_object(config_values_json, '$.b22') as b22,
        get_json_object(config_values_json, '$.c11') as c11,
        get_json_object(config_values_json, '$.shopDtos') as shopDtos
    from argo_2.src_scm_config_field_value_group_hf
        where ds=max_pt('argo_2.src_scm_config_field_value_group_hf')  
        and config_id in 
        (select id from argo_2.src_scm_config_field_type_hf where ds =max_pt('argo_2.src_scm_config_field_type_hf')  
        and config_code='tarinvthreshold')
        and status = 0
        and  get_json_object(config_values_json, '$.status') = '0'
        )
,split_data1 as (
    select a.c12 as c12, 
    replace(
        replace(
            replace(
                substring_index(substring_index
                (a.categotyDtos, ',', t2.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') 
                as category_id, 
    replace(
        replace(
            replace(
                substring_index(substring_index
                (a.materialDtos, ',', t3.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') 
                as material_code, 
    a.priority as priority, 
    a.effective as effective, 
    a.maxTargetInventory as maxTargetInventory, 
    a.minTargetInventory as minTargetInventory, 
    a.a1 as a1, a.a2 as a2, a.a3 as a3, a.a4 as a4, 
    a.b11 as b11, a.b12 as b12, a.b21 as b21, a.b22 as b22, 
    a.c11 as c11, 
    replace(
        replace(
            replace(
                substring_index(substring_index
                (a.shopDtos, ',', t17.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') 
                as store_code 
    FROM (
        select *,'1' as tag from base
        ) a  
    INNER JOIN (
        select *,'1' as tag from argo_2.src_bi_tab_help_topic_df
        where ds= max_pt('argo_2.src_bi_tab_help_topic_df')
        ) t2 
    ON  a.tag = t2.tag 
    and (t2.help_topic_id-10000) <= (length(a.categotyDtos) - length(REPLACE(a.categotyDtos, ',', '')) + 1) 
    INNER JOIN (
        select *,'1' as tag from argo_2.src_bi_tab_help_topic_df
        where ds= max_pt('argo_2.src_bi_tab_help_topic_df')
        ) t3 
    ON  a.tag = t3.tag 
    and (t3.help_topic_id-10000) <= (length(a.materialDtos) - length(REPLACE(a.materialDtos, ',', '')) + 1) 
    INNER JOIN (
        select *,'1' as tag 
        from argo_2.src_bi_tab_help_topic_df
        where ds= max_pt('argo_2.src_bi_tab_help_topic_df')
        ) t17 
    ON  a.tag = t17.tag and (t17.help_topic_id-10000) <= (length(a.shopDtos) - length(REPLACE(a.shopDtos, ',', '')) + 1) 
    )
,order_base as (
            SELECT 
            pos_store_id as store_code,
            shop_name,
            material_code,
            material_name,
            category_name,
            parent_category_name,
            category_id
            FROM 
            (SELECT
                  pos_store_id,
                  store_name as shop_name,
                  material_code,
                  material_name,
                  category_id,
                  category_name,
                  parent_category_id,
                  parent_category_name,
                  stock_days,
                  work_time,
                  ds
                 FROM argo_2.dwd_jxc_store_material_base_df
                 WHERE ds = max_pt('argo_2.dwd_jxc_store_material_base_df'))
        GROUP BY  pos_store_id,shop_name,material_code,material_name,category_name,parent_category_name,category_id
        )

, join_data11 as (
     SELECT t.*,
            a.priority,
            a.c12 as c_1_2,
            a.maxTargetInventory as max_target_inventory,
            a.minTargetInventory as min_target_inventory,
            a.a1 as a_1,
            a.a2 as a_2,
            a.a3 as a_3,
            a.a4 as a_4,
            a.b11 as b_1_1,
            a.b12 as b_1_2,
            a.b21 as b_2_1,
            a.b22 as b_2_2,
            a.c11 as c_1_1 
            FROM  (select *,'1' as tag from split_data1) a 
            INNER JOIN (select *,'1' as tag from order_base) t 
            ON a.tag=t.tag 
            and  (TRIM(a.store_code) = TRIM(t.store_code)) 
            AND  (TRIM(a.material_code) = TRIM(t.material_code))  -- trim去除前后空格，避免因空格导致的关联失败
            )
, join_data12 as (
    SELECT t.*,
    a.priority,
    a.c12 as c_1_2,
    a.maxTargetInventory as max_target_inventory,
    a.minTargetInventory as min_target_inventory,
    a.a1 as a_1,a.a2 as a_2,a.a3 as a_3,a.a4 as a_4,
    a.b11 as b_1_1,a.b12 as b_1_2,a.b21 as b_2_1,a.b22 as b_2_2,
    a.c11 as c_1_1 
    FROM  (select *,'1' as tag from split_data1) a 
    INNER JOIN (select *,'1' as tag from order_base) t 
    ON a.tag=t.tag and   
    (TRIM(a.store_code) = '*' ) AND  
    (TRIM(a.category_id) = '*' ) AND  
    (TRIM(a.material_code) = '*' ))
, join_data13 as (
    SELECT t.*,
    a.priority,
    a.c12 as c_1_2,
    a.maxTargetInventory as max_target_inventory,
    a.minTargetInventory as min_target_inventory,
    a.a1 as a_1,a.a2 as a_2,a.a3 as a_3,a.a4 as a_4,
    a.b11 as b_1_1,a.b12 as b_1_2,a.b21 as b_2_1,a.b22 as b_2_2,
    a.c11 as c_1_1 
    FROM  (select *,'1' as tag from split_data1) a 
    INNER JOIN (select *,'1' as tag from order_base) t 
    ON a.tag=t.tag and  (TRIM(a.store_code) = '*' ) 
    AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data14 as (
    SELECT t.*,a.priority,
    a.c12 as c_1_2,
    a.maxTargetInventory as max_target_inventory,
    a.minTargetInventory as min_target_inventory,
    a.a1 as a_1,a.a2 as a_2,a.a3 as a_3,a.a4 as a_4,
    a.b11 as b_1_1,a.b12 as b_1_2,a.b21 as b_2_1,a.b22 as b_2_2,
    a.c11 as c_1_1 
    FROM  (select *,'1' as tag from split_data1) a 
    INNER JOIN (select *,'1' as tag from order_base) t 
    ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) 
    AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*'))
, join_data15 as (
    SELECT t.*,a.priority,
    a.c12 as c_1_2,
    a.maxTargetInventory as max_target_inventory,
    a.minTargetInventory as min_target_inventory,
    a.a1 as a_1,a.a2 as a_2,a.a3 as a_3,a.a4 as a_4,
    a.b11 as b_1_1,a.b12 as b_1_2,a.b21 as b_2_1,a.b22 as b_2_2,
    a.c11 as c_1_1 
    FROM  (select *,'1' as tag from split_data1) a 
    INNER JOIN (select *,'1' as tag from order_base) t 
    ON a.tag=t.tag 
    and  (TRIM(a.store_code) = '*') 
    AND  (TRIM(a.category_id) = TRIM(t.category_id)) 
    AND  (TRIM(a.material_code) = '*'))
, join_data16 as (
    SELECT t.*,a.priority,
    a.c12 as c_1_2,
    a.maxTargetInventory as max_target_inventory,
    a.minTargetInventory as min_target_inventory,
    a.a1 as a_1,a.a2 as a_2,a.a3 as a_3,a.a4 as a_4,
    a.b11 as b_1_1,a.b12 as b_1_2,a.b21 as b_2_1,a.b22 as b_2_2,
    a.c11 as c_1_1 
    FROM  (select *,'1' as tag from split_data1) a 
    INNER JOIN (select *,'1' as tag from order_base) t 
    ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) 
    AND  (TRIM(a.category_id) = TRIM(t.category_id)) 
    AND  (TRIM(a.material_code) = '*'))
,inputTarInvThreshold as (
    select *, ROW_NUMBER() OVER (
      PARTITION BY shop_name, material_code 
      ORDER BY priority DESC
    ) AS rn from (SELECT * FROM join_data11
	                UNION 
                SELECT * FROM join_data12
	                UNION
                SELECT  * FROM join_data13
	                UNION 
                SELECT  * FROM join_data14
                    UNION 
                SELECT  * FROM join_data15
                    UNION 
                SELECT  * FROM join_data16))
,inputTarInvThresholdNew as(
select  
    store_code as pos_store_id,
    shop_name,
    material_code,
    material_name,   
    category_name,
    parent_category_name,
    max_target_inventory,
    min_target_inventory,
    a_1,a_2,a_3,a_4,
    b_1_1,b_1_2,b_2_1,b_2_2,
    c_1_1,c_1_2
     from inputTarInvThreshold WHERE rn=1)
,

-- 配置数据2：锅底和常温订货策略数据，拼接成json格式，主要为兜底使用
 base1 as (
            select get_json_object(config_values_json, '$.invLowNum') as invLowNum,get_json_object(config_values_json, '$.categotyDtos') as categotyDtos,get_json_object(config_values_json, '$.materialDtos') as materialDtos,get_json_object(config_values_json, '$.priority') as priority,get_json_object(config_values_json, '$.effective') as effective,get_json_object(config_values_json, '$.strategyBranch') as strategyBranch,get_json_object(config_values_json, '$.isParameter') as isParameter,get_json_object(config_values_json, '$.invNormalMinZz') as invNormalMinZz,get_json_object(config_values_json, '$.invNormalMaxZz') as invNormalMaxZz,get_json_object(config_values_json, '$.invHighGrade') as invHighGrade,get_json_object(config_values_json, '$.invHighNum') as invHighNum,get_json_object(config_values_json, '$.invLowGrade') as invLowGrade,get_json_object(config_values_json, '$.shopDtos') as shopDtos
            from argo_2.src_scm_config_field_value_group_hf
            where ds=max_pt('argo_2.src_scm_config_field_value_group_hf')  and config_id in (select id from argo_2.src_scm_config_field_type_hf where ds =max_pt('argo_2.src_scm_config_field_type_hf')  and config_code='primersddclxs')
            and status = 0
            and  get_json_object(config_values_json, '$.status') = '0')
        ,split_data2 as (select a.invLowNum as invLowNum, replace(replace(replace(substring_index(substring_index(a.categotyDtos, ',', t2.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as category_id, replace(replace(replace(substring_index(substring_index(a.materialDtos, ',', t3.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as material_code, a.priority as priority, a.effective as effective, a.strategyBranch as strategyBranch, a.isParameter as isParameter, a.invNormalMinZz as invNormalMinZz, a.invNormalMaxZz as invNormalMaxZz, a.invHighGrade as invHighGrade, a.invHighNum as invHighNum, a.invLowGrade as invLowGrade, replace(replace(replace(substring_index(substring_index(a.shopDtos, ',', t13.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as store_code FROM (select *,'1' as tag from base1) a  INNER JOIN (select *,'1' as tag from argo_2.src_bi_tab_help_topic_df where ds= max_pt('argo_2.src_bi_tab_help_topic_df')) t2 ON  a.tag = t2.tag and (t2.help_topic_id-10000) <= (length(a.categotyDtos) - length(REPLACE(a.categotyDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from argo_2.src_bi_tab_help_topic_df where ds= max_pt('argo_2.src_bi_tab_help_topic_df')) t3 ON  a.tag = t3.tag and (t3.help_topic_id-10000) <= (length(a.materialDtos) - length(REPLACE(a.materialDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from argo_2.src_bi_tab_help_topic_df where ds= max_pt('argo_2.src_bi_tab_help_topic_df')) t13 ON  a.tag = t13.tag and (t13.help_topic_id-10000) <= (length(a.shopDtos) - length(REPLACE(a.shopDtos, ',', '')) + 1) )

, join_data21 as (SELECT t.*,a.priority ,a.invLowNum as inv_low_num,a.strategyBranch as strategy_branch,a.isParameter as is_parameter,a.invNormalMinZz as inv_normal_min_zz,a.invNormalMaxZz as inv_normal_max_zz,a.invHighGrade as inv_high_grade,a.invHighNum as inv_high_num,a.invLowGrade as inv_low_grade FROM  (select *,'1' as tag from split_data2) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data22 as (SELECT t.*,a.priority ,a.invLowNum as inv_low_num,a.strategyBranch as strategy_branch,a.isParameter as is_parameter,a.invNormalMinZz as inv_normal_min_zz,a.invNormalMaxZz as inv_normal_max_zz,a.invHighGrade as inv_high_grade,a.invHighNum as inv_high_num,a.invLowGrade as inv_low_grade FROM  (select *,'1' as tag from split_data2) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and   (TRIM(a.store_code) = '*' ) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*' ))
, join_data23 as (SELECT t.*,a.priority ,a.invLowNum as inv_low_num,a.strategyBranch as strategy_branch,a.isParameter as is_parameter,a.invNormalMinZz as inv_normal_min_zz,a.invNormalMaxZz as inv_normal_max_zz,a.invHighGrade as inv_high_grade,a.invHighNum as inv_high_num,a.invLowGrade as inv_low_grade FROM  (select *,'1' as tag from split_data2) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*' ) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data24 as (SELECT t.*,a.priority ,a.invLowNum as inv_low_num,a.strategyBranch as strategy_branch,a.isParameter as is_parameter,a.invNormalMinZz as inv_normal_min_zz,a.invNormalMaxZz as inv_normal_max_zz,a.invHighGrade as inv_high_grade,a.invHighNum as inv_high_num,a.invLowGrade as inv_low_grade FROM  (select *,'1' as tag from split_data2) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*'))
, join_data25 as (SELECT t.*,a.priority ,a.invLowNum as inv_low_num,a.strategyBranch as strategy_branch,a.isParameter as is_parameter,a.invNormalMinZz as inv_normal_min_zz,a.invNormalMaxZz as inv_normal_max_zz,a.invHighGrade as inv_high_grade,a.invHighNum as inv_high_num,a.invLowGrade as inv_low_grade FROM  (select *,'1' as tag from split_data2) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*') AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
, join_data26 as (SELECT t.*,a.priority ,a.invLowNum as inv_low_num,a.strategyBranch as strategy_branch,a.isParameter as is_parameter,a.invNormalMinZz as inv_normal_min_zz,a.invNormalMaxZz as inv_normal_max_zz,a.invHighGrade as inv_high_grade,a.invHighNum as inv_high_num,a.invLowGrade as inv_low_grade FROM  (select *,'1' as tag from split_data2) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
,
inputPrimersHood as (
    select *, ROW_NUMBER() OVER (
      PARTITION BY shop_name, material_code 
      ORDER BY priority DESC
    ) AS rn from (SELECT * FROM join_data21
	                UNION 
                SELECT * FROM join_data22
	                UNION
                SELECT  * FROM join_data23
	                UNION 
                SELECT  * FROM join_data24
                    UNION 
                SELECT  * FROM join_data25
                    UNION 
                SELECT  * FROM join_data26)),
inputPrimersHoodNew as (
SELECT 
    store_code as pos_store_id,
    shop_name,
    material_code,
    material_name, 
    category_name,
    parent_category_name,
    to_json(
        named_struct(
            'strategy_branch', strategy_branch,
            'is_parameter', is_parameter,
            'inv_normal_min_zz', inv_normal_min_zz,
            'inv_normal_max_zz', inv_normal_max_zz,
            'inv_high_grade', inv_high_grade,
            'inv_high_num', inv_high_num,
            'inv_low_grade', inv_low_grade,
            'inv_low_num', inv_low_num
        )
    ) AS primers_hood_json
FROM 
    inputPrimersHood where rn=1)
,

-- 配置参数3:冷冻品配置系数，主要为兜底使用
     base2 as (
            select get_json_object(config_values_json, '$.upperCoefficients') as upperCoefficients,get_json_object(config_values_json, '$.effective') as effective,get_json_object(config_values_json, '$.shopDtos') as shopDtos,get_json_object(config_values_json, '$.categotyDtos') as categotyDtos,get_json_object(config_values_json, '$.materialDtos') as materialDtos,get_json_object(config_values_json, '$.lowerCoefficient1') as lowerCoefficient1,get_json_object(config_values_json, '$.lowerCoefficient2') as lowerCoefficient2,get_json_object(config_values_json, '$.lowerCoefficient3') as lowerCoefficient3,get_json_object(config_values_json, '$.lowerCoefficients') as lowerCoefficients,get_json_object(config_values_json, '$.upperCoefficient1') as upperCoefficient1,get_json_object(config_values_json, '$.upperCoefficient2') as upperCoefficient2,get_json_object(config_values_json, '$.upperCoefficient3') as upperCoefficient3,get_json_object(config_values_json, '$.priority') as priority
            from argo_2.src_scm_config_field_value_group_hf
            where ds=max_pt('argo_2.src_scm_config_field_value_group_hf')  and config_id in (select id from argo_2.src_scm_config_field_type_hf where ds =max_pt('argo_2.src_scm_config_field_type_hf')  and config_code='frozencoefficient')
            and status = 0
            and  get_json_object(config_values_json, '$.status') = '0')
        ,split_data3 as (select a.upperCoefficients as upperCoefficients, a.effective as effective, replace(replace(replace(substring_index(substring_index(a.shopDtos, ',', t3.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as store_code, replace(replace(replace(substring_index(substring_index(a.categotyDtos, ',', t4.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as category_id, replace(replace(replace(substring_index(substring_index(a.materialDtos, ',', t5.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as material_code, a.lowerCoefficient1 as lowerCoefficient1, a.lowerCoefficient2 as lowerCoefficient2, a.lowerCoefficient3 as lowerCoefficient3, a.lowerCoefficients as lowerCoefficients, a.upperCoefficient1 as upperCoefficient1, a.upperCoefficient2 as upperCoefficient2, a.upperCoefficient3 as upperCoefficient3, a.priority as priority FROM (select *,'1' as tag from base2) a  INNER JOIN (select *,'1' as tag from argo_2.src_bi_tab_help_topic_df where ds= max_pt('argo_2.src_bi_tab_help_topic_df')) t3 ON  a.tag = t3.tag and (t3.help_topic_id-10000) <= (length(a.shopDtos) - length(REPLACE(a.shopDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from argo_2.src_bi_tab_help_topic_df where ds= max_pt('argo_2.src_bi_tab_help_topic_df')) t4 ON  a.tag = t4.tag and (t4.help_topic_id-10000) <= (length(a.categotyDtos) - length(REPLACE(a.categotyDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from argo_2.src_bi_tab_help_topic_df where ds= max_pt('argo_2.src_bi_tab_help_topic_df')) t5 ON  a.tag = t5.tag and (t5.help_topic_id-10000) <= (length(a.materialDtos) - length(REPLACE(a.materialDtos, ',', '')) + 1) )
,

    join_data31 as (SELECT t.*,a.priority ,a.upperCoefficients as upper_coefficients,a.lowerCoefficient1 as lower_coefficient_1,a.lowerCoefficient2 as lower_coefficient_2,a.lowerCoefficient3 as lower_coefficient_3,a.lowerCoefficients as lower_coefficients,a.upperCoefficient1 as upper_coefficient_1,a.upperCoefficient2 as upper_coefficient_2,a.upperCoefficient3 as upper_coefficient_3 FROM  (select *,'1' as tag from split_data3) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data32 as (SELECT t.*,a.priority ,a.upperCoefficients as upper_coefficients,a.lowerCoefficient1 as lower_coefficient_1,a.lowerCoefficient2 as lower_coefficient_2,a.lowerCoefficient3 as lower_coefficient_3,a.lowerCoefficients as lower_coefficients,a.upperCoefficient1 as upper_coefficient_1,a.upperCoefficient2 as upper_coefficient_2,a.upperCoefficient3 as upper_coefficient_3 FROM  (select *,'1' as tag from split_data3) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and   (TRIM(a.store_code) = '*' ) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*' ))
, join_data33 as (SELECT t.*,a.priority ,a.upperCoefficients as upper_coefficients,a.lowerCoefficient1 as lower_coefficient_1,a.lowerCoefficient2 as lower_coefficient_2,a.lowerCoefficient3 as lower_coefficient_3,a.lowerCoefficients as lower_coefficients,a.upperCoefficient1 as upper_coefficient_1,a.upperCoefficient2 as upper_coefficient_2,a.upperCoefficient3 as upper_coefficient_3 FROM  (select *,'1' as tag from split_data3) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*' ) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data34 as (SELECT t.*,a.priority ,a.upperCoefficients as upper_coefficients,a.lowerCoefficient1 as lower_coefficient_1,a.lowerCoefficient2 as lower_coefficient_2,a.lowerCoefficient3 as lower_coefficient_3,a.lowerCoefficients as lower_coefficients,a.upperCoefficient1 as upper_coefficient_1,a.upperCoefficient2 as upper_coefficient_2,a.upperCoefficient3 as upper_coefficient_3 FROM  (select *,'1' as tag from split_data3) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*'))
, join_data35 as (SELECT t.*,a.priority ,a.upperCoefficients as upper_coefficients,a.lowerCoefficient1 as lower_coefficient_1,a.lowerCoefficient2 as lower_coefficient_2,a.lowerCoefficient3 as lower_coefficient_3,a.lowerCoefficients as lower_coefficients,a.upperCoefficient1 as upper_coefficient_1,a.upperCoefficient2 as upper_coefficient_2,a.upperCoefficient3 as upper_coefficient_3 FROM  (select *,'1' as tag from split_data3) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*') AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
, join_data36 as (SELECT t.*,a.priority ,a.upperCoefficients as upper_coefficients,a.lowerCoefficient1 as lower_coefficient_1,a.lowerCoefficient2 as lower_coefficient_2,a.lowerCoefficient3 as lower_coefficient_3,a.lowerCoefficients as lower_coefficients,a.upperCoefficient1 as upper_coefficient_1,a.upperCoefficient2 as upper_coefficient_2,a.upperCoefficient3 as upper_coefficient_3 FROM  (select *,'1' as tag from split_data3) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
,inputForzenHood as (
    select *, ROW_NUMBER() OVER (
      PARTITION BY shop_name, material_code 
      ORDER BY priority DESC
    ) AS rn from (SELECT * FROM join_data31
	                UNION 
                SELECT * FROM join_data32
	                UNION
                SELECT  * FROM join_data33
	                UNION 
                SELECT  * FROM join_data34
                    UNION 
                SELECT  * FROM join_data35
                    UNION 
                SELECT  * FROM join_data36)),
inputForzenHoodNew as(
        select 
            store_code as pos_store_id,
            shop_name,
            material_code,
            material_name,
            category_name,
            parent_category_name,
            category_id,
            priority,
            upper_coefficients,
            lower_coefficient_1,
            lower_coefficient_2,
            lower_coefficient_3,
            lower_coefficients,
            upper_coefficient_1,
            upper_coefficient_2,
            upper_coefficient_3
        from inputForzenHood where rn=1),

-- 配置参数4:订货数计算取整时，使用的阈值
base3 as (
            select get_json_object(config_values_json, '$.shopDtos') as shopDtos,get_json_object(config_values_json, '$.categotyDtos') as categotyDtos,get_json_object(config_values_json, '$.materialDtos') as materialDtos,get_json_object(config_values_json, '$.priority') as priority,get_json_object(config_values_json, '$.effective') as effective,get_json_object(config_values_json, '$.roundUnitCode') as roundUnitCode,get_json_object(config_values_json, '$.roundSafe') as roundSafe,get_json_object(config_values_json, '$.roundThreshold') as roundThreshold
            from argo_2.src_scm_config_field_value_group_hf
            where ds=max_pt('argo_2.src_scm_config_field_value_group_hf')  and config_id in (select id from argo_2.src_scm_config_field_type_hf where ds =max_pt('argo_2.src_scm_config_field_type_hf')  and config_code='specround')
            and status = 0
            and  get_json_object(config_values_json, '$.status') = '0')
        ,split_data4 as (select replace(replace(replace(substring_index(substring_index(a.shopDtos, ',', t1.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as store_code, replace(replace(replace(substring_index(substring_index(a.categotyDtos, ',', t2.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as category_id, replace(replace(replace(substring_index(substring_index(a.materialDtos, ',', t3.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as material_code, a.priority as priority, a.effective as effective, a.roundUnitCode as roundUnitCode, a.roundSafe as roundSafe, a.roundThreshold as roundThreshold FROM (select *,'1' as tag from base3) a  INNER JOIN (select *,'1' as tag from argo_2.src_bi_tab_help_topic_df where ds= max_pt('argo_2.src_bi_tab_help_topic_df')) t1 ON  a.tag = t1.tag and (t1.help_topic_id-10000) <= (length(a.shopDtos) - length(REPLACE(a.shopDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from argo_2.src_bi_tab_help_topic_df where ds= max_pt('argo_2.src_bi_tab_help_topic_df')) t2 ON  a.tag = t2.tag and (t2.help_topic_id-10000) <= (length(a.categotyDtos) - length(REPLACE(a.categotyDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from argo_2.src_bi_tab_help_topic_df where ds= max_pt('argo_2.src_bi_tab_help_topic_df')) t3 ON  a.tag = t3.tag and (t3.help_topic_id-10000) <= (length(a.materialDtos) - length(REPLACE(a.materialDtos, ',', '')) + 1) )
,
        
        join_data41 as (SELECT t.*,a.priority ,a.roundUnitCode as round_unit_code,a.roundSafe as round_safe,a.roundThreshold as round_threshold FROM  (select *,'1' as tag from split_data4) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data42 as (SELECT t.*,a.priority ,a.roundUnitCode as round_unit_code,a.roundSafe as round_safe,a.roundThreshold as round_threshold FROM  (select *,'1' as tag from split_data4) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and   (TRIM(a.store_code) = '*' ) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*' ))
, join_data43 as (SELECT t.*,a.priority ,a.roundUnitCode as round_unit_code,a.roundSafe as round_safe,a.roundThreshold as round_threshold FROM  (select *,'1' as tag from split_data4) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*' ) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data44 as (SELECT t.*,a.priority ,a.roundUnitCode as round_unit_code,a.roundSafe as round_safe,a.roundThreshold as round_threshold FROM  (select *,'1' as tag from split_data4) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*'))
, join_data45 as (SELECT t.*,a.priority ,a.roundUnitCode as round_unit_code,a.roundSafe as round_safe,a.roundThreshold as round_threshold FROM  (select *,'1' as tag from split_data4) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*') AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
, join_data46 as (SELECT t.*,a.priority ,a.roundUnitCode as round_unit_code,a.roundSafe as round_safe,a.roundThreshold as round_threshold FROM  (select *,'1' as tag from split_data4) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
,specround as (
    select *, ROW_NUMBER() OVER (
      PARTITION BY shop_name, material_code 
      ORDER BY priority DESC
    ) AS rn from (SELECT * FROM join_data41
	                UNION 
                SELECT * FROM join_data42
	                UNION
                SELECT  * FROM join_data43
	                UNION 
                SELECT  * FROM join_data44
                    UNION 
                SELECT  * FROM join_data45
                    UNION 
                SELECT  * FROM join_data46)),
specroundNew as(
    select 
        store_code as pos_store_id,
        shop_name,
        material_code,
        material_name,
        category_name,
        parent_category_name,
        category_id,
        priority,
        round_unit_code,
        round_safe,
        round_threshold from specround where rn=1),

-- 配置参数5: 酒水使用的水位线数据
base4 as (
            select get_json_object(config_values_json, '$.HighPeakordercoefficient') as HighPeakordercoefficient,get_json_object(config_values_json, '$.materialDtos') as materialDtos,get_json_object(config_values_json, '$.priority') as priority,get_json_object(config_values_json, '$.effective') as effective,get_json_object(config_values_json, '$.categotyDtos') as categotyDtos,get_json_object(config_values_json, '$.inventoryLevel') as inventoryLevel,get_json_object(config_values_json, '$.inventoryLevelUnit') as inventoryLevelUnit,get_json_object(config_values_json, '$.inventoryLevelUnitCode') as inventoryLevelUnitCode,get_json_object(config_values_json, '$.orderNum') as orderNum,get_json_object(config_values_json, '$.orderNumUnit') as orderNumUnit,get_json_object(config_values_json, '$.orderNumUnitCode') as orderNumUnitCode,get_json_object(config_values_json, '$.orderType') as orderType,get_json_object(config_values_json, '$.LowPeakordercoefficient') as LowPeakordercoefficient,get_json_object(config_values_json, '$.shopDtos') as shopDtos
            from argo_2.src_scm_config_field_value_group_hf
            where ds=max_pt('argo_2.src_scm_config_field_value_group_hf')  and config_id in (select id from argo_2.src_scm_config_field_type_hf where ds =max_pt('argo_2.src_scm_config_field_type_hf')  and config_code='shuiweixian')
            and status = 0
            and  get_json_object(config_values_json, '$.status') = '0')
        ,split_data5 as (select a.HighPeakordercoefficient as HighPeakordercoefficient, replace(replace(replace(substring_index(substring_index(a.materialDtos, ',', t2.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as material_code, a.priority as priority, a.effective as effective, replace(replace(replace(substring_index(substring_index(a.categotyDtos, ',', t5.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as category_id, a.inventoryLevel as inventoryLevel, a.inventoryLevelUnit as inventoryLevelUnit, a.inventoryLevelUnitCode as inventoryLevelUnitCode, a.orderNum as orderNum, a.orderNumUnit as orderNumUnit, a.orderNumUnitCode as orderNumUnitCode, a.orderType as orderType, a.LowPeakordercoefficient as LowPeakordercoefficient, replace(replace(replace(substring_index(substring_index(a.shopDtos, ',', t14.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as store_code FROM (select *,'1' as tag from base4) a  INNER JOIN (select *,'1' as tag from argo_2.src_bi_tab_help_topic_df where ds= max_pt('argo_2.src_bi_tab_help_topic_df')) t2 ON  a.tag = t2.tag and (t2.help_topic_id-10000) <= (length(a.materialDtos) - length(REPLACE(a.materialDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from argo_2.src_bi_tab_help_topic_df where ds= max_pt('argo_2.src_bi_tab_help_topic_df')) t5 ON  a.tag = t5.tag and (t5.help_topic_id-10000) <= (length(a.categotyDtos) - length(REPLACE(a.categotyDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from argo_2.src_bi_tab_help_topic_df where ds= max_pt('argo_2.src_bi_tab_help_topic_df')) t14 ON  a.tag = t14.tag and (t14.help_topic_id-10000) <= (length(a.shopDtos) - length(REPLACE(a.shopDtos, ',', '')) + 1) )

, join_data51 as (SELECT t.*,a.priority ,a.HighPeakordercoefficient as _high_peakordercoefficient,a.inventoryLevel as inventory_level,a.inventoryLevelUnit as inventory_level_unit,a.inventoryLevelUnitCode as inventory_level_unit_code,a.orderNum as order_num,a.orderNumUnit as order_num_unit,a.orderNumUnitCode as order_num_unit_code,a.orderType as order_type,a.LowPeakordercoefficient as _low_peakordercoefficient FROM  (select *,'1' as tag from split_data5) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data52 as (SELECT t.*,a.priority ,a.HighPeakordercoefficient as _high_peakordercoefficient,a.inventoryLevel as inventory_level,a.inventoryLevelUnit as inventory_level_unit,a.inventoryLevelUnitCode as inventory_level_unit_code,a.orderNum as order_num,a.orderNumUnit as order_num_unit,a.orderNumUnitCode as order_num_unit_code,a.orderType as order_type,a.LowPeakordercoefficient as _low_peakordercoefficient FROM  (select *,'1' as tag from split_data5) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and   (TRIM(a.store_code) = '*' ) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*' ))
, join_data53 as (SELECT t.*,a.priority ,a.HighPeakordercoefficient as _high_peakordercoefficient,a.inventoryLevel as inventory_level,a.inventoryLevelUnit as inventory_level_unit,a.inventoryLevelUnitCode as inventory_level_unit_code,a.orderNum as order_num,a.orderNumUnit as order_num_unit,a.orderNumUnitCode as order_num_unit_code,a.orderType as order_type,a.LowPeakordercoefficient as _low_peakordercoefficient FROM  (select *,'1' as tag from split_data5) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*' ) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data54 as (SELECT t.*,a.priority ,a.HighPeakordercoefficient as _high_peakordercoefficient,a.inventoryLevel as inventory_level,a.inventoryLevelUnit as inventory_level_unit,a.inventoryLevelUnitCode as inventory_level_unit_code,a.orderNum as order_num,a.orderNumUnit as order_num_unit,a.orderNumUnitCode as order_num_unit_code,a.orderType as order_type,a.LowPeakordercoefficient as _low_peakordercoefficient FROM  (select *,'1' as tag from split_data5) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*'))
, join_data55 as (SELECT t.*,a.priority ,a.HighPeakordercoefficient as _high_peakordercoefficient,a.inventoryLevel as inventory_level,a.inventoryLevelUnit as inventory_level_unit,a.inventoryLevelUnitCode as inventory_level_unit_code,a.orderNum as order_num,a.orderNumUnit as order_num_unit,a.orderNumUnitCode as order_num_unit_code,a.orderType as order_type,a.LowPeakordercoefficient as _low_peakordercoefficient FROM  (select *,'1' as tag from split_data5) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*') AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
, join_data56 as (SELECT t.*,a.priority ,a.HighPeakordercoefficient as _high_peakordercoefficient,a.inventoryLevel as inventory_level,a.inventoryLevelUnit as inventory_level_unit,a.inventoryLevelUnitCode as inventory_level_unit_code,a.orderNum as order_num,a.orderNumUnit as order_num_unit,a.orderNumUnitCode as order_num_unit_code,a.orderType as order_type,a.LowPeakordercoefficient as _low_peakordercoefficient FROM  (select *,'1' as tag from split_data5) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
,shuiweixian as (
            select *, ROW_NUMBER() OVER (
              PARTITION BY shop_name, material_code 
              ORDER BY priority DESC
            ) AS rn from (SELECT * FROM join_data51
                            UNION 
                        SELECT * FROM join_data52
                            UNION
                        SELECT  * FROM join_data53
                            UNION 
                        SELECT  * FROM join_data54
                            UNION 
                        SELECT  * FROM join_data55
                            UNION 
                        SELECT  * FROM join_data56)),
    shuiweixianNew as(
            select 
                store_code as pos_store_id,
                shop_name,
                material_code,
                material_name,
                category_name,
                parent_category_name,
                category_id,
                priority,
                _high_peakordercoefficient,
                inventory_level,
                inventory_level_unit,
                inventory_level_unit_code,
                order_num,
                order_num_unit,
                order_num_unit_code,
                order_type,
                _low_peakordercoefficient 
            from shuiweixian where rn=1),

-- 配置参数6：最大最小安全库存，短保品兜底策略使用（果蔬保鲜旧策略，已下线）
base5 as (
            select get_json_object(config_values_json, '$.shopDtos') as shopDtos,get_json_object(config_values_json, '$.categotyDtos') as categotyDtos,get_json_object(config_values_json, '$.priority') as priority,get_json_object(config_values_json, '$.effective') as effective,get_json_object(config_values_json, '$.materialDtos') as materialDtos,get_json_object(config_values_json, '$.safeMinCot') as safeMinCot,get_json_object(config_values_json, '$.safeMaxCot') as safeMaxCot
            from argo_2.src_scm_config_field_value_group_hf
            where ds=max_pt('argo_2.src_scm_config_field_value_group_hf')  and config_id in (select id from argo_2.src_scm_config_field_type_hf where ds =max_pt('argo_2.src_scm_config_field_type_hf')  and config_code='dbpddclxstz')
            and status = 0
            and  get_json_object(config_values_json, '$.status') = '0')
        ,split_data6 as (select replace(replace(replace(substring_index(substring_index(a.shopDtos, ',', t1.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as store_code, replace(replace(replace(substring_index(substring_index(a.categotyDtos, ',', t2.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as category_id, a.priority as priority, a.effective as effective, replace(replace(replace(substring_index(substring_index(a.materialDtos, ',', t5.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as material_code, a.safeMinCot as safeMinCot, a.safeMaxCot as safeMaxCot FROM (select *,'1' as tag from base5) a  INNER JOIN (select *,'1' as tag from argo_2.src_bi_tab_help_topic_df where ds= max_pt('argo_2.src_bi_tab_help_topic_df')) t1 ON  a.tag = t1.tag and (t1.help_topic_id-10000) <= (length(a.shopDtos) - length(REPLACE(a.shopDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from argo_2.src_bi_tab_help_topic_df where ds= max_pt('argo_2.src_bi_tab_help_topic_df')) t2 ON  a.tag = t2.tag and (t2.help_topic_id-10000) <= (length(a.categotyDtos) - length(REPLACE(a.categotyDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from argo_2.src_bi_tab_help_topic_df where ds= max_pt('argo_2.src_bi_tab_help_topic_df')) t5 ON  a.tag = t5.tag and (t5.help_topic_id-10000) <= (length(a.materialDtos) - length(REPLACE(a.materialDtos, ',', '')) + 1) )


, join_data61 as (SELECT t.*,a.priority ,a.safeMinCot as safe_min_cot,a.safeMaxCot as safe_max_cot FROM  (select *,'1' as tag from split_data6) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data62 as (SELECT t.*,a.priority ,a.safeMinCot as safe_min_cot,a.safeMaxCot as safe_max_cot FROM  (select *,'1' as tag from split_data6) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and   (TRIM(a.store_code) = '*' ) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*' ))
, join_data63 as (SELECT t.*,a.priority ,a.safeMinCot as safe_min_cot,a.safeMaxCot as safe_max_cot FROM  (select *,'1' as tag from split_data6) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*' ) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data64 as (SELECT t.*,a.priority ,a.safeMinCot as safe_min_cot,a.safeMaxCot as safe_max_cot FROM  (select *,'1' as tag from split_data6) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*'))
, join_data65 as (SELECT t.*,a.priority ,a.safeMinCot as safe_min_cot,a.safeMaxCot as safe_max_cot FROM  (select *,'1' as tag from split_data6) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*') AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
, join_data66 as (SELECT t.*,a.priority ,a.safeMinCot as safe_min_cot,a.safeMaxCot as safe_max_cot FROM  (select *,'1' as tag from split_data6) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
,dbpddclxstz as (
            select *, ROW_NUMBER() OVER (
              PARTITION BY shop_name, material_code 
              ORDER BY priority DESC
            ) AS rn from (SELECT * FROM join_data61
                            UNION 
                        SELECT * FROM join_data62
                            UNION
                        SELECT  * FROM join_data63
                            UNION 
                        SELECT  * FROM join_data64
                            UNION 
                        SELECT  * FROM join_data65
                            UNION 
                        SELECT  * FROM join_data66)),
dbpddclxstzNew as(
            select 
                store_code as pos_store_id,
                shop_name,
                material_code,
                material_name,
                category_name,
                parent_category_name,
                category_id,
                safe_min_cot,
                safe_max_cot
            from dbpddclxstz where rn=1)
,
-- 参数配置7:交期的配置字段，是否有配置日期，及配置日期
base6 as (
            select get_json_object(config_values_json, '$.shopDtos') as shopDtos,get_json_object(config_values_json, '$.categotyDtos') as categotyDtos,get_json_object(config_values_json, '$.materialDtos') as materialDtos,get_json_object(config_values_json, '$.priority') as priority,get_json_object(config_values_json, '$.effective') as effective,get_json_object(config_values_json, '$.isDealBusiDay') as isDealBusiDay,get_json_object(config_values_json, '$.dayNums') as dayNums
            from argo_2.src_scm_config_field_value_group_hf
            where ds=max_pt('argo_2.src_scm_config_field_value_group_hf')  and config_id in (select id from argo_2.src_scm_config_field_type_hf where ds =max_pt('argo_2.src_scm_config_field_type_hf')  and config_code='dhhkyr')
            and status = 0
            and  get_json_object(config_values_json, '$.status') = '0')
        ,split_data7 as (select replace(replace(replace(substring_index(substring_index(a.shopDtos, ',', t1.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as store_code, replace(replace(replace(substring_index(substring_index(a.categotyDtos, ',', t2.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as category_id, replace(replace(replace(substring_index(substring_index(a.materialDtos, ',', t3.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as material_code, a.priority as priority, a.effective as effective, a.isDealBusiDay as isDealBusiDay, a.dayNums as dayNums FROM (select *,'1' as tag from base6) a  INNER JOIN (select *,'1' as tag from argo_2.src_bi_tab_help_topic_df where ds= max_pt('argo_2.src_bi_tab_help_topic_df')) t1 ON  a.tag = t1.tag and (t1.help_topic_id-10000) <= (length(a.shopDtos) - length(REPLACE(a.shopDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from argo_2.src_bi_tab_help_topic_df where ds= max_pt('argo_2.src_bi_tab_help_topic_df')) t2 ON  a.tag = t2.tag and (t2.help_topic_id-10000) <= (length(a.categotyDtos) - length(REPLACE(a.categotyDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from argo_2.src_bi_tab_help_topic_df where ds= max_pt('argo_2.src_bi_tab_help_topic_df')) t3 ON  a.tag = t3.tag and (t3.help_topic_id-10000) <= (length(a.materialDtos) - length(REPLACE(a.materialDtos, ',', '')) + 1) )

        , join_data71 as (SELECT t.*,a.priority ,a.isDealBusiDay as is_deal_busi_day,a.dayNums as day_nums FROM  (select *,'1' as tag from split_data7) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data72 as (SELECT t.*,a.priority ,a.isDealBusiDay as is_deal_busi_day,a.dayNums as day_nums FROM  (select *,'1' as tag from split_data7) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and   (TRIM(a.store_code) = '*' ) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*' ))
, join_data73 as (SELECT t.*,a.priority ,a.isDealBusiDay as is_deal_busi_day,a.dayNums as day_nums FROM  (select *,'1' as tag from split_data7) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*' ) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data74 as (SELECT t.*,a.priority ,a.isDealBusiDay as is_deal_busi_day,a.dayNums as day_nums FROM  (select *,'1' as tag from split_data7) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*'))
, join_data75 as (SELECT t.*,a.priority ,a.isDealBusiDay as is_deal_busi_day,a.dayNums as day_nums FROM  (select *,'1' as tag from split_data7) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*') AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
, join_data76 as (SELECT t.*,a.priority ,a.isDealBusiDay as is_deal_busi_day,a.dayNums as day_nums FROM  (select *,'1' as tag from split_data7) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
,dhhkyr as (
            select *, ROW_NUMBER() OVER (
              PARTITION BY shop_name, material_code 
              ORDER BY priority DESC
            ) AS rn from (SELECT * FROM join_data71
                            UNION 
                        SELECT * FROM join_data72
                            UNION
                        SELECT  * FROM join_data73
                            UNION 
                        SELECT  * FROM join_data74
                            UNION 
                        SELECT  * FROM join_data75
                            UNION 
                        SELECT  * FROM join_data76)),
inputAvailableDays as(
            select 
            store_code as pos_store_id,
            shop_name,
            material_code,
            material_name,
            category_name,
            parent_category_name,
            is_deal_busi_day,
            day_nums from dhhkyr where rn=1)
,
-- 配置参数8: 特殊品用量
base7 as (
            select get_json_object(config_values_json, '$.priority') as priority,get_json_object(config_values_json, '$.effective') as effective,get_json_object(config_values_json, '$.shopDtos') as shopDtos,get_json_object(config_values_json, '$.categotyDtos') as categotyDtos,get_json_object(config_values_json, '$.materialDtos') as materialDtos,get_json_object(config_values_json, '$.tabNum') as tabNum,get_json_object(config_values_json, '$.materialDosage') as materialDosage,get_json_object(config_values_json, '$.dosageUnitCode') as dosageUnitCode
            from argo_2.src_scm_config_field_value_group_hf
            where ds=max_pt('argo_2.src_scm_config_field_value_group_hf')  and config_id in (select id from argo_2.src_scm_config_field_type_hf where ds =max_pt('argo_2.src_scm_config_field_type_hf')  and config_code='specialmaterialdosage')
            and status = 0
            and  get_json_object(config_values_json, '$.status') = '0')
        ,split_data8 as (select a.priority as priority, a.effective as effective, replace(replace(replace(substring_index(substring_index(a.shopDtos, ',', t3.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as store_code, replace(replace(replace(substring_index(substring_index(a.categotyDtos, ',', t4.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as category_id, replace(replace(replace(substring_index(substring_index(a.materialDtos, ',', t5.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as material_code, a.tabNum as tabNum, a.materialDosage as materialDosage, a.dosageUnitCode as dosageUnitCode FROM (select *,'1' as tag from base7) a  INNER JOIN (select *,'1' as tag from argo_2.src_bi_tab_help_topic_df where ds= max_pt('argo_2.src_bi_tab_help_topic_df')) t3 ON  a.tag = t3.tag and (t3.help_topic_id-10000) <= (length(a.shopDtos) - length(REPLACE(a.shopDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from argo_2.src_bi_tab_help_topic_df where ds= max_pt('argo_2.src_bi_tab_help_topic_df')) t4 ON  a.tag = t4.tag and (t4.help_topic_id-10000) <= (length(a.categotyDtos) - length(REPLACE(a.categotyDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from argo_2.src_bi_tab_help_topic_df where ds= max_pt('argo_2.src_bi_tab_help_topic_df')) t5 ON  a.tag = t5.tag and (t5.help_topic_id-10000) <= (length(a.materialDtos) - length(REPLACE(a.materialDtos, ',', '')) + 1) )

        , join_data81 as (SELECT t.*,a.priority ,a.tabNum as tab_num,a.materialDosage as material_dosage,a.dosageUnitCode as dosage_unit_code FROM  (select *,'1' as tag from split_data8) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data82 as (SELECT t.*,a.priority ,a.tabNum as tab_num,a.materialDosage as material_dosage,a.dosageUnitCode as dosage_unit_code FROM  (select *,'1' as tag from split_data8) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and   (TRIM(a.store_code) = '*' ) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*' ))
, join_data83 as (SELECT t.*,a.priority ,a.tabNum as tab_num,a.materialDosage as material_dosage,a.dosageUnitCode as dosage_unit_code FROM  (select *,'1' as tag from split_data8) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*' ) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data84 as (SELECT t.*,a.priority ,a.tabNum as tab_num,a.materialDosage as material_dosage,a.dosageUnitCode as dosage_unit_code FROM  (select *,'1' as tag from split_data8) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*'))
, join_data85 as (SELECT t.*,a.priority ,a.tabNum as tab_num,a.materialDosage as material_dosage,a.dosageUnitCode as dosage_unit_code FROM  (select *,'1' as tag from split_data8) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*') AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
, join_data86 as (SELECT t.*,a.priority ,a.tabNum as tab_num,a.materialDosage as material_dosage,a.dosageUnitCode as dosage_unit_code FROM  (select *,'1' as tag from split_data8) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
,specialmaterialdosage as (
            select *, ROW_NUMBER() OVER (
              PARTITION BY shop_name, material_code 
              ORDER BY priority DESC
            ) AS rn from (SELECT * FROM join_data81
                            UNION 
                        SELECT * FROM join_data82
                            UNION
                        SELECT  * FROM join_data83
                            UNION 
                        SELECT  * FROM join_data84
                            UNION 
                        SELECT  * FROM join_data85
                            UNION 
                        SELECT  * FROM join_data86)),
inputSpecialMaterialDosage as(
select 
    store_code as pos_store_id,
    shop_name,
    material_code,
    material_name,
    category_name,
    parent_category_name,
    to_json(
        named_struct(
            'tab_num', tab_num,
            'material_dosage', material_dosage,
            'dosage_unit_code', dosage_unit_code
        )
    ) AS special_material_dosage_json from specialmaterialdosage where rn=1)
,
--配置参数9: 锅底常温兜底里判断是否要废弃
base8 as (
            select get_json_object(config_values_json, '$.priority') as priority,get_json_object(config_values_json, '$.effective') as effective,get_json_object(config_values_json, '$.shopDtos') as shopDtos,get_json_object(config_values_json, '$.categotyDtos') as categotyDtos,get_json_object(config_values_json, '$.materialDtos') as materialDtos,get_json_object(config_values_json, '$.shelfLife') as shelfLife,get_json_object(config_values_json, '$.openQuantity') as openQuantity,get_json_object(config_values_json, '$.baseUnitCode') as baseUnitCode
            from argo_2.src_scm_config_field_value_group_hf
            where ds=max_pt('argo_2.src_scm_config_field_value_group_hf')  and config_id in (select id from argo_2.src_scm_config_field_type_hf where ds =max_pt('argo_2.src_scm_config_field_type_hf')  and config_code='materialoverdue')
            and status = 0
            and  get_json_object(config_values_json, '$.status') = '0')
        ,split_data9 as (select a.priority as priority, a.effective as effective, replace(replace(replace(substring_index(substring_index(a.shopDtos, ',', t3.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as store_code, replace(replace(replace(substring_index(substring_index(a.categotyDtos, ',', t4.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as category_id, replace(replace(replace(substring_index(substring_index(a.materialDtos, ',', t5.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as material_code, a.shelfLife as shelfLife, a.openQuantity as openQuantity, a.baseUnitCode as baseUnitCode FROM (select *,'1' as tag from base8) a  INNER JOIN (select *,'1' as tag from argo_2.src_bi_tab_help_topic_df where ds= max_pt('argo_2.src_bi_tab_help_topic_df')) t3 ON  a.tag = t3.tag and (t3.help_topic_id-10000) <= (length(a.shopDtos) - length(REPLACE(a.shopDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from argo_2.src_bi_tab_help_topic_df where ds= max_pt('argo_2.src_bi_tab_help_topic_df')) t4 ON  a.tag = t4.tag and (t4.help_topic_id-10000) <= (length(a.categotyDtos) - length(REPLACE(a.categotyDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from argo_2.src_bi_tab_help_topic_df where ds= max_pt('argo_2.src_bi_tab_help_topic_df')) t5 ON  a.tag = t5.tag and (t5.help_topic_id-10000) <= (length(a.materialDtos) - length(REPLACE(a.materialDtos, ',', '')) + 1) )

, join_data91 as (SELECT t.*,a.priority ,a.shelfLife as shelf_life,a.openQuantity as open_quantity,a.baseUnitCode as base_unit_code FROM  (select *,'1' as tag from split_data9) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data92 as (SELECT t.*,a.priority ,a.shelfLife as shelf_life,a.openQuantity as open_quantity,a.baseUnitCode as base_unit_code FROM  (select *,'1' as tag from split_data9) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and   (TRIM(a.store_code) = '*' ) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*' ))
, join_data93 as (SELECT t.*,a.priority ,a.shelfLife as shelf_life,a.openQuantity as open_quantity,a.baseUnitCode as base_unit_code FROM  (select *,'1' as tag from split_data9) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*' ) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data94 as (SELECT t.*,a.priority ,a.shelfLife as shelf_life,a.openQuantity as open_quantity,a.baseUnitCode as base_unit_code FROM  (select *,'1' as tag from split_data9) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*'))
, join_data95 as (SELECT t.*,a.priority ,a.shelfLife as shelf_life,a.openQuantity as open_quantity,a.baseUnitCode as base_unit_code FROM  (select *,'1' as tag from split_data9) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*') AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
, join_data96 as (SELECT t.*,a.priority ,a.shelfLife as shelf_life,a.openQuantity as open_quantity,a.baseUnitCode as base_unit_code FROM  (select *,'1' as tag from split_data9) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
,materialoverdue as (
            select *, ROW_NUMBER() OVER (
              PARTITION BY shop_name, material_code 
              ORDER BY priority DESC
            ) AS rn from (SELECT * FROM join_data91
                            UNION 
                        SELECT * FROM join_data92
                            UNION
                        SELECT  * FROM join_data93
                            UNION 
                        SELECT  * FROM join_data94
                            UNION 
                        SELECT  * FROM join_data95
                            UNION 
                        SELECT  * FROM join_data96))
,inputMaterialOverdue as(
            select 
                store_code as pos_store_id,
                shop_name,
                material_code,
                shelf_life,
                open_quantity,
                base_unit_code
            from materialoverdue where rn=1)
--取出上述模块的所有门店物料作为主表
,main_table AS (
    SELECT pos_store_id, shop_name, material_code FROM inputTarInvThresholdNew
    UNION
    SELECT pos_store_id, shop_name, material_code FROM inputPrimersHoodNew
    UNION
    SELECT pos_store_id, shop_name, material_code FROM inputForzenHoodNew
    UNION
    SELECT pos_store_id, shop_name, material_code FROM specroundNew
    UNION
    SELECT pos_store_id, shop_name, material_code FROM shuiweixianNew
    UNION
    SELECT pos_store_id, shop_name, material_code FROM dbpddclxstzNew
    UNION
    SELECT pos_store_id, shop_name, material_code FROM inputAvailableDays
    UNION
    SELECT pos_store_id, shop_name, material_code FROM inputSpecialMaterialDosage
    UNION
    SELECT pos_store_id, shop_name, material_code FROM inputMaterialOverdue
)

insert overwrite table argo_2.dwd_strategy_inputdata_yy_sealstock_remake_hf PARTITION(ds = ${todayhh})
SELECT 
    mt.pos_store_id,
    mt.shop_name,
    mt.material_code,
    a.max_target_inventory,
    a.min_target_inventory,
    a.a_1,
    a.a_2,
    a.a_3,
    a.a_4,
    a.b_1_1,
    a.b_1_2,
    a.b_2_1,
    a.b_2_2,
    a.c_1_1,
    a.c_1_2,

    b.primers_hood_json,

    c.upper_coefficients,
    c.lower_coefficient_1,
    c.lower_coefficient_2,
    c.lower_coefficient_3,
    c.lower_coefficients,
    c.upper_coefficient_1,
    c.upper_coefficient_2,
    c.upper_coefficient_3,

    d.round_unit_code,
    d.round_safe,
    d.round_threshold,

    e.inventory_level,
    e.inventory_level_unit,
    e.inventory_level_unit_code,
    e.order_num,
    e.order_type,
    e.order_num_unit,
    e.order_num_unit_code,
    e._low_peakordercoefficient,
    e._high_peakordercoefficient,

    f.safe_min_cot,
    f.safe_max_cot,

    g.is_deal_busi_day,
    g.day_nums,

    h.special_material_dosage_json,

    i.shelf_life,
    i.open_quantity,
    i.base_unit_code

FROM main_table mt
LEFT JOIN inputTarInvThresholdNew a  --海豹新 目标库存阈值数据
    ON mt.pos_store_id = a.pos_store_id AND mt.material_code = a.material_code
LEFT JOIN inputPrimersHoodNew b  -- 海豹底料兜底配置数据
    ON mt.pos_store_id = b.pos_store_id AND mt.material_code = b.material_code
LEFT JOIN inputForzenHoodNew c --冻品兜底数据
    ON mt.pos_store_id = c.pos_store_id AND mt.material_code = c.material_code
LEFT JOIN specroundNew d  --海豹 适配整规格配置
    ON mt.pos_store_id = d.pos_store_id AND mt.material_code = d.material_code
LEFT JOIN shuiweixianNew e ---海豹新 库存水位法订货数据
    ON mt.pos_store_id = e.pos_store_id AND mt.material_code = e.material_code
LEFT JOIN dbpddclxstzNew f  --- 海豹新 短保品兜底系数
    ON mt.pos_store_id = f.pos_store_id AND mt.material_code = f.material_code
LEFT JOIN inputAvailableDays g  ---海豹新 可用日配置
    ON mt.pos_store_id = g.pos_store_id AND mt.material_code = g.material_code
LEFT JOIN inputSpecialMaterialDosage h  ---特殊物料需要加量配置
    ON mt.pos_store_id = h.pos_store_id AND mt.material_code = h.material_code
LEFT JOIN inputMaterialOverdue i  --海豹新 物料过保废弃配置
    ON mt.pos_store_id = i.pos_store_id AND mt.material_code = i.material_code


;



-- CREATE TABLE IF NOT EXISTS argo_2.dwd_strategy_inputdata_yy_sealstock_remake_hf(
-- 	pos_store_id STRING COMMENT '门店id ',
--     shop_name STRING COMMENT '店铺名称 ',
-- 	 material_code STRING COMMENT '物料编码 ',
-- 	 max_target_inventory STRING COMMENT '最大目标库存 ',
-- 	 min_target_inventory STRING COMMENT '最小目标库存 ',
-- 	 a_1 STRING COMMENT '系数a1 ',
-- 	 a_2 STRING COMMENT '系数a2 ',
-- 	 a_3 STRING COMMENT '系数a3 ',
-- 	 a_4 STRING COMMENT '系数a4 ',
-- 	 b_1_1 STRING COMMENT '系数b11 ',
-- 	 b_1_2 STRING COMMENT '系数b12 ',
-- 	 b_2_1 STRING COMMENT '2.1 ',
-- 	 b_2_2 STRING COMMENT '2.2 ',
-- 	 c_1_1 STRING COMMENT '1.1 ',
-- 	 c_1_2 STRING COMMENT '1.2 ',
-- 	 primers_hood_json STRING,
-- 	 upper_coefficients STRING COMMENT '上系数 ',
-- 	 lower_coefficient_1 STRING COMMENT '下系数1 ',
-- 	 lower_coefficient_2 STRING COMMENT '下系数2 ',
-- 	 lower_coefficient_3 STRING COMMENT '下系数3 ',
-- 	 lower_coefficients STRING COMMENT '下系数 ',
-- 	 upper_coefficient_1 STRING COMMENT '系数1 ',
-- 	 upper_coefficient_2 STRING COMMENT '系数2 ',
-- 	 upper_coefficient_3 STRING COMMENT '系数3 ',
-- 	 round_unit_code STRING COMMENT '单位代码 ',
-- 	 round_safe STRING COMMENT '安全库存 ',
-- 	 round_threshold STRING COMMENT '阈值 ',
-- 	 inventory_level STRING COMMENT '库存级别 ',
-- 	 inventory_level_unit STRING COMMENT '库存级别单位 ',
-- 	 inventory_level_unit_code STRING COMMENT '库存级别单位代码 ',
-- 	 order_num STRING COMMENT '订单数量 ',
-- 	 order_type STRING COMMENT '订单类型 ',
-- 	 order_num_unit STRING COMMENT '订单数量单位 ',
-- 	 order_num_unit_code STRING COMMENT '订单数量单位代码 ',
-- 	 `_low_peakordercoefficient` STRING COMMENT '低峰系数 ',
-- 	 `_high_peakordercoefficient` STRING COMMENT '高蜂系数 ',
-- 	 safe_min_cot STRING COMMENT '安全最小库存 ',
-- 	 safe_max_cot STRING COMMENT '安全最大库存 ',
-- 	 is_deal_busi_day STRING COMMENT '是否处理业务日 ',
-- 	 day_nums STRING COMMENT '天数 ',
-- 	 special_material_dosage_json STRING COMMENT '特殊物料用量json ',
-- 	 shelf_life STRING COMMENT '保质期 ',
-- 	 open_quantity STRING COMMENT '开箱数量 ',
-- 	 base_unit_code STRING COMMENT '基本单位代码 '
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='海豹回抽优化gensql模块重构') 
-- LIFECYCLE 100;