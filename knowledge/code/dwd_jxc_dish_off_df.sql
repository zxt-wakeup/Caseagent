--@exclude_input=udi.src_chain_scm_wf_off_shelf_df
--@exclude_input=udi.src_chain_scm_wf_off_shelf_shop_df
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

---------------------------- 主品牌 菜品下架
WITH base_1 as (
    select 
        a.id,case process_status
            WHEN 1 then '未提交'
            WHEN 2 then '待审核'
            WHEN 3 then '审核中'
            WHEN 4 then '审核通过'
            WHEN -1 then '审核不通过'
        end process_status_name
        ,b.store_code AS shop_id,b.store_name,
        a.dish_code,a.dish_name,a.off_shelf_time,a.submit_time,
        applicant_name,
        applicant_job_name,
        applicant_dept_name,
        off_shelf_reason as off_reason,
        FROM_UNIXTIME(cast(off_shelf_time/1000 as BIGINT )) off_shelf_date,
        FROM_UNIXTIME(cast(submit_time/1000 as bigint)) submit_date 
    from
    udi.src_chain_scm_wf_off_shelf_df a 
    left join (select distinct off_shelf_id,store_name,store_code
    from  udi.src_chain_scm_wf_off_shelf_shop_df where dr='N'
    and ds= '${today}' || '08') b on a.id=b.off_shelf_id
    WHERE ds= '${today}' || '08' and a.dr='N' and off_shelf_reason not like '%测试%'
    and process_status<>-1
)
---------------------------- 焰请 菜品下架
, base_2 as (
    SELECT 
        a.id,
        case status
            WHEN 0 then '未提交'
            WHEN 1 then '待审核'
            WHEN 2 then '审核中'
            WHEN 3 then '审核通过'
            WHEN 4 then '审核不通过'
            end process_status_name 
        ,pos_id AS shop_id,store_name,
        a.dish_code,a.dish_name,
        cast(GET_JSON_OBJECT(section_value,'$.effTimeTimeStamp') as BIGINT) off_shelf_time,
        cast(GET_JSON_OBJECT(section_value,'$.createTimeTimeStamp') as BIGINT) submit_time,
        create_name applicant_name,
        job_name as applicant_job_name,
        department_name as applicant_dept_name,
        off_reason 
    FROM argo_2.dwd_staging_jxc_yq_dish_off_df a 
    LEFT join (SELECT a.shop_code,a.pos_id 
            FROM argo_2.src_yc_shop_hf AS a
            WHERE ds = MAX_PT('argo_2.src_yc_shop_hf')
        ) AS st on a.store_code=st.shop_code
    WHERE ds = '${bizdate}' and status<>4 and off_reason not like '%测试%'
)

INSERT OVERWRITE TABLE argo_2.dwd_jxc_dish_off_df PARTITION (ds='${bizdate}')
SELECT id,process_status_name,shop_id,store_name,dish_code,dish_name,
    off_shelf_time,
    FROM_UNIXTIME(cast(off_shelf_time/1000 as BIGINT )) off_shelf_date,
    submit_time,
    FROM_UNIXTIME(cast(submit_time/1000 as BIGINT )) submit_date,
    applicant_name,applicant_job_name,applicant_dept_name
    ,'主品牌' as brand_name,off_reason
FROM base_1 
UNION  
SELECT id,process_status_name,shop_id,store_name,dish_code,dish_name,
    off_shelf_time,
    FROM_UNIXTIME(cast(off_shelf_time/1000 as BIGINT )) off_shelf_date,
    submit_time,
    FROM_UNIXTIME(cast(submit_time/1000 as BIGINT )) submit_date,
    applicant_name,applicant_job_name,applicant_dept_name,
    '焰请' as brand_name,off_reason
FROM base_2
;


-- DROP TABLE dwd_jxc_dish_off_df;
-- CREATE TABLE IF NOT EXISTS dwd_jxc_dish_off_df (
--     id                       STRING COMMENT '主键',
--     process_status_name           STRING COMMENT '流程状态：1未提交，2待审核，3审核中，4审核通过，-1审核不通过',
--     pos_store_id             STRING COMMENT '门店pos id',
--     store_name               STRING COMMENT '门店名称',
--     dish_code                STRING COMMENT '菜品编码',
--     dish_name                STRING COMMENT '菜品名称',
--     off_shelf_time           STRING COMMENT '生效时间',
--     off_shelf_date           DATETIME  COMMENT '生效时间',
--     submit_time              STRING COMMENT '提交时间',
--     submit_date              DATETIME  COMMENT '提交时间',
--     applicant_name           STRING COMMENT '申请人',
--     applicant_job_name       STRING COMMENT '申请人职位',
--     applicant_dept_name      STRING COMMENT '申请人部门',
--     brand_name               STRING COMMENT '品牌名称',
--     off_reason               STRING COMMENT '下架原因'
-- )
-- COMMENT '菜品下架表'
-- PARTITIONED BY (ds STRING COMMENT '日期分区');






-- DROP TABLE dwd_staging_jxc_yq_dish_off_df;
-- CREATE TABLE IF NOT EXISTS dwd_staging_jxc_yq_dish_off_df (
--     id                      STRING COMMENT 'ID',
--     eff_time                STRING COMMENT '生效时间',
--     create_time             STRING COMMENT '创建时间',
--     create_by               STRING COMMENT '创建人ID',
--     create_name             STRING COMMENT '创建人姓名',
--     update_time             STRING COMMENT '更新时间',
--     update_by               STRING COMMENT '更新人ID',
--     update_name             STRING COMMENT '更新人姓名',
--     job_code                STRING COMMENT '岗位编码',
--     job_name                STRING COMMENT '岗位名称',
--     department_code         STRING COMMENT '部门编码',
--     department_name         STRING COMMENT '部门名称',
--     group_code              STRING COMMENT '集团编码',
--     brand_code              STRING COMMENT '品牌编码',
--     dish_code               STRING COMMENT '菜品编码',
--     dish_name               STRING COMMENT '菜品名称',
--     status                  STRING COMMENT '0: 草稿 | 1: 待审核 | 2: 审核中 | 3: 审核通过 | 4: 审核不通过',
--     process_type            STRING COMMENT '数据类型 2为产品上架',
--     off_reason              STRING COMMENT '下架原因',
--     store_code              STRING COMMENT '门店编码',
--     store_name              STRING COMMENT '门店名称',
--     section_value           STRING COMMENT '原始数据'
-- )
-- COMMENT '焰请菜品下架表'
-- PARTITIONED BY (ds STRING COMMENT '日期分区');



-- DROP TABLE dwd_staging_jxc_yq_dish_on_df;
-- CREATE TABLE IF NOT EXISTS dwd_staging_jxc_yq_dish_on_df (
--     id                      STRING COMMENT 'ID',
--     eff_time                STRING COMMENT '生效时间',
--     create_time             STRING COMMENT '创建时间',
--     create_by               STRING COMMENT '创建人ID',
--     create_name             STRING COMMENT '创建人姓名',
--     update_time             STRING COMMENT '更新时间',
--     update_by               STRING COMMENT '更新人ID',
--     update_name             STRING COMMENT '更新人姓名',
--     group_code              STRING COMMENT '集团编码',
--     brand_code              STRING COMMENT '品牌编码',
--     dish_code               STRING COMMENT '菜品编码',
--     dish_name               STRING COMMENT '菜品名称',
--     status                  STRING COMMENT '0: 草稿 | 1: 待审核 | 2: 审核中 | 3: 审核通过 | 4: 审核不通过',
--     process_type            STRING COMMENT '数据类型 2为产品上架',
--     store_code              STRING COMMENT '门店编码',
--     store_name              STRING COMMENT '门店名称',
--     section_value           STRING COMMENT '原始数据'
-- )
-- COMMENT '焰请菜品上架表'
-- PARTITIONED BY (ds STRING COMMENT '日期分区'); 
