--@exclude_input=alg_prd.ads_forecast_dish_sale_evaluation_di
--odps sql 
--********************************************************************--
--创建时间:2023-06-30 16:12:59
--创建者:孙文润 
--所属主题：(自动开货)
--功能说明：（锅底口味物料转换）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH 
------门店区域BOM
md AS (SELECT a.store_code,a.pos_store_id,a.store_name,NVL(b.city_id,1) AS city_id,1 AS cou
         FROM cmdm.dim_pub_store_basic_lite a
         LEFT JOIN udi.ods_supply_td_shop_df AS b --门店表 获取城市编码 没有的默认设置为1
            ON a.store_name = b.store_name
           AND b.ds = MAX_PT('udi.ods_supply_td_shop_df')
         WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
           AND a.store_type = '大陆')
,st AS (
    SELECT --门店
        md.store_code,md.store_name,bom_relate_id,dish_code
        ,3 AS rn --将门店级别设置为3
    FROM 
        udi.src_aidish_pro_bom_area_df AS a --bom区域
    JOIN md
    ON a.area_code = md.pos_store_id
    WHERE a.area_type = 3 --在BOM区域表中查找出门店级别
    AND a.ds = '${bizdate}' 
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    AND a.dr ='N')
,ct AS (SELECT --城市
        md.store_code,bom_relate_id,dish_code
        ,2 AS rn --将城市级别设置为2
    FROM 
        udi.src_aidish_pro_bom_area_df AS a --bom区域
    JOIN md
    ON a.area_code = md.city_id
    WHERE a.area_type = 2 --在BOM区域表中查找出城市级别
    AND a.ds = '${bizdate}' 
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    AND a.dr ='N')
,cou AS (SELECT --全国
        md.store_code,bom_relate_id,dish_code
        ,1 AS rn --将全国级别设置为1
    FROM 
        udi.src_aidish_pro_bom_area_df AS a --bom区域
    JOIN md
    ON IF(a.area_code = '',1,1) = md.cou
    WHERE a.area_type = 1 --在BOM区域表中查找出全国级别
    AND a.ds = '${bizdate}' 
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    AND a.dr ='N')
,d_bom AS ( --将城市和全国的区分出来，合并在一起
    SELECT store_code,bom_relate_id,dish_code,rn FROM st --门店
    UNION ALL
    SELECT store_code,bom_relate_id,dish_code,rn FROM ct --城市
    UNION ALL
    SELECT store_code,bom_relate_id,dish_code,rn FROM cou --全国
)
------损耗率
,loss AS (SELECT dish_code,material_code,MAX(loss_rate)
                ,ROUND(1 - MAX(loss_rate)/100,2) AS loss_rate --获取出来物料的损耗率
                FROM udi.ods_chain_pro_dish_loss_record_df  --菜品损耗率维护表
               WHERE ds = '${bizdate}'
                 AND loss_rate > 0 --将损耗率大于0的筛选出来
                 AND dr = 'N'
                GROUP BY dish_code,material_code)
----锅底类
----口味
,tb AS ( --主要作用，取出 门店 菜品(dish_code) 物料编码(material_code) 物料集编码(materia_relate_id) 关联口味id(taste_relate_id)
SELECT store_code,materia_relate_id,taste_relate_id,bom_relate_id,dish_code,material_code,standard_name,stock_usage
    ,stock_unit_code,stock_unit --物料单位
    ,dish_unicode,standard_relate_id,deduct_id
FROM (SELECT a.store_code,a.bom_relate_id,a.dish_code
           ,a.taste_relate_id,a.bom_material_type,a.deduct_id,a.relate_id
           ,a.materia_relate_id,a.material_code,a.standard_name,a.standard_relate_id
            ,a.stock_usage,a.stock_unit,a.stock_unit_code,a.dish_unicode
        --根据库存单位用量取出口味相关信息
        ,ROW_NUMBER() OVER(PARTITION BY a.store_code,dish_unicode,a.material_code,materia_relate_id,taste_relate_id ORDER BY CAST (a.stock_usage AS INT) DESC) rn1 

    FROM(SELECT a.store_code,a.bom_relate_id,a.dish_code
               ,taste_relate_id --关联口味id
               ,bom_material_type,deduct_id,relate_id
               ,materia_relate_id,material_code,standard_name,standard_relate_id
            ,stock_usage,stock_unit,stock_unit_code,dish_unicode
        FROM(SELECT 
                        store_code,bom_relate_id,dish_code
                        ,ROW_NUMBER() OVER(PARTITION BY store_code,dish_code ORDER BY rn DESC) rn --根据区域取数据，先取地区再取全国
                    FROM 
                        d_bom --将全国、区域的菜和bom关系列出来
            ) a --取出店、菜品、bom关系
        JOIN (SELECT bom_relate_id,taste_relate_id,bom_material_type,deduct_id
                    ,relate_id ---用于和库存消耗表关联
                    ,materia_relate_id,material_code,standard_name,standard_relate_id
            ,stock_usage,stock_unit,stock_unit_code,dish_unicode
             FROM udi.src_pos_pro_bom_material_pro_bom_stock_consume_df --BOM物料集表
             WHERE ds = MAX_PT('udi.src_pos_pro_bom_material_pro_bom_stock_consume_df')
               AND bom_material_type = '2' --只看有口味BOM的
             ) wl 
          ON a.bom_relate_id = wl.bom_relate_id
        WHERE a.rn = 1
        ) AS a
    --AND b.rn1 = 1
    --ON a.bom_relate_id = b.bom_relate_id
    --WHERE dish_unicode = '13105'
    )
    WHERE rn1 = 1)
, priority AS (
    SELECT store_code,material_code,dish_unicode,materia_relate_id 
        FROM alg_prd.dwd_material_relate_priority_df
    WHERE ds = MAX_PT ("alg_prd.dwd_material_relate_priority_df")
    AND rn = 1
)
,gd_kw AS (
    SELECT store_code         --门店编码
        --,a.dish_unicode
        ,material_code     --物料编码
        ,material_base_unit_code        --库存名称
        ,adb_time AS biz_date        --销售日
        --,forecast_qty
        --,tb.stock_usage
        ,CAST (SUM(IF(NVL(forecast_qty,0.01)>=0,NVL(forecast_qty,0.01),0.01) * NVL(stock_usage,0)) * IF(NVL(MAX(unit_denominator),0)=0,0,NVL(MAX(unit_molecule),0)/MAX(unit_denominator)) AS FLOAT) AS forecast_qty --预测量
        ,version AS forecast_version --版本
        --,MAX(a.practice_all) AS practice_all
        ,'final'  AS source           --来源
        ,ds      AS calc_date        --计算日
        ,GETDATE() AS etl_time         --数据时间
    FROM 
        (
    SELECT --主要作用是 取出 店 物料 预测日期 预测销量
        a.store_code,tb.material_code,c.material_base_unit_code,a.adb_time
        ,ROUND(forecast_qty / NVL(loss.loss_rate,1),2) AS forecast_qty --加上损耗率之后的销量
        ,tb.stock_usage --库存单位用量
        ,c.unit_denominator --基本单位分母
        ,c.unit_molecule    --分子
        ,a.version
        ,j.ds
        --根据店 菜 日期 物料集关系id 取出优先级数据 逻辑是  上架时间 降序 剩余库存 降序
        --,ROW_NUMBER() OVER (PARTITION BY a.store_code,a.dish_unicode,tb.materia_relate_id,a.adb_time ORDER BY IF(e.grounding_time IS NULL,0,1) DESC ,NVL(e.surplus_available_stock,0) DESC) rn 
    FROM ( SELECT a.store_code
            ,a.dish_unicode
            ,a.dish_code
            ,a.adb_time
            ,a.forecast_qty*gd.dl_ro AS forecast_qty --将锅底的销量 * 单独口味的比例
            ,gd.id --口味关联id
            --,gd.practice_all
            ,a.version
            ,a.ds        
        FROM (SELECT a.store_code         --门店编码
                    ,REPLACE(a.dish_unicode,'pg_','') AS dish_unicode
                    ,a.adb_time
                    ,SUM(a.forecast_qty) AS forecast_qty --菜品预测销量
                    ,a.dish_code
                    ,a.version
                    ,a.ds
                FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a --取出销量预测表
                WHERE a.ds > '${bizdate}'
                AND a.ds <= '${bizdate_8}'
                AND a.model = 'final'
                --AND a.dish_unicode = '13105'
                --AND a.store_code = '100644'
                AND (a.dish_type_children_code = '19999' --限制锅底类
                    OR
                     replace(dish_unicode,'pg_','') in (select dish_unicode from alg_prd.ads_forecast_dish_sale_evaluation_di 
                                                              WHERE ds > '${bizdate}'
                                                                AND ds <= '${bizdate_8}'
                                                                AND model = 'final'
                                                                AND dish_type_children_code = '19999'
                                                                GROUP BY 
                                                                dish_unicode
                                                            )
                    OR replace(dish_unicode,'pg_','') = '1002416' --临时策略 添加虎皮凤爪口味BOM                     
                                                            )
                GROUP BY a.store_code,REPLACE(a.dish_unicode,'pg_',''),a.dish_code,a.adb_time,a.version,a.ds
                ) AS a   
            LEFT JOIN alg_prd.ads_pot_dish_month_ratio_di AS gd --锅底口味销量表
                ON a.store_code = gd.store_code
                AND a.dish_unicode = gd.dish_unicode
                AND gd.practice_all <> '00' --口味锅底 只把有口味配置的取出
                AND gd.ds = MAX_PT('alg_prd.ads_pot_dish_month_ratio_di')        
            ) AS a --主要作用是 取出口味预测销量 和 口味关联id
    LEFT JOIN tb --拿到之前的 门店 菜品(dish_code) 物料编码(material_code) 物料集编码(materia_relate_id) 关联口味id(taste_relate_id) 关联信息
    ON a.dish_unicode = tb.dish_unicode
        AND a.id = tb.taste_relate_id
        AND a.store_code = tb.store_code
    LEFT JOIN loss --拿到损耗率
        ON loss.dish_code = a.dish_code
        AND loss.material_code = tb.material_code
    JOIN (SELECT forecast_date,ds
                FROM (SELECT forecast_date,ds,ROW_NUMBER() OVER(PARTITION BY forecast_date ORDER BY ds DESC) rn1
                    FROM alg_prd.dws_forecast_dish_sale_result_di
                    WHERE ds = MAX_PT('alg_prd.dws_forecast_dish_sale_result_di')
                    AND forecast_date > '${bizdate}'
                    AND forecast_date <= '${bizdate_8}'
                    group by forecast_date,ds)
                WHERE rn1 = 1) AS j --主要为取出最新版的预测数据 没有其他功能
        ON j.forecast_date = a.ds
    JOIN alg_prd.dwd_jxc_scm_stock_material_unit_df AS c --基本单位 功能为用于基本单位转换
        ON tb.material_code = c.material_code
        AND tb.stock_unit_code = c.material_unit_code --物料单位code关联
        AND c.ds = max_pt('alg_prd.dwd_jxc_scm_stock_material_unit_df') 
    --WHERE a.store_code in ('101299','109581','101275','108350')
    --AND tb.stock_unit is null
    --AND a.dish_type_children_code IN ('4567','19999') --目前只看酒水和锅底
    --AND a.dish_type_children_code IN ('4567','1301') --目前只看酒水和饮料
    --WHERE a.store_code = '120441'
    AND CAST (IF(NVL(forecast_qty,0)>=0,NVL(forecast_qty,0),0) * NVL(tb.stock_usage,0) AS FLOAT) >= 0
    JOIN 
        priority e --优先级表
    ON  tb.material_code = e.material_code AND a.store_code = e.store_code
    AND REPLACE(a.dish_unicode,'pg_','') = e.dish_unicode AND tb.materia_relate_id = e.materia_relate_id
        )
    GROUP BY store_code,material_code,material_base_unit_code,adb_time,version,ds
)
,mat_n AS (
SELECT material_code,MAX(material_name) AS material_name
FROM uds.ads_supply_scm_material_unit_conversion_view_df
WHERE ds = MAX_PT('uds.ads_supply_scm_material_unit_conversion_view_df')
GROUP BY material_code
)
INSERT OVERWRITE TABLE alg_prd.dwd_forecast_dish_sale_data_di PARTITION (ds = '${bizdate}',type = 'pot_taste')
SELECT store_code         
      ,gd_kw.material_code
      ,material_name     
      ,material_base_unit_code        
      ,biz_date            
      --,CAST(NVL(forecast_qty,0) AS FLOAT) AS forecast_qty
      ,CAST(CASE 
            WHEN gd_kw.material_code = '4040006' THEN NVL(forecast_qty*0.9,0)
          ELSE NVL(forecast_qty,0) END
          AS FLOAT)  AS forecast_qty
      ,forecast_version 
      --,practice_all
      ,source           
      ,calc_date
      ,GETDATE() AS etl_time
      ,1 AS flag       
  FROM gd_kw --锅底 口味
  LEFT JOIN mat_n ON gd_kw.material_code = mat_n.material_code
--WHERE store_code = '100644' 
;
