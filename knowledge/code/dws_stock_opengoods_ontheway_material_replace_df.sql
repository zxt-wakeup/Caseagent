--odps sql 
--********************************************************************--
--创建时间:2024-06-18 17:26:23
--创建者:刘杰 
--所属主题：进销存
--功能说明：订货使用
--          1.包含当前实时库存和与库存快照配套的签收库存（库存快照之后签收的计为签收库存，属于在途的一部分）
--          2.针对替换物料做处理，将替换物料集下的所有物料在途加和做展示
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH trans_inventory_material AS 
    (SELECT 
        store_code,shopid,material_code,onthewaydate
    FROM 
        alg_prd.dws_stock_goods_ontheway_snapshot_hh_df
    WHERE 
        ds = '${today}'
    AND hh = (SELECT MAX(CAST(hh AS INT)) FROM alg_prd.dws_stock_goods_ontheway_snapshot_hh_df WHERE ds = '${today}')
    GROUP BY 
        store_code,shopid,material_code,onthewaydate
    UNION ALL 
    SELECT 
        store_code,shopid,material_code,onthewaydate
    FROM 
        alg_prd.dws_stock_opengoods_signfor_hh_df
    WHERE 
        ds = '${today}'
    AND CAST(hh AS int) >= 8
    GROUP BY 
        store_code,shopid,material_code,onthewaydate
    )
,data_base AS 
    (SELECT 
        a.store_code
        ,a.shopid
        ,NVL(b.shopname,c.shopname) AS shopname
        ,a.material_code
        ,NVL(b.material_name,c.material_name) AS material_name
        ,a.onthewaydate
        ,NVL(b.onthewaynum,0) AS onthewaynum
        ,NVL(c.onthewaynum,0) AS onthewaynum_signfor
        ,NVL(b.onthewayunit,c.onthewayunit) AS onthewayunit
        ,NVL(b.onthewayunitcode,c.onthewayunitcode) AS onthewayunitcode
        ,NVL(d.material_group_id,'X') AS material_group_id
        ,d.conversion_scale
    FROM 
        trans_inventory_material a 
    LEFT JOIN 
        (SELECT 
            store_code,shopname,shopid,material_code,material_name,onthewaydate,onthewaynum,onthewayunitcode,onthewayunit
        FROM 
            alg_prd.dws_stock_goods_ontheway_snapshot_hh_df
        WHERE 
            ds = '${today}'
        AND hh = (SELECT MAX(CAST(hh AS INT)) FROM alg_prd.dws_stock_goods_ontheway_snapshot_hh_df WHERE ds = '${today}')
        ) b  
    ON  a.store_code = b.store_code AND a.material_code = b.material_code AND a.onthewaydate = b.onthewaydate
    LEFT JOIN 
        (SELECT 
            store_code,material_code,onthewaydate
            ,MAX(shopname) AS shopname,MAX(material_name) AS material_name
            ,SUM(onthewaynum) AS onthewaynum,MAX(onthewayunitcode) AS onthewayunitcode,MAX(onthewayunit) AS onthewayunit
        FROM 
            alg_prd.dws_stock_opengoods_signfor_hh_df
        WHERE 
            ds = '${today}'
        AND CAST(hh AS int) >= 8
        GROUP BY 
            store_code,material_code,onthewaydate
        ) c
    ON  a.store_code = c.store_code AND a.material_code = c.material_code AND a.onthewaydate = c.onthewaydate
    LEFT JOIN 
        (SELECT  material_group_id,material_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
        FROM    alg_prd.src_jxc_scm_material_group_relation_df
        WHERE   ds = MAX_PT('alg_prd.src_jxc_scm_material_group_relation_df')
        AND     dr = 'N'
        ) d 
    ON  a.material_code = d.material_code
    )
,data_base_replace AS 
    (SELECT 
        store_code,shopid,material_group_id,onthewaydate
        ,MAX(shopname) AS shopname
        ,SUM(onthewaynum * conversion_scale) AS onthewaynum
        ,SUM(onthewaynum_signfor * conversion_scale) AS onthewaynum_signfor
    FROM 
        data_base
    WHERE material_group_id <> 'X'
    GROUP BY 
        store_code,shopid,material_group_id,onthewaydate
    )

INSERT OVERWRITE TABLE alg_prd.dws_stock_opengoods_ontheway_material_replace_df PARTITION (ds = '${todayhh}')
SELECT 
    a.store_code,a.shopid,a.shopname,b.material_code,b.material_name,a.onthewaydate
    ,a.onthewaynum / b.conversion_scale AS onthewaynum
    ,a.onthewaynum_signfor / b.conversion_scale AS onthewaynum_signfor
    ,b.sap_unit_name,b.sap_unit_code,a.material_group_id
FROM 
    data_base_replace a 
INNER JOIN
    (SELECT  material_group_id,material_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
    FROM    alg_prd.src_jxc_scm_material_group_relation_df
    WHERE   ds = MAX_PT('alg_prd.src_jxc_scm_material_group_relation_df')
    AND     dr = 'N'
    ) b  
ON  a.material_group_id = b.material_group_id
UNION 
SELECT 
    store_code
    ,shopid
    ,shopname
    ,material_code
    ,material_name
    ,onthewaydate
    ,onthewaynum
    ,onthewaynum_signfor
    ,onthewayunit
    ,onthewayunitcode
    ,material_group_id

FROM 
    data_base
WHERE material_group_id = 'X'
;