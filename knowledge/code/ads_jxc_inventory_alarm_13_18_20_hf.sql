--@exclude_input=udi.src_chain_scm_inventory_count_details_time11_df
--@exclude_input=alg_prd.ods_jxc_inventory_whitelist_df
--@exclude_input=cmdm.dim_pub_store_basic
--odps sql 
--********************************************************************--
--创建时间:2023-10-08 15:03:12
--创建者:孙文润 
--所属主题：(进销存)
--功能说明：（盘点报警提醒）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH st AS (   
    SELECT store_code
        ,store_name
        ,material_name
        ,yy
        ,city_name
        ,'1' AS is_type
    FROM (SELECT store_code
                ,store_name
                ,concat_ws(',', collect_list(material_name)) AS material_name
                ,yy
                ,city_name
            FROM (SELECT store_code,store_name
                            ,material_type AS material_name
                            ,'未盘点' AS yy
                            ,city_name
                        FROM alg_prd.ads_jxc_inventory_alarm_df_v2 AS a
                        WHERE ds = '${bizdate}'
                        AND material_type IN ('保鲜','常温','冷冻','果蔬')
                        AND NOT EXISTS(SELECT 1
                                        FROM alg_prd.ads_jxc_inventory_alarm_df_v2 AS b
                                        WHERE b.inventory_date_last IS NOT NULL
                                          AND b.ds = '${bizdate}'
                                          AND b.material_type IN ('保鲜','常温','冷冻','果蔬')
                                          AND a.store_code = b.store_code
                                          AND a.material_type = b.material_type                        
                        )
                        GROUP BY store_code,store_name
                                ,material_type
                                ,city_name)
            GROUP BY store_code,store_name
                ,yy
                ,city_name
            UNION ALL
            SELECT store_code,store_name
                ,material_name
                ,'盘点早于收货' AS yy
                ,city_name
            FROM alg_prd.ads_jxc_inventory_alarm_df_v2
            WHERE ds = '${bizdate}'
            AND if_case = 1
            AND material_type IN ('保鲜','常温','冷冻','果蔬')
        )
    UNION ALL 
    SELECT store_code
        ,store_name
        ,material_name
        ,yy
        ,city_name
        ,'2' AS is_type
    FROM (SELECT store_code
                ,store_name
                ,concat_ws(',', collect_list(material_name)) AS material_name
                ,yy
                ,city_name
            FROM (SELECT store_code,store_name
                            ,material_type AS material_name
                            ,'未盘点' AS yy
                            ,city_name
                        FROM alg_prd.ads_jxc_inventory_alarm_df_v2 AS a
                        WHERE ds = '${bizdate}'
                        AND material_type = '酒水'
                        AND NOT EXISTS(SELECT 1
                                        FROM alg_prd.ads_jxc_inventory_alarm_df_v2 AS b
                                        WHERE b.inventory_date_last IS NOT NULL
                                          AND b.ds = '${bizdate}'
                                          AND b.material_type = '酒水'
                                          AND a.store_code = b.store_code
                                          AND a.material_type = b.material_type
                        )
                        GROUP BY store_code,store_name
                                ,material_type
                                ,city_name)
            GROUP BY store_code,store_name
                ,yy
                ,city_name
            UNION ALL
            SELECT store_code,store_name
                ,material_name
                ,'盘点早于收货' AS yy
                ,city_name
            FROM alg_prd.ads_jxc_inventory_alarm_df_v2
            WHERE ds = '${bizdate}'
            AND if_case = 1
            AND material_type = '酒水'
        )
    UNION ALL 
    SELECT store_code
        ,store_name
        ,material_name
        ,yy
        ,city_name
        ,'3' AS is_type --火锅底料
    FROM (SELECT store_code
                ,store_name
                ,concat_ws(',', collect_list(material_name)) AS material_name
                ,yy
                ,city_name
            FROM (SELECT store_code,store_name
                            ,material_type AS material_name
                            ,'未盘点' AS yy
                            ,city_name
                        FROM alg_prd.ads_jxc_inventory_alarm_df_v2 AS a
                        WHERE ds = '${bizdate}'
                        AND material_type = '火锅底料'
                        AND NOT EXISTS(SELECT 1
                                        FROM alg_prd.ads_jxc_inventory_alarm_df_v2 AS b
                                        WHERE b.inventory_date_last IS NOT NULL
                                          AND b.ds = '${bizdate}'
                                          AND b.material_type = '火锅底料'
                                          AND a.store_code = b.store_code
                                          AND a.material_type = b.material_type
                        )
                        GROUP BY store_code,store_name
                                ,material_type
                                ,city_name)
            GROUP BY store_code,store_name
                ,yy
                ,city_name
            UNION ALL
            SELECT store_code,store_name
                ,material_name
                ,'盘点早于收货' AS yy
                ,city_name
            FROM alg_prd.ads_jxc_inventory_alarm_df_v2
            WHERE ds = '${bizdate}'
            AND if_case = 1
            AND material_type = '火锅底料'
        )
)
,emp AS (
    SELECT store_code
      ,store_name
      ,employ_name
      ,employ_phone
      ,job_name
    FROM edw_prd.dwd_per_emp_staff_df
    WHERE ds = MAX_PT('edw_prd.dwd_per_emp_staff_df')
    AND job_name = '库管'
    AND empl_status = '在职'
    AND store_code IN (SELECT store_code
                    FROM cmdm.dim_pub_store_basic
                    WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
                    AND store_type = '大陆'
                    AND store_status_name = '营业')
)
INSERT OVERWRITE TABLE alg_prd.ads_jxc_inventory_alarm_13_18_20_hf PARTITION (hs = '${hs}')
SELECT st.store_code    
      ,st.store_name
      ,st.material_name --类别
      ,st.yy            --报警类型
      ,st.is_type       --类别
      ,emp.employ_name  --人员名称
      ,emp.employ_phone --联系方式
      ,emp.job_name     --职位名称
      ,st.city_name     --城市
FROM st
JOIN emp
  ON st.store_code = emp.store_code
;
