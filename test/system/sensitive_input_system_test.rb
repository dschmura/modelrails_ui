# frozen_string_literal: true

require "system_test_helper"
load_component "button", "button_component.rb.tt"
load_component "input", "input_component.rb.tt"
load_component "label", "label_component.rb.tt"
load_component "sensitive_input", "sensitive_input_component.rb.tt"

{"form" => %w[sensitive-input], "without_javascript" => []}.each do |name, controllers|
  BrowserHarness.scenario("sensitive_input/#{name}", controllers: controllers) do
    view = ActionController::Base.new.view_context
    field = UI::SensitiveInputComponent.new(name: "api_key", label: "API key", value: "s3cret").render_in(view)
    view.tag.form(view.safe_join([field, view.tag.button("Save")]), action: "/save/sensitive_input/form", method: "post")
  end
end

class SensitiveInputSystemTest < BrowserTestCase
  def open_form
    visit_scenario("sensitive_input/form")
    # Stay on the page, and note what the field was when the form was sent.
    page.execute_script(<<~JS)
      document.addEventListener("submit", (event) => {
        event.preventDefault()
        window.__sentAs = document.querySelector("input").type
      })
    JS
  end

  def input = find_field("API key")

  def cursor = page.evaluate_script("[document.querySelector('input').selectionStart, document.querySelector('input').selectionEnd]")

  def focused_name = page.evaluate_script("document.activeElement.ariaLabel ?? document.activeElement.name")

  def tab_to(name)
    8.times { press(:Tab) unless focused_name == name }

    assert_equal name, focused_name
  end

  def button(name) = "button[aria-label='#{name} API key']"

  def show = find(button("Show")).click

  def mask = find(button("Hide")).click

  def test_the_button_shows_the_value_and_then_says_it_will_hide_it
    open_form

    assert_selector button("Show"), exact_text: "Show"
    assert_equal ["password", "s3cret"], [input[:type], input.value]
    show

    assert_no_selector button("Show")
    assert_selector button("Hide"), exact_text: "Hide"
    assert_equal ["text", "s3cret"], [input[:type], input.value]
  end

  def test_the_button_masks_the_value_again
    open_form
    show
    mask

    assert_no_selector button("Hide")
    assert_selector button("Show"), exact_text: "Show"
    assert_equal "password", input[:type]
    assert_no_stimulus_errors
  end

  {Enter: "enter", Space: "space"}.each do |key, name|
    define_method(:"test_#{name}_shows_it_and_focus_stays_on_the_button") do
      open_form
      tab_to "Show API key"
      press(key)

      assert_equal ["text", "Hide API key"], [input[:type], focused_name]
      press(key)

      assert_equal ["password", "Show API key"], [input[:type], focused_name]
    end
  end

  def test_showing_it_with_the_mouse_leaves_the_cursor_where_the_person_was_typing
    open_form
    input.click
    press(:Home)
    2.times { press(:Right) }
    show

    assert_equal "text", input[:type]
    assert_equal [2, 2], cursor
    press("X")

    assert_equal "s3Xcret", input.value
    mask
    press("Y")

    assert_equal ["password", "s3XYcret"], [input[:type], input.value]
  end

  def test_showing_it_from_the_keyboard_keeps_the_selection
    open_form
    input.click
    press(:Home)
    press(:Right)
    2.times { press([:shift, :Right]) }
    page.execute_script("document.querySelector('button[aria-label]').focus()")
    press(:Enter)

    assert_equal ["text", [1, 3]], [input[:type], cursor]
  end

  # A browser may keep what was in a text field, and offer it next time.
  def test_it_is_masked_again_when_the_form_is_sent
    open_form
    show

    assert_equal "text", input[:type]
    input.click
    press(:Enter)

    assert_selector button("Show")
    assert_equal ["password", "password"], [input[:type], page.evaluate_script("window.__sentAs")]
  end

  def test_sending_another_form_leaves_it_shown
    open_form
    page.execute_script("document.querySelector('main').insertAdjacentHTML('beforeend', '<form><button>Search</button></form>')")
    show
    click_button "Search"

    assert_equal "text", page.evaluate_script("window.__sentAs")
    assert_selector button("Hide")
  end

  def test_without_javascript_it_is_a_password_field_with_no_button_that_does_nothing
    visit_scenario("sensitive_input/without_javascript")

    assert_field "API key", type: "password", with: "s3cret"
    assert_button "Save"
    assert_no_selector button("Show")
  end

  def test_axe_is_clean_masked_and_shown
    open_form

    assert_axe_clean
    show

    assert_axe_clean
  end
end
