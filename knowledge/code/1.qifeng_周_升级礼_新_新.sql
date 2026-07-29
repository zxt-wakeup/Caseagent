drop table if exists level_0619_temp_new_new;
create table level_0619_temp_new_new lifecycle 1 as 
select  ds 升级日期
        ,CONCAT('A',temp1.mbr_id) 会员ID
        ,mbr_mobile 手机号
        ,'有效' 会员状态
        ,front_level 升级前等级
        ,back_level 升级后等级
        ,temp5.rfm_type RFM标签
        ,reg_time 注册时间
        ,mbr_name 姓名
        ,nick_name 昵称
        ,app_pnp_name 捞粉名
        ,belong_store_name 归属门店
        ,belong_city_name 归属城市
        ,num1 近30天消费次数
        ,num 历史总消费次数
        ,case   when temp6.mbr_id is not null then '领取升级礼'
                else '未领取升级礼'
        end as ctype1
        ,case   when temp7.mbr_id is not null then '核销升级礼'
                else '未核销升级礼'
        end as ctype2
        ,case   when temp8.mbr_id is not null then '领取生日礼'
                else '未领取生日礼'
        end as ctype4
        ,case   when temp9.mbr_id is not null then '核销生日礼'
                else '未核销生日礼'
        end as ctype5
        ,case   when t7.mbr_id is not null then '15天登录过APP'
                else '15天未登录过APP'
        end as is_log_15day
from    (
            select  b.ds
                    ,b.mbr_id
                    ,b.mbr_mobile
                    ,a.mbr_level_name as front_level
                    ,b.mbr_level_name as back_level
                    ,reg_time
                    ,mbr_name
                    ,app_pnp_name
                    ,nick_name
            from    (
                        select  t1.mbr_id
                                ,mbr_level_name
                                ,mbr_level_code
                        from    cmdm.dim_mbr_basic t1
                        inner join  (
                                        select  mbr_id
                                                ,mbr_status_name
                                        from    cmdm.dim_mbr_basic
                                        where   ds = '${bizdate2}' --最新日期
                                        and     mbr_status_name = '有效'
                                    ) t2
                        on      t1.mbr_id = t2.mbr_id
                        where   ds = TO_CHAR(DATEADD(TO_DATE('${args1}','yyyymmdd'),-1,'dd'),'yyyymmdd')
                    ) a
            ,       (
                        select  ds
                                ,t3.mbr_id
                                ,mbr_level_name
                                ,mbr_level_code
                                ,mbr_mobile
                                ,reg_time
                                ,app_pnp_name
                                ,mbr_name
                                ,nick_name
                        from    cmdm.dim_mbr_basic t3
                        inner join  (
                                        select  mbr_id
                                                ,mbr_status_name
                                        from    cmdm.dim_mbr_basic
                                        where   ds = '${bizdate2}' --最新
                                        and     mbr_status_name = '有效'
                                    ) t4
                        on      t3.mbr_id = t4.mbr_id
                        where   ds = '${args1}' --1-7
                    ) b
            where   a.mbr_id = b.mbr_id
            and     b.mbr_level_code in (2,3,4)
            and     a.mbr_level_code < b.mbr_level_code
        ) temp1
left join   (
                select  mbr_id
                        ,count(distinct pos_id) as num1
                from    edw_prd.dwd_trd_pos_bill_di
                where   ds >= TO_CHAR(DATEADD(TO_DATE('${args1}','yyyymmdd'),-30,'dd'),'yyyymmdd')
                and     ds <= '${args1}'
                and     pay_status = 2
                and     store_type = '大陆'
                group by mbr_id
            ) temp2
on      temp1.mbr_id = temp2.mbr_id
left join   (
                select  mbr_id
                        ,count(distinct pos_id) as num
                from    edw_prd.dwd_trd_pos_bill_di
                where   ds >= 0
                and     pay_status = 2
                and     store_type = '大陆'
                group by mbr_id
            ) temp3
on      temp1.mbr_id = temp3.mbr_id
left join   (
                select  mbr_id
                        ,belong_store_name
                        ,belong_city_name
                from    edw_prd.dws_mbr_belong_df
                where   ds = '${args1}'
            ) temp4
on      temp1.mbr_id = temp4.mbr_id
left join   (
                select  mbr_id
                        ,rfm_type
                from    uds.ads_mbr_rfm_mi
                where   ms = '202308'
            ) temp5
on      temp1.mbr_id = temp5.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark IN ('2023.09银海升级礼','2023.09金海升级礼','2023.09黑海升级礼')
                        ) a
                where   rn = 1
            ) temp6
on      temp1.mbr_id = temp6.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark IN ('2023.09银海升级礼','2023.09金海升级礼','2023.09黑海升级礼')
                            and     is_hx = '已核销'
                        ) a
                where   rn = 1
            ) temp7
on      temp1.mbr_id = temp7.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark = '2023.08生日礼'
                        ) a
                where   rn = 1
            ) temp8
on      temp1.mbr_id = temp8.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark = '2023.08生日礼'
                            and     is_hx = '已核销'
                        ) a
                where   rn = 1
            ) temp9
on      temp1.mbr_id = temp9.mbr_id
left join   (
                select  GET_JSON_OBJECT(value,'$.distinct_id') as mbr_id
                from    udi.src_shence_events_di
                where   CONCAT(ys,ms,ds) >= '${last15_day}'
                and     CONCAT(ys,ms,ds) <= '${bizdate2}'
                and     GET_JSON_OBJECT(value,'$.event') = 'channelPageView' --到店取消事件
                group by GET_JSON_OBJECT(value,'$.distinct_id')
            ) t7
on      temp1.mbr_id = t7.mbr_id
union all
select  ds 升级日期
        ,CONCAT('A',temp1.mbr_id) 会员ID
        ,mbr_mobile 手机号
        ,'有效' 会员状态
        ,front_level 升级前等级
        ,back_level 升级后等级
        ,temp5.rfm_type RFM标签
        ,reg_time 注册时间
        ,mbr_name 姓名
        ,nick_name 昵称
        ,app_pnp_name 捞粉名
        ,belong_store_name 归属门店
        ,belong_city_name 归属城市
        ,num1 近30天消费次数
        ,num 历史总消费次数
        ,case   when temp6.mbr_id is not null then '领取升级礼'
                else '未领取升级礼'
        end as ctype1
        ,case   when temp7.mbr_id is not null then '核销升级礼'
                else '未核销升级礼'
        end as ctype2
        ,case   when temp8.mbr_id is not null then '领取生日礼'
                else '未领取生日礼'
        end as ctype4
        ,case   when temp9.mbr_id is not null then '核销生日礼'
                else '未核销生日礼'
        end as ctype5
        ,case   when t7.mbr_id is not null then '15天登录过APP'
                else '15天未登录过APP'
        end as is_log_15day
from    (
            select  b.ds
                    ,b.mbr_id
                    ,b.mbr_mobile
                    ,a.mbr_level_name as front_level
                    ,b.mbr_level_name as back_level
                    ,reg_time
                    ,mbr_name
                    ,app_pnp_name
                    ,nick_name
            from    (
                        select  t1.mbr_id
                                ,mbr_level_name
                                ,mbr_level_code
                        from    cmdm.dim_mbr_basic t1
                        inner join  (
                                        select  mbr_id
                                                ,mbr_status_name
                                        from    cmdm.dim_mbr_basic
                                        where   ds = '${bizdate2}'
                                        and     mbr_status_name = '有效'
                                    ) t2
                        on      t1.mbr_id = t2.mbr_id
                        where   ds = TO_CHAR(DATEADD(TO_DATE('${args2}','yyyymmdd'),-1,'dd'),'yyyymmdd')
                    ) a
            ,       (
                        select  ds
                                ,t3.mbr_id
                                ,mbr_level_name
                                ,mbr_level_code
                                ,mbr_mobile
                                ,reg_time
                                ,app_pnp_name
                                ,mbr_name
                                ,nick_name
                        from    cmdm.dim_mbr_basic t3
                        inner join  (
                                        select  mbr_id
                                                ,mbr_status_name
                                        from    cmdm.dim_mbr_basic
                                        where   ds = '${bizdate2}' --最新
                                        and     mbr_status_name = '有效'
                                    ) t4
                        on      t3.mbr_id = t4.mbr_id
                        where   ds = '${args2}' --1-7
                    ) b
            where   a.mbr_id = b.mbr_id
            and     b.mbr_level_code in (2,3,4)
            and     a.mbr_level_code < b.mbr_level_code
        ) temp1
left join   (
                select  mbr_id
                        ,count(distinct pos_id) as num1
                from    edw_prd.dwd_trd_pos_bill_di
                where   ds >= TO_CHAR(DATEADD(TO_DATE('${args2}','yyyymmdd'),-30,'dd'),'yyyymmdd')
                and     ds <= '${args2}'
                and     pay_status = 2
                and     store_type = '大陆'
                group by mbr_id
            ) temp2
on      temp1.mbr_id = temp2.mbr_id
left join   (
                select  mbr_id
                        ,count(distinct pos_id) as num
                from    edw_prd.dwd_trd_pos_bill_di
                where   ds >= 0
                and     pay_status = 2
                and     store_type = '大陆'
                group by mbr_id
            ) temp3
on      temp1.mbr_id = temp3.mbr_id
left join   (
                select  mbr_id
                        ,belong_store_name
                        ,belong_city_name
                from    edw_prd.dws_mbr_belong_df
                where   ds = '${args2}'
            ) temp4
on      temp1.mbr_id = temp4.mbr_id
left join   (
                select  mbr_id
                        ,rfm_type
                from    uds.ads_mbr_rfm_mi
                where   ms = '202308'
            ) temp5
on      temp1.mbr_id = temp5.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark IN ('2023.09银海升级礼','2023.09金海升级礼','2023.09黑海升级礼')
                        ) a
                where   rn = 1
            ) temp6
on      temp1.mbr_id = temp6.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark IN ('2023.09银海升级礼','2023.09金海升级礼','2023.09黑海升级礼')
                            and     is_hx = '已核销'
                        ) a
                where   rn = 1
            ) temp7
on      temp1.mbr_id = temp7.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark = '2023.08生日礼'
                        ) a
                where   rn = 1
            ) temp8
on      temp1.mbr_id = temp8.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark = '2023.08生日礼'
                            and     is_hx = '已核销'
                        ) a
                where   rn = 1
            ) temp9
on      temp1.mbr_id = temp9.mbr_id
left join   (
                select  GET_JSON_OBJECT(value,'$.distinct_id') as mbr_id
                from    udi.src_shence_events_di
                where   CONCAT(ys,ms,ds) >= '${last15_day}'
                and     CONCAT(ys,ms,ds) <= '${bizdate2}'
                and     GET_JSON_OBJECT(value,'$.event') = 'channelPageView' --到店取消事件
                group by GET_JSON_OBJECT(value,'$.distinct_id')
            ) t7
on      temp1.mbr_id = t7.mbr_id
union all
select  ds 升级日期
        ,CONCAT('A',temp1.mbr_id) 会员ID
        ,mbr_mobile 手机号
        ,'有效' 会员状态
        ,front_level 升级前等级
        ,back_level 升级后等级
        ,temp5.rfm_type RFM标签
        ,reg_time 注册时间
        ,mbr_name 姓名
        ,nick_name 昵称
        ,app_pnp_name 捞粉名
        ,belong_store_name 归属门店
        ,belong_city_name 归属城市
        ,num1 近30天消费次数
        ,num 历史总消费次数
        ,case   when temp6.mbr_id is not null then '领取升级礼'
                else '未领取升级礼'
        end as ctype1
        ,case   when temp7.mbr_id is not null then '核销升级礼'
                else '未核销升级礼'
        end as ctype2
        ,case   when temp8.mbr_id is not null then '领取生日礼'
                else '未领取生日礼'
        end as ctype4
        ,case   when temp9.mbr_id is not null then '核销生日礼'
                else '未核销生日礼'
        end as ctype5
        ,case   when t7.mbr_id is not null then '15天登录过APP'
                else '15天未登录过APP'
        end as is_log_15day
from    (
            select  b.ds
                    ,b.mbr_id
                    ,b.mbr_mobile
                    ,a.mbr_level_name as front_level
                    ,b.mbr_level_name as back_level
                    ,reg_time
                    ,mbr_name
                    ,app_pnp_name
                    ,nick_name
            from    (
                        select  t1.mbr_id
                                ,mbr_level_name
                                ,mbr_level_code
                        from    cmdm.dim_mbr_basic t1
                        inner join  (
                                        select  mbr_id
                                                ,mbr_status_name
                                        from    cmdm.dim_mbr_basic
                                        where   ds = '${bizdate2}'
                                        and     mbr_status_name = '有效'
                                    ) t2
                        on      t1.mbr_id = t2.mbr_id
                        where   ds = TO_CHAR(DATEADD(TO_DATE('${args3}','yyyymmdd'),-1,'dd'),'yyyymmdd')
                    ) a
            ,       (
                        select  ds
                                ,t3.mbr_id
                                ,mbr_level_name
                                ,mbr_level_code
                                ,mbr_mobile
                                ,reg_time
                                ,app_pnp_name
                                ,mbr_name
                                ,nick_name
                        from    cmdm.dim_mbr_basic t3
                        inner join  (
                                        select  mbr_id
                                                ,mbr_status_name
                                        from    cmdm.dim_mbr_basic
                                        where   ds = '${bizdate2}' --最新
                                        and     mbr_status_name = '有效'
                                    ) t4
                        on      t3.mbr_id = t4.mbr_id
                        where   ds = '${args3}' --1-7
                    ) b
            where   a.mbr_id = b.mbr_id
            and     b.mbr_level_code in (2,3,4)
            and     a.mbr_level_code < b.mbr_level_code
        ) temp1
left join   (
                select  mbr_id
                        ,count(distinct pos_id) as num1
                from    edw_prd.dwd_trd_pos_bill_di
                where   ds >= TO_CHAR(DATEADD(TO_DATE('${args3}','yyyymmdd'),-30,'dd'),'yyyymmdd')
                and     ds <= '${args3}'
                and     pay_status = 2
                and     store_type = '大陆'
                group by mbr_id
            ) temp2
on      temp1.mbr_id = temp2.mbr_id
left join   (
                select  mbr_id
                        ,count(distinct pos_id) as num
                from    edw_prd.dwd_trd_pos_bill_di
                where   ds >= 0
                and     pay_status = 2
                and     store_type = '大陆'
                group by mbr_id
            ) temp3
on      temp1.mbr_id = temp3.mbr_id
left join   (
                select  mbr_id
                        ,belong_store_name
                        ,belong_city_name
                from    edw_prd.dws_mbr_belong_df
                where   ds = '${args3}'
            ) temp4
on      temp1.mbr_id = temp4.mbr_id
left join   (
                select  mbr_id
                        ,rfm_type
                from    uds.ads_mbr_rfm_mi
                where   ms = '202308'
            ) temp5
on      temp1.mbr_id = temp5.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark IN ('2023.09银海升级礼','2023.09金海升级礼','2023.09黑海升级礼')
                        ) a
                where   rn = 1
            ) temp6
on      temp1.mbr_id = temp6.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark IN ('2023.09银海升级礼','2023.09金海升级礼','2023.09黑海升级礼')
                            and     is_hx = '已核销'
                        ) a
                where   rn = 1
            ) temp7
on      temp1.mbr_id = temp7.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark = '2023.08生日礼'
                        ) a
                where   rn = 1
            ) temp8
on      temp1.mbr_id = temp8.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark = '2023.08生日礼'
                            and     is_hx = '已核销'
                        ) a
                where   rn = 1
            ) temp9
on      temp1.mbr_id = temp9.mbr_id
left join   (
                select  GET_JSON_OBJECT(value,'$.distinct_id') as mbr_id
                from    udi.src_shence_events_di
                where   CONCAT(ys,ms,ds) >= '${last15_day}'
                and     CONCAT(ys,ms,ds) <= '${bizdate2}'
                and     GET_JSON_OBJECT(value,'$.event') = 'channelPageView' --到店取消事件
                group by GET_JSON_OBJECT(value,'$.distinct_id')
            ) t7
on      temp1.mbr_id = t7.mbr_id
union all
select  ds 升级日期
        ,CONCAT('A',temp1.mbr_id) 会员ID
        ,mbr_mobile 手机号
        ,'有效' 会员状态
        ,front_level 升级前等级
        ,back_level 升级后等级
        ,temp5.rfm_type RFM标签
        ,reg_time 注册时间
        ,mbr_name 姓名
        ,nick_name 昵称
        ,app_pnp_name 捞粉名
        ,belong_store_name 归属门店
        ,belong_city_name 归属城市
        ,num1 近30天消费次数
        ,num 历史总消费次数
        ,case   when temp6.mbr_id is not null then '领取升级礼'
                else '未领取升级礼'
        end as ctype1
        ,case   when temp7.mbr_id is not null then '核销升级礼'
                else '未核销升级礼'
        end as ctype2
        ,case   when temp8.mbr_id is not null then '领取生日礼'
                else '未领取生日礼'
        end as ctype4
        ,case   when temp9.mbr_id is not null then '核销生日礼'
                else '未核销生日礼'
        end as ctype5
        ,case   when t7.mbr_id is not null then '15天登录过APP'
                else '15天未登录过APP'
        end as is_log_15day
from    (
            select  b.ds
                    ,b.mbr_id
                    ,b.mbr_mobile
                    ,a.mbr_level_name as front_level
                    ,b.mbr_level_name as back_level
                    ,reg_time
                    ,mbr_name
                    ,app_pnp_name
                    ,nick_name
            from    (
                        select  t1.mbr_id
                                ,mbr_level_name
                                ,mbr_level_code
                        from    cmdm.dim_mbr_basic t1
                        inner join  (
                                        select  mbr_id
                                                ,mbr_status_name
                                        from    cmdm.dim_mbr_basic
                                        where   ds = '${bizdate2}'
                                        and     mbr_status_name = '有效'
                                    ) t2
                        on      t1.mbr_id = t2.mbr_id
                        where   ds = TO_CHAR(DATEADD(TO_DATE('${args4}','yyyymmdd'),-1,'dd'),'yyyymmdd')
                    ) a
            ,       (
                        select  ds
                                ,t3.mbr_id
                                ,mbr_level_name
                                ,mbr_level_code
                                ,mbr_mobile
                                ,reg_time
                                ,app_pnp_name
                                ,mbr_name
                                ,nick_name
                        from    cmdm.dim_mbr_basic t3
                        inner join  (
                                        select  mbr_id
                                                ,mbr_status_name
                                        from    cmdm.dim_mbr_basic
                                        where   ds = '${bizdate2}' --最新
                                        and     mbr_status_name = '有效'
                                    ) t4
                        on      t3.mbr_id = t4.mbr_id
                        where   ds = '${args4}' --1-7
                    ) b
            where   a.mbr_id = b.mbr_id
            and     b.mbr_level_code in (2,3,4)
            and     a.mbr_level_code < b.mbr_level_code
        ) temp1
left join   (
                select  mbr_id
                        ,count(distinct pos_id) as num1
                from    edw_prd.dwd_trd_pos_bill_di
                where   ds >= TO_CHAR(DATEADD(TO_DATE('${args4}','yyyymmdd'),-30,'dd'),'yyyymmdd')
                and     ds <= '${args4}'
                and     pay_status = 2
                and     store_type = '大陆'
                group by mbr_id
            ) temp2
on      temp1.mbr_id = temp2.mbr_id
left join   (
                select  mbr_id
                        ,count(distinct pos_id) as num
                from    edw_prd.dwd_trd_pos_bill_di
                where   ds >= 0
                and     pay_status = 2
                and     store_type = '大陆'
                group by mbr_id
            ) temp3
on      temp1.mbr_id = temp3.mbr_id
left join   (
                select  mbr_id
                        ,belong_store_name
                        ,belong_city_name
                from    edw_prd.dws_mbr_belong_df
                where   ds = '${args4}'
            ) temp4
on      temp1.mbr_id = temp4.mbr_id
left join   (
                select  mbr_id
                        ,rfm_type
                from    uds.ads_mbr_rfm_mi
                where   ms = '202308'
            ) temp5
on      temp1.mbr_id = temp5.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark IN ('2023.09银海升级礼','2023.09金海升级礼','2023.09黑海升级礼')
                        ) a
                where   rn = 1
            ) temp6
on      temp1.mbr_id = temp6.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark IN ('2023.09银海升级礼','2023.09金海升级礼','2023.09黑海升级礼')
                            and     is_hx = '已核销'
                        ) a
                where   rn = 1
            ) temp7
on      temp1.mbr_id = temp7.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark = '2023.08生日礼'
                        ) a
                where   rn = 1
            ) temp8
on      temp1.mbr_id = temp8.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark = '2023.08生日礼'
                            and     is_hx = '已核销'
                        ) a
                where   rn = 1
            ) temp9
on      temp1.mbr_id = temp9.mbr_id
left join 
(select 
    GET_JSON_OBJECT(value,'$.distinct_id')    as mbr_id 
from udi.src_shence_events_di
where concat(ys,ms,ds)>='${last15_day}'
and   concat(ys,ms,ds)<='${bizdate2}'
and GET_JSON_OBJECT(value,'$.event') = 'channelPageView'  --到店取消事件
group   by GET_JSON_OBJECT(value,'$.distinct_id') 
)t7
on   temp1.mbr_id = t7.mbr_id
union all
select  ds 升级日期
        ,CONCAT('A',temp1.mbr_id) 会员ID
        ,mbr_mobile 手机号
        ,'有效' 会员状态
        ,front_level 升级前等级
        ,back_level 升级后等级
        ,temp5.rfm_type RFM标签
        ,reg_time 注册时间
        ,mbr_name 姓名
        ,nick_name 昵称
        ,app_pnp_name 捞粉名
        ,belong_store_name 归属门店
        ,belong_city_name 归属城市
        ,num1 近30天消费次数
        ,num 历史总消费次数
        ,case   when temp6.mbr_id is not null then '领取升级礼'
                else '未领取升级礼'
        end as ctype1
        ,case   when temp7.mbr_id is not null then '核销升级礼'
                else '未核销升级礼'
        end as ctype2
        ,case   when temp8.mbr_id is not null then '领取生日礼'
                else '未领取生日礼'
        end as ctype4
        ,case   when temp9.mbr_id is not null then '核销生日礼'
                else '未核销生日礼'
        end as ctype5
        ,case   when t7.mbr_id is not null then '15天登录过APP'
                else '15天未登录过APP'
        end as is_log_15day
from    (
            select  b.ds
                    ,b.mbr_id
                    ,b.mbr_mobile
                    ,a.mbr_level_name as front_level
                    ,b.mbr_level_name as back_level
                    ,reg_time
                    ,mbr_name
                    ,app_pnp_name
                    ,nick_name
            from    (
                        select  t1.mbr_id
                                ,mbr_level_name
                                ,mbr_level_code
                        from    cmdm.dim_mbr_basic t1
                        inner join  (
                                        select  mbr_id
                                                ,mbr_status_name
                                        from    cmdm.dim_mbr_basic
                                        where   ds = '${bizdate2}'
                                        and     mbr_status_name = '有效'
                                    ) t2
                        on      t1.mbr_id = t2.mbr_id
                        where   ds = TO_CHAR(DATEADD(TO_DATE('${args5}','yyyymmdd'),-1,'dd'),'yyyymmdd')
                    ) a
            ,       (
                        select  ds
                                ,t3.mbr_id
                                ,mbr_level_name
                                ,mbr_level_code
                                ,mbr_mobile
                                ,reg_time
                                ,app_pnp_name
                                ,mbr_name
                                ,nick_name
                        from    cmdm.dim_mbr_basic t3
                        inner join  (
                                        select  mbr_id
                                                ,mbr_status_name
                                        from    cmdm.dim_mbr_basic
                                        where   ds = '${bizdate2}' --最新
                                        and     mbr_status_name = '有效'
                                    ) t4
                        on      t3.mbr_id = t4.mbr_id
                        where   ds = '${args5}' --1-7
                    ) b
            where   a.mbr_id = b.mbr_id
            and     b.mbr_level_code in (2,3,4)
            and     a.mbr_level_code < b.mbr_level_code
        ) temp1
left join   (
                select  mbr_id
                        ,count(distinct pos_id) as num1
                from    edw_prd.dwd_trd_pos_bill_di
                where   ds >= TO_CHAR(DATEADD(TO_DATE('${args5}','yyyymmdd'),-30,'dd'),'yyyymmdd')
                and     ds <= '${args5}'
                and     pay_status = 2
                and     store_type = '大陆'
                group by mbr_id
            ) temp2
on      temp1.mbr_id = temp2.mbr_id
left join   (
                select  mbr_id
                        ,count(distinct pos_id) as num
                from    edw_prd.dwd_trd_pos_bill_di
                where   ds >= 0
                and     pay_status = 2
                and     store_type = '大陆'
                group by mbr_id
            ) temp3
on      temp1.mbr_id = temp3.mbr_id
left join   (
                select  mbr_id
                        ,belong_store_name
                        ,belong_city_name
                from    edw_prd.dws_mbr_belong_df
                where   ds = '${args5}'
            ) temp4
on      temp1.mbr_id = temp4.mbr_id
left join   (
                select  mbr_id
                        ,rfm_type
                from    uds.ads_mbr_rfm_mi
                where   ms = '202308'
            ) temp5
on      temp1.mbr_id = temp5.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark IN ('2023.09银海升级礼','2023.09金海升级礼','2023.09黑海升级礼')
                        ) a
                where   rn = 1
            ) temp6
on      temp1.mbr_id = temp6.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark IN ('2023.09银海升级礼','2023.09金海升级礼','2023.09黑海升级礼')
                            and     is_hx = '已核销'
                        ) a
                where   rn = 1
            ) temp7
on      temp1.mbr_id = temp7.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark = '2023.08生日礼'
                        ) a
                where   rn = 1
            ) temp8
on      temp1.mbr_id = temp8.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark = '2023.08生日礼'
                            and     is_hx = '已核销'
                        ) a
                where   rn = 1
            ) temp9
on      temp1.mbr_id = temp9.mbr_id
left join 
(select 
    GET_JSON_OBJECT(value,'$.distinct_id')    as mbr_id 
from udi.src_shence_events_di
where concat(ys,ms,ds)>='${last15_day}'
and   concat(ys,ms,ds)<='${bizdate2}'
and GET_JSON_OBJECT(value,'$.event') = 'channelPageView'  --到店取消事件
group   by GET_JSON_OBJECT(value,'$.distinct_id') 
)t7
on   temp1.mbr_id = t7.mbr_id
union all
select  ds 升级日期
        ,CONCAT('A',temp1.mbr_id) 会员ID
        ,mbr_mobile 手机号
        ,'有效' 会员状态
        ,front_level 升级前等级
        ,back_level 升级后等级
        ,temp5.rfm_type RFM标签
        ,reg_time 注册时间
        ,mbr_name 姓名
        ,nick_name 昵称
        ,app_pnp_name 捞粉名
        ,belong_store_name 归属门店
        ,belong_city_name 归属城市
        ,num1 近30天消费次数
        ,num 历史总消费次数
        ,case   when temp6.mbr_id is not null then '领取升级礼'
                else '未领取升级礼'
        end as ctype1
        ,case   when temp7.mbr_id is not null then '核销升级礼'
                else '未核销升级礼'
        end as ctype2
        ,case   when temp8.mbr_id is not null then '领取生日礼'
                else '未领取生日礼'
        end as ctype4
        ,case   when temp9.mbr_id is not null then '核销生日礼'
                else '未核销生日礼'
        end as ctype5
        ,case   when t7.mbr_id is not null then '15天登录过APP'
                else '15天未登录过APP'
        end as is_log_15day
from    (
            select  b.ds
                    ,b.mbr_id
                    ,b.mbr_mobile
                    ,a.mbr_level_name as front_level
                    ,b.mbr_level_name as back_level
                    ,reg_time
                    ,mbr_name
                    ,app_pnp_name
                    ,nick_name
            from    (
                        select  t1.mbr_id
                                ,mbr_level_name
                                ,mbr_level_code
                        from    cmdm.dim_mbr_basic t1
                        inner join  (
                                        select  mbr_id
                                                ,mbr_status_name
                                        from    cmdm.dim_mbr_basic
                                        where   ds = '${bizdate2}'
                                        and     mbr_status_name = '有效'
                                    ) t2
                        on      t1.mbr_id = t2.mbr_id
                        where   ds = TO_CHAR(DATEADD(TO_DATE('${args6}','yyyymmdd'),-1,'dd'),'yyyymmdd')
                    ) a
            ,       (
                        select  ds
                                ,t3.mbr_id
                                ,mbr_level_name
                                ,mbr_level_code
                                ,mbr_mobile
                                ,reg_time
                                ,app_pnp_name
                                ,mbr_name
                                ,nick_name
                        from    cmdm.dim_mbr_basic t3
                        inner join  (
                                        select  mbr_id
                                                ,mbr_status_name
                                        from    cmdm.dim_mbr_basic
                                        where   ds = '${bizdate2}' --最新
                                        and     mbr_status_name = '有效'
                                    ) t4
                        on      t3.mbr_id = t4.mbr_id
                        where   ds = '${args6}' --1-7
                    ) b
            where   a.mbr_id = b.mbr_id
            and     b.mbr_level_code in (2,3,4)
            and     a.mbr_level_code < b.mbr_level_code
        ) temp1
left join   (
                select  mbr_id
                        ,count(distinct pos_id) as num1
                from    edw_prd.dwd_trd_pos_bill_di
                where   ds >= TO_CHAR(DATEADD(TO_DATE('${args6}','yyyymmdd'),-30,'dd'),'yyyymmdd')
                and     ds <= '${args6}'
                and     pay_status = 2
                and     store_type = '大陆'
                group by mbr_id
            ) temp2
on      temp1.mbr_id = temp2.mbr_id
left join   (
                select  mbr_id
                        ,count(distinct pos_id) as num
                from    edw_prd.dwd_trd_pos_bill_di
                where   ds >= 0
                and     pay_status = 2
                and     store_type = '大陆'
                group by mbr_id
            ) temp3
on      temp1.mbr_id = temp3.mbr_id
left join   (
                select  mbr_id
                        ,belong_store_name
                        ,belong_city_name
                from    edw_prd.dws_mbr_belong_df
                where   ds = '${args6}'
            ) temp4
on      temp1.mbr_id = temp4.mbr_id
left join   (
                select  mbr_id
                        ,rfm_type
                from    uds.ads_mbr_rfm_mi
                where   ms = '202308'
            ) temp5
on      temp1.mbr_id = temp5.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark IN ('2023.09银海升级礼','2023.09金海升级礼','2023.09黑海升级礼')
                        ) a
                where   rn = 1
            ) temp6
on      temp1.mbr_id = temp6.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark IN ('2023.09银海升级礼','2023.09金海升级礼','2023.09黑海升级礼')
                            and     is_hx = '已核销'
                        ) a
                where   rn = 1
            ) temp7
on      temp1.mbr_id = temp7.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark = '2023.08生日礼'
                        ) a
                where   rn = 1
            ) temp8
on      temp1.mbr_id = temp8.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark = '2023.08生日礼'
                            and     is_hx = '已核销'
                        ) a
                where   rn = 1
            ) temp9
on      temp1.mbr_id = temp9.mbr_id
left join 
(select 
    GET_JSON_OBJECT(value,'$.distinct_id')    as mbr_id 
from udi.src_shence_events_di
where concat(ys,ms,ds)>='${last15_day}'
and   concat(ys,ms,ds)<='${bizdate2}'
and GET_JSON_OBJECT(value,'$.event') = 'channelPageView'  --到店取消事件
group   by GET_JSON_OBJECT(value,'$.distinct_id') 
)t7
on   temp1.mbr_id = t7.mbr_id
union all
select  ds 升级日期
        ,CONCAT('A',temp1.mbr_id) 会员ID
        ,mbr_mobile 手机号
        ,'有效' 会员状态
        ,front_level 升级前等级
        ,back_level 升级后等级
        ,temp5.rfm_type RFM标签
        ,reg_time 注册时间
        ,mbr_name 姓名
        ,nick_name 昵称
        ,app_pnp_name 捞粉名
        ,belong_store_name 归属门店
        ,belong_city_name 归属城市
        ,num1 近30天消费次数
        ,num 历史总消费次数
        ,case   when temp6.mbr_id is not null then '领取升级礼'
                else '未领取升级礼'
        end as ctype1
        ,case   when temp7.mbr_id is not null then '核销升级礼'
                else '未核销升级礼'
        end as ctype2
        ,case   when temp8.mbr_id is not null then '领取生日礼'
                else '未领取生日礼'
        end as ctype4
        ,case   when temp9.mbr_id is not null then '核销生日礼'
                else '未核销生日礼'
        end as ctype5
        ,case   when t7.mbr_id is not null then '15天登录过APP'
                else '15天未登录过APP'
        end as is_log_15day
from    (
            select  b.ds
                    ,b.mbr_id
                    ,b.mbr_mobile
                    ,a.mbr_level_name as front_level
                    ,b.mbr_level_name as back_level
                    ,reg_time
                    ,mbr_name
                    ,app_pnp_name
                    ,nick_name
            from    (
                        select  t1.mbr_id
                                ,mbr_level_name
                                ,mbr_level_code
                        from    cmdm.dim_mbr_basic t1
                        inner join  (
                                        select  mbr_id
                                                ,mbr_status_name
                                        from    cmdm.dim_mbr_basic
                                        where   ds = '${bizdate2}'
                                        and     mbr_status_name = '有效'
                                    ) t2
                        on      t1.mbr_id = t2.mbr_id
                        where   ds = TO_CHAR(DATEADD(TO_DATE('${args7}','yyyymmdd'),-1,'dd'),'yyyymmdd')
                    ) a
            ,       (
                        select  ds
                                ,t3.mbr_id
                                ,mbr_level_name
                                ,mbr_level_code
                                ,mbr_mobile
                                ,reg_time
                                ,app_pnp_name
                                ,mbr_name
                                ,nick_name
                        from    cmdm.dim_mbr_basic t3
                        inner join  (
                                        select  mbr_id
                                                ,mbr_status_name
                                        from    cmdm.dim_mbr_basic
                                        where   ds = '${bizdate2}' --最新
                                        and     mbr_status_name = '有效'
                                    ) t4
                        on      t3.mbr_id = t4.mbr_id
                        where   ds = '${args7}' --1-7
                    ) b
            where   a.mbr_id = b.mbr_id
            and     b.mbr_level_code in (2,3,4)
            and     a.mbr_level_code < b.mbr_level_code
        ) temp1
left join   (
                select  mbr_id
                        ,count(distinct pos_id) as num1
                from    edw_prd.dwd_trd_pos_bill_di
                where   ds >= TO_CHAR(DATEADD(TO_DATE('${args7}','yyyymmdd'),-30,'dd'),'yyyymmdd')
                and     ds <= '${args7}'
                and     pay_status = 2
                and     store_type = '大陆'
                group by mbr_id
            ) temp2
on      temp1.mbr_id = temp2.mbr_id
left join   (
                select  mbr_id
                        ,count(distinct pos_id) as num
                from    edw_prd.dwd_trd_pos_bill_di
                where   ds >= 0
                and     pay_status = 2
                and     store_type = '大陆'
                group by mbr_id
            ) temp3
on      temp1.mbr_id = temp3.mbr_id
left join   (
                select  mbr_id
                        ,belong_store_name
                        ,belong_city_name
                from    edw_prd.dws_mbr_belong_df
                where   ds = '${args7}'
            ) temp4
on      temp1.mbr_id = temp4.mbr_id
left join   (
                select  mbr_id
                        ,rfm_type
                from    uds.ads_mbr_rfm_mi
                where   ms = '202308'
            ) temp5
on      temp1.mbr_id = temp5.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark IN ('2023.09银海升级礼','2023.09金海升级礼','2023.09黑海升级礼')
                        ) a
                where   rn = 1
            ) temp6
on      temp1.mbr_id = temp6.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark IN ('2023.09银海升级礼','2023.09金海升级礼','2023.09黑海升级礼')
                            and     is_hx = '已核销'
                        ) a
                where   rn = 1
            ) temp7
on      temp1.mbr_id = temp7.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark = '2023.08生日礼'
                        ) a
                where   rn = 1
            ) temp8
on      temp1.mbr_id = temp8.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark = '2023.08生日礼'
                            and     is_hx = '已核销'
                        ) a
                where   rn = 1
            ) temp9
on      temp1.mbr_id = temp9.mbr_id
left join 
(select 
    GET_JSON_OBJECT(value,'$.distinct_id')    as mbr_id 
from udi.src_shence_events_di
where concat(ys,ms,ds)>='${last15_day}'
and   concat(ys,ms,ds)<='${bizdate2}'
and GET_JSON_OBJECT(value,'$.event') = 'channelPageView'  --到店取消事件
group   by GET_JSON_OBJECT(value,'$.distinct_id') 
)t7
on   temp1.mbr_id = t7.mbr_id
-- 增加8-10天的逻辑 union all
UNION ALL 
select  ds 升级日期
        ,CONCAT('A',temp1.mbr_id) 会员ID
        ,mbr_mobile 手机号
        ,'有效' 会员状态
        ,front_level 升级前等级
        ,back_level 升级后等级
        ,temp5.rfm_type RFM标签
        ,reg_time 注册时间
        ,mbr_name 姓名
        ,nick_name 昵称
        ,app_pnp_name 捞粉名
        ,belong_store_name 归属门店
        ,belong_city_name 归属城市
        ,num1 近30天消费次数
        ,num 历史总消费次数
        ,case   when temp6.mbr_id is not null then '领取升级礼'
                else '未领取升级礼'
        end as ctype1
        ,case   when temp7.mbr_id is not null then '核销升级礼'
                else '未核销升级礼'
        end as ctype2
        ,case   when temp8.mbr_id is not null then '领取生日礼'
                else '未领取生日礼'
        end as ctype4
        ,case   when temp9.mbr_id is not null then '核销生日礼'
                else '未核销生日礼'
        end as ctype5
        ,case   when t7.mbr_id is not null then '15天登录过APP'
                else '15天未登录过APP'
        end as is_log_15day
from    (
            select  b.ds
                    ,b.mbr_id
                    ,b.mbr_mobile
                    ,a.mbr_level_name as front_level
                    ,b.mbr_level_name as back_level
                    ,reg_time
                    ,mbr_name
                    ,app_pnp_name
                    ,nick_name
            from    (
                        select  t1.mbr_id
                                ,mbr_level_name
                                ,mbr_level_code
                        from    cmdm.dim_mbr_basic t1
                        inner join  (
                                        select  mbr_id
                                                ,mbr_status_name
                                        from    cmdm.dim_mbr_basic
                                        where   ds = '${bizdate2}'
                                        and     mbr_status_name = '有效'
                                    ) t2
                        on      t1.mbr_id = t2.mbr_id
                        where   ds = TO_CHAR(DATEADD(TO_DATE('${args8}','yyyymmdd'),-1,'dd'),'yyyymmdd')
                    ) a
            ,       (
                        select  ds
                                ,t3.mbr_id
                                ,mbr_level_name
                                ,mbr_level_code
                                ,mbr_mobile
                                ,reg_time
                                ,app_pnp_name
                                ,mbr_name
                                ,nick_name
                        from    cmdm.dim_mbr_basic t3
                        inner join  (
                                        select  mbr_id
                                                ,mbr_status_name
                                        from    cmdm.dim_mbr_basic
                                        where   ds = '${bizdate2}' --最新
                                        and     mbr_status_name = '有效'
                                    ) t4
                        on      t3.mbr_id = t4.mbr_id
                        where   ds = '${args8}' --1-7
                    ) b
            where   a.mbr_id = b.mbr_id
            and     b.mbr_level_code in (2,3,4)
            and     a.mbr_level_code < b.mbr_level_code
        ) temp1
left join   (
                select  mbr_id
                        ,count(distinct pos_id) as num1
                from    edw_prd.dwd_trd_pos_bill_di
                where   ds >= TO_CHAR(DATEADD(TO_DATE('${args8}','yyyymmdd'),-30,'dd'),'yyyymmdd')
                and     ds <= '${args8}'
                and     pay_status = 2
                and     store_type = '大陆'
                group by mbr_id
            ) temp2
on      temp1.mbr_id = temp2.mbr_id
left join   (
                select  mbr_id
                        ,count(distinct pos_id) as num
                from    edw_prd.dwd_trd_pos_bill_di
                where   ds >= 0
                and     pay_status = 2
                and     store_type = '大陆'
                group by mbr_id
            ) temp3
on      temp1.mbr_id = temp3.mbr_id
left join   (
                select  mbr_id
                        ,belong_store_name
                        ,belong_city_name
                from    edw_prd.dws_mbr_belong_df
                where   ds = '${args8}'
            ) temp4
on      temp1.mbr_id = temp4.mbr_id
left join   (
                select  mbr_id
                        ,rfm_type
                from    uds.ads_mbr_rfm_mi
                where   ms = '202308'
            ) temp5
on      temp1.mbr_id = temp5.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark IN ('2023.09银海升级礼','2023.09金海升级礼','2023.09黑海升级礼')
                        ) a
                where   rn = 1
            ) temp6
on      temp1.mbr_id = temp6.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark IN ('2023.09银海升级礼','2023.09金海升级礼','2023.09黑海升级礼')
                            and     is_hx = '已核销'
                        ) a
                where   rn = 1
            ) temp7
on      temp1.mbr_id = temp7.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark = '2023.08生日礼'
                        ) a
                where   rn = 1
            ) temp8
on      temp1.mbr_id = temp8.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark = '2023.08生日礼'
                            and     is_hx = '已核销'
                        ) a
                where   rn = 1
            ) temp9
on      temp1.mbr_id = temp9.mbr_id
left join 
(select 
    GET_JSON_OBJECT(value,'$.distinct_id')    as mbr_id 
from udi.src_shence_events_di
where concat(ys,ms,ds)>='${last15_day}'
and   concat(ys,ms,ds)<='${bizdate2}'
and GET_JSON_OBJECT(value,'$.event') = 'channelPageView'  --到店取消事件
group   by GET_JSON_OBJECT(value,'$.distinct_id') 
)t7
on   temp1.mbr_id = t7.mbr_id
UNION ALL 
select  ds 升级日期
        ,CONCAT('A',temp1.mbr_id) 会员ID
        ,mbr_mobile 手机号
        ,'有效' 会员状态
        ,front_level 升级前等级
        ,back_level 升级后等级
        ,temp5.rfm_type RFM标签
        ,reg_time 注册时间
        ,mbr_name 姓名
        ,nick_name 昵称
        ,app_pnp_name 捞粉名
        ,belong_store_name 归属门店
        ,belong_city_name 归属城市
        ,num1 近30天消费次数
        ,num 历史总消费次数
        ,case   when temp6.mbr_id is not null then '领取升级礼'
                else '未领取升级礼'
        end as ctype1
        ,case   when temp7.mbr_id is not null then '核销升级礼'
                else '未核销升级礼'
        end as ctype2
        ,case   when temp8.mbr_id is not null then '领取生日礼'
                else '未领取生日礼'
        end as ctype4
        ,case   when temp9.mbr_id is not null then '核销生日礼'
                else '未核销生日礼'
        end as ctype5
        ,case   when t7.mbr_id is not null then '15天登录过APP'
                else '15天未登录过APP'
        end as is_log_15day
from    (
            select  b.ds
                    ,b.mbr_id
                    ,b.mbr_mobile
                    ,a.mbr_level_name as front_level
                    ,b.mbr_level_name as back_level
                    ,reg_time
                    ,mbr_name
                    ,app_pnp_name
                    ,nick_name
            from    (
                        select  t1.mbr_id
                                ,mbr_level_name
                                ,mbr_level_code
                        from    cmdm.dim_mbr_basic t1
                        inner join  (
                                        select  mbr_id
                                                ,mbr_status_name
                                        from    cmdm.dim_mbr_basic
                                        where   ds = '${bizdate2}'
                                        and     mbr_status_name = '有效'
                                    ) t2
                        on      t1.mbr_id = t2.mbr_id
                        where   ds = TO_CHAR(DATEADD(TO_DATE('${args9}','yyyymmdd'),-1,'dd'),'yyyymmdd')
                    ) a
            ,       (
                        select  ds
                                ,t3.mbr_id
                                ,mbr_level_name
                                ,mbr_level_code
                                ,mbr_mobile
                                ,reg_time
                                ,app_pnp_name
                                ,mbr_name
                                ,nick_name
                        from    cmdm.dim_mbr_basic t3
                        inner join  (
                                        select  mbr_id
                                                ,mbr_status_name
                                        from    cmdm.dim_mbr_basic
                                        where   ds = '${bizdate2}' --最新
                                        and     mbr_status_name = '有效'
                                    ) t4
                        on      t3.mbr_id = t4.mbr_id
                        where   ds = '${args9}' --1-7
                    ) b
            where   a.mbr_id = b.mbr_id
            and     b.mbr_level_code in (2,3,4)
            and     a.mbr_level_code < b.mbr_level_code
        ) temp1
left join   (
                select  mbr_id
                        ,count(distinct pos_id) as num1
                from    edw_prd.dwd_trd_pos_bill_di
                where   ds >= TO_CHAR(DATEADD(TO_DATE('${args9}','yyyymmdd'),-30,'dd'),'yyyymmdd')
                and     ds <= '${args9}'
                and     pay_status = 2
                and     store_type = '大陆'
                group by mbr_id
            ) temp2
on      temp1.mbr_id = temp2.mbr_id
left join   (
                select  mbr_id
                        ,count(distinct pos_id) as num
                from    edw_prd.dwd_trd_pos_bill_di
                where   ds >= 0
                and     pay_status = 2
                and     store_type = '大陆'
                group by mbr_id
            ) temp3
on      temp1.mbr_id = temp3.mbr_id
left join   (
                select  mbr_id
                        ,belong_store_name
                        ,belong_city_name
                from    edw_prd.dws_mbr_belong_df
                where   ds = '${args9}'
            ) temp4
on      temp1.mbr_id = temp4.mbr_id
left join   (
                select  mbr_id
                        ,rfm_type
                from    uds.ads_mbr_rfm_mi
                where   ms = '202308'
            ) temp5
on      temp1.mbr_id = temp5.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark IN ('2023.09银海升级礼','2023.09金海升级礼','2023.09黑海升级礼')
                        ) a
                where   rn = 1
            ) temp6
on      temp1.mbr_id = temp6.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark IN ('2023.09银海升级礼','2023.09金海升级礼','2023.09黑海升级礼')
                            and     is_hx = '已核销'
                        ) a
                where   rn = 1
            ) temp7
on      temp1.mbr_id = temp7.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark = '2023.08生日礼'
                        ) a
                where   rn = 1
            ) temp8
on      temp1.mbr_id = temp8.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark = '2023.08生日礼'
                            and     is_hx = '已核销'
                        ) a
                where   rn = 1
            ) temp9
on      temp1.mbr_id = temp9.mbr_id
left join 
(select 
    GET_JSON_OBJECT(value,'$.distinct_id')    as mbr_id 
from udi.src_shence_events_di
where concat(ys,ms,ds)>='${last15_day}'
and   concat(ys,ms,ds)<='${bizdate2}'
and GET_JSON_OBJECT(value,'$.event') = 'channelPageView'  --到店取消事件
group   by GET_JSON_OBJECT(value,'$.distinct_id') 
)t7
on   temp1.mbr_id = t7.mbr_id
UNION ALL 
select  ds 升级日期
        ,CONCAT('A',temp1.mbr_id) 会员ID
        ,mbr_mobile 手机号
        ,'有效' 会员状态
        ,front_level 升级前等级
        ,back_level 升级后等级
        ,temp5.rfm_type RFM标签
        ,reg_time 注册时间
        ,mbr_name 姓名
        ,nick_name 昵称
        ,app_pnp_name 捞粉名
        ,belong_store_name 归属门店
        ,belong_city_name 归属城市
        ,num1 近30天消费次数
        ,num 历史总消费次数
        ,case   when temp6.mbr_id is not null then '领取升级礼'
                else '未领取升级礼'
        end as ctype1
        ,case   when temp7.mbr_id is not null then '核销升级礼'
                else '未核销升级礼'
        end as ctype2
        ,case   when temp8.mbr_id is not null then '领取生日礼'
                else '未领取生日礼'
        end as ctype4
        ,case   when temp9.mbr_id is not null then '核销生日礼'
                else '未核销生日礼'
        end as ctype5
        ,case   when t7.mbr_id is not null then '15天登录过APP'
                else '15天未登录过APP'
        end as is_log_15day
from    (
            select  b.ds
                    ,b.mbr_id
                    ,b.mbr_mobile
                    ,a.mbr_level_name as front_level
                    ,b.mbr_level_name as back_level
                    ,reg_time
                    ,mbr_name
                    ,app_pnp_name
                    ,nick_name
            from    (
                        select  t1.mbr_id
                                ,mbr_level_name
                                ,mbr_level_code
                        from    cmdm.dim_mbr_basic t1
                        inner join  (
                                        select  mbr_id
                                                ,mbr_status_name
                                        from    cmdm.dim_mbr_basic
                                        where   ds = '${bizdate2}'
                                        and     mbr_status_name = '有效'
                                    ) t2
                        on      t1.mbr_id = t2.mbr_id
                        where   ds = TO_CHAR(DATEADD(TO_DATE('${args10}','yyyymmdd'),-1,'dd'),'yyyymmdd')
                    ) a
            ,       (
                        select  ds
                                ,t3.mbr_id
                                ,mbr_level_name
                                ,mbr_level_code
                                ,mbr_mobile
                                ,reg_time
                                ,app_pnp_name
                                ,mbr_name
                                ,nick_name
                        from    cmdm.dim_mbr_basic t3
                        inner join  (
                                        select  mbr_id
                                                ,mbr_status_name
                                        from    cmdm.dim_mbr_basic
                                        where   ds = '${bizdate2}' --最新
                                        and     mbr_status_name = '有效'
                                    ) t4
                        on      t3.mbr_id = t4.mbr_id
                        where   ds = '${args10}' --1-7
                    ) b
            where   a.mbr_id = b.mbr_id
            and     b.mbr_level_code in (2,3,4)
            and     a.mbr_level_code < b.mbr_level_code
        ) temp1
left join   (
                select  mbr_id
                        ,count(distinct pos_id) as num1
                from    edw_prd.dwd_trd_pos_bill_di
                where   ds >= TO_CHAR(DATEADD(TO_DATE('${args10}','yyyymmdd'),-30,'dd'),'yyyymmdd')
                and     ds <= '${args10}'
                and     pay_status = 2
                and     store_type = '大陆'
                group by mbr_id
            ) temp2
on      temp1.mbr_id = temp2.mbr_id
left join   (
                select  mbr_id
                        ,count(distinct pos_id) as num
                from    edw_prd.dwd_trd_pos_bill_di
                where   ds >= 0
                and     pay_status = 2
                and     store_type = '大陆'
                group by mbr_id
            ) temp3
on      temp1.mbr_id = temp3.mbr_id
left join   (
                select  mbr_id
                        ,belong_store_name
                        ,belong_city_name
                from    edw_prd.dws_mbr_belong_df
                where   ds = '${args10}'
            ) temp4
on      temp1.mbr_id = temp4.mbr_id
left join   (
                select  mbr_id
                        ,rfm_type
                from    uds.ads_mbr_rfm_mi
                where   ms = '202308'
            ) temp5
on      temp1.mbr_id = temp5.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark IN ('2023.09银海升级礼','2023.09金海升级礼','2023.09黑海升级礼')
                        ) a
                where   rn = 1
            ) temp6
on      temp1.mbr_id = temp6.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark IN ('2023.09银海升级礼','2023.09金海升级礼','2023.09黑海升级礼')
                            and     is_hx = '已核销'
                        ) a
                where   rn = 1
            ) temp7
on      temp1.mbr_id = temp7.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark = '2023.08生日礼'
                        ) a
                where   rn = 1
            ) temp8
on      temp1.mbr_id = temp8.mbr_id
left join   (
                select  distinct mbr_id
                from    (
                            select  *
                                    ,ROW_NUMBER() over (partition by coupon_code order by ds desc ) as rn
                            from    uds.ads_mbr_coupon_record_di
                            where   ds > 0
                            and     remark = '2023.08生日礼'
                            and     is_hx = '已核销'
                        ) a
                where   rn = 1
            ) temp9
on      temp1.mbr_id = temp9.mbr_id
left join 
(select 
    GET_JSON_OBJECT(value,'$.distinct_id')    as mbr_id 
from udi.src_shence_events_di
where concat(ys,ms,ds)>='${last15_day}'
and   concat(ys,ms,ds)<='${bizdate2}'
and GET_JSON_OBJECT(value,'$.event') = 'channelPageView'  --到店取消事件
group   by GET_JSON_OBJECT(value,'$.distinct_id') 
)t7
on   temp1.mbr_id = t7.mbr_id
;







select * from alg_prd_dev.level_0619_temp_new_new limit 100;
select 升级日期, count(*) from level_0619_temp_new_new group by 升级日期;
select  count(*) from level_0619_temp_new_new;
