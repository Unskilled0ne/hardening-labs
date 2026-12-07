# augur runner: FastAPI apps + Schemathesis, pinned for reproducibility.
FROM python:3.12-slim

WORKDIR /augur
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY api/ ./api/
COPY tests/ ./tests/
ENV PYTHONPATH=/augur
RUN chmod +x tests/run_contract.sh
CMD ["bash", "tests/run_contract.sh"]
