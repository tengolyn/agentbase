# Structure: monorepo

Code layout for this repo. Strategy name in `.agents/structure`; enforced by `.agents/scripts/structure_check.sh` (part of `check_layout.sh`, so of Validate).

## Layout

```
apps/<app>/                  deployable unit (web, api, worker, cli)
  src/features/<feature>/    one user-facing capability: its UI, logic, data access, tests
    index.<ext>              the feature's public surface: the only file other code imports
  src/                       app shell outside features: entry point, routing, wiring, config
packages/<pkg>/              shared code used by 2+ apps (ui kit, domain types, clients, config)
```

- Root: workspace and tool config only (`package.json`, lockfile, `tsconfig.base.json`, CI). Source outside `apps/`, `packages/` and tooling dirs (`scripts/`, `tools/`, `docs/`) fails the check.

## Rules (hard)

- **Apps never import each other.** Shared code moves to `packages/`. Why: apps deploy independently.
- **Packages never import apps.** Why: dependencies point one way, apps → packages.
- **No relative import leaves its app or package** (`../../other-app/...`). Cross-unit imports use the package name. Why: the workspace tool sees the dependency.
- **Features import each other only through `index`** (`features/<g>`, never `features/<g>/internal`). Same for the app shell. Why: a feature's internals change freely.
- **New code goes in a feature.** A new capability = new `features/<feature>/`. Code used by 2+ features of one app goes in `src/shared/`; used by 2+ apps, in `packages/`. Why: one place to look per capability.
- Tests sit next to the code they test, inside the feature or package.

## Names

- `apps/<app>`, `packages/<pkg>`, `features/<feature>`: lowercase kebab-case, noun (`billing`, `auth`, `ui`).
- Workspace package names: `@<scope>/<pkg>` (scope in `AGENTS.md` Repo map).

## Check limits

- Checks quoted import paths (JS/TS, Vue, Svelte) and Python `from apps.x` imports. Imports of an app by package name are not caught: reviewer checks.
- More tooling dirs allowed to hold source: edit `allow_top` in `.agents/scripts/structure_check.sh` and list them here.
