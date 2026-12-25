# frozen_string_literal: true

require "system_test_helper"
load_component "popover", "popover_component.rb.tt"

module PopoverDataScenario
  module_function

  def add(name, **attrs)
    BrowserHarness.scenario("popover_data/#{name}", controllers: %w[floating], modules: %w[overlays/top_layer]) do
      view = ActionController::Base.new.view_context
      popover = UI::PopoverComponent.new(label: "Account", id: "account", **attrs).render_in(view) do |c|
        c.with_trigger { "Open popover" }
        "Signed in"
      end
      view.safe_join([popover, view.tag.button("elsewhere", type: "button"), <<~HTML.html_safe])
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

PopoverDataScenario.add("nested", data: {controller: "shop", action: "click->shop#track"})
PopoverDataScenario.add("flat", "data-controller": "shop", "data-action": "click->shop#track")

# A caller's own controller and action on the wrapper run beside the popover's.
class PopoverDataSystemTest < BrowserTestCase
  %w[nested flat].each do |spelling|
    define_method(:"test_#{spelling}_data_runs_the_callers_action_and_the_popover_still_works") do
      visit_scenario("popover_data/#{spelling}")
      click_button "Open popover"

      assert_selector "#account"
      assert_equal 1, page.evaluate_script("window.tracked")
      click_button "elsewhere"

      assert_no_selector "#account"
      assert_equal 1, page.evaluate_script("window.tracked")
    end
  end
end
