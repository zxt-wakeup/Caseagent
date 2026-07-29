--@exclude_input=udi.src_chain_scm_wf_dish_shelf_shop_df_reminder
--@exclude_input=udi.src_chain_scm_wf_price_shelf_shop_df_reminder
--@exclude_input=udi.src_chain_scm_wf_largess_df
--@exclude_input=udi.src_chain_scm_wf_shelve_shop_common_df
--@exclude_input=udi.src_chain_scm_wf_dish_report_df_remainder
--@exclude_input=udi.src_chain_scm_wf_dish_extension_df
--@exclude_input=argo_2.src_yc_shop_hf
--odps sql 
--********************************************************************--
--创建时间:2026-01-13 19:20:44
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

---------------------------- 主品牌 菜品上架
WITH base_1 as (
    select
        '门店上架' dish_on_type, 
        a.id,
        case  approval_status  
            when  0 then '未提交'
            when 1 then '待审核'
            when  2 then '审核中'  
            when 6 then '审核通过'
            when 3 then '审核不通过'
            end process_status,
        stand_store_id shop_id, --门店编码
        store_name,class1_name,class2_name,class3_name,dish_name,dish_code
        ,a.submit_name, a.submit_position, submit_dept,cast(a.reporting_time as string)  as submit_date,
        cast(a.shelf_time as string) off_shelf_date
    from udi.src_chain_scm_wf_dish_shelf_shop_df_reminder  a 
    left join (
        select distinct foreign_key,stand_store_id,store_name  
        from  udi.src_chain_scm_wf_price_shelf_shop_df_reminder
        where dr='0' and ds='${today}' || '08'
    ) b on a.id=b.foreign_key
    where
        a.dr='0' and a.ds='${today}' || '08'
        and approval_status<>3

    UNION 

    select 
        '赠品上架' dish_on_type, 
        a.id,
        case status
            when  0 then '未提交'
            when 1 then '待审核'
            when  2 then '审核中'  
            when 4 then '审核通过'
            when 3 then '审核不通过'
            end    process_status,
        shop_id, --门店编码
        shop_name store_name,level_one_name,level_two_name,level_three_name,dish_name,dish_code 
        ,a.create_user_name, a.job_name ,depart_name
        ,cast(a.submit_time as string) submit_date,NULL off_shelf_date
    from udi.src_chain_scm_wf_largess_df  a 
    left join (select distinct shelve_id, shop_name,shop_id 
    from  udi.src_chain_scm_wf_shelve_shop_common_df where dr='0' and ds='${today}' || '08') b 
    on a.shelve_key=b.shelve_id
    where 
     a.dr='0' and ds='${today}' || '08'
    and  a.status <>3
    
    UNION

    select 
        '新品上架' dish_on_type, 
        a.id,
        case status
            when  0 then '未提交'
            when 1 then '待审核'
            when  2 then '审核中'  
            when 6 then '审核通过'
            when 3 then '审核不通过'
            when 7 then '归档'
            end process_status,
        shop_id,shop_name store_name,'-' class1_name,'-' class2_name,'-' class3_name,
        dish_name,dish_code,a.create_user_name, a.job_name ,depart_name
        ,cast(a.submit_time as string) submit_date ,NULL  off_shelf_date
    from udi.src_chain_scm_wf_dish_report_df_remainder  a 
    left join (select distinct shelve_id, shop_name,shop_id 
    from  udi.src_chain_scm_wf_shelve_shop_common_df where dr='0' and ds='${today}' || '08') b 
    on a.shelve_id=b.shelve_id
    where 
     a.dr='0' and ds='${today}' || '08'
    and a.status <>3

    UNION 

    select 
        '新品推广' dish_on_type, 
        a.id,
        case approval_status
            when  0 then '未发起'
            when 1 then '未提交'
            when  2 then '待审核'  
            when 4 then '审核通过'
            when 3 then '审核中'
            when 5 then '审核不通过'
            end    审核状态,
        shop_id,shop_name store_name,class1_name,class2_name,class3_name,dish_name,dish_code 
        ,a.submit_name, a.submit_position  ,submit_dept
        ,cast(a.reporting_time as string) submit_date,NULL off_shelf_date
    from udi.src_chain_scm_wf_dish_extension_df  a 
    left join (select distinct shelve_id, shop_name,shop_id  
    from  udi.src_chain_scm_wf_shelve_shop_common_df where dr='0' and ds='${today}' || '08') b 
    on a.shelve_id=b.shelve_id
    where 
     a.is_delete='0' and ds='${today}' || '08'
    and a.approval_status <>5
)
---------------------------- 焰请 菜品上架
, base_2 as (
    SELECT *
    FROM (
        SELECT id,
            '门店上架' dish_on_type, 
            case status
                when  0 then '草稿'
                when 1 then '待审核'
                when  2 then '审核中'  
                when 3 then '审核通过'
                when 4 then '审核不通过'
                end process_status,
            pos_id AS shop_id,shop_name as store_name,dish_name,dish_code,
            REPLACE(SUBSTR(eff_time,1,10),'-','') as on_shelf_date,
            eff_time as off_shelf_date,
            create_time as submit_date,
            ROW_NUMBER() OVER (PARTITION BY pos_id,dish_code,REPLACE(SUBSTR(eff_time,1,10),'-','')
                ORDER BY eff_time DESC) AS rn
        FROM argo_2.dwd_staging_jxc_yq_dish_on_df a 
        LEFT join (SELECT a.shop_code,a.pos_id,a.shop_name
                FROM argo_2.src_yc_shop_hf AS a
                WHERE ds = MAX_PT('argo_2.src_yc_shop_hf')
            ) AS st on a.store_code=st.shop_code 
        WHERE ds = '${bizdate}' and status<>4 -- and shop_name='焰请杭州七店'
    )t WHERE rn=1
)

INSERT OVERWRITE TABLE argo_2.dwd_jxc_dish_on_df PARTITION (ds='${bizdate}')
SELECT 
    cast(id AS STRING ),process_status,
    shop_id,store_name,dish_code,dish_name,
    unix_timestamp(cast(off_shelf_date as datetime)) * 1000 off_shelf_time,off_shelf_date,
    unix_timestamp(cast(submit_date as datetime)) * 1000 submit_time,submit_date,
    '主品牌' as brand_name,dish_on_type
FROM base_1 
UNION  
SELECT 
    cast(id AS STRING ),process_status,
    shop_id,store_name,dish_code,dish_name,
    unix_timestamp(cast(off_shelf_date as datetime)) * 1000 off_shelf_time,off_shelf_date,
    unix_timestamp(cast(submit_date as datetime)) * 1000 submit_time,submit_date,
    '焰请' as brand_name,dish_on_type
FROM base_2;


-- DROP TABLE dwd_jxc_dish_on_df;
-- CREATE TABLE IF NOT EXISTS dwd_jxc_dish_on_df (
--     id                       STRING COMMENT '主键',
--     process_status_name           STRING COMMENT '流程状态',
--     pos_store_id             STRING COMMENT '门店pos id',
--     store_name               STRING COMMENT '门店名称',
--     dish_code                STRING COMMENT '菜品编码',
--     dish_name                STRING COMMENT '菜品名称',
--     off_shelf_time           STRING COMMENT '生效时间',
--     off_shelf_date           STRING  COMMENT '生效时间',
--     submit_time              STRING COMMENT '提交时间',
--     submit_date              STRING  COMMENT '提交时间',
--     brand_name               STRING COMMENT '品牌名称',
--     dish_on_type             STRING COMMENT '上架类型'
-- )
-- COMMENT '菜品上架表'
-- PARTITIONED BY (ds STRING COMMENT '日期分区');



