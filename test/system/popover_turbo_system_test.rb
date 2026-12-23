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

  private

  def assert_open
    assert_selector "button[aria-expanded=true]", text: "Info"
    assert_selector "[role=dialog]", text: "Body"
  end
end
