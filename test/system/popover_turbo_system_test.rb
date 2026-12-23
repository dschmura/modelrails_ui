# frozen_string_literal: true

require "system_test_helper"
load_component "popover", "popover_component.rb.tt"

# Without an id the panel gets a new one on every render, so a refresh replaces it.
{"with_id" => {id: "x"}, "without_id" => {}}.each do |name, id|
  BrowserHarness.refreshing_scenario("popover_turbo/#{name}", controllers: %w[floating], modules: %w[overlays/top_layer]) do
    view = ActionController::Base.new.view_context
    popover = UI::PopoverComponent.new(label: "Info", **id).render_in(view) do |c|
      c.with_trigger { "Info" }
      "Body"
    end
    view.safe_join([popover, view.tag.button("Elsewhere", type: "button")])
  end
end

# What Turbo does to a page with an open popover.
class PopoverTurboSystemTest < BrowserTestCase
  def test_one_click_opens_a_popover_that_a_refresh_closed
    ["with_id", "without_id", "with_id/guarded", "without_id/guarded"].each do |name|
      visit_scenario("popover_turbo/#{name}")
      click_button "Info"

      assert_open
      refresh_page
      click_button "Info" if has_no_selector?("[role=dialog]", wait: 0)

      assert_open
      assert_no_stimulus_errors
    end
  end

  def test_a_popover_the_host_keeps_open_through_a_refresh_can_be_closed
    [-> { press(:Escape) }, -> { click_button "Elsewhere" }].product(["", "/guarded"]).each do |close, guard|
      visit_scenario("popover_turbo/with_id#{guard}")
      click_button "Info"
      keep_only_the_panel
      refresh_page

      assert_open
      close.call

      assert_closed
    end
  end

  def test_a_popover_is_closed_when_the_back_button_returns_to_it
    [-> { click_button "Info" }, -> { focus_the_button_and_press_enter }].each do |open|
      visit_scenario("popover_turbo/with_id")
      click_button "Info"
      leave_and_come_back

      assert_closed
      open.call

      assert_open
    end
  end

  private

  def focus_the_button_and_press_enter
    find_button("Info").execute_script("this.focus()")
    press :Enter
  end

  def assert_open
    assert_selector "button[aria-expanded=true]", text: "Info"
    assert_selector "[role=dialog]", text: "Body"
  end

  def assert_closed
    assert_selector "button[aria-expanded=false]", text: "Info"
    assert_no_selector "[role=dialog]"
  end

  # A host's guard may keep the panel as it is, and nothing around it.
  def keep_only_the_panel
    page.execute_script(<<~JS)
      document.addEventListener("turbo:before-morph-element", (event) => {
        if (event.target.matches("[role=dialog]")) event.preventDefault()
      })
      document.addEventListener("turbo:before-morph-attribute", (event) => event.stopImmediatePropagation(), true)
    JS
  end
end
