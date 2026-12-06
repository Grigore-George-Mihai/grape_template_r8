# frozen_string_literal: true

require "simplecov"

SimpleCov.start "rails" do
  # The "rails" profile already skips config/, db/, and spec/.
  skip "/bin/"
  skip "/lib/generators/"

  # Report only the latest run: merge only under parallel_rspec (it sets
  # TEST_ENV_NUMBER in every worker), and drop stored results older than 60s.
  # The age is checked when the last worker finishes, so a worker that ends
  # over 60s before the slowest one would be left out.
  merging ENV.key?("TEST_ENV_NUMBER")
  merge_timeout 60
end
