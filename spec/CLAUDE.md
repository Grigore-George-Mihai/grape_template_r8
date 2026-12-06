# RSpec style

Specs are required for every change — models, services, request specs for every Grape
endpoint, Sidekiq jobs. RSpec + FactoryBot, never fixtures (`spec/fixtures/files/` for
`file_fixture` input files is fine).

- Endpoint specs live in `spec/api/v1/resources/<resource>_spec.rb`,
  `RSpec.describe V1::Resources::Foo, type: :request`, one `describe "VERB /api/v1/path"`
  per endpoint. `rails generate grape_resource` writes the skeleton — keep new specs in
  its shape.
- `HelpersConfig` (request specs): `authenticate_request(user)` returns the
  `Authorization` header (`headers: authenticate_request(user)`), `sign_in(user)` the
  raw JWT, `response_body` the parsed JSON with indifferent access.
- `{}` for expect blocks under 120 chars, `do...end` otherwise.
- Empty line between the request and its expectations.
- Group status + body assertions in one `it`.
- Auth checks: an inline `context "when not authenticated"` per `describe` that needs
  a token — no `shared_examples`.
- Endless helper methods are fine for one-line lookups inside a spec
  (`def admin = User.find_by!(role: :admin)`).

## Jobs

`rspec-sidekiq` is loaded and every queue is cleared before each example
(`spec/support/sidekiq_config.rb`). Assert enqueueing on the fake queue
(`expect(Reports::ExportJob.jobs.pluck("args")).to eq([[report.id]])`); run a job's
work directly with `described_class.new.perform(...)`. Active Job uses the `:test`
adapter (`have_enqueued_job`).

## Bullet

Bullet raises on N+1 queries in specs (`spec/support/bullet_config.rb`), but it doesn't
see records `create`d in the same example as N+1 candidates. To test an N+1 fix, build
the records, then reload them through the query under test.
