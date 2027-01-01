# frozen_string_literal: true

require "test_helper"
require "tmpdir"
require "active_support/core_ext/integer/time"
require "generators/modelrails_ui/components"
require "generators/modelrails_ui/install/templates/ui_helper"

module UI
end

class TestComponentHelper < Minitest::Test
  include ModelrailsUi::ComponentHelper

  Components = ModelrailsUi::Generators::Components

  def render(component, &) = component

  def error_for(name)
    assert_raises(ModelrailsUi::ComponentNotFoundError) { ui(name) }
  end

  def test_raises_with_class_name_when_component_not_found
    assert_match "UI::NonexistentComponent", error_for("nonexistent").message
  end

  # form_draft is supported but defines no component class, so it is never loaded.
  def test_suggests_the_generator_for_a_supported_component
    assert_includes error_for("form_draft").message, "rails g modelrails_ui:add form_draft"
  end

  def test_suggests_the_component_an_alias_stands_for
    message = error_for("field").message

    assert_includes message, "field is called form_field here"
    refute_includes message, "modelrails_ui:add field"
  end

  def test_points_an_unknown_name_at_the_request_form_and_the_guide
    message = error_for("ghost_widget").message

    assert_includes message, "UI::GhostWidgetComponent"
    assert_includes message, Components::REQUEST_URL
    assert_includes message, Components::GUIDE_URL
    refute_includes message, "modelrails_ui:add ghost_widget"
  end

  def test_keeps_both_urls_beside_a_guess
    message = error_for(:tags).message

    assert_includes message, "Did you mean tabs?"
    assert_includes message, Components::REQUEST_URL
    assert_includes message, Components::GUIDE_URL
  end

  def test_component_not_found_error_is_a_modelrails_ui_error
    assert_operator ModelrailsUi::ComponentNotFoundError, :<, ModelrailsUi::Error
  end

  def test_ui_symbol_and_string_resolve_same_error
    assert_equal error_for(:ghost).message, error_for("ghost").message
  end

  def test_form_draft_keeps_the_form_s_own_controllers_actions_and_data
    data = form_draft(controller: "quote", action: "quote:added->stats#count", turbo_frame: "_top")

    assert_equal "form-draft quote", data[:controller]
    assert data[:action].start_with?("input->form-draft#save ")
    assert data[:action].end_with?(" quote:added->stats#count")
    assert_equal "_top", data[:turbo_frame]
  end

  def test_form_draft_takes_a_key_and_a_time_to_keep
    data = form_draft(key: "project_1:new", expires_in: 1.day)

    assert_equal "project_1:new", data[:form_draft_key_value]
    assert_equal 24, data[:form_draft_expires_in_hours_value]
  end

  def test_form_draft_leaves_out_what_was_not_asked_for
    assert_equal %i[controller action], form_draft.keys
  end
end

# The helper the install generator copies into a host app.
class TestShippedUiHelper < Minitest::Test
  class Host
    include UIHelper

    def render(component) = component.call
  end

  def test_an_unknown_name_says_what_to_do_next
    error = assert_raises(NameError) { Host.new.ui(:ghost_widget) }

    assert_includes error.message, "UI::GhostWidgetComponent"
    assert_includes error.message, "bin/rails g modelrails_ui:list"
    assert_includes error.message, ModelrailsUi::Generators::Components::GUIDE_URL
  end

  def test_the_shipped_helper_does_not_need_the_gem
    source = File.read(File.join(ModelrailsUi::Generators::Components::TEMPLATE_ROOT, "../../install/templates/ui_helper.rb"))

    refute_includes source, "ModelrailsUi"
  end

  def test_a_name_error_from_inside_render_is_unchanged
    component = Class.new do
      def call = raise(NameError, "from inside render")
    end

    with_component(:ExplodingComponent, component) do
      error = assert_raises(NameError) { Host.new.ui(:exploding) }

      assert_equal "from inside render", error.message
    end
  end

  def test_a_name_error_while_loading_a_component_is_unchanged
    Dir.mktmpdir do |dir|
      path = File.join(dir, "broken_load_component.rb")
      File.write(path, "module UI\n  class BrokenLoadComponent < NoSuchParent\n  end\nend\n")
      UI.autoload(:BrokenLoadComponent, path)

      error = assert_raises(NameError) { Host.new.ui(:broken_load) }

      assert_includes error.message, "NoSuchParent"
      refute_includes error.message, "modelrails_ui:list"
    ensure
      UI.send(:remove_const, :BrokenLoadComponent)
    end
  end

  private

  def with_component(name, klass)
    UI.const_set(name, klass)
    yield
  ensure
    UI.send(:remove_const, name)
  end
end
