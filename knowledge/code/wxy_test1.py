import sys
import time

# 获取任务编号作为参数
task_id = sys.argv[1]
print(f"Task1 {task_id} started.")
# 模拟任务执行时间
time.sleep(20)
print(f"Task1 {task_id} finished.")