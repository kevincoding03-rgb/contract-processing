"""启动时自动清空云端历史记录。

注意：直接调用 supabase_client 而非 HTTP API，因为本脚本在后端 uvicorn
启动之前执行，此时 http://localhost:8000 还不可用。
"""
import sys
import os

# 确保能 import 到 services 模块（脚本从 backend 目录运行）
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

try:
    from services.supabase_client import delete_all_records, supabase
    if supabase is None:
        print("  Supabase 未配置，跳过清空历史记录")
    else:
        count = delete_all_records()
        print(f"  已清空 {count} 条历史记录")
except Exception as e:
    print(f"  清空历史记录失败: {e}")
    print("  历史记录将在下次启动时重试清空")
