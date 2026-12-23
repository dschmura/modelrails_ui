# frozen_string_literal: true

require "system_test_helper"
load_component "navigation_menu", "navigation_menu_component.rb.tt"

BrowserHarness.scenario("navigation_menu_data", controllers: %w[navigation-menu], modules: %w[overlays/top_layer]) do
  view = ActionController::Base.new.view_context
  UI::NavigationMenuComponent.new.render_in(view) do |nav|
    nav.with_item(label: "Products", data: {testid: "products", action: "click->shop#track"}) { view.tag.a("Widgets", href: "#widgets") }
    nav.with_item(label: "Company", "data-action": "click->shop#track") { view.tag.a("About", href: "#about") }
  end
end

# A caller's own data on an entry must not cost the entry its flyout.
class NavigationMenuDataSystemTest < BrowserTestCase
  {"Products" => "Widgets", "Company" => "About"}.each do |label, link|
    define_method(:"test_#{label}_opens_with_the_mouse") do
      visit_scenario("navigation_menu_data")
      find_button(label).hover

      assert_link link
      assert_no_stimulus_errors
    end

    define_method(:"test_#{label}_opens_with_the_keyboard") do
      visit_scenario("navigation_menu_data")
      find_button(label).execute_script("this.focus()")
      press :Enter

      assert_link link
      assert_no_stimulus_errors
    end
  end
end
