# Migrations

**Don't edit a migration that has run anywhere that matters.** An edit never reaches a
database that already ran it, so `schema.rb` drifts. Every schema change is a new
timestamped migration (`add_*` / `remove_*` / `replace_*`).

**One create migration per table** (`create_<table>`), parents before children. Tables
that only make sense together (a model and its line items) may share one migration.

**Data backfills** that must reach every environment on deploy go in a migration as
raw SQL with no model classes (a model can change or disappear later; the migration
must still run). Seed data for development goes in `db/seeds.rb`, not migrations.

**Style:** `ActiveRecord::Migration[8.1]` and `# frozen_string_literal: true` on new
migrations. Several column changes on one table go in one
`change_table :x, bulk: true` block. In new migrations, single-column indexes go
inline on the column (`t.string :slug, null: false, index: { unique: true }`) and a
composite index goes in an `add_index` right after its `create_table` block. Pass
`index: false` to `t.references` when a composite index on the same table already
leads with that column. `rubocop-rails-suite` excludes `db/migrate/**/*`, so nothing
lints these files — don't add `rubocop:disable` directives.
