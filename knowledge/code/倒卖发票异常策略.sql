--@exclude_output=alg_prd.dws_anticheat_rule_hi
--@exclude_input=alg_prd.dws_anticheat_blackwhite_list_hi
--@exclude_output=alg_prd.dwd_anticheat_rule_hit_di
--@exclude_input=alg_prd.ads_report_feature_di
--odps sql 
--********************************************************************--
--创建时间:2025-04-23 17:41:18
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with black_history as 
(
 SELECT
   mbr_id,
  split(feature,'\\\|')[1]  fr_count,
  split(feature,'\\\|')[2]  ht_count,
  split(feature,'\\\|')[5] today_ht_count,
  split(feature,'\\\|')[4] is_black_device
 
 FROM alg_prd.dwd_anticheat_feature_black_di
 WHERE ds = "${bizdate}"
 AND type = 'black_history' 
),
data_30day AS (
    SELECT 
        mbr_id
        ,MAX(mbr_mobile) as mbr_mobile
        ,INT(SUM(pos_cnt)) as pos_cnt_30day
        ,SIZE(ARRAY_DISTINCT(ARRAY_REMOVE(SPLIT(CONCAT_WS(',',COLLECT_LIST(consume_store)),","),""))) as pos_storecnt_30day
        ,SIZE(ARRAY_DISTINCT(ARRAY_REMOVE(SPLIT(CONCAT_WS(',',COLLECT_LIST(consume_city)),","),""))) as pos_citycnt_30day
        ,MAX(if(ds='${bizdate}',in_whitelist,'0')) as in_whitelist
    FROM 
    (
        select
        ds,
        mbr_id,
        ENCRYPT_DECRYPT(feature[1],'decrypt') as mbr_mobile
        ,nvl(feature[3],0) as pos_cnt
        ,nvl(feature[6],"") as consume_store
        ,nvl(feature[7],"") as consume_city
        ,ARRAY_REMOVE(SPLIT(nvl(feature[9],""),","),"") as time_span
        ,nvl(feature[44],0) as in_whitelist
        from
        (
            select
            key as mbr_id
            ,split(feature,'\\|') as feature
            ,ds
            from alg_prd.dwd_anticheat_feature_di
            where ds <= "${bizdate}"
            and ds >= "${ds_30}"
            and type="mbr"
        ) a
    )t GROUP BY mbr_id
),
base as (
    with InvoiceStats AS (
        SELECT 
            t0.*,
            t1.invoice_amt,
            t2.gmf_mc
        FROM 
            (
                -- 账单交易表，筛选出相关字段和条件
                SELECT 
                    a.*, 
                    b.store_no
                FROM 
                    (
                        SELECT DISTINCT 
                            ds,
                            store_code,
                            store_name,
                            mbr_id,
                            bill_no,
                            time_region,
                            pos_id,
                            NVL(person_cou, 0) AS person_cou -- 如果 person_cou 为空，返回 0
                        FROM edw_prd.dwd_trd_pos_bill_di
                        WHERE 
                            ds >= "${ds_30}"
                            AND pay_status = '2' -- 支付状态为 2，表示成功支付
                            AND store_type = '大陆' -- 仅限大陆的门店
                            AND busi_table_cou > 0 -- 限制账单锅底数
                    ) a
                JOIN 
                    (
                        -- 门店基本信息表，获取门店相关信息
                        SELECT DISTINCT 
                            store_code,
                            store_name,
                            city_name,
                            manager_region_name,
                            store_no
                        FROM cmdm.dim_pub_store_basic 
                        WHERE ds = MAX_PT('cmdm.dim_pub_store_basic') -- 获取最新的有效门店数据
                    ) b 
                ON a.store_code = b.store_code -- 通过门店代码连接
            ) t0 
        JOIN 
            (
                -- 发票数据，选择最近的开票数据
                SELECT 
                    id,
                    store_id,
                    bill_no, --账单编码
                    expense_id,
                    receipt_amt,
                    invoice_amt, -- 开票金额
                    REPLACE(SUBSTR(settle_date, 1, 10), '-', '') AS ds_new
                FROM udi.ods_trade_invoice_bill_df
                WHERE 
                    ds = "${bizdate}"
                    AND dr = 0 -- 数据有效
                    AND REPLACE(SUBSTR(settle_date, 1, 10), '-', '') >= "${ds_30}" -- 选择指定日期后的开票数据
            ) t1 
        ON t0.store_no = t1.store_id AND t0.bill_no = t1.bill_no -- 通过 store_no 和 bill_no 关联
        JOIN 
            (
                -- 发票抬头信息，筛选出企业类型发票数据
                SELECT DISTINCT 
                    store_id,
                    expense_id,
                    status,
                    title_type,
                    CASE 
                        WHEN title_type = 0 THEN '企业' -- 发票抬头类型 0 表示企业
                        WHEN title_type = 1 THEN '个人' -- 发票抬头类型 1 表示个人
                        ELSE '其他' -- 其他类型
                    END AS 发票抬头类型,
                    gmf_mc, -- 购买方名称
                    gmf_nsrsbh -- 购买方纳税人识别号
                    amount -- 开票金额
                FROM udi.ods_trade_pad_invoice_head_df
                WHERE 
                    ds = "${bizdate}"
                    AND status = 1 -- 只考虑开票成功的记录
                    AND dr = 0 -- 数据有效
                    AND title_type = 0 -- 发票抬头类型为企业
            ) t2  
        ON t1.expense_id = t2.expense_id -- 通过 expense_id 关联
    )

    SELECT mbr_id
        ,sum(
            case when gmf_mc in ('叉烧（上海）新材料科技有限公司','西安碑林药业股份有限公司','安徽万物交响新材料科技有限公司') 
                then 1 else 0 END
            )  black_order_cnt
        ,count(distinct
            case when gmf_mc in ('叉烧（上海）新材料科技有限公司','西安碑林药业股份有限公司','安徽万物交响新材料科技有限公司') 
                then gmf_mc else null END
            )  black_gmf_cnt
        ,count(distinct gmf_mc) gmf_cnt
    from InvoiceStats a  
    WHERE mbr_id IS NOT NULL 
    GROUP BY mbr_id
    HAVING black_order_cnt > 0
)


INSERT INTO TABLE alg_prd.dws_anticheat_rule_hi PARTITION (type='mbr',ds=${bizdate},hh='24') 
SELECT 
    t1.mbr_id key,
    '{}' feature,
    'fr100143' as rule_code,
    '倒卖发票异常策略' as rule_text,
    TO_JSON(named_struct('mbr_mobile', t2.mbr_mobile,
        'pos_storecnt_30day', pos_storecnt_30day,
        'pos_cnt_30day', pos_cnt_30day, 
        'pos_citycnt_30day',pos_citycnt_30day,
        'is_black_device', is_black_device)) rule_feature,
    '0' execute_code,
    '' execute_msg
   FROM  base t1
LEFT JOIN data_30day t2 on t1.mbr_id=t2.mbr_id
LEFT JOIN black_history t3 on t1.mbr_id=t3.mbr_id
left anti join (
    select mbr_mobile
    from alg_prd.dws_anticheat_blackwhite_list_hi 
    where type='white' and hh in ('white_list', 'white_list_highpro') 
        and ds=${bizdate}
    group by mbr_mobile
    union 
    select 
    mbr_mobile
    from  alg_prd.dws_anticheat_blackwhite_list_hi
    where type = "white" 
    and ds=${bizdate}
    and  hh = "white_list_temporary"
    and expire_time>=CURRENT_TIMESTAMP()
    group by mbr_mobile
)t4 on t2.mbr_mobile=t4.mbr_mobile
WHERE in_whitelist=0 and pos_storecnt_30day>=6 and pos_cnt_30day>=8 and is_black_device=1
  and ((black_gmf_cnt=1 and black_order_cnt>1)
        OR black_gmf_cnt>1)
;