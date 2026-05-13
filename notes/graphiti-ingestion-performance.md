# Graphiti Ingestion Performance Notes

## Summary

Graphiti `add_episode` and `add_episode_bulk` can be slow because ingestion is
not a simple database insert. Each episode may trigger several expensive steps:

- LLM-based node extraction
- LLM-based edge extraction
- Embedding generation
- Entity deduplication and resolution
- Edge resolution
- Temporal fact invalidation
- Graph database writes

The cost grows with the number of chunks, the complexity of the ontology, the
selected model, provider rate limits, and the size of the existing graph.

## Relevant GitHub Findings

### 1. Bulk ingestion can still be very slow

Issue: https://github.com/getzep/graphiti/issues/1262

Reported behavior:

- `add_episode_bulk` ingested 100 records in about 1 hour.
- Average latency was around 36 seconds per record.
- `SEMAPHORE_LIMIT=1` made processing mostly sequential.
- Deduplication and edge resolution added significant overhead.

Main takeaway:

Bulk ingestion does not remove the LLM, embedding, deduplication, and resolution
costs. If concurrency is too low, ingestion becomes extremely slow.

### 2. Deduplication can scale poorly as the graph grows

Issue: https://github.com/getzep/graphiti/issues/1275

Reported behavior:

- `resolve_extracted_nodes` may send many existing graph nodes to the LLM for
  deduplication.
- As the graph grows, the prompt grows too.
- This can cause slower ingestion and eventually max token failures.

Main takeaway:

Episode ingestion can become slower over time because each new episode may need
to resolve entities against a larger existing graph.

### 3. Each episode can trigger multiple LLM calls

Issue: https://github.com/getzep/graphiti/issues/1193

Reported behavior:

- A single activity can trigger multiple LLM and embedding calls.
- Users with known structured data want to bypass Graphiti's internal LLM
  extraction pipeline.

Main takeaway:

Graphiti is optimized for automatic knowledge extraction, but that makes it
costly and slow when the desired graph structure is already known.

### 4. Users ask for ingestion without LLM extraction

Issue: https://github.com/getzep/graphiti/issues/1299

Reported behavior:

- LLM extraction can be overkill for already structured relational data.
- Users want a deterministic way to add pre-linked data without extraction.

Main takeaway:

There is demand for a lower-level ingestion path that avoids repeated LLM work,
but this is not the default `add_episode` behavior.

### 5. Stalls and retries can happen during extraction

Issue: https://github.com/getzep/graphiti/issues/871

Reported behavior:

- Adding many text sections as episodes caused invalid JSON and index errors.
- Invalid JSON responses caused retries and stalls.

Main takeaway:

LLM structured output failures can make ingestion appear frozen or much slower.

## Graphiti Documentation Note

Graphiti documents that ingestion concurrency is intentionally limited to avoid
LLM provider rate limits.

Relevant setting:

```bash
SEMAPHORE_LIMIT=10
```

If the LLM provider allows more throughput, increasing this value can improve
episode ingestion performance.

Example:

```bash
export SEMAPHORE_LIMIT=20
```

If the provider returns `429` rate limit errors, lower the value.

## Likely Causes In This Project

For fiction/philosophy book ingestion, the likely bottlenecks are:

- Many text chunks
- Custom entity and edge types
- LLM extraction per chunk
- LLM deduplication against a growing graph
- Edge resolution
- OpenAI rate limits
- Low `SEMAPHORE_LIMIT`
- Slower reasoning models

## Practical Mitigations

- Use larger chunks to reduce the number of episodes.
- Use `add_episode_bulk` instead of sequential `add_episode` where possible.
- Increase `SEMAPHORE_LIMIT` if OpenAI rate limits allow it.
- Use a faster extraction model for ingestion.
- Keep the ontology small at first.
- Avoid too many custom edge types until ingestion behavior is understood.
- Prefer `reasoning="low"` instead of invalid or expensive reasoning settings.
- Watch logs for retries, invalid JSON, or max token errors.

## References

- Graphiti repository: https://github.com/getzep/graphiti
- Slow bulk ingestion: https://github.com/getzep/graphiti/issues/1262
- Deduplication scaling issue: https://github.com/getzep/graphiti/issues/1275
- Lower LLM cost discussion: https://github.com/getzep/graphiti/issues/1193
- Ingestion without LLM extraction: https://github.com/getzep/graphiti/issues/1299
- Add episode stalls/errors: https://github.com/getzep/graphiti/issues/871
