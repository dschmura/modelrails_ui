# frozen_string_literal: true

require "test_helper"

# `code_block` and `markdown` do more when an app has these gems, and must work when it doesn't.
class TestOptionalGems < Minitest::Test
  ROOT = File.expand_path("..", __dir__)
  OPTIONAL = %w[rouge commonmarker].freeze

  def test_the_tests_run_with_them
    [File.join(ROOT, "Gemfile"), *Dir[File.join(ROOT, "gemfiles/*.gemfile")]].each do |path|
      declared = File.read(path).scan(/^gem "([\w-]+)".*require: false$/).flatten

      assert_empty OPTIONAL - declared, "#{File.basename(path)} should have these, with require: false"
    end
  end

  def test_an_app_that_installs_us_does_not_get_them
    dependencies = Gem::Specification.load(File.join(ROOT, "modelrails_ui.gemspec")).dependencies.map(&:name)

    assert_includes dependencies, "view_component"
    assert_empty dependencies & OPTIONAL
  end
end
