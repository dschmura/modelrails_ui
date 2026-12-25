# frozen_string_literal: true

require "system_test_helper"
load_component "input", "input_component.rb.tt"
load_component "label", "label_component.rb.tt"
load_component "autocomplete", "autocomplete_component.rb.tt"

BrowserHarness.refreshing_scenario("refresh/autocomplete",
  controllers: %w[autocomplete], modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
  view = ActionController::Base.new.view_context
  state = {options: %w[Oslo Lisbon Paris], value: nil}.merge(BrowserHarness.server_state || {})
  sleep state[:slow] if state[:slow]
  field = UI::AutocompleteComponent.new(name: "city", label: "City", **state.slice(:options, :value)).render_in(view)
  view.tag.form(view.safe_join([field, view.tag.button("Save")]), action: "/save/#{state[:path]}", method: "post")
end

# A page that refreshes itself while someone is typing.
class AutocompleteRefreshSystemTest < BrowserTestCase
  def guarded = ""

  def open_page(**state)
    BrowserHarness.server_state = {path: "refresh/autocomplete#{guarded}", **state}
    visit_scenario("refresh/autocomplete#{guarded}")
  end

  def refresh(**state) = refresh_page(BrowserHarness.server_state.merge(state))

  def field = find("[name=city]")

  def type(text)
    field.click
    text.each_char { |char| press(char) }
  end

  def suggested = all("[role=option]", minimum: 0).map(&:text)

  def active
    page.evaluate_script(<<~JS)
      document.getElementById(document.querySelector("[name=city]").getAttribute("aria-activedescendant"))?.textContent ?? null
    JS
  end

  def test_an_open_list_stays_open_with_its_highlight_and_new_suggestions
    open_page
    type "is"
    press(:Down)
    press(:Down)
    2.times { refresh(options: %w[Isfahan Paris Oslo Lisbon]) }

    assert_equal ["is", "Paris", %w[Isfahan Paris Lisbon]], [field.value, active, suggested]
    assert_equal "true", field["aria-expanded"]
    press(:Enter)

    assert_equal "Paris", field.value
    assert_no_selector "[role=listbox]"
    assert_no_stimulus_errors
  end

  def test_a_highlight_whose_suggestion_is_gone_goes_too
    open_page
    type "is"
    press(:Down)
    refresh(options: %w[Paris])

    assert_equal [%w[Paris], nil], [suggested, active]
  end

  def test_a_list_with_nothing_left_in_it_closes
    open_page
    type "is"
    refresh(options: %w[Oslo])

    assert_no_selector "[role=listbox]"
    assert_equal ["is", "false"], [field.value, field["aria-expanded"]]
  end

  def test_a_closed_list_stays_closed_and_the_text_stays
    open_page(value: "Bergen")
    type "!"
    press(:Escape)
    refresh(value: "Oslo")

    assert_no_selector "[role=listbox]"
    assert_equal "Bergen!", field.value
  end

  def test_a_field_nobody_typed_in_follows_the_server
    open_page(value: "Bergen")
    refresh(value: "Oslo")

    assert_equal "Oslo", field.value
  end

  def test_the_count_is_not_announced_again
    open_page
    type "is"
    page.execute_script(<<~JS)
      window.__announcements = 0
      new MutationObserver((records) => { window.__announcements += records.length })
        .observe(document.querySelector("[role=status]"), { childList: true, characterData: true, subtree: true })
    JS
    refresh

    assert_equal 0, page.evaluate_script("window.__announcements")
    assert_selector "[role=status]", exact_text: "2 suggestions available."
  end

  # Here the server tidied what it was sent.
  def test_after_a_save_the_field_follows_the_server_until_someone_types
    open_page
    type "oslo"
    press(:Escape)
    BrowserHarness.server_state = BrowserHarness.server_state.merge(value: "Oslo")
    expect_a_morph
    click_button "Save"
    wait_for_the_morph

    assert_equal "Oslo", field.value
    type "!"
    refresh(value: "Oslo")

    assert_equal "Oslo!", field.value
  end

  def start_a_slow_save(**state)
    BrowserHarness.server_state = BrowserHarness.server_state.merge(slow: 0.5, **state)
    expect_a_morph
    press(:Enter)

    assert_selector "form[aria-busy]"
  end

  def test_text_typed_while_the_form_is_saving_stays
    open_page
    type "Os"
    start_a_slow_save(value: "Os")
    "lo town".each_char { |char| press(char) }
    wait_for_the_morph

    assert_equal "Oslo town", field.value
    refresh(slow: nil)

    assert_equal "Oslo town", field.value
  end

  def test_text_put_back_while_the_form_is_saving_stays_put_back
    open_page(value: "Os")
    type "l"
    start_a_slow_save(value: "Osl")
    press(:Backspace)
    wait_for_the_morph
    refresh(slow: nil)

    assert_equal "Os", field.value
  end

  def test_a_field_typed_in_and_put_back_follows_the_server
    open_page(value: "Os")
    type "l"
    press(:Backspace)
    refresh(value: "Bergen")

    assert_equal "Bergen", field.value
  end

  def test_after_the_back_button_the_text_is_there_and_the_list_is_closed
    open_page
    type "is"
    press(:Down)
    leave_and_come_back

    assert_no_selector "[role=listbox]"
    assert_equal ["is", "false", nil], [field.value, field["aria-expanded"], active]
    refresh

    assert_equal "is", field.value
  end
end

class AutocompleteRefreshBesideAGuardSystemTest < AutocompleteRefreshSystemTest
  def guarded = "/guarded"
end
