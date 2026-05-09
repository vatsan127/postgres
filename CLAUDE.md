# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

A personal learning workspace for PostgreSQL and SQL. Not a production codebase. The user is learning by reading conceptual notes and topic summaries — not through hands-on exercises. Keep things simple; don't add practice scaffolding unless asked.

## Layout (each folder is intentional, not redundant)

- `db/` — schema + seed for a small social-network sample DB (`users`, `posts`, `follows`, `likes`, `comments`).
- `concepts/` — eight numbered theory notes. **Reading order matters** for 01–07 (PG vs MySQL → MVCC → heap/blocks/tuples → secondary indexes → IOT → Uber case study → decision heuristic). 08 (subqueries) is a SQL-construct addendum.
- `notes/` — sixteen topic study notes. `notes/INDEX.md` is the map.
- `cheatsheets/` — quick reference for psql, SQL syntax, types, EXPLAIN.

## Key conventions

- Sample DB is **a social network** — users, posts, follows, likes, comments. Some notes use a **photo-sharing** schema (`users`, `photos`, `comments`, `likes`) in their examples; that's a deliberate choice from the original course material the notes were derived from. The `db/schema.sql` is the social-network analog.
- The user has Postgres running already (no Docker setup in this repo).
- Connection details live in `.env` (gitignored). `.env.example` is the template.

## Common tasks

- **Add a new note** — put it in `notes/`, add a row to `notes/INDEX.md`, link from any related concept file.
- **Add a new concept** — put it in `concepts/`, renumber existing files only if necessary (mention in chat first), add to `concepts/INDEX.md`.
- **Reset DB** — `./db/reset.ps1` (loads `.env`, runs `schema.sql` then `seed.sql`).

## What NOT to do

- Don't add testing/build/lint tooling — there's no app code, just SQL and markdown.
- Don't refactor the folder structure without checking with the user. The split between `concepts/` (theory), `notes/` (topic summaries), and `cheatsheets/` (quick ref) is deliberate.
- Don't add hands-on exercises, query practice folders, or design-exercise scaffolding. The user removed those intentionally — this is a reference/reading workspace.
- Don't commit `.env`. It's gitignored.

## When the user asks conceptual questions

Don't write code or open the repo unless the question is repo-shaped. The user often asks "explain X" mid-session. Answer in chat; offer to add it to `concepts/` or `notes/` only if they say so, or if it's clearly a fit for the existing learning track.
