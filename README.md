# MapReduce Simulator (Bash + Python)

Este script emula un **job Hadoop Streaming** en local con `mapper.py`, `reducer.py`.

## Uso

```bash
./run_job.sh data.jsonl M R mapper.py reducer.py
```

- data.jsonl: input (JSONL u otro texto).
- M: nº de mappers.
- R: nº de reducers.

## Ejemplo

```bash
./run_job.sh data.jsonl 2 2 mapper.py reducer.py
```

Salida en output/part-00000, output/part-00001, etc.
