# frozen_string_literal: true

require "system_test_helper"
load_component "button", "button_component.rb.tt"
load_component "input", "input_component.rb.tt"
load_component "label", "label_component.rb.tt"
load_component "sensitive_input", "sensitive_input_component.rb.tt"

BrowserHarness.refreshing_scenario("refresh/sensitive_input", controllers: %w[sensitive-input]) do
  view = ActionController::Base.new.view_context
  state = {value: nil, invalid: false}.merge(BrowserHarness.server_state || {})
  sleep state[:slow] if state[:slow]
  field = UI::SensitiveInputComponent.new(name: "api_key", label: "API key", **state.slice(:value, :invalid)).render_in(view)
  view.tag.form(view.safe_join([field, view.tag.button("Save")]), action: "/save/#{state[:path]}", method: "post")
end

# A page that refreshes itself while someone is typing or reading a secret.
class SensitiveInputRefreshSystemTest < BrowserTestCase
  def guarded = ""

  def open_page(**state)
    BrowserHarness.server_state = {path: "refresh/sensitive_input#{guarded}", **state}
    visit_scenario("refresh/sensitive_input#{guarded}")
  end

  def refresh(**state) = refresh_page(BrowserHarness.server_state.merge(state))

  def input = find_field("API key")

  def button = find("button[aria-controls]")

  def shown_as = [input[:type], input.value, button.text, button["aria-label"]]

  def type(text)
    input.click
    text.each_char { |char| press(char) }
  end

  def start_a_slow_save(**state)
    BrowserHarness.server_state = BrowserHarness.server_state.merge(slow: 0.5, **state)
    expect_a_morph
    press(:Enter)

    assert_selector "form[aria-busy]"
  end

  def test_a_typed_secret_that_is_shown_stays_shown_with_the_cursor_in_place
    open_page
    type "s3cret"
    press(:Left)
    button.click
    2.times { refresh }

    assert_equal ["text", "s3cret", "Hide", "Hide API key"], shown_as
    press("X")

    assert_equal "s3creXt", input.value
    assert_no_stimulus_errors
  end

  def test_a_typed_secret_that_is_masked_stays_typed_and_masked
    open_page(value: "old")
    type "er"
    refresh(value: "newer")

    assert_equal ["password", "older", "Show", "Show API key"], shown_as
  end

  def test_an_emptied_field_stays_empty
    open_page(value: "x")
    input.click
    press(:Backspace)
    refresh

    assert_equal "", input.value
  end

  def test_a_field_nobody_typed_in_follows_the_server_and_stays_shown
    open_page(value: "old")
    button.click
    refresh(value: "new", invalid: true)

    assert_equal ["text", "new", "Hide", "Hide API key"], shown_as
    assert_equal "true", input["aria-invalid"]
  end

  def test_focus_stays_on_the_button
    open_page(value: "old")
    button.execute_script("this.focus()")
    press(:Enter)
    refresh
    press(:Enter)

    assert_equal ["password", "old", "Show", "Show API key"], shown_as
  end

  # The server has the secret now, and never sends it back.
  def test_a_saved_secret_is_gone_from_the_field
    open_page
    type "s3cret"
    expect_a_morph
    click_button "Save"
    wait_for_the_morph

    assert_equal ["password", "", "Show", "Show API key"], shown_as
  end

  # The save has the secret as it was when the form was sent.
  def test_what_is_typed_while_the_form_is_saving_stays
    open_page
    type "s3cret"
    start_a_slow_save
    type "!"
    wait_for_the_morph
    refresh(slow: nil)

    assert_equal ["password", "s3cret!"], [input[:type], input.value]
  end

  def test_a_field_put_back_while_the_form_is_saving_stays_put_back
    open_page(value: "a")
    type "b"
    start_a_slow_save(value: "ab")
    press(:Backspace)
    wait_for_the_morph
    refresh(slow: nil)

    assert_equal "a", input.value
  end

  def test_a_field_typed_in_and_put_back_follows_the_server
    open_page(value: "a")
    type "b"
    press(:Backspace)
    refresh(value: "new")

    assert_equal "new", input.value
  end

  def test_what_is_typed_after_a_save_stays_too
    open_page
    type "s3cret"
    expect_a_morph
    click_button "Save"
    wait_for_the_morph
    type "next"
    refresh

    assert_equal "next", input.value
  end
end

class SensitiveInputRefreshBesideAGuardSystemTest < SensitiveInputRefreshSystemTest
  def guarded = "/guarded"
end
