# argo_2.src_pro_dish_image_df

## 来源任务
- `knowledge/code/src_pro_dish_image_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` |  |
| `bus_id` | `BIGINT` | 业务id，默认=id |
| `dish_relate_id` | `STRING` | 菜品关联ID |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `dish_type` | `BIGINT` | 1=普通菜品 2=锅底 |
| `shop_id` | `STRING` | 门店id |
| `image_version` | `BIGINT` | 图片版本：1=老图，2=新图 |
| `image_path_big` | `STRING` | 大图 |
| `image_path_middle` | `STRING` | 中图 |
| `image_path_small` | `STRING` | 小图 |
| `list_image` | `STRING` | 新ui列表图 |
| `detail_image` | `STRING` | 新ui详情图 |
| `detail_video` | `STRING` | 新ui详情视频 |
| `dr` | `STRING` | 删除标识N有效Y无效 |
| `gmt_create` | `TIMESTAMP` | 创建时间 |
| `gmt_modified` | `TIMESTAMP` | 修改时间 |
| `creater` | `STRING` | 创建人工号 |
| `modifier` | `STRING` | 修改人工号 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
