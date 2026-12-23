# frozen_string_literal: true

require "system_test_helper"
load_component "hover_card", "hover_card_component.rb.tt"

BrowserHarness.refreshing_scenario("hover_card_turbo", controllers: %w[floating], modules: %w[overlays/top_layer]) do
  view = ActionController::Base.new.view_context
  UI::HoverCardComponent.new(id: "x").render_in(view) do |card|
    card.with_trigger { view.link_to("Kim", "#") }
    "Body"
  end
end

class HoverCardTurboSystemTest < BrowserTestCase
  def test_a_hover_card_is_closed_when_the_back_button_returns_to_it
    visit_scenario("hover_card_turbo")
    find_link("Kim").hover

    assert_selector "[data-controller=floating][data-state=open]"
    leave_and_come_back

    assert_selector "[data-controller=floating][data-state=closed]"
    find_link("Kim").hover

    assert_selector "[data-controller=floating][data-state=open]"
  end
end
