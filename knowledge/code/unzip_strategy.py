##@resource_reference{"strategy_new.tar.gz"}
import sys, os, tarfile, io
# DataWorks PyODPS 节点中 o 是预置的 ODPS 客户端对象
# 通过 o.open_resource() 读取资源内容
with o.open_resource('strategy_new.tar.gz', mode='rb') as f:
    content = f.read()
# 解压到 /tmp 目录
with tarfile.open(fileobj=io.BytesIO(content), mode='r:gz') as tar:
    tar.extractall('/tmp/')
# 加入搜索路径
sys.path.insert(0, '/tmp/')
# 验证
try:
    from strategy_new.utils.date_utils import delta_date
    from strategy_new.config.loader import get_route_map
    print("OK: import 成功")
    print("路由品类：", list(get_route_map().keys()))
except Exception as e:
    print("FAIL:", e)
    import traceback
    traceback.print_exc()
# print("当前项目：", o.project)
# print("当前 endpoint：", o.endpoint)
# for r in o.list_resources():
#     print(r.name, r.type)