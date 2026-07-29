SELECT main.shop_id
            ,main.material_code
            ,SUM(CASE
                    WHEN type.take_type_code = 'SCM_COLLECT_TYPE_02' THEN main.collect_number
                    ELSE 0
                 END) AS award_staff -- 员工餐
            ,SUM(CASE
                    WHEN type.take_type_code = 'SCM_COLLECT_TYPE_06' THEN main.collect_number
                    ELSE 0
                 END) AS staff_meal -- 内部领用        
            ,SUM(CASE
                    WHEN type.take_type_code = 'SCM_COLLECT_TYPE_07' THEN main.collect_number
                    ELSE 0
                 END) AS wm_zt_bussincome -- 营收领用
            ,SUM(CASE
                    WHEN main.general_ledger_code IN ('SCM_COLLECT_TYPE_01','SCM_COLLECT_TYPE_02','SCM_COLLECT_TYPE_03','SCM_COLLECT_TYPE_04','SCM_COLLECT_TYPE_05') THEN main.collect_number
                    ELSE 0
                 END) AS store_sale_bussincome -- 其他领用
            ,0 AS customer_safeguard
    FROM(
        SELECT shop_id -- 门店id
                ,material_code -- 物料编码
                ,general_ledger_code -- 领用大类编码
                ,collect_number -- 领用数量
        FROM udi.ods_chain_scm_collect_df 
        WHERE ds = TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd')
                AND collect_time 
                    BETWEEN CONCAT(TO_CHAR(TO_DATE('${bizdate}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
                        AND CONCAT(TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyy-mm-dd'),' ','08:00:00')
    )main 
    LEFT OUTER JOIN(
        SELECT code -- 领用小类编码
                ,name -- 领用小类名称
                ,take_type_code -- 领用大类编码
        FROM udi.ods_chain_scm_bill_project_df 
        WHERE ds = '${bizdate}'
    )type 
    ON main.general_ledger_code = type.code
    GROUP BY  main.shop_id
            ,main.material_code
;

ads_algo_material_claim_di