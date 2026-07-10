import os
from fastapi import FastAPI, UploadFile, File, Form, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse, JSONResponse
from fastapi.staticfiles import StaticFiles
from mangum import Mangum
from pydantic import BaseModel
from typing import List, Optional
from starlette.exceptions import HTTPException as StarletteHTTPException
import httpx

from services.file_parser import parse_file
from services.ai_service import analyze_contract, analyze_image, analyze_text_and_images, chat
from services.supabase_client import save_analysis_record, get_analysis_history, get_analysis_by_id, delete_all_records, supabase

app = FastAPI(title="法律文书智能处理平台 API", version="1.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/api/health")
async def health_check():
    return {"status": "ok", "service": "法律文书智能处理平台"}


@app.post("/api/analyze")
async def analyze_file(
    file: UploadFile = File(...),
    user_id: str = Form(default="anonymous"),
):
    if not file.filename:
        raise HTTPException(status_code=400, detail="文件名不能为空")

    allowed_ext = {"txt", "pdf", "docx", "jpg", "jpeg", "png", "gif", "bmp", "webp"}
    ext = file.filename.rsplit(".", 1)[-1].lower() if "." in file.filename else ""
    if ext not in allowed_ext:
        raise HTTPException(status_code=400, detail=f"不支持的文件格式: .{ext}，仅支持 txt、pdf、docx、jpg、png、gif、bmp、webp")

    image_ext = {"jpg", "jpeg", "png", "gif", "bmp", "webp"}

    content = await file.read()
    if len(content) > 10 * 1024 * 1024:
        raise HTTPException(status_code=400, detail="文件大小不能超过 10MB")

    if ext in image_ext:
        # 图片文件：使用视觉模型直接分析
        try:
            result = await analyze_image(content, file.filename)
        except httpx.HTTPStatusError as e:
            raise HTTPException(status_code=502, detail=f"视觉模型请求失败: {e.response.status_code}，请确保已安装视觉模型（如 minicpm-v）")
        except httpx.RequestError as e:
            raise HTTPException(status_code=502, detail=f"视觉模型连接失败: {str(e)}")
    else:
        # 文档文件：提取文字 + 内嵌图片，再做法律分析
        try:
            parsed = parse_file(file.filename, content)
        except ValueError as e:
            raise HTTPException(status_code=400, detail=str(e))

        contract_text = parsed.get("text", "")
        images = parsed.get("images", [])

        if not contract_text.strip() and not images:
            raise HTTPException(status_code=400, detail="文件内容为空（无文字、无图片），无法分析")

        try:
            if images:
                # 有内嵌图片：文字 + 图片 OCR 合并后再分析
                result = await analyze_text_and_images(contract_text, images)
            else:
                # 纯文字文档：直接分析
                result = await analyze_contract(contract_text)
        except httpx.HTTPStatusError as e:
            detail = e.response.text if hasattr(e.response, "text") else e.response.status_code
            raise HTTPException(status_code=502, detail=f"AI 模型请求失败: {detail}")
        except httpx.RequestError as e:
            raise HTTPException(status_code=502, detail=f"AI 模型连接失败: {str(e)}")

    # 尝试保存到 Supabase（如果已配置）
    record = None
    try:
        record = save_analysis_record(user_id, file.filename, result)
    except Exception:
        pass  # Supabase 未配置时静默跳过

    return {
        "filename": file.filename,
        "analysis": result,
        "record_id": record["id"] if record else None,
    }


class ChatMessage(BaseModel):
    role: str
    content: str


class ChatRequest(BaseModel):
    messages: List[ChatMessage]
    context: Optional[str] = ""
    user_id: str = "anonymous"


@app.post("/api/chat")
async def chat_endpoint(req: ChatRequest):
    """多轮对话问答。前端把完整对话历史发来，后端无状态。"""
    if not req.messages:
        raise HTTPException(status_code=400, detail="消息不能为空")

    # 转成普通 dict 列表交给 ai_service
    messages = [{"role": m.role, "content": m.content} for m in req.messages]

    try:
        answer = await chat(messages, context_text=req.context or "")
    except httpx.HTTPStatusError as e:
        detail = e.response.text if hasattr(e.response, "text") else e.response.status_code
        raise HTTPException(status_code=502, detail=f"AI 模型请求失败: {detail}")
    except httpx.RequestError as e:
        raise HTTPException(status_code=502, detail=f"AI 模型连接失败: {str(e)}")

    return {"answer": answer}


@app.get("/api/history/{user_id}")
async def history(user_id: str, limit: int = 20):
    try:
        records = get_analysis_history(user_id, limit)
        return {"records": records}
    except (RuntimeError, ValueError) as e:
        return {"records": [], "message": "Supabase 未配置，历史记录功能不可用"}
    except Exception as e:
        # 未配置或网络连接异常（SSL/超时等）时降级为空列表，不影响主功能
        if supabase is None or _is_supabase_unavailable(e):
            return {"records": [], "message": "Supabase 暂时不可用，历史记录功能不可用"}
        raise HTTPException(status_code=500, detail=f"查询历史记录失败: {str(e)}")


@app.get("/api/record/{record_id}")
async def get_record(record_id: str):
    try:
        record = get_analysis_by_id(record_id)
    except (RuntimeError, ValueError):
        raise HTTPException(status_code=503, detail="Supabase 未配置，记录查询功能不可用")
    except Exception as e:
        if _is_supabase_unavailable(e):
            raise HTTPException(status_code=503, detail="Supabase 暂时不可用，记录查询功能不可用")
        raise HTTPException(status_code=500, detail=f"查询记录失败: {str(e)}")
    if not record:
        raise HTTPException(status_code=404, detail="记录不存在")
    return record


@app.delete("/api/clear-history")
async def clear_history():
    """关闭后端前清空所有历史记录。"""
    try:
        count = delete_all_records()
        return {"cleared": count}
    except (RuntimeError, ValueError):
        return {"cleared": 0, "message": "Supabase 未配置，无需清理"}
    except Exception as e:
        if _is_supabase_unavailable(e):
            return {"cleared": 0, "message": "Supabase 暂时不可用，跳过清理"}
        raise HTTPException(status_code=500, detail=f"清理失败: {str(e)}")


# ===== 托管前端构建产物（单端口模式）=====
# 前端 dist 由后端直接提供静态服务，前端用相对路径 /api/* 直连后端，
# 无需 Node.js 运行时，也无需双端口。访问 http://localhost:8000 即可打开页面。
# 所有 /api/* 路由在上面已定义，会优先于该 mount 匹配。


def _is_supabase_unavailable(exc: Exception) -> bool:
    """判断异常是否属于 Supabase 未配置或网络不可达（SSL/超时/连接错误）。
    这类异常应降级处理，不影响主要的合同分析功能。"""
    msg = str(exc).lower()
    keywords = ("supabase", "ssl", "timeout", "timed out", "connection",
                "eof", "unreachable", "refused", "reset", "broken pipe")
    return any(k in msg for k in keywords)


_frontend_dist = os.path.join(
    os.path.dirname(os.path.dirname(os.path.dirname(__file__))),
    "frontend", "dist"
)
_index_html = os.path.join(_frontend_dist, "index.html") if os.path.isdir(_frontend_dist) else None

if os.path.isdir(_frontend_dist):
    app.mount("/", StaticFiles(directory=_frontend_dist, html=True), name="frontend")


@app.exception_handler(StarletteHTTPException)
async def spa_fallback(request: Request, exc: StarletteHTTPException):
    """SPA 回退：前端使用 BrowserRouter，直接访问 /chat、/history 等客户端路由
    时后端会 404。这里对非 /api/* 的 GET 404 返回 index.html，交由前端路由处理；
    /assets/* 等静态资源 404 返回真 404，避免把 HTML 当 JS 执行导致语法错误。"""
    if (
        exc.status_code == 404
        and request.method == "GET"
        and not request.url.path.startswith("/api")
        and not request.url.path.startswith("/assets")
        and _index_html
        and os.path.exists(_index_html)
    ):
        return FileResponse(_index_html)
    return JSONResponse({"detail": exc.detail}, status_code=exc.status_code)


handler = Mangum(app)
