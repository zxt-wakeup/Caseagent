--odps sql 
--********************************************************************--
--创建时间:2025-10-20 17:05:48
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
CREATE TABLE IF NOT EXISTS uat.ai_sale_test_1020_a as 
select * from udi.ods_cdp_segmentations_detail_di_new
 where ds=20251017 and id in ('1018790','1018791');
 --
 drop TABLE  IF EXISTS uat.ai_sale_test_1020_b;
 CREATE table if not exists uat.ai_sale_test_1020_b as
 with table1 as (
 select remark,benefit_name,a.mbr_id,if(remark like "%手动%","手动",'自动') as type,sum(if(c.mbr_id is not null,1,0)) as chudan,IF(sum(if(c.mbr_id is not null,1,0))>0,1,0) as is_chudan from  edw_prd.dwd_mbr_new_coupon_record_df  a 
    left JOIN (select * from edw_prd.dws_mbr_pos_bill_di where ds>20250201) c
    on a.mbr_id = c.mbr_id 
        and TO_DATE(c.ds,'yyyymmdd')>=TO_DATE('20251017','yyyymmdd') -- 发券日开始 看得分区日期
        and  TO_DATE(c.ds,'yyyymmdd')<=DATEADD(TO_DATE('20251017','yyyymmdd'),6,'dd')
where a.ds=20251019 and replace(SUBSTR(send_time,1,10),'-','')=20251017
and a.mbr_id in (select mbr_id from uat.ai_sale_test_1020_a) and remark like "%算法过滤%" 
GROUP BY remark,benefit_name,a.mbr_id)
select * from table1;
---

select benefit_name,type,sum(chudan)/COUNT(1) as 出单率,sum(is_chudan)/COUNT(1) as 召回率,COUNT(1) as 数量 
from uat.ai_sale_test_1020_b group by benefit_name,type;

--
-- 步骤1：分别统计算法自动组和手动组的券分布
CREATE table if not exists uat.ai_sale_test_1020_c as
with auto_group as (
    select 
        remark,
        benefit_name,
        a.mbr_id,
        '自动' as type,
        sum(if(c.mbr_id is not null,1,0)) as chudan,
        IF(sum(if(c.mbr_id is not null,1,0))>0,1,0) as is_chudan 
    from edw_prd.dwd_mbr_new_coupon_record_df a 
    left join (select * from edw_prd.dws_mbr_pos_bill_di where ds>20250201) c
        on a.mbr_id = c.mbr_id 
        and TO_DATE(c.ds,'yyyymmdd')>=TO_DATE('20251017','yyyymmdd')
        and TO_DATE(c.ds,'yyyymmdd')<=DATEADD(TO_DATE('20251017','yyyymmdd'),6,'dd')
    where a.ds=20251019 
        and replace(SUBSTR(send_time,1,10),'-','')=20251017
        and a.mbr_id in (select mbr_id from uat.ai_sale_test_1020_a) 
        and remark like "%算法过滤%" 
        and if(remark like "%手动%","手动",'自动')='自动'
    group by remark, benefit_name, a.mbr_id
),
manual_group as (
    select 
        remark,
        benefit_name,
        a.mbr_id,
        '手动' as type,
        sum(if(c.mbr_id is not null,1,0)) as chudan,
        IF(sum(if(c.mbr_id is not null,1,0))>0,1,0) as is_chudan 
    from edw_prd.dwd_mbr_new_coupon_record_df a 
    left join (select * from edw_prd.dws_mbr_pos_bill_di where ds>20250201) c
        on a.mbr_id = c.mbr_id 
        and TO_DATE(c.ds,'yyyymmdd')>=TO_DATE('20251017','yyyymmdd')
        and TO_DATE(c.ds,'yyyymmdd')<=DATEADD(TO_DATE('20251017','yyyymmdd'),6,'dd')
    where a.ds=20251019 
        and replace(SUBSTR(send_time,1,10),'-','')=20251017
        and a.mbr_id in (select mbr_id from uat.ai_sale_test_1020_a) 
        and remark like "%算法过滤%" 
        and if(remark like "%手动%","手动",'自动')='手动'
    group by remark, benefit_name, a.mbr_id
),

-- 步骤2：计算算法自动组中各种券的比例
auto_coupon_ratio as (
    select 
        benefit_name,
        count(*) as auto_count,
        count(*) * 1.0 / sum(count(*)) over() as auto_ratio
    from auto_group
    group by benefit_name
),

-- 步骤3：计算手动组中各种券的总数
manual_coupon_count as (
    select 
        benefit_name,
        count(*) as manual_total_count
    from manual_group
    group by benefit_name
),

-- 步骤4：计算手动组中每种券应该抽样的数量
manual_sampling_plan as (
    select 
        a.benefit_name,
        a.auto_ratio,
        m.manual_total_count,
        -- 根据自动组的比例计算应该抽取的数量，并四舍五入
        round(a.auto_ratio * m.manual_total_count) as target_sample_count
    from auto_coupon_ratio a
    join manual_coupon_count m on a.benefit_name = m.benefit_name
),

-- 步骤5：为手动组的每条记录生成随机数，用于后续抽样
manual_with_random as (
    select 
        m.*,
        row_number() over (partition by m.benefit_name order by rand()) as rn
    from manual_group m
),

-- 步骤6：按照计划数量进行抽样
manual_sampled as (
    select 
        m.*
    from manual_with_random m
    join manual_sampling_plan p on m.benefit_name = p.benefit_name
    where m.rn <= p.target_sample_count
)

-- 步骤7：合并算法自动组和抽样后的手动组进行对比分析
select remark,benefit_name,mbr_id,type,chudan,is_chudan  from auto_group
union all
select remark,benefit_name,mbr_id,type,chudan,is_chudan from manual_sampled;

-- 可选：查看抽样计划
-- select * from manual_sampling_plan order by auto_ratio desc;
select benefit_name,type,sum(chudan)/COUNT(1) as 出单率,sum(is_chudan)/COUNT(1) as 召回率,COUNT(1) as 数量 
from uat.ai_sale_test_1020_c group by benefit_name,type;
--
select type,sum(chudan)/COUNT(1) as 出单率,sum(is_chudan)/COUNT(1) as 召回率,COUNT(1) as 数量 
from uat.ai_sale_test_1020_c group by type;
--
select 
    benefit_name,
    type,
    count(*) as count,
    count(*) * 1.0 / sum(count(*)) over (partition by type) as ratio
from uat.ai_sale_test_1020_c   -- 这里替换为你的采样后合并的表
group by benefit_name, type
order by benefit_name, type;