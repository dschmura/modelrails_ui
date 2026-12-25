# frozen_string_literal: true

require "system_test_helper"
load_component "hover_card", "hover_card_component.rb.tt"

module HoverCardDataScenario
  module_function

  def add(name, **attrs)
    BrowserHarness.scenario("hover_card_data/#{name}", controllers: %w[floating], modules: %w[overlays/top_layer]) do
      view = ActionController::Base.new.view_context
      card = UI::HoverCardComponent.new(id: "card", **attrs).render_in(view) do |c|
        c.with_trigger { view.link_to("Kim", "#kim") }
        "Designer"
      end
      view.safe_join([card, view.tag.button("elsewhere", type: "button"), <<~HTML.html_safe])
        <script type="module">
          import { Application, Controller } from "@hotwired/stimulus"
          window.tracked = 0
          Application.start().register("shop", class extends Controller {
            track() { window.tracked++ }
          })
        </script>
      HTML
    end
  end
end

HoverCardDataScenario.add("nested", data: {controller: "shop", action: "mouseenter->shop#track"})
HoverCardDataScenario.add("flat", "data-controller": "shop", "data-action": "mouseenter->shop#track")

# A caller's own controller and action on the wrapper run beside the card's.
class HoverCardDataSystemTest < BrowserTestCase
  %w[nested flat].each do |spelling|
    define_method(:"test_#{spelling}_data_runs_the_callers_action_and_the_card_still_works") do
      visit_scenario("hover_card_data/#{spelling}")
      find_link("Kim").hover

      assert_selector "[data-controller~=floating][data-state=open]"
      assert_equal 1, page.evaluate_script("window.tracked")
      find_button("elsewhere").hover

      assert_selector "[data-controller~=floating][data-state=closed]"
    end
  end
end
