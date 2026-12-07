"""The remediated twin — conforms to its own OpenAPI contract."""
from fastapi import FastAPI
from pydantic import BaseModel

app = FastAPI(title="augur-demo")


class Item(BaseModel):
    id: int
    name: str


class Health(BaseModel):
    status: str


@app.get("/items/{item_id}", response_model=Item)
def get_item(item_id: int) -> Item:
    return Item(id=item_id, name=f"item-{item_id}")


@app.get("/health", response_model=Health)
def health() -> Health:
    return Health(status="ok")
