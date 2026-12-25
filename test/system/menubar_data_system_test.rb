# frozen_string_literal: true

require "system_test_helper"
load_component "menubar", "menubar_menu_component.rb.tt"
load_component "menubar", "menubar_component.rb.tt"

BrowserHarness.scenario("menubar_data", controllers: %w[menu menubar],
  modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
  view = ActionController::Base.new.view_context
  menu = UI::MenubarComponent.new(label: "Main").render_in(view) do |bar|
    bar.with_menu(label: "Report") do |c|
      c.with_item(data: {action: "click->shop#track"}) { "Edit" }
      c.with_item("data-action": "click->shop#track") { "Copy" }
      c.with_item(data: {action: "click->menu#activate click->shop#track"}) { "Share" }
    end
    nil
  end
  view.safe_join([view.tag.div(menu, data: {controller: "shop"}), <<~HTML.html_safe])
    <script type="module">
      import { Application, Controller } from "@hotwired/stimulus"
      window.tracked = []
      Application.start().register("shop", class extends Controller {
        track({ target }) { window.tracked.push(target.textContent) }
      })
    </script>
  HTML
end

# The caller's data on the bar and on one of its entries, and something outside to click.
{nested: ->(name, event) { {data: {controller: name, action: "#{event}->#{name}#track"}} },
 flat: ->(name, event) { {"data-controller": name, "data-action": "#{event}->#{name}#track"} }}.each do |spelling, attrs|
  BrowserHarness.scenario("menubar_data/#{spelling}", controllers: %w[menu menubar],
    modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
    view = ActionController::Base.new.view_context
    menu = UI::MenubarComponent.new(label: "Main", **attrs.call("shop", "keydown")).render_in(view) do |bar|
      bar.with_menu(label: "Report", **attrs.call("stall", "click")) { |c| c.with_item { "Edit" } }
      bar.with_menu(label: "View") { |c| c.with_item { "Zoom" } }
      nil
    end
    view.safe_join([menu, view.tag.button("elsewhere", type: "button"), <<~HTML.html_safe])
      <script type="module">
        import { Application, Controller } from "@hotwired/stimulus"
        window.tracked = []
        const app = Application.start()
        app.register("shop", class extends Controller { track({ key }) { window.tracked.push(key) } })
        app.register("stall", class extends Controller { track({ target }) { window.tracked.push(target.textContent) } })
      </script>
    HTML
  end
end

# A caller's own action on an item must not cost the item the menu's.
class MenubarDataSystemTest < BrowserTestCase
  {"Edit" => 0, "Copy" => 1, "Share" => 2}.each do |label, steps|
    define_method(:"test_choosing_#{label}_runs_the_callers_action_and_closes_the_menu") do
      visit_scenario("menubar_data")
      find("[data-menu-target=trigger]").execute_script("this.focus()")
      press(:Down)
      steps.times { press(:Down) }
      press(:Enter)

      assert_no_selector "[role=menu]"
      assert_equal "Report", page.evaluate_script("document.activeElement.textContent.trim()")
      assert_equal [label], page.evaluate_script("window.tracked")
    end
  end

  def test_an_action_the_caller_repeats_is_wired_once
    visit_scenario("menubar_data")

    assert_equal "click->menu#activate click->shop#track", find_button("Share", visible: :all)["data-action"]
  end
end

# A caller's own controller and action, on the bar or on an entry, run beside the menubar's.
class MenubarWrapperDataSystemTest < BrowserTestCase
  %w[nested flat].each do |spelling|
    define_method(:"test_#{spelling}_data_on_the_bar_runs_the_callers_action_and_the_arrows_still_move") do
      visit_scenario("menubar_data/#{spelling}")
      find_button("Report").execute_script("this.focus()")
      press(:Right)

      assert_equal "View", page.evaluate_script("document.activeElement.textContent.trim()")
      assert_equal ["ArrowRight"], page.evaluate_script("window.tracked")
    end

    define_method(:"test_#{spelling}_data_on_an_entry_runs_the_callers_action_and_its_menu_still_works") do
      visit_scenario("menubar_data/#{spelling}")
      click_button "Report"

      assert_button "Edit"
      click_button "elsewhere"

      assert_no_button "Edit"
      assert_equal ["Report"], page.evaluate_script("window.tracked")
    end
  end
end
