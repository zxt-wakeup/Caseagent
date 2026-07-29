--odps sql 
--********************************************************************--
--创建时间:2023-07-12 14:58:26
--创建者:临时账户-13 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- select datediff(TO_DATE('20230630', 'yyyymmdd'), TO_DATE('20230620', 'yyyymmdd'), 'dd');


DROP TABLE if EXISTS alg_prd_dev.rfm_tmp_0712; --alg_prd_dev.rfm_tmp_0712
CREATE table alg_prd_dev.rfm_tmp_0712 --LIFECYCLE  1   --经过days天后数据仍未被改动，则此表无需您干预，将会被MaxCompute自动回收（类似drop table操作）
as
select mbr_summary.mbr_id,
       mbr.mbr_level_name,
       datediff(TO_DATE('20230630', 'yyyymmdd'), mbr_summary.last_bill_time, 'dd') as diff_days, -- 上次消费距今_天数
       COUNT(DISTINCT pos.pos_id)                                                  AS bill_nums, -- 消费订单数
       SUM(pos.actual_bill_money)                                                  as bill_money -- 消费实收金额
from (select distinct mbr_id, last_bill_time
      from edw_prd.dws_mbr_bill_df
      where ds == '20230630') mbr_summary
         inner join
     (select distinct mbr_id, pos_id, actual_bill_money
      from edw_prd.dwd_trd_pos_bill_di
      where ds between '20220701' and '20230630'
        AND pay_status = '2'
        AND store_type = '大陆' -- AND (mbr_id IS NOT NULL OR mbr_id != '')
        AND sales_mode = 1      -- '堂吃'
        AND is_empl_dining = 0  -- 非员工餐
        AND busi_table_cou > 0 -- 桌数大于0，也就是下了锅底的订单
     ) pos
     ON mbr_summary.mbr_id = pos.mbr_id
         inner join (select mbr_id,
                            mbr_level_name
                     from cmdm.dim_mbr_basic
                     where ds = '20230630') mbr
                    on mbr_summary.mbr_id = mbr.mbr_id
group by mbr_summary.mbr_id,
         mbr.mbr_level_name,
         datediff(TO_DATE('20230630', 'yyyymmdd'), mbr_summary.last_bill_time, 'dd')
;

SELECT * FROM alg_prd_dev.rfm_tmp_0712 limit 10;

SELECT DISTINCT diff_days  FROM alg_prd_dev.rfm_tmp_0712 ;


select mbr_level_name,
       case
           when diff_days <= 0 then 'A_<=0天'
           when diff_days <= 7 then 'B_1-7天'
           when diff_days <= 14 then 'C_8-14天'
           when diff_days <= 21 then 'D_15-21天'
           when diff_days <= 28 then 'E_22-28天'
           when diff_days <= 35 then 'F_29-35天'
           when diff_days <= 42 then 'G_36-42天'
           when diff_days <= 49 then 'H_43-49天'
           when diff_days <= 56 then 'I_50-56天'
           when diff_days <= 63 then 'J_57-63天'
           when diff_days <= 70 then 'K_64-70天'
           when diff_days <= 77 then 'L_71-77天'
           when diff_days <= 84 then 'M_78-84天'
           when diff_days <= 91 then 'N_85-91天'
           when diff_days <= 98 then 'O_92-98天'
           when diff_days <= 105 then 'P_99-105天'
           when diff_days <= 112 then 'Q_106-112天'
           when diff_days <= 119 then 'R_113-119天'
           when diff_days <= 126 then 'S_120-126天'
           when diff_days <= 133 then 'T_127-133天'
           when diff_days <= 140 then 'U_134-140天'
           when diff_days <= 147 then 'V_141-147天'
           when diff_days <= 154 then 'W_148-154天'
           when diff_days <= 161 then 'X_155-161天'
           when diff_days <= 168 then 'Y_162-168天'
           when diff_days <= 175 then 'Za_169-175天'
           when diff_days <= 182 then 'Zb_176-182天'
           when diff_days >= 183 then 'Zc_183天以上'
           else 'L_other' end as range_days,
       count(distinct mbr_id) as nums
from alg_prd_dev.rfm_tmp_0712
group by mbr_level_name,
         case
             when diff_days <= 0 then 'A_<=0天'
             when diff_days <= 7 then 'B_1-7天'
             when diff_days <= 14 then 'C_8-14天'
             when diff_days <= 21 then 'D_15-21天'
             when diff_days <= 28 then 'E_22-28天'
             when diff_days <= 35 then 'F_29-35天'
             when diff_days <= 42 then 'G_36-42天'
             when diff_days <= 49 then 'H_43-49天'
             when diff_days <= 56 then 'I_50-56天'
             when diff_days <= 63 then 'J_57-63天'
             when diff_days <= 70 then 'K_64-70天'
             when diff_days <= 77 then 'L_71-77天'
             when diff_days <= 84 then 'M_78-84天'
             when diff_days <= 91 then 'N_85-91天'
             when diff_days <= 98 then 'O_92-98天'
             when diff_days <= 105 then 'P_99-105天'
             when diff_days <= 112 then 'Q_106-112天'
             when diff_days <= 119 then 'R_113-119天'
             when diff_days <= 126 then 'S_120-126天'
             when diff_days <= 133 then 'T_127-133天'
             when diff_days <= 140 then 'U_134-140天'
             when diff_days <= 147 then 'V_141-147天'
             when diff_days <= 154 then 'W_148-154天'
             when diff_days <= 161 then 'X_155-161天'
             when diff_days <= 168 then 'Y_162-168天'
             when diff_days <= 175 then 'Za_169-175天'
             when diff_days <= 182 then 'Zb_176-182天'
             when diff_days >= 183 then 'Zc_183天以上'
             else 'L_other' end
;

select mbr_level_name,
       case
           when diff_days <= 30 then 'A_1个月'
           when diff_days <= 60 then 'B_2个月'
           when diff_days <= 90 then 'C_3个月'
           when diff_days <= 120 then 'D_4个月'
           when diff_days <= 150 then 'E_5个月'
           when diff_days <= 180 then 'F_6个月'
           when diff_days <= 210 then 'G_7个月'
           when diff_days <= 240 then 'H_8个月'
           when diff_days <= 270 then 'I_9个月'
           when diff_days <= 300 then 'J_10个月'
           when diff_days <= 330 then 'K_11个月'
           when diff_days <= 360 then 'L_12个月'
           else 'L_other' end as range_days,
       count(distinct mbr_id) as nums
from alg_prd_dev.rfm_tmp_0712
where mbr_level_name = '红海'
group by mbr_level_name,
         case
             when diff_days <= 30 then 'A_1个月'
             when diff_days <= 60 then 'B_2个月'
             when diff_days <= 90 then 'C_3个月'
             when diff_days <= 120 then 'D_4个月'
             when diff_days <= 150 then 'E_5个月'
             when diff_days <= 180 then 'F_6个月'
             when diff_days <= 210 then 'G_7个月'
             when diff_days <= 240 then 'H_8个月'
             when diff_days <= 270 then 'I_9个月'
             when diff_days <= 300 then 'J_10个月'
             when diff_days <= 330 then 'K_11个月'
             when diff_days <= 360 then 'L_12个月'
             else 'L_other' end
             ;




select mbr_level_name,
       bill_nums,
       count(distinct mbr_id) as nums
from alg_prd_dev.rfm_tmp_0712
group by mbr_level_name,
         bill_nums
order by mbr_level_name,
         bill_nums
;



CREATE table alg_prd_dev.rfm_tmp_0713 LIFECYCLE  1   --经过days天后数据仍未被改动，则此表无需您干预，将会被MaxCompute自动回收（类似drop table操作）
as
select mbr_level_name,
       case
           when diff_days <= 0 then 'A_<=0天'
           when diff_days <= 7 then 'B_1-7天'
           when diff_days <= 14 then 'C_8-14天'
           when diff_days <= 21 then 'D_15-21天'
           when diff_days <= 28 then 'E_22-28天'
           when diff_days <= 35 then 'F_29-35天'
           when diff_days <= 42 then 'G_36-42天'
           when diff_days <= 49 then 'H_43-49天'
           when diff_days <= 56 then 'I_50-56天'
           when diff_days <= 63 then 'J_57-63天'
           when diff_days <= 70 then 'K_64-70天'
           when diff_days <= 77 then 'L_71-77天'
           when diff_days <= 84 then 'M_78-84天'
           when diff_days <= 91 then 'N_85-91天'
           when diff_days <= 98 then 'O_92-98天'
           when diff_days <= 105 then 'P_99-105天'
           when diff_days <= 112 then 'Q_106-112天'
           when diff_days <= 119 then 'R_113-119天'
           when diff_days <= 126 then 'S_120-126天'
           when diff_days <= 133 then 'T_127-133天'
           when diff_days <= 140 then 'U_134-140天'
           when diff_days <= 147 then 'V_141-147天'
           when diff_days <= 154 then 'W_148-154天'
           when diff_days <= 161 then 'X_155-161天'
           when diff_days <= 168 then 'Y_162-168天'
           when diff_days <= 175 then 'Za_169-175天'
           when diff_days <= 182 then 'Zb_176-182天'
           when diff_days >= 183 then 'Zc_183天以上'
           else 'L_other' end as range_days,
       count(distinct mbr_id) as nums
from alg_prd_dev.rfm_tmp_0712
where mbr_level_name in ('黑海', '金海', '银海')
group by mbr_level_name,
         case
             when diff_days <= 0 then 'A_<=0天'
             when diff_days <= 7 then 'B_1-7天'
             when diff_days <= 14 then 'C_8-14天'
             when diff_days <= 21 then 'D_15-21天'
             when diff_days <= 28 then 'E_22-28天'
             when diff_days <= 35 then 'F_29-35天'
             when diff_days <= 42 then 'G_36-42天'
             when diff_days <= 49 then 'H_43-49天'
             when diff_days <= 56 then 'I_50-56天'
             when diff_days <= 63 then 'J_57-63天'
             when diff_days <= 70 then 'K_64-70天'
             when diff_days <= 77 then 'L_71-77天'
             when diff_days <= 84 then 'M_78-84天'
             when diff_days <= 91 then 'N_85-91天'
             when diff_days <= 98 then 'O_92-98天'
             when diff_days <= 105 then 'P_99-105天'
             when diff_days <= 112 then 'Q_106-112天'
             when diff_days <= 119 then 'R_113-119天'
             when diff_days <= 126 then 'S_120-126天'
             when diff_days <= 133 then 'T_127-133天'
             when diff_days <= 140 then 'U_134-140天'
             when diff_days <= 147 then 'V_141-147天'
             when diff_days <= 154 then 'W_148-154天'
             when diff_days <= 161 then 'X_155-161天'
             when diff_days <= 168 then 'Y_162-168天'
             when diff_days <= 175 then 'Za_169-175天'
             when diff_days <= 182 then 'Zb_176-182天'
             when diff_days >= 183 then 'Zc_183天以上'
             else 'L_other' end
;


SELECT *, 
SUM(nums) OVER (PARTITION BY mbr_level_name ORDER BY range_days)
from alg_prd_dev.rfm_tmp_0713 
-- where mbr_level_name='黑海' 
ORDER BY range_days ;