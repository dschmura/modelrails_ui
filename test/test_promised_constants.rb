# frozen_string_literal: true

require "test_helper"

# A constant a component page shows is one people use in their own views, so docs/versioning.md promises it.
class TestPromisedConstants < Minitest::Test
  ROOT = File.expand_path("..", __dir__)
  CONSTANT = /UI::\w+Component::[A-Z][A-Z_]+\b/

  def shown = Dir.glob("#{ROOT}/docs/components/*.md").flat_map { |page| File.read(page).scan(CONSTANT) }.uniq.sort

  def promised = File.read("#{ROOT}/docs/versioning.md").scan(CONSTANT).uniq.sort

  def test_every_constant_the_pages_show_is_promised
    refute_empty shown
    assert_equal shown, promised
  end

  def test_every_promised_constant_exists
    refute_empty promised
    missing = promised.reject do |name|
      _, component, constant = name.split("::")
      file = component.delete_suffix("Component").gsub(/(?<=[a-z\d])(?=[A-Z])/, "_").downcase
      Dir.glob("#{ROOT}/lib/generators/modelrails_ui/add/templates/*/#{file}_component.rb.tt")
        .any? { |path| File.read(path).match?(/^    #{constant}\s*=/) }
    end

    assert_empty missing
  end
end
