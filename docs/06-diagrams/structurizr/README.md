# Structurizr C4 Model

This directory contains the [Structurizr DSL](https://structurizr.com/dsl) workspace for the Keycloak Identity & Authorization Demo.

## Views defined

| View | Description |
|---|---|
| `systemContext` | Showcase system in context with the browser user |
| `container` | Frontend, Keycloak, API, and PostgreSQL containers |

## Rendering

### Option A — Structurizr Lite

```bash
docker pull structurizr/lite
docker run -it --rm -p 8080:8080 \
  -v $(pwd)/docs/06-diagrams/structurizr:/usr/local/structurizr \
  structurizr/lite
```

Open `http://localhost:8080`.

### Option B — Structurizr CLI export

```bash
docker pull structurizr/cli
docker run --rm \
  -v $(pwd)/docs/06-diagrams/structurizr:/usr/local/structurizr \
  structurizr/cli export \
  -workspace /usr/local/structurizr/workspace.dsl \
  -format png \
  -output /usr/local/structurizr/output
```

## Related

- [Diagram Index](../README.md)
- [Solution Architecture](../../02-architecture/solution-architecture.md)
