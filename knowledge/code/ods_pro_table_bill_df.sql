--@exclude_input=alg_prd.ods_pos_pro_table_bill_df
--odps sql 
--********************************************************************--
--创建时间:2023-06-01 16:07:01
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


INSERT OVERWRITE TABLE alg_prd.ods_pro_table_bill_df PARTITION (ds=${bizdate})
SELECT    if(a.id is null,b.id                  ,a.id                       ) AS id
  ,if(a.id is null,b.company_id          ,a.company_id               ) AS company_id
  ,if(a.id is null,b.shop_id             ,a.shop_id                  ) AS shop_id
  ,if(a.id is null,b.table_id            ,a.table_id                 ) AS table_id
  ,if(a.id is null,b.table_no            ,a.table_no                 ) AS table_no
  ,if(a.id is null,b.order_id            ,a.order_id                 ) AS order_id
  ,if(a.id is null,b.schedule_name_id    ,a.schedule_name_id         ) AS schedule_name_id
  ,if(a.id is null,b.waiter_id           ,a.waiter_id                ) AS waiter_id
  ,if(a.id is null,b.close_bill_waiter_id,a.close_bill_waiter_id     ) AS close_bill_waiter_id
  ,if(a.id is null,b.discount_waiter_id  ,a.discount_waiter_id       ) AS discount_waiter_id
  ,if(a.id is null,b.person_num          ,a.person_num               ) AS person_num
  ,if(a.id is null,b.bill_origin_money   ,a.bill_origin_money        ) AS bill_origin_money
  ,if(a.id is null,b.bill_money          ,a.bill_money               ) AS bill_money
  ,if(a.id is null,b.dish_money          ,a.dish_money               ) AS dish_money
  ,if(a.id is null,b.account_money       ,a.account_money            ) AS account_money
  ,if(a.id is null,b.service_charge      ,a.service_charge           ) AS service_charge
  ,if(a.id is null,b.discount_money      ,a.discount_money           ) AS discount_money
  ,if(a.id is null,b.allowance_money     ,a.allowance_money          ) AS allowance_money
  ,if(a.id is null,b.ignore_money        ,a.ignore_money             ) AS ignore_money
  ,if(a.id is null,b.free_charge_money   ,a.free_charge_money        ) AS free_charge_money
  ,if(a.id is null,b.gift_dish_money     ,a.gift_dish_money          ) AS gift_dish_money
  ,if(a.id is null,b.retreat_dish_money  ,a.retreat_dish_money       ) AS retreat_dish_money
  ,if(a.id is null,b.coupon_money        ,a.coupon_money             ) AS coupon_money
  ,if(a.id is null,b.points_money        ,a.points_money             ) AS points_money
  ,if(a.id is null,b.reduce_money        ,a.reduce_money             ) AS reduce_money
  ,if(a.id is null,b.member_id           ,a.member_id                ) AS member_id
  ,if(a.id is null,b.sales_mode          ,a.sales_mode               ) AS sales_mode
  ,if(a.id is null,b.create_time         ,a.create_time              ) AS create_time
  ,if(a.id is null,b.bill_remark         ,a.bill_remark              ) AS bill_remark
  ,if(a.id is null,b.is_print            ,a.is_print                 ) AS is_print
  ,if(a.id is null,b.print_num           ,a.print_num                ) AS print_num
  ,if(a.id is null,b.points_add          ,a.points_add               ) AS points_add
  ,if(a.id is null,b.points_use          ,a.points_use               ) AS points_use
  ,if(a.id is null,b.coupon_add          ,a.coupon_add               ) AS coupon_add
  ,if(a.id is null,b.coupon_use          ,a.coupon_use               ) AS coupon_use
  ,if(a.id is null,b.coupon_discount     ,a.coupon_discount          ) AS coupon_discount
  ,if(a.id is null,b.combine_table_status,a.combine_table_status     ) AS combine_table_status
  ,if(a.id is null,b.parent_id           ,a.parent_id                ) AS parent_id
  ,if(a.id is null,b.modify_time         ,a.modify_time              ) AS modify_time
  ,if(a.id is null,b.bill_no             ,a.bill_no                  ) AS bill_no
  ,if(a.id is null,b.schedule_name       ,a.schedule_name            ) AS schedule_name
  ,if(a.id is null,b.old_num             ,a.old_num                  ) AS old_num
  ,if(a.id is null,b.child_num           ,a.child_num                ) AS child_num
  ,if(a.id is null,b.busi_table_num      ,a.busi_table_num           ) AS busi_table_num
  ,if(a.id is null,b.bill_status         ,a.bill_status              ) AS bill_status
  ,if(a.id is null,b.reserve_bill_no     ,a.reserve_bill_no          ) AS reserve_bill_no
  ,if(a.id is null,b.pre_order_no        ,a.pre_order_no             ) AS pre_order_no
  ,if(a.id is null,b.queue_num           ,a.queue_num                ) AS queue_num
  ,if(a.id is null,b.open_time           ,a.open_time                ) AS open_time
  ,if(a.id is null,b.order_time          ,a.order_time               ) AS order_time
  ,if(a.id is null,b.offer_time          ,a.offer_time               ) AS offer_time
  ,if(a.id is null,b.confirm_bill_time   ,a.confirm_bill_time        ) AS confirm_bill_time
  ,if(a.id is null,b.pay_status          ,a.pay_status               ) AS pay_status
  ,if(a.id is null,b.bill_time           ,a.bill_time                ) AS bill_time
  ,if(a.id is null,b.clear_time          ,a.clear_time               ) AS clear_time
  ,if(a.id is null,b.busi_date           ,a.busi_date                ) AS busi_date
  ,if(a.id is null,b.table_message       ,a.table_message            ) AS table_message
  ,if(a.id is null,b.table_split_no      ,a.table_split_no           ) AS table_split_no
  ,if(a.id is null,b.is_sync             ,a.is_sync                  ) AS is_sync
  ,if(a.id is null,b.dr                  ,a.dr                       ) AS dr
  ,if(a.id is null,b.ts                  ,a.ts                       ) AS ts
  ,if(a.id is null,b.is_daily_summary    ,a.is_daily_summary         ) AS is_daily_summary
  ,if(a.id is null,b.gift_card_money     ,a.gift_card_money          ) AS gift_card_money
  ,if(a.id is null,b.open_table_source   ,a.open_table_source        ) AS open_table_source
  ,if(a.id is null,b.server_id           ,a.server_id                ) AS server_id
  ,if(a.id is null,b.table_bill_alias    ,a.table_bill_alias         ) AS table_bill_alias
  ,if(a.id is null,b.is_aa               ,a.is_aa                    ) AS is_aa
  ,if(a.id is null,b.aa_type             ,a.aa_type                  ) AS aa_type
  ,if(a.id is null,b.is_confirm          ,a.is_confirm               ) AS is_confirm
  ,if(a.id is null,b.lang_type           ,a.lang_type                ) AS lang_type
  ,if(a.id is null,b.language_id         ,a.language_id              ) AS language_id
  ,if(a.id is null,b.table_money         ,a.table_money              ) AS table_money
  ,if(a.id is null,b.taxation_money      ,a.taxation_money           ) AS taxation_money
  ,if(a.id is null,b.is_receipt          ,a.is_receipt               ) AS is_receipt
  ,if(a.id is null,b.bar_counter_no      ,a.bar_counter_no           ) AS bar_counter_no
  ,if(a.id is null,b.duty_free           ,a.duty_free                ) AS duty_free
  ,if(a.id is null,b.duty_free_remark    ,a.duty_free_remark         ) AS duty_free_remark
  ,if(a.id is null,b.drinks_taxation     ,a.drinks_taxation          ) AS drinks_taxation
  ,if(a.id is null,b.resale_taxation     ,a.resale_taxation          ) AS resale_taxation
  ,if(a.id is null,b.instant_taxation    ,a.instant_taxation         ) AS instant_taxation
FROM(
    SELECT
        *
     FROM alg_prd.src_pro_table_bill_di
     WHERE   ds = '${bizdate}' 
    )a
FULL OUTER JOIN(
    SELECT
        *
     FROM alg_prd.ods_pro_table_bill_df
     WHERE   ds = '${yesterday}' 
)b
ON a.id = b.id;