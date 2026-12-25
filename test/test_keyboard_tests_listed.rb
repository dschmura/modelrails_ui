# frozen_string_literal: true

require "test_helper"

# docs/accessibility.md names the components whose keyboard path a browser test drives.
class TestKeyboardTestsListed < Minitest::Test
  ROOT = File.expand_path("..", __dir__)
  PRESSES_KEYS = /^\s+[^#\n]*(\bpress[ (]+[:%"\[]|\bpress(\(| )key\b|\.send_keys\()/

  def test_every_component_the_page_lists_has_one
    row = File.readlines(File.join(ROOT, "docs/accessibility.md")).find { |line| line.start_with?("| 2.1.3 ") }
    listed = row.scan(/`([a-z_]+)`/).flatten
    tests = Dir[File.join(ROOT, "test/system/*_test.rb")].to_h { |path| [File.basename(path), File.read(path)] }
    with_keys = tests.select { |_name, source| source.match?(PRESSES_KEYS) }

    refute_empty listed
    untested = listed.reject do |component|
      with_keys.any? { |name, source| name.start_with?("#{component}_") || source.include?(%(load_component "#{component}")) }
    end

    assert_empty untested, "listed with no browser test that presses a key"
  end
end
