"""API with planted contract bugs. augur's gate must find them.

Each endpoint is documented one way and behaves another:
  * GET /items/{item_id} is documented to return 200 with {id:int,name:str},
    but always returns an undocumented 500 (unhandled error path).
  * GET /health is documented to return 200 {status:str}, but returns a body
    that violates the declared schema (status as an int).
"""
from fastapi import FastAPI
from fastapi.responses import JSONResponse
from pydantic import BaseModel

app = FastAPI(title="augur-demo")


class Item(BaseModel):
    id: int
    name: str


class Health(BaseModel):
    status: str


@app.get("/items/{item_id}", response_model=Item)
def get_item(item_id: int):
    # BUG: documented 200 Item, actually an undocumented 500
    return JSONResponse(status_code=500, content={"detail": "boom"})


@app.get("/health", response_model=Health)
def health():
    # BUG: body violates the declared Health schema (status must be a string)
    return JSONResponse(status_code=200, content={"status": 123})
