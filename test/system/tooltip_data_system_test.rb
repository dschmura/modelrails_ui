# frozen_string_literal: true

require "system_test_helper"
load_component "tooltip", "tooltip_component.rb.tt"

module TooltipDataScenario
  module_function

  def add(name, **attrs)
    BrowserHarness.scenario("tooltip_data/#{name}", controllers: %w[floating], modules: %w[overlays/top_layer]) do
      view = ActionController::Base.new.view_context
      tooltip = UI::TooltipComponent.new(text: "Save to library", id: "tip", **attrs).render_in(view) { "Save" }
      view.safe_join([tooltip, view.tag.button("elsewhere", type: "button"), <<~HTML.html_safe])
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

TooltipDataScenario.add("nested", data: {controller: "shop", action: "mouseenter->shop#track"})
TooltipDataScenario.add("flat", "data-controller": "shop", "data-action": "mouseenter->shop#track")

# A caller's own controller and action on the wrapper run beside the tooltip's.
class TooltipDataSystemTest < BrowserTestCase
  %w[nested flat].each do |spelling|
    define_method(:"test_#{spelling}_data_runs_the_callers_action_and_the_tooltip_still_works") do
      visit_scenario("tooltip_data/#{spelling}")
      find("[aria-describedby=tip]").hover
      press :Escape

      assert_selector "[aria-describedby=tip][data-dismissed]"
      assert_equal 1, page.evaluate_script("window.tracked")
      find_button("elsewhere").hover

      assert_no_selector "[data-dismissed]"
    end
  end
end
