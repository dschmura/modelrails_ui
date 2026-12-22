# frozen_string_literal: true

require "test_helper"
require "tmpdir"
require "rails/generators"
require "generators/modelrails_ui/add/add_generator"
require "generators/modelrails_ui/list/list_generator"

class TestComponentAliases < Minitest::Test
  Components = ModelrailsUi::Generators::Components

  def test_every_alias_points_at_a_supported_component
    assert_empty Components::ALIASES.values - Components.supported
  end

  def test_no_alias_is_itself_a_component
    assert_empty Components::ALIASES.keys & Components.supported
  end

  def test_suggests_the_alias_target
    assert_equal "form_field", Components.suggest("field")
  end

  def test_suggests_the_closest_name_for_a_typo
    assert_equal "button", Components.suggest("buton")
  end

  def test_suggests_nothing_for_an_unrelated_name
    assert_nil Components.suggest("zzz")
  end

  def test_add_names_the_component_an_alias_stands_for
    output = add("field")

    assert_includes output, "field is called form_field here"
    assert_includes output, "rails g modelrails_ui:add form_field"
  end

  def test_add_asks_about_a_typo
    assert_includes add("buton"), "Did you mean button?"
  end

  def test_add_points_an_unknown_name_at_the_request_form_and_the_guide
    output = add("zzz")

    assert_includes output, Components::REQUEST_URL
    assert_includes output, Components::GUIDE_URL
  end

  def test_list_shows_other_names_and_both_urls
    Dir.mktmpdir do |root|
      generator = ModelrailsUi::Generators::ListGenerator.allocate
      generator.define_singleton_method(:destination_root) { root }
      output, = capture_io { generator.list_components }

      assert_includes output, "Also known as"
      assert_match(/^field\s+-> form_field$/, output)
      assert_includes output, Components::REQUEST_URL
      assert_includes output, Components::GUIDE_URL
    end
  end

  private

  def add(name)
    Dir.mktmpdir do |root|
      generator = ModelrailsUi::Generators::AddGenerator.allocate
      generator.instance_variable_set(:@components, [name])
      generator.define_singleton_method(:destination_root) { root }
      capture_io { generator.copy_components }.first
    end
  end
end
