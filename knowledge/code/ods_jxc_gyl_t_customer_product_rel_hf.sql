--@exclude_input=alg_prd.src_jxc_gyl_t_customer_product_rel_hf
--odps sql 
--********************************************************************--
--创建时间:2024-12-04 18:53:05
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ods_jxc_gyl_t_customer_product_rel_hf PARTITION (ds = '${today}')
SELECT 
    id,
    corp_code,
    customer_code,
    source_code,
    sku_code,
    spu_code,
    storage_type,
    storage_code,
    is_default,
    min_quantity,
    creator,
    create_time,
    last_modifier,
    last_modify_time,
    status,
    category_third_id,
    sku_name,
    sku_type,
    sap_code,
    unit_name,
    unit_code,
    sku_specs,
    sku_name_py_full,
    sku_name_py_short,
    business_type,
    tag,
    tenant_code,
    instance_code,
    supply_tenant_code,
    supply_instance_code,
    etl_time,
        limit_quantity_day,
        limit_quantity_end_date
FROM 
    (
    SELECT 
        id,
        corp_code,
        customer_code,
        source_code,
        sku_code,
        spu_code,
        storage_type,
        storage_code,
        is_default,
        min_quantity,
        creator,
        create_time,
        last_modifier,
        last_modify_time,
        status,
        category_third_id,
        sku_name,
        sku_type,
        sap_code,
        unit_name,
        unit_code,
        sku_specs,
        sku_name_py_full,
        sku_name_py_short,
        business_type,
        tag,
        tenant_code,
        instance_code,
        supply_tenant_code,
        supply_instance_code,
        etl_time,
        limit_quantity_day,
        limit_quantity_end_date,
        ROW_NUMBER() OVER(PARTITION BY id ORDER BY last_modify_time DESC) rn 
    FROM 
        (
        SELECT
            id,
            corp_code,
            customer_code,
            source_code,
            sku_code,
            spu_code,
            storage_type,
            storage_code,
            is_default,
            min_quantity,
            creator,
            create_time,
            last_modifier,
            last_modify_time,
            status,
            category_third_id,
            sku_name,
            sku_type,
            sap_code,
            unit_name,
            unit_code,
            sku_specs,
            sku_name_py_full,
            sku_name_py_short,
            business_type,
            tag,
            tenant_code,
            instance_code,
            supply_tenant_code,
            supply_instance_code,
            etl_time,
            '' AS limit_quantity_day,
            '' AS limit_quantity_end_date
        FROM alg_prd.ods_jxc_gyl_t_customer_product_rel_hf
        WHERE   ds = MAX_PT ('alg_prd.ods_jxc_gyl_t_customer_product_rel_hf')
        UNION ALL 
        SELECT
            id,
            corp_code,
            customer_code,
            source_code,
            sku_code,
            spu_code,
            storage_type,
            storage_code,
            is_default,
            min_quantity,
            creator,
            create_time,
            last_modifier,
            last_modify_time,
            status,
            category_third_id,
            sku_name,
            sku_type,
            sap_code,
            unit_name,
            unit_code,
            sku_specs,
            sku_name_py_full,
            sku_name_py_short,
            business_type,
            tag,
            tenant_code,
            instance_code,
            supply_tenant_code,
            supply_instance_code,
            GETDATE(),
            '' AS limit_quantity_day,
            '' AS limit_quantity_end_date
        FROM alg_prd.src_jxc_gyl_t_customer_product_rel_hf
        WHERE   ds = MAX_PT ('alg_prd.src_jxc_gyl_t_customer_product_rel_hf')
        ) 
    )
WHERE rn = 1
