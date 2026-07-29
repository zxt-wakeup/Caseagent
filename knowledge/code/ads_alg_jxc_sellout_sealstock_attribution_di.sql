--@exclude_input=alg_prd_dev.dws_alg_jxc_sellout_sealstock_attribution_di
--@exclude_input=udi.src_chain_scm_material_change_record_hi
--@exclude_input=alg_prd.dwd_jxc_scm_stock_material_unit_df
--@exclude_input=edw_prd.dwd_trd_order_task_di
--@exclude_input=alg_prd.dwd_algo_material_grading_wi
--@exclude_input=alg_prd.dws_stock_goods_ontheway_snapshot_hh_df
--@exclude_input=udi.src_chain_mara_df
--@exclude_input=alg_prd.ads_alg_dish_bom
--@exclude_input=alg_prd.ads_scm_order_freq_conf_df
--@exclude_input=udi.src_ipms_wf_task_record_detail_di
--@exclude_input=edw_prd.dws_itm_scm_material_unit_conversion_df
--@exclude_input=udi.ods_supc_gyl_t_hi_order_item_hh_df
--@exclude_input=udi.ods_supc_gyl_t_hi_order_hh_df
--@exclude_input=udi.ods_supc_gyl_t_base_organization_hh_df
--@exclude_input=alg_prd.dws_chain_scm_material_change_record_df
--@exclude_input=alg_prd.ads_algo_material_recommend_check_df
--@exclude_input=uds.ads_itm_sell_out_increase_di
--@exclude_input=alg_prd.src_scm_white_list_common_configuration_shop_df
--@exclude_input=cmdm.dim_pub_store_basic
--@exclude_input=alg_prd.ads_seal_stock_all_index_di
--@exclude_input=cmdm.dim_itm_dish
--@exclude_input=alg_prd.dwd_dish_status_df
--********************************************************************--
--创建时间:2025-06-05 15:32:48
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with base as (
    SELECT * 
    FROM alg_prd.dws_alg_jxc_sellout_sealstock_attribution_di
    WHERE ds='${bizdate}'
)
,today_qty as (
    SELECT 
        st.store_code,a.material_code,busi_date,ROUND(MAX(ABS(NVL(change_amount,0))),2) AS qty
    FROM
        alg_prd.dws_chain_scm_material_change_record_df a
    LEFT JOIN cmdm.dim_pub_store_basic AS st on a.shop_id=st.pos_store_id
    WHERE a.ds = MAX_PT ('alg_prd.dws_chain_scm_material_change_record_df') and st.ds= MAX_PT('cmdm.dim_pub_store_basic')
    AND change_type = 'REDUCE_SALE'
    AND TO_DATE(busi_date,'yyyymmdd') >= DATEADD(TO_DATE('${today}','yyyymmdd'),-14,'dd')
    GROUP BY 
        st.store_code,a.material_code,busi_date
)
,reason_1 as (
    select adb_time,store_code,material_code,dish_code
    from base
    where DATEDIFF(TO_DATE(cancle_time,'yyyy-mm-dd hh:mi:ss'),TO_DATE(create_time,'yyyy-mm-dd hh:mi:ss'),'mi')<=15
    GROUP BY adb_time,store_code,material_code,dish_code
)
,reason_2 as (
    SELECT t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
    FROM base t1 
    WHERE dish_off_status IS NOT NULL AND dish_cnt=0
    GROUP BY t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
)
,reason_3 as (
    SELECT t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
    FROM base t1 
    INNER JOIN alg_prd.src_feishu_sellout_sealstock_attribution_config_df t2 
    ON t1.dish_code = t2.dish_code
    WHERE t2.ds=MAX_PT('alg_prd.src_feishu_sellout_sealstock_attribution_config_df')
        and t2.type_name='门店菜品替换'
    GROUP BY t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
)
,reason_4 as (
    SELECT t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
    FROM 
    base t1 
    WHERE task_start_dt is not NULL 
    GROUP BY t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
)
,reason_5 as (
    SELECT t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
    FROM base t1 
    INNER JOIN alg_prd.src_feishu_sellout_sealstock_attribution_config_df t2 
    ON t1.dish_code = t2.dish_code
    WHERE t2.ds=MAX_PT('alg_prd.src_feishu_sellout_sealstock_attribution_config_df')
        and t2.type_name='日清菜品'
    GROUP BY t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
)
,reason_6 as (
    SELECT 
        t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
    FROM base t1
    WHERE t1.sell_num_low_hc_adb_time=t1.sell_num_hight_hc_adb_time
        AND dish_on_status is not NULL 
    GROUP BY t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
)
,reason_7 as (
    SELECT t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
    FROM 
    base  t1
    WHERE ((real_inventory_hc_adb_time_add_1-nvl(real_ship_num,0) >0 and qty_adb_time_add_1>0)
        or (real_inventory_hc_adb_time_add_1<=0 and nvl(onthewaynum_adb_time,0)=0 and qty_adb_time_add_1>0))
        AND (DATEDIFF(TO_DATE(cancle_time,'yyyy-mm-dd hh:mi:ss'),TO_DATE(create_time,'yyyy-mm-dd hh:mi:ss'),'mi')>=15
            AND HOUR(cancle_time)>=9 and HOUR(cancle_time)<=21 )
    GROUP BY t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
    UNION 
    SELECT 
    t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
    FROM 
    base t1 
    WHERE (t1.real_order_order_date > t1.qty_adb_time and t1.real_order_order_date > t1.sell_num_avg_today_hc_adb_time) 
            OR  
        ((t1.real_inventory_hc_adb_time+nvl(t1.onthewaynum_date_str_adb_time,0))>t1.qty_adb_time
             AND (t1.real_inventory_hc_adb_time +nvl(t1.onthewaynum_date_str_adb_time,0))>t1.sell_num_avg_today_hc_adb_time)
    GROUP BY t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
)
,reason_8 as (
    SELECT 
        t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
    FROM base t1
    WHERE t1.shop_order_type='门店减量'
      AND (nvl(t1.beginning_inventory_hc_adb_time,0) + (t1.order_date_recommend_byyy-t1.real_order_order_date)) > 
        if(t1.parent_category_name='酒水',t1.sell_num_hight_hc_adb_time,t1.qty_adb_time)
    GROUP BY t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
    
)
,reason_9 as (
    SELECT 
        t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
    FROM base t1
    LEFT JOIN today_qty t2 
    ON t1.store_code=t2.store_code AND t1.material_code=t2.material_code and t1.date_str<=t2.busi_date AND t1.adb_time>=t2.busi_date
    LEFT JOIN alg_prd.ads_algo_material_recommend_check_df t3 
    ON t1.material_code = t3.material_code AND t1.store_code = t3.store_code AND t2.busi_date = substr(t3.ds, 1, 8) and substr(t3.ds, 9, 2) = '11'
    WHERE (1.5 * t3.sell_num_hight) < t2.qty OR  t3.max_qty < t2.qty 
    GROUP BY t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
)
,reason_10 as (
    SELECT t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
    FROM 
    base t1
    WHERE TO_CHAR(DATE_SUB(TO_DATE(t1.adb_time, 'yyyymmdd'), 15), 'yyyymmdd')>= t1.date_str
    GROUP BY t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
)

,reason_11 as (
    SELECT 
        t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
    FROM base t1
    LEFT JOIN today_qty t2 
    ON t1.store_code=t2.store_code AND t1.material_code=t2.material_code and t1.date_str<=t2.busi_date AND t1.adb_time>=t2.busi_date
    LEFT JOIN alg_prd.ads_algo_material_recommend_check_df t3 
    ON t1.material_code = t3.material_code AND t1.store_code = t3.store_code AND t2.busi_date = substr(t3.ds, 1, 8) and substr(t3.ds, 9, 2) = '11'
    WHERE t3.change_amount<0 and t3.change_amount > (t3.sell_num_avg_today-t2.qty)
    GROUP BY t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
)
,reason_12 as (
    SELECT 
        t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
    FROM base t1
    WHERE parent_category_name in ('保鲜','果蔬') and
        HOUR(create_time)<20 and DAY(cancle_time)>DAY(create_time)
        and ABS((t1.qty_adb_time-t1.sell_num_avg_today_hc_adb_time)/t1.sell_num_avg_today_hc_adb_time) < 0.1
        and is_sa=0
    GROUP BY t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
)


,result as (
    SELECT 
        t1.*,
        CASE WHEN reason_1.store_code IS NOT NULL THEN '门店问题-门店误操作'
            WHEN reason_2.store_code IS NOT NULL THEN '售完下架-售完下架'
            WHEN reason_3.store_code IS NOT NULL THEN '门店问题-菜品替换'
            WHEN reason_4.store_code IS NOT NULL THEN '其他-公司促销活动'
            WHEN reason_5.store_code IS NOT NULL THEN '日清菜品-日清菜品'
            WHEN reason_6.store_code IS NOT NULL THEN '门店问题-延迟上架'
            WHEN reason_7.store_code IS NOT NULL THEN '门店问题-备菜计划不足'
            WHEN reason_8.store_code IS NOT NULL THEN '门店问题-门店减量'
            WHEN reason_9.store_code IS NOT NULL THEN '正向销售波动-正向销售波动'
            WHEN reason_10.store_code IS NOT NULL THEN '门店问题-门店漏开'
            WHEN reason_11.store_code IS NOT NULL THEN '门店问题-库存问题'
            WHEN reason_12.store_code IS NOT NULL THEN '其他-低销品控制损耗'
        ELSE '其他'
        END AS reason
    FROM 
        base t1 
    LEFT JOIN reason_1 ON t1.store_code = reason_1.store_code AND t1.material_code = reason_1.material_code AND t1.adb_time=reason_1.adb_time AND t1.dish_code=reason_1.dish_code
    LEFT JOIN reason_2 ON t1.store_code = reason_2.store_code AND t1.material_code = reason_2.material_code AND t1.adb_time=reason_2.adb_time AND t1.dish_code=reason_2.dish_code
    LEFT JOIN reason_3 ON t1.store_code = reason_3.store_code AND t1.material_code = reason_3.material_code AND t1.adb_time=reason_3.adb_time AND t1.dish_code=reason_3.dish_code
    LEFT JOIN reason_4 ON t1.store_code = reason_4.store_code AND t1.dish_code = reason_4.dish_code AND t1.adb_time=reason_4.adb_time AND t1.dish_code=reason_4.dish_code
    LEFT JOIN reason_5 ON t1.store_code = reason_5.store_code AND t1.material_code = reason_5.material_code AND t1.adb_time=reason_5.adb_time AND t1.dish_code=reason_5.dish_code
    LEFT JOIN reason_6 ON t1.store_code = reason_6.store_code AND t1.material_code = reason_6.material_code AND t1.adb_time=reason_6.adb_time AND t1.dish_code=reason_6.dish_code
    LEFT JOIN reason_7 ON t1.store_code = reason_7.store_code AND t1.material_code = reason_7.material_code AND t1.adb_time=reason_7.adb_time AND t1.dish_code=reason_7.dish_code
    LEFT JOIN reason_8 ON t1.store_code = reason_8.store_code AND t1.material_code = reason_8.material_code AND t1.adb_time=reason_8.adb_time AND t1.dish_code=reason_8.dish_code
    LEFT JOIN reason_9 ON t1.store_code = reason_9.store_code AND t1.material_code = reason_9.material_code AND t1.adb_time=reason_9.adb_time AND t1.dish_code=reason_9.dish_code
    LEFT JOIN reason_10 ON t1.store_code = reason_10.store_code AND t1.material_code = reason_10.material_code AND t1.adb_time=reason_10.adb_time AND t1.dish_code=reason_10.dish_code
    LEFT JOIN reason_11 ON t1.store_code = reason_11.store_code AND t1.material_code = reason_11.material_code AND t1.adb_time=reason_11.adb_time AND t1.dish_code=reason_11.dish_code
    LEFT JOIN reason_12 ON t1.store_code = reason_12.store_code AND t1.material_code = reason_12.material_code AND t1.adb_time=reason_12.adb_time AND t1.dish_code=reason_12.dish_code
)

INSERT OVERWRITE TABLE alg_prd.ads_alg_jxc_sellout_sealstock_attribution_di PARTITION (ds='${bizdate}')
SELECT 
    t1.adb_time, -- 沽清日期
    t1.manager_region_name, -- 大区经理
    t1.prov_name, -- 省份
    t1.city_name, -- 城市
    t1.store_name, -- 门店名称
    t1.store_code, -- 门店编码
    t1.buss_status_descr, -- 营业状态
    t1.dish_type_name1, -- 菜品大类
    t1.dish_type_name2, -- 菜品小类
    t1.dish_code, -- 菜品编码
    t1.dish_name, -- 菜品名称
    t1.employ_name, -- 操作人
    t1.create_time, -- 创建时间
    t1.cancle_time, -- 取消时间

    t1.shop_close_pici, -- 门店结束营业批次
    t1.igno_gongyinglian, -- 是否剔除供应链逻辑
    t1.material_code, -- 物料编码
    t1.material_name, -- 物料名称
    t1.parent_category_name, -- 物料分类
    t1.category_name, -- 物料子类名称
    t1.storage_mode_label, -- 存储模式标签

    t1.bus_open_date, -- 营业时间
    t1.adb_time_sub_2, -- 沽清日期减2
    t1.adb_time_add_1, -- 沽清日期加1

    t1.beginning_inventory_hc_adb_time, -- 期初库存_沽清日期
    t1.recommendnum_hc_adb_time, -- 推荐数量_沽清日期
    t1.sell_num_low_hc_adb_time, -- 低峰销售数量_沽清日期
    t1.sell_num_hight_hc_adb_time, -- 高峰销售数量_沽清日期
    t1.sell_num_avg_today_hc_adb_time, -- 参考销量_沽清日期
    t1.change_amount_hc_adb_time, -- 盘亏数量_沽清日期
    t1.real_inventory_hc_adb_time, -- 实时库存_沽清日期
    t1.material_replace_code_hc_adb_time, -- 物料集编码
    t1.real_inventory_hc_adb_time_add_1, -- 实时库存_沽清日期加1

    t1.date_str, -- 最近开货日
    t1.real_order_order_date, -- 开货量_最近开货日
    t1.qty_adb_time, -- 实际销量_沽清日期
    t1.recommendnum_order_date, -- 推荐数量_最近开货日
    t1.shop_order_type, -- 店铺订单类型
    t1.final_date_order_date, -- 实际可用日期_最近开货日
    t1.qty_adb_time_add_1, -- 实际销量_沽清日期加1
    t1.onthewaynum_adb_time, -- 在途库存_沽清日期
    t1.dish_off_status, -- 菜品下架状态(沽清日后7天)
    t1.dish_list, -- 物料对应其他菜品列表
    t1.dish_cnt, -- 物料对应其他菜品数量
    t1.task_start_dt, -- 促销活动日期
    t1.dish_on_status, -- 菜品上架状态(沽清日前3天)
    t1.is_sa, -- 是否SA品
    t1.real_ship_num, -- 交货日为沽清日且次日11点前收货数量
    t1.qty_final_date_adb_time, -- 实际可用日到沽清日到实际销量
    t1.onthewaynum_date_str_adb_time,
    SPLIT(reason,'-')[0] reason_level_1,
    SPLIT(reason,'-')[1] reason_level_2,
    t1.order_date_recommend_byyy,
    t1.other_json_col
FROM result t1

-- SELECT * from alg_prd_dev.ads_alg_jxc_sellout_sealstock_attribution_di
-- WHERE ds>=20250501

-- SELECT * FROM alg_prd_dev.dws_alg_jxc_sellout_sealstock_attribution_di
-- WHERE ds=MAX_PT('alg_prd_dev.dws_alg_jxc_sellout_sealstock_attribution_di')
-- DROP TABLE alg_prd.ads_alg_jxc_sellout_sealstock_attribution_di;
-- CREATE TABLE alg_prd_dev.ads_alg_jxc_sellout_sealstock_attribution_di (
--     adb_time STRING COMMENT '沽清日期',
--     manager_region_name STRING COMMENT '大区经理',
--     prov_name STRING COMMENT '省份',
--     city_name STRING COMMENT '城市',
--     store_name STRING COMMENT '门店名称',
--     store_code STRING COMMENT '门店编码',
--     buss_status_descr STRING COMMENT '营业状态',
--     dish_type_name1 STRING COMMENT '菜品大类',
--     dish_type_name2 STRING COMMENT '菜品小类',
--     dish_code STRING COMMENT '菜品编码',
--     dish_name STRING COMMENT '菜品名称',
--     employ_name STRING COMMENT '操作人',
--     create_time STRING COMMENT '创建时间',
--     cancle_time STRING COMMENT '取消时间',

--     shop_close_pici STRING COMMENT '门店结束营业批次',
--     igno_gongyinglian STRING COMMENT '是否剔除供应链逻辑',
--     material_code STRING COMMENT '物料编码',
--     material_name STRING COMMENT '物料名称',
--     parent_category_name STRING COMMENT '物料分类',
--     category_name STRING COMMENT '物料子类名称',
--     storage_mode_label STRING COMMENT '存储模式标签',

--     bus_open_date STRING COMMENT '营业时间',
--     adb_time_sub_2 STRING COMMENT '沽清日期减2',
--     adb_time_add_1 STRING COMMENT '沽清日期加1',

--     beginning_inventory_hc_adb_time DOUBLE COMMENT '期初库存_沽清日期',
--     recommendnum_hc_adb_time DOUBLE COMMENT '推荐数量_沽清日期',
--     sell_num_low_hc_adb_time DOUBLE COMMENT '低峰销售数量_沽清日期',
--     sell_num_hight_hc_adb_time DOUBLE COMMENT '高峰销售数量_沽清日期',
--     sell_num_avg_today_hc_adb_time DOUBLE COMMENT '参考销量_沽清日期',
--     change_amount_hc_adb_time DOUBLE COMMENT '盘亏数量_沽清日期',
--     real_inventory_hc_adb_time DOUBLE COMMENT '实时库存_沽清日期',
--     material_replace_code_hc_adb_time STRING COMMENT '物料集编码',
--     real_inventory_hc_adb_time_add_1 DOUBLE COMMENT '实时库存_沽清日期加1',

--     date_str STRING COMMENT '最近开货日',
--     real_order_order_date STRING COMMENT '开货量_最近开货日',
--     qty_adb_time DOUBLE COMMENT '实际销量_沽清日期',
--     recommendnum_order_date DOUBLE COMMENT '推荐数量_最近开货日',
--     shop_order_type STRING COMMENT '店铺订单类型',
--     final_date_order_date STRING COMMENT '实际可用日期_最近开货日',
--     qty_adb_time_add_1 DOUBLE COMMENT '实际销量_沽清日期加1',
--     onthewaynum_adb_time_add_1 DOUBLE COMMENT '在途库存_沽清日期加1',
--     dish_off_status STRING COMMENT '菜品下架状态(沽清日后7天)',
--     dish_list STRING COMMENT '物料对应其他菜品列表',
--     dish_cnt BIGINT COMMENT '物料对应其他菜品数量',
--     task_start_dt STRING COMMENT '促销活动日期',
--     dish_on_status STRING COMMENT '菜品上架状态(沽清日前3天)',
--     is_sa STRING COMMENT '是否SA品',
--     real_ship_num DOUBLE COMMENT '交货日为沽清日且次日11点前收货数量',
--     qty_final_date_adb_time DOUBLE COMMENT '实际可用日到沽清日到实际销量',
--     onthewaynum_date_str_adb_time DOUBLE COMMENT '在途库存_最近开货日_沽清日期',
--     reason_level_1 STRING COMMENT '沽清一级原因',
--     reason_level_2 STRING COMMENT '沽清二级原因'
-- )
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC;