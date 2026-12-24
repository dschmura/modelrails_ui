# frozen_string_literal: true

require "system_test_helper"
load_component "wysiwyg", "wysiwyg_component.rb.tt"

{"wysiwyg/quill" => {}, "wysiwyg/quill_without_toolbar" => {toolbar: false}}.each do |name, options|
  BrowserHarness.scenario(name, controllers: %w[wysiwyg], stand_ins: {"quill" => "quill_stand_in"}) do
    view = ActionController::Base.new.view_context
    editor = UI::WysiwygComponent.new(name: "body", adapter: :quill, value: "<p>Hello</p>", **options).render_in(view)
    view.safe_join([view.tag.button("Before"), editor, view.tag.button("After")])
  end
end

class WysiwygSystemTest < BrowserTestCase
  def open_editor(name = "wysiwyg/quill")
    visit_scenario(name)

    assert_selector "[contenteditable=true]", text: "Hello"
  end

  def focused = page.evaluate_script("document.activeElement.isContentEditable ? 'editor' : (document.activeElement.ariaLabel ?? document.activeElement.textContent)")

  # Bounded, because an editor that keeps Tab would never let go.
  def tab_to(name)
    20.times { press(:Tab) unless focused == name }

    assert_equal name, focused
  end

  def indent = find("[contenteditable=true]")["data-indent"]

  def test_tab_leaves_the_editor
    open_editor
    tab_to "editor"
    press(:Tab)

    assert_equal "After", focused
    assert_nil indent
  end

  def test_shift_tab_leaves_the_editor_backwards
    open_editor("wysiwyg/quill_without_toolbar")
    tab_to "editor"
    press([:shift, :Tab])

    assert_equal "Before", focused
    assert_nil indent
  end

  # Tab no longer indents a list, so the toolbar does.
  {"indent: +1" => "+1", "indent: -1" => "-1"}.each do |label, change|
    define_method(:"test_the_toolbar_offers_#{label}") do
      open_editor
      tab_to label
      press(:Enter)

      assert_equal change, indent
    end
  end

  def test_the_other_shortcuts_still_work
    open_editor
    tab_to "editor"
    press([:control, "b"])

    assert_equal "true", find("[contenteditable=true]")["data-bold"]
    assert_no_stimulus_errors
  end

  def test_the_toolbar_can_be_left_out
    open_editor("wysiwyg/quill_without_toolbar")

    assert_no_selector "button[aria-label]"
  end
end
