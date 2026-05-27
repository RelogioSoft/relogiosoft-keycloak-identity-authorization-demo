# ADR-0003: Keep Business Authorization in Java 21 Lambda Handlers

## Status
Accepted

## Context

The demo already implements business authorization logic in Java 21 Lambdas with shared helper classes and tests.

## Decision

Keep the Java backend structure and align the repo around it instead of rewriting the runtime to match the starter's Node.js sample.

## Consequences

- Showcase alignment stays focused on packaging, delivery, and documentation
- Current endpoint semantics remain stable
- CI must continue to cover Maven build and unit tests
