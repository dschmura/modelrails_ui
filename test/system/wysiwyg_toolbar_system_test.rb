# frozen_string_literal: true

require "system_test_helper"
%w[button input label toolbar wysiwyg].each { |name| load_component name, "#{name}_component.rb.tt" }

BrowserHarness.scenario("wysiwyg/toolbar", controllers: %w[toolbar wysiwyg], libraries: %w[trix]) do
  view = ActionController::Base.new.view_context
  editor = UI::WysiwygComponent.new(name: "body", value: "<div>Hello <strong>there</strong></div>").render_in(view)
  view.safe_join([view.tag.button("Before"), editor, view.tag.button("After")])
end

# The real Trix, so these say what the buttons do to the text that gets sent.
class WysiwygToolbarSystemTest < BrowserTestCase
  def setup
    super
    visit_scenario("wysiwyg/toolbar")
    focus_the_page
    find("trix-editor[contenteditable]", text: "Hello there")
  end

  def sent = page.evaluate_script("document.querySelector('input[name=body]').value")

  def select_text(from, to) = page.execute_script("const e = document.querySelector('trix-editor'); e.focus(); e.editor.setSelectedRange([#{from}, #{to}])")

  def focused = page.evaluate_script("document.activeElement.ariaLabel ?? document.activeElement.textContent.trim()")

  def tab_to(name)
    10.times { press(:Tab) unless focused == name }

    assert_equal name, focused
  end

  def assert_pressed(name, state) = assert_selector("button[aria-label='#{name}'][aria-pressed=#{state}]")

  {Enter: "enter", Space: "space"}.each do |key, name|
    define_method(:"test_#{name}_on_a_button_changes_the_selected_text_once") do
      select_text(0, 5)
      press([:shift, :Tab])

      assert_equal "Bold", focused
      press(:Right)
      press(key)

      assert_pressed "Italic", true
      assert_equal "<div><em>Hello</em> <strong>there</strong></div>", sent
      assert_no_stimulus_errors
    end
  end

  def test_a_click_changes_the_selected_text_once
    select_text(0, 5)
    find("button[aria-label=Italic]").click

    assert_pressed "Italic", true
    assert_equal "<div><em>Hello</em> <strong>there</strong></div>", sent
  end

  def test_the_buttons_say_what_the_text_at_the_cursor_is
    select_text(8, 8)

    assert_pressed "Bold", true
    assert_pressed "Italic", false
    select_text(1, 1)

    assert_pressed "Bold", false
  end

  def test_the_usual_shortcuts_work
    select_text(0, 5)
    press([page.evaluate_script("/Mac/.test(navigator.platform)") ? :meta : :control, "i"])

    assert_equal "<div><em>Hello</em> <strong>there</strong></div>", sent
  end

  def test_the_toolbar_is_one_tab_stop
    tab_to "Before"
    press(:Tab)

    assert_equal "Bold", focused
    press(:Tab)

    assert_equal "Rich text editor", focused
    press(:Tab)

    assert_equal "After", focused
    assert_axe_clean
  end
end
