# frozen_string_literal: true

require "system_test_helper"
load_component "navbar", "navbar_component.rb.tt"

BrowserHarness.refreshing_scenario("navbar_turbo", controllers: %w[navbar]) do
  UI::NavbarComponent.new(brand: "Home", items: [{label: "One", href: "#"}]).render_in(ActionController::Base.new.view_context)
end

# The first of two navbars has lost its button.
BrowserHarness.scenario("navbar_turbo/no_button", controllers: %w[navbar]) do
  view = ActionController::Base.new.view_context
  broken = view.tag.div(view.tag.div(hidden: true, data: {navbar_target: "menu"}), data: {controller: "navbar"})
  broken + UI::NavbarComponent.new(brand: "Home", items: [{label: "One", href: "#"}]).render_in(view)
end

# What Turbo does to a page with an open mobile menu.
class NavbarTurboSystemTest < BrowserTestCase
  # Its menu has a new id on every render, so a refresh replaces it.
  def test_the_button_says_a_refresh_closed_its_menu
    ["", "/guarded"].each do |guard|
      visit_scenario("navbar_turbo#{guard}")
      find("[data-navbar-target=toggle]").click

      assert_open
      refresh_page

      assert_selector "[data-navbar-target=toggle][aria-expanded=false]"
      assert_no_selector "[data-navbar-target=menu]"
    end
  end

  def test_a_navbar_without_its_button_leaves_the_next_one_working
    visit_scenario("navbar_turbo/no_button")
    find("[data-navbar-target=toggle]").click

    assert_open
    assert_no_stimulus_errors
  end

  private

  def assert_open
    assert_selector "[data-navbar-target=toggle][aria-expanded=true]"
    assert_selector "[data-navbar-target=menu]"
  end
end
