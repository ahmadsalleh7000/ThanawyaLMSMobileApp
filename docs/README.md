# Tebyan mobile discovery and planning

Analysis date: 29 November 2026. Scope: the Laravel backend and React frontend at discovery. That phase produced documentation only. The subsequently requested Flutter foundation is now implemented; see [architecture decisions](ARCHITECTURE.md) and [foundation verification](FOUNDATION_IMPLEMENTATION.md). Final release scope and backend integrations remain later work.

The existing LMS provides most of the application services needed by a mobile client. The principal integration work is preserving its access rules, adapting browser navigation and media behavior, and stabilizing contracts for mobile releases. Native push notifications and private offline course downloads have no implemented API contract.

## Deliverables

| Document                                                  | Purpose                                                                                 |
| --------------------------------------------------------- | --------------------------------------------------------------------------------------- |
| [Existing system analysis](EXISTING_SYSTEM_ANALYSIS.md)   | Features, roles, authentication, business rules, visual identity, and evidence          |
| [Mobile application requirements](MOBILE_REQUIREMENTS.md) | Proposed product scope, functional requirements, and acceptance criteria                |
| [API integration plan](API_INTEGRATION_PLAN.md)           | Verified contracts, native client behavior, security, and integration sequence          |
| [API endpoint inventory](API_ENDPOINT_INVENTORY.md)       | All 180 registered application API routes, controllers, middleware, and route throttles |
| [Data model inventory](DATA_MODEL_INVENTORY.md)           | Domain relationships, identifiers, persistence models, and client boundaries            |
| [Screen inventory](SCREEN_INVENTORY.md)                   | Existing web destinations mapped to proposed mobile screens and states                  |
| [Backend gaps and decisions](BACKEND_GAPS.md)             | Required decisions, conditional API changes, and existing contract limitations          |
| [Implementation roadmap](IMPLEMENTATION_ROADMAP.md)       | Proposed future phases, dependencies, and exit checks                                   |

## Evidence and limits

- Current source files and registered routes take precedence over older audit documents and example contracts. The frontend has existing uncommitted work; this analysis includes that working tree. No claim is made that these files match a deployed release.
- `php artisan route:list --path=api --json` successfully enumerated 180 API route entries. This confirms registration, not successful endpoint execution, production configuration, or payload correctness against a running server.
- Controllers, resources, requests, services, models, migrations, React routing, API adapters, localization, styles, and existing test sources were inspected. Tests cited in these documents are existing coverage to reuse; they were not executed in this analysis phase.
- Existing screenshot artifacts supplied visual reference. They are historical examples, not a fresh browser rendering of the current working tree.
- Runtime secrets, real learner data, live payment providers, production infrastructure, and delivery credentials were not inspected. No configured production API origin, working payment channel, or live messaging service is inferred.
- Proposed mobile behavior is identified as such. Missing functionality is listed as a gap rather than represented by invented routes or response objects.

## Important findings

1. Sanctum bearer authentication already supports native clients. Registration returns an application result rather than a session. Pending/rejected students and users with temporary passwords require distinct navigation states.
2. Laravel owns eligibility, content release, prerequisites, assessment timing and grading, payment approval, subscriptions, and certificates. Flutter must consume those outcomes.
3. Subscription renewal, timed practice, historical review, and workspace recovery are implemented in current source, despite older documents describing some as missing.
4. The current API prefix is `/api`. There is no implemented `/api/v1`, token refresh route, push-device registration, or general private-download entitlement API.
5. React displays the brand as `تِبيان` / `TIBYAN`; the project brief spells it Tebyan. The foundation reuses website branding with provisional development identifiers. Confirm the final display name and owned identifiers before release.

## Phase verification

The discovery endpoint inventory was checked against the Laravel route output, and documentation links/formatting were checked locally. No application test suite was run during discovery. Subsequent Flutter checks, including unit/widget and Android integration results, are recorded in [foundation verification](FOUNDATION_IMPLEMENTATION.md).
