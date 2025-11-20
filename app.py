from fastapi import FastAPI
from fastapi.responses import JSONResponse

app = FastAPI(title="Hello World API", version="1.0.0")


@app.get("/")
async def root():
    """
    Simple hello world endpoint
    """
    return JSONResponse(
        content={
            "message": "Hello World!",
            "status": "success"
        }
    )


@app.get("/health")
async def health_check():
    """
    Health check endpoint for AWS AppRunner
    """
    return JSONResponse(
        content={
            "status": "healthy"
        }
    )


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)

