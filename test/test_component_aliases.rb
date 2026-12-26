# frozen_string_literal: true

require "test_helper"
require "tmpdir"
require "rails/generators"
require "generators/modelrails_ui/add/add_generator"
require "generators/modelrails_ui/list/list_generator"
require "generators/modelrails_ui/new_component/new_component_generator"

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

  def test_suggests_badge_and_dialog_for_tag_and_modal
    assert_equal "badge", Components.suggest("tag")
    assert_equal "dialog", Components.suggest("modal")
  end

  def test_suggests_code_block_and_markdown_for_their_other_names
    code = %w[code highlight pre snippet syntax_highlight syntax_highlighter]
    text = %w[formatted_text md prose rich_text typography]

    assert_equal ["code_block"], code.map { |name| Components.suggest(name) }.uniq
    assert_equal ["markdown"], text.map { |name| Components.suggest(name) }.uniq
  end

  def test_suggests_the_closest_name_for_a_typo
    assert_equal "button", Components.suggest("buton")
  end

  def test_suggests_nothing_for_an_unrelated_name
    assert_nil Components.suggest("zzz")
  end

  def test_the_urls_point_at_files_this_gem_ships_to_github
    root = File.expand_path("..", __dir__)

    assert_path_exists File.join(root, File.basename(Components::GUIDE_URL))
    assert_path_exists File.join(root, ".github/ISSUE_TEMPLATE", Components::REQUEST_URL[/template=(.+)\z/, 1])
  end

  def test_add_names_the_component_an_alias_stands_for
    output = add("field")

    assert_includes output, "field is called form_field here"
    assert_includes output, "rails g modelrails_ui:add form_field"
  end

  def test_add_asks_about_a_typo
    assert_includes add("buton"), "Did you mean button?"
  end

  def test_add_says_what_to_use_for_something_we_leave_to_another_library
    output = add("pagination")

    assert_includes output, "@pagy.series_nav"
    assert_includes output, "docs/components/pagination.md"
    refute_includes output, Components::REQUEST_URL
  end

  def test_what_we_leave_to_another_library_is_neither_a_component_nor_an_alias
    names = Components::USE_INSTEAD.keys

    assert_empty names & (Components.supported + Components::ALIASES.keys)
    names.each { |name| assert_path_exists File.expand_path("../docs/components/#{name}.md", __dir__) }
  end

  def test_add_keeps_both_urls_beside_a_guess
    output = add("tags")

    assert_includes output, "Did you mean tabs?"
    assert_includes output, Components::REQUEST_URL
    assert_includes output, Components::GUIDE_URL
  end

  def test_add_trusts_an_alias_and_offers_no_urls
    refute_includes add("field"), Components::REQUEST_URL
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

  def test_add_and_new_component_name_each_other_in_their_help
    assert_includes ModelrailsUi::Generators::AddGenerator.desc, "modelrails_ui:new_component"
    assert_includes ModelrailsUi::Generators::NewComponentGenerator.desc, "modelrails_ui:add"
  end

  def test_list_says_how_to_make_your_own
    output, = capture_io { ModelrailsUi::Generators::ListGenerator.start([]) }

    assert_includes output, "Make your own: rails g modelrails_ui:new_component <name>"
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
