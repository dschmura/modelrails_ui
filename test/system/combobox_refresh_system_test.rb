# frozen_string_literal: true

require "system_test_helper"
load_component "combobox", "combobox_component.rb.tt"

BrowserHarness.refreshing_scenario("refresh/combobox",
  controllers: %w[combobox], modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
  view = ActionController::Base.new.view_context
  state = {value: "ca", options: {"us" => "United States", "ca" => "Canada", "mx" => "Mexico"}}
    .merge(BrowserHarness.server_state || {})
  UI::ComboboxComponent.new(id: "country", name: "country", label: "Country", value: state[:value],
    options: state[:options].map { |value, label| {value: value, label: label} }).render_in(view)
end

class ComboboxRefreshSystemTest < BrowserTestCase
  def guarded = ""

  def open_page
    visit_scenario("refresh/combobox#{guarded}")
  end

  def type(text)
    input.click
    input.send_keys([:control, "a"], :backspace) if input.value != ""
    page.execute_script(%(document.querySelector("[role=combobox]").value = ""))
    input.send_keys(text)
  end

  def input = find("[role=combobox]")

  def submitted = find("input[name=country]", visible: :all).value

  def selected = page.evaluate_script(<<~JS)
    Array.from(document.querySelectorAll("[role=option][aria-selected=true]"), (option) => option.dataset.comboboxValue)
  JS

  def active = page.evaluate_script(<<~JS)
    document.getElementById(document.querySelector("[role=combobox]").getAttribute("aria-activedescendant"))?.textContent ?? null
  JS

  def test_an_open_list_keeps_the_typed_text_the_matches_and_the_active_option
    open_page
    type("i")
    press(:Down)
    refresh_page(options: {"us" => "United States", "cl" => "Chile", "mx" => "Mexico", "at" => "Austria"})

    assert_equal ["i", "Mexico"], [input.value, active]
    assert_equal ["United States", "Chile", "Mexico", "Austria"], page.all("[role=option]").map(&:text)
    assert_equal "true", input["aria-expanded"]
    assert_equal "4 results available.", find("[role=status]", visible: :all).text(:all)
    assert_no_stimulus_errors
  end

  def test_the_first_match_becomes_active_when_the_active_option_is_gone
    open_page
    type("i")
    press(:Down)
    refresh_page(options: {"us" => "United States", "cl" => "Chile"})

    assert_equal "United States", active
  end

  def test_a_choice_can_be_made_after_a_refresh
    open_page
    type("mex")
    refresh_page
    press(:Enter)

    assert_equal %w[mx Mexico], [submitted, input.value]
    assert_equal ["mx"], selected
    assert_equal "false", input["aria-expanded"]
  end

  def test_the_text_the_mark_and_the_value_agree_after_a_choice
    open_page
    type("mex")
    press(:Enter)
    refresh_page

    label = {"ca" => "Canada", "mx" => "Mexico"}.fetch(submitted)

    assert_equal [label, [submitted]], [input.value, selected]
    assert_no_selector "[role=listbox]"
  end

  def test_a_closed_box_follows_the_server
    open_page
    refresh_page(value: "mx")

    assert_equal %w[mx Mexico], [submitted, input.value]
    assert_equal ["mx"], selected
  end

  # A host may keep a visitor's unsaved value through a refresh.
  def test_a_kept_choice_the_server_no_longer_offers_gives_way_to_the_servers
    open_page
    type("mex")
    press(:Enter)
    page.execute_script(<<~JS)
      document.addEventListener("turbo:before-morph-element", (event) => {
        if (event.target.matches("input[name=country]")) event.preventDefault()
      })
    JS
    refresh_page(options: {"us" => "United States", "ca" => "Canada"})

    assert_equal %w[ca Canada], [submitted, input.value]
    assert_equal ["ca"], selected
  end

  # Writing the same count into a live region again would have it read out again.
  def test_the_count_is_not_announced_again
    open_page
    type("i")
    page.execute_script(<<~JS)
      window.__announcements = 0
      new MutationObserver((records) => { window.__announcements += records.length })
        .observe(document.querySelector("[role=status]"), { childList: true, characterData: true, subtree: true })
    JS
    refresh_page

    assert_equal 0, page.evaluate_script("window.__announcements")
  end

  def test_escape_still_closes_after_a_refresh
    open_page
    type("mex")
    refresh_page
    press(:Escape)

    assert_no_selector "[role=listbox]"
    assert_equal "Canada", input.value
  end

  def test_axe_is_clean_after_a_refresh
    open_page
    type("i")
    refresh_page

    assert_axe_clean
  end
end

class ComboboxRefreshBesideAGuardSystemTest < ComboboxRefreshSystemTest
  def guarded = "/guarded"
end
