--odps sql 
--********************************************************************--
--创建时间:2025-11-25 20:49:28
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

set odps.sql.type.system.odps2 = true;
INSERT OVERWRITE TABLE argo_2.ods_jxc_pcm_pro_dish_df PARTITION (ds=${bizdate})
SELECT id, company_id, shop_id, dish_name, quick_code
		, dish_code, dish_short_code, introduction, dish_type_relate_id, print_out_type_id
		, is_remark, is_practice, is_taste, is_weigh, is_current_dish
		, enable, unit, dish_type, combo_dish_price, combo_member_price
		, consumption_rate, image_path_big, image_path_middle, image_path_small, description
		, version, create_time, creator_id, modify_time, modifier_id
		, start_time, stop_time, qr_code, sort_no, remark
		, relate_id, dr, ts, weight, is_gift
		, is_discount, sale_manner, combo_for_psnnum, dish_out_type_id, fresh_time
		, is_cook, is_time_food, is_contain_pot, image_path_plane, i18n
		, display, dish_another_name, is_scan_order_show, is_show_top, print_sort_no
		, is_market_show, start_num, is_dine, is_takeout, is_takeaway
		, etl_flag, etl_date, etl_time, country
FROM(SELECT id, company_id, shop_id, dish_name, quick_code
			, dish_code, dish_short_code, introduction, dish_type_relate_id, print_out_type_id
			, is_remark, is_practice, is_taste, is_weigh, is_current_dish
			, enable, unit, dish_type, combo_dish_price, combo_member_price
			, consumption_rate, image_path_big, image_path_middle, image_path_small, description
			, version, create_time, creator_id, modify_time, modifier_id
			, start_time, stop_time, qr_code, sort_no, remark
			, relate_id, dr, ts, weight, is_gift
			, is_discount, sale_manner, combo_for_psnnum, dish_out_type_id, fresh_time
			, is_cook, is_time_food, is_contain_pot, image_path_plane, i18n
			, display, dish_another_name, is_scan_order_show, is_show_top, print_sort_no
			, is_market_show, start_num, is_dine, is_takeout, is_takeaway
			, etl_flag, etl_date, etl_time, country
			, ROW_NUMBER() OVER(PARTITION BY id ORDER BY ts DESC) rn
	FROM(
		SELECT id, company_id, shop_id, dish_name, quick_code
			, dish_code, dish_short_code, introduction, dish_type_relate_id, print_out_type_id
			, is_remark, is_practice, is_taste, is_weigh, is_current_dish
			, enable, unit, dish_type, combo_dish_price, combo_member_price
			, consumption_rate, image_path_big, image_path_middle, image_path_small, description
			, version, create_time, creator_id, modify_time, modifier_id
			, start_time, stop_time, qr_code, sort_no, remark
			, relate_id, dr, ts, weight, is_gift
			, is_discount, sale_manner, combo_for_psnnum, dish_out_type_id, fresh_time
			, is_cook, is_time_food, is_contain_pot, image_path_plane, i18n
			, display, dish_another_name, is_scan_order_show, is_show_top, print_sort_no
			, is_market_show, start_num, is_dine, is_takeout, is_takeaway
			, 'A' AS etl_flag, ${bizdate} AS etl_date, getdate() AS etl_time,country
		FROM udi.src_jxc_pcm_pro_dish_df
		WHERE ds = ${bizdate}
		-- UNION
		-- SELECT id, company_id, shop_id, dish_name, quick_code
		-- 	, dish_code, dish_short_code, introduction, dish_type_relate_id, print_out_type_id
		-- 	, is_remark, is_practice, is_taste, is_weigh, is_current_dish
		-- 	, enable_bi, unit, dish_type, combo_dish_price, combo_member_price
		-- 	, consumption_rate, image_path_big, image_path_middle, image_path_small, description
		-- 	, version, create_time, creator_id, modify_time, modifier_id
		-- 	, start_time, stop_time, qr_code, sort_no, remark
		-- 	, relate_id, dr, ts, weight, is_gift
		-- 	, is_discount, sale_manner, combo_for_psnnum, dish_out_type_id, fresh_time
		-- 	, is_cook, is_time_food, is_contain_pot, image_path_plane, i18n
		-- 	, display, dish_another_name, is_scan_order_show, is_show_top, print_sort_no
		-- 	, is_market_show, start_num, is_dine, is_takeout, is_takeaway
		-- 	, 'A' AS etl_flag, ${bizdate} AS etl_date, getdate() AS etl_time,country
		-- FROM udi.src_pcm_ex_pro_dish_df
		-- WHERE ds = ${bizdate}
	)T01
)T02
WHERE rn = 1;



