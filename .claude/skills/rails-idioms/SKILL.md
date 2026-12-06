---
name: rails-idioms
description: This skill should be used when writing, refactoring, or reviewing Ruby/Rails code in this project (Grape resources and entities, models, services, Sidekiq jobs) — and by the /audit-rails8 command. It catalogs idiomatic ActiveSupport / Ruby / Rails 8 replacements for hand-rolled expressions (squish, compact_blank, index_by, pluck, pick, where.missing, insert_all, Data.define, etc.), so code lands on its idiomatic form, not merely a working one. Apply when you notice verbose hand-rolled logic that a single built-in already expresses.
version: 1.0.0
---

# Rails / Ruby idiom catalog

The single source of truth for "is this expression written the idiomatic way?" Use it
both at **write time** and from `/audit-rails8` (drift that already landed). Rails 8.1, Ruby 3.4.

**The goal is not maximum Rails cleverness.** In priority order:

1. Idiomatic Rails → 2. Clear code → 3. Fewer lines → 4. Equal-or-better
   performance → 5. **No semantic change.**

If an idiom trades #5 for #3, it's a bug, not a cleanup. Every entry is available on
Rails 8.1 / Ruby 3.4, so there are no per-row version tags.

Many rows (`enum :x`, `pick`, `index_by`, `presence`,
`compact_blank`, `where.missing`, `Time.current`, `zero?`…) are also RuboCop cops
(`rubocop-rails-suite`, `NewCops: enable`, run in CI). They're here for write time;
audits skip anything `bin/rubocop` already flags. The rows that pay rent are the ones
no cop checks: *Don't auto-convert*.

## How to apply

1. **Verify behavior equivalence before swapping** — nil/false/blank handling,
   ordering, SQL-vs-Ruby evaluation. See *Don't auto-convert*.
2. **Simplify the body, don't just relocate it.** When moving logic to a newer API
   (callback → `normalizes`, loop → `insert_all!`), rewrite
   the *expression* into its idiomatic form in the same edit.
3. **Prefer clarity over cleverness.** These are defaults, not mandates.
4. **Respect `CLAUDE.md`.** Never suggest anything that fights a documented decision:
   Sidekiq + Redis for jobs, cable and cache (no Solid Queue / Cache / Cable),
   `ErrorHandler` for rescued errors, `JwtService` for auth (no Devise), Grape for every
   endpoint (no Rails controllers), entities for every response body.

## Canonical example

```ruby
# Verbose callback
before_validation :normalize_name
def normalize_name
  self.name = name.to_s.strip.gsub(/\s+/, " ").presence
end

# Idiomatic landing — declarative API AND a one-word body
normalizes :name, with: ->(value) { value.squish.presence }
```

`String#squish` = `.strip` + collapse internal whitespace runs. `normalizes` runs on
assignment and skips `nil` by default. **It also runs on `insert_all!` / `upsert_all`
rows** (they cast each value through the attribute type, which applies the normalizer),
so a bulk load through `insert_all!` gets normalised too. Before adding one, decide
whether every writer should change the value (free text keeps deliberate newlines); if
not, normalise in the form or controller instead.

## Don't auto-convert — verify semantics first

| Tempting swap | Only correct when… | The trap |
|---|---|---|
| `any?` / `present?` → `exists?` | you only need a boolean and don't reuse loaded records after | `exists?` doesn't load; later `.each` re-queries |
| `map(&:x)` → `pluck(:x)` | you need raw column values, not model instances | `pluck` skips the model — no methods, associations, or decoration |
| `.each { update }` → `update_all` | you need none of: validations, callbacks, `updated_at` | raw SQL — **skips `updated_at`** and every callback |
| `save!` / `create!` loop → `insert_all!` / `upsert_all` | no model validation or callback must run | bypasses validations & callbacks entirely. Fine for bulk loads guarded by DB constraints; app code that saves user input doesn't |
| `.map { }.compact` → `filter_map` | no mapped value is legitimately `false` | `compact` drops only `nil`; `filter_map` drops **all falsy** |
| `.strip` → `squish` | you want to collapse *internal* whitespace too | text with deliberate double spaces or newlines (descriptions, notes) would change |
| `[x].flatten` → `Array.wrap(x)` | (almost never — they differ) | `[nil].flatten` → `[nil]`, `Array.wrap(nil)` → `[]`; `flatten` recurses |
| `.order(...).each` → `find_each` | you don't need the ordering | `find_each` **discards ORDER BY** |
| `x.to_i` → `Integer(x)` | the value must be a valid integer and a bad one should raise | external input has blanks and junk; `to_i` gives `0`, `Integer` raises. Pick on purpose |
| `h[key].to_i` → `h.fetch(key).to_i` | the key is guaranteed by every caller | a missing key may be normal (partial updates, optional params) |

**Don't introduce a `Result`/success-object pattern** (`result.success? ? … : …`).
Services raise on error and return their data; `Data.define` is for value returns
(several counters, a computed summary), not success wrappers.

## Strings & normalization

| Hand-rolled | Idiomatic | Note |
|---|---|---|
| `.strip.gsub(/\s+/, " ")` | `String#squish` | trim + collapse internal whitespace |
| `s.gsub("x", "")` to delete | `String#remove("x")` | ActiveSupport |
| `s[0...30] + "…"` | `s.truncate(30)` | word-boundary aware with `separator:` |
| `before_validation` normalizing an attribute | `normalizes :attr, with: ->(v) { ... }` | runs on assign; also normalizes finder args |
| `x.nil? ? nil : x.foo` | `x&.foo` | |
| `x.present? ? x : nil` | `x.presence` | |
| `x.blank? ? y : x` | `x.presence \|\| y` | |
| `ALLOWED.include?(p) ? p : nil` | `p.presence_in(ALLOWED)` | permitted query params |

## Enumerable / Array

| Hand-rolled | Idiomatic | Note |
|---|---|---|
| `.map { }.compact` | `filter_map { }` | drops all falsy — see *Don't auto-convert* |
| `.select(&:present?)` / `.reject(&:blank?)` | `compact_blank` | |
| `each_with_object(Hash.new(0)) { \|x, h\| h[x] += 1 }` | `tally` | |
| `each_with_object({}) { \|x, h\| h[x.id] = x }` | `index_by(&:id)` | |
| `keys.each_with_object({}) { \|k, h\| h[k] = f(k) }` | `index_with { f(it) }` | |
| `map { [k, v] }.to_h` | `to_h { [k, v] }` | one pass |
| `arr.find { ... }` (known-unique) | `arr.select { ... }.sole`; on a relation `find_sole_by(...)` | raises unless exactly one. `Enumerable#sole` takes no block (it would be ignored), and `find_sole_by` exists only on relations |
| `[a, b].include?(x)` | `x.in?([a, b])` | |
| `(a & b).any?` | `a.intersect?(b)` | |
| `x.is_a?(Array) ? x : [x]` | `Array.wrap(x)` | not `flatten`, not `Array()` (splats hashes) |
| `.sort_by { }.first` | `.min_by { }` | also `max_by` |
| `.inject(0) { \|s, x\| s + x.n }` | `.sum(&:n)` | |
| `each_with_index.map` | `each.with_index.map` / `map.with_index` | `map.with_index(1)` for 1-based |
| `collection.size > 1` | `collection.many?` | |
| manual reorder to match a list | `in_order_of(:col, [...])` | |
| `{ \|x\| x.foo }` one-arg block | `(&:foo)`, or `{ it.foo }` | Ruby 3.4 `it` is house style for one-arg blocks that aren't a bare method call |

## ActiveRecord queries

Prefer SQL extraction (`pluck`/`pick`/`ids`/`exists?`/`size`) over loading instances
when you only need columns or a boolean.

| Hand-rolled | Idiomatic | Note |
|---|---|---|
| `relation.map(&:id)` | `relation.ids` | |
| `relation.pluck(:a).first` | `relation.pick(:a)` | `LIMIT 1` |
| `relation.pluck(:k, :v).each_with_object({}) {...}` | `relation.pluck(:k, :v).to_h` | |
| `relation.count` where records are also loaded | `relation.size` | |
| `relation.present?` / `.any?` (existence only) | `relation.exists?` | |
| association access inside a loop (N+1) | `includes` / `preload` / `eager_load` | Bullet raises in specs, but only for records it didn't see created |
| `Model.find_by(...) \|\| Model.create!(...)` | `find_or_create_by!(...)` | needs a unique index |
| `LEFT JOIN ... WHERE child.id IS NULL` | `where.missing(:children)` | |
| reused `where(...)` chains | named `scope` | keep SQL out of resources and entities |
| hand-stamping `created_at:` / `updated_at:` in bulk rows | let `insert_all!` do it | it fills timestamps itself (`record_timestamps` defaults on) |
| `Model.statuses[:done]` in `where` / `insert_all` rows | pass the label: `status: :done` | raw SQL fragments still need the integer |
| `settings->>'key'` (jsonb) SQL scattered in resources | a scope or model method | `store_accessor` for known keys |
| `record.update!(flag: !record.flag)` | `record.toggle(:flag).save!` | **not** `toggle!` (skips validations) |
| `belongs_to :x, optional: false` | `belongs_to :x` | required by default |
| `enum status: { ... }` | `enum :status, { ... }` | |

## Hash

| Hand-rolled | Idiomatic | Note |
|---|---|---|
| `h.reject { \|k, _\| keys.include?(k) }` | `h.except(*keys)` | |
| `h.select { \|k, _\| keys.include?(k) }` | `h.slice(*keys)` | |
| `h[:a] && h[:a][:b]` | `h.dig(:a, :b)` | |
| manual rebuild of a hash | `transform_values` / `transform_keys` | |
| `h.merge(other_hash)` in a hash literal | `**other_hash` inside the literal | composes row/attribute builders (`**timestamps, **owner`) |

**House style: explicit `key: value` pairs.** Don't use Ruby 3.1 value-omission
shorthand (`{ foo: }`, `f(year:)`) — always write the value out (`{ foo: foo }`),
and never flag explicit pairs in audits as a shorthand opportunity. RuboCop
enforces it (`Style/HashSyntax: EnforcedShorthandSyntax: never` in
`.rubocop.yml`), so `bin/rubocop -a` rewrites any shorthand that slips in — but not
in the generator's `.tt` templates, which RuboCop doesn't lint (grep
`lib/generators` for `\w+:,` / `\w+: *[)}]`). (Required keyword args in `def` signatures — `def initialize(user:)` — are
unrelated syntax, not omission.)

## Numeric

| Hand-rolled | Idiomatic |
|---|---|
| `n == 0` | `n.zero?` |
| `n > 0` | `n.positive?` |
| `n < 0` | `n.negative?` |

## Memoization

```ruby
# Default — fine when the value is never nil/false
def settings = @settings ||= Settings.load(user)

# When the value CAN be nil/false, `||=` re-runs every call. Guard on defined?:
def layer
  return @layer if defined?(@layer)

  @layer = lookup_layer # may legitimately be nil
end
```

## Value objects, delegation, control flow

| Hand-rolled | Idiomatic | Note |
|---|---|---|
| `Struct.new(:a, :b, keyword_init: true)` read-only | `Data.define(:a, :b)` | house style for read-only value objects |
| `def name; user.name; end` forwarding | `delegate :name, to: :user` | `allow_nil: true` for optional assocs |
| one-line method body | endless method `def x = ...` | house style for one-liners |
| repeated option hash on several declarations | `with_options(...) do ...` | |
| `tmp = f(x); g(tmp)` one-shot | `f(x).then { g(it) }` | |
| mutate-then-return | `obj.tap { it.foo = 1 }` | |

## Grape resources & entities

| Hand-rolled | Idiomatic | Note |
|---|---|---|
| `params[:x]` of undeclared params passed to `create!` / `update!` | a `params do … end` block + `declared(params, include_missing: false)` | Grape's `params.expect`: only declared keys reach the model |
| `present user.as_json(only: …)` / a hand-built hash | `present user, with: V1::Entities::UserEntity` | entities own the response shape |
| per-endpoint `rescue ActiveRecord::…` returning `error!` | let `ErrorHandler` rescue it | one error format for the whole API |
| hand-rolled `page` / `limit` slicing | `paginated_response(scope, Entity)` | `app/api/v1/api.rb`, Pagy |
| reading the `Authorization` header / decoding the JWT in an endpoint | `authenticate_request!` / `current_user` | helpers in `app/api/v1/api.rb` |
| a new resource written by hand | `rails generate grape_resource Name field:type` | mounts it and adds entity + spec |

## Time & dates

`Time.current` / `Date.current` only — never `Time.now` / `Date.today`, which read the
server clock and bypass `Time.zone`. API responses carry ISO 8601 times; let the client
localise them.

| Hand-rolled | Idiomatic | Note |
|---|---|---|
| `Time.current - 1.hour` | `1.hour.ago` | |
| `finished_at - started_at` repeated in entities | a model method | `#duration` on the model, exposed by the entity |
| `date.beginning_of_month..date.end_of_month` | `date.all_month` | also `all_day` / `all_week` / `all_year` |

## When to grow this skill

Add a row when you hit a hand-rolled expression a built-in (or one of the
app's own helpers) already expresses and it recurs. If a category outgrows a screen, split it into
`references/<category>.md` and link it. Do **not** split into separate skills.
