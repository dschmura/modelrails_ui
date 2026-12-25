# frozen_string_literal: true

require "system_test_helper"
load_component "navigation_menu", "navigation_menu_component.rb.tt"

BrowserHarness.scenario("navigation_menu/basic", controllers: %w[navigation-menu], modules: %w[overlays/top_layer]) do
  view = ActionController::Base.new.view_context
  menu = UI::NavigationMenuComponent.new.render_in(view) do |nav|
    nav.with_item(label: "Products") { view.tag.a("Widgets", href: "#widgets") + view.tag.p("New this week") }
    nav.with_item(label: "Company") { view.tag.a("About", href: "#about") }
  end
  menu + view.tag.button("elsewhere", type: "button", id: "outside")
end

# Links that keep the page, one of them scrolling it, and a field to type in.
BrowserHarness.scenario("navigation_menu/same_page", controllers: %w[navigation-menu], modules: %w[overlays/top_layer]) do
  view = ActionController::Base.new.view_context
  menu = UI::NavigationMenuComponent.new.render_in(view) do |nav|
    nav.with_item(label: "Products") do
      view.tag.a("Here", href: "#here") + view.tag.a("Below", href: "#below") + view.tag.input(name: "search", aria: {label: "Search"})
    end
  end
  menu + view.tag.h2("Below", id: "below", style: "margin: 2000px 0")
end

# The markup version 0.27.0 rendered.
BrowserHarness.scenario("navigation_menu/older_component", controllers: %w[navigation-menu], modules: %w[overlays/top_layer]) do
  view = ActionController::Base.new.view_context
  hover = "mouseenter->navigation-menu#open mouseleave->navigation-menu#scheduleClose"
  button = view.tag.button("Products", type: "button", aria: {expanded: "false", controls: "p"}, data: {navigation_menu_target: "trigger", state: "closed"})
  panel = view.tag.div(view.tag.a("Widgets", href: "#widgets"), id: "p", hidden: true, data: {navigation_menu_target: "content", action: hover})
  view.tag.div(button + panel, data: {controller: "navigation-menu", action: "#{hover} click@document->navigation-menu#closeOnClickOutside"}) +
    view.tag.button("elsewhere", type: "button", id: "outside")
end

# The APG disclosure navigation pattern, for keyboard, mouse and touch.
class NavigationMenuSystemTest < BrowserTestCase
  def setup
    super
    visit_scenario("navigation_menu/basic")
  end

  def trigger(label) = find("button", text: label)

  def focus_on(label) = trigger(label).execute_script("this.focus()")

  def focused = page.evaluate_script("document.activeElement.textContent.trim()")

  # Longer than the delay before a flyout the pointer left closes.
  def wait_out_the_close_delay = sleep(0.3)

  def assert_open(label, link)
    assert_selector "button[aria-expanded=true][data-state=open]", text: label
    assert_link link
  end

  def assert_closed(label, link)
    assert_selector "button[aria-expanded=false][data-state=closed]", text: label
    assert_no_link link
  end

  def tap(element)
    x, y = element.evaluate_script("(() => { const r = this.getBoundingClientRect(); return [r.x + r.width / 2, r.y + r.height / 2] })()")
    # Input.synthesizeTapGesture sends no click on headless Linux.
    browser = page.driver.browser.page
    browser.command("Emulation.setTouchEmulationEnabled", enabled: true)
    browser.command("Input.dispatchTouchEvent", type: "touchStart", touchPoints: [{x: x, y: y}])
    browser.command("Input.dispatchTouchEvent", type: "touchEnd", touchPoints: [])
  end

  {enter: :Enter, space: :Space}.each do |name, key|
    define_method(:"test_#{name}_opens_the_flyout_and_closes_it_again") do
      focus_on "Products"
      press key

      assert_open "Products", "Widgets"
      assert_equal "Products", focused
      press key

      assert_closed "Products", "Widgets"
      assert_no_stimulus_errors
    end
  end

  def test_tab_goes_from_the_trigger_into_the_panel
    focus_on "Products"
    press :Enter
    press :Tab

    assert_equal "Widgets", focused
    assert_open "Products", "Widgets"
  end

  def test_tab_skips_a_closed_panel
    focus_on "Products"
    press :Tab

    assert_equal "Company", focused
  end

  def test_escape_closes_and_returns_focus_to_the_trigger
    focus_on "Products"
    press :Enter
    press :Tab

    assert_equal "Widgets", focused
    press :Escape

    assert_closed "Products", "Widgets"
    assert_equal "Products", focused
  end

  def test_focus_leaving_the_item_closes_it
    focus_on "Products"
    press :Enter
    press :Tab

    assert_open "Products", "Widgets"
    press :Tab

    assert_closed "Products", "Widgets"
    assert_equal "Company", focused
  end

  def test_a_click_on_text_in_the_panel_leaves_it_open
    focus_on "Products"
    press :Enter
    find("p", text: "New this week").click
    wait_out_the_close_delay

    assert_open "Products", "Widgets"
  end

  def test_hover_opens_and_leaving_closes
    trigger("Products").hover

    assert_open "Products", "Widgets"
    find("#outside").hover

    assert_closed "Products", "Widgets"
  end

  def test_the_pointer_can_go_into_the_panel_and_back
    trigger("Products").hover
    find_link("Widgets").hover
    wait_out_the_close_delay

    assert_open "Products", "Widgets"
    trigger("Products").hover
    wait_out_the_close_delay

    assert_open "Products", "Widgets"
  end

  # The hover has just opened it, so this click is the one that was meant to.
  def test_the_first_click_after_a_hover_leaves_it_open_and_the_next_closes_it
    trigger("Products").click
    wait_out_the_close_delay

    assert_open "Products", "Widgets"
    trigger("Products").click

    assert_closed "Products", "Widgets"
    trigger("Products").click

    assert_open "Products", "Widgets"
  end

  def test_enter_closes_a_flyout_the_pointer_opened
    focus_on "Products"
    trigger("Products").hover

    assert_open "Products", "Widgets"
    press :Enter

    assert_closed "Products", "Widgets"
  end

  def test_escape_closes_a_hovered_flyout_and_leaves_focus_alone
    find("#outside").execute_script("this.focus()")
    trigger("Products").hover

    assert_open "Products", "Widgets"
    press :Escape

    assert_closed "Products", "Widgets"
    assert_equal "elsewhere", focused
  end

  def test_the_pointer_passing_over_leaves_a_flyout_the_keyboard_opened
    focus_on "Products"
    press :Enter
    trigger("Products").hover
    find("#outside").hover
    wait_out_the_close_delay

    assert_open "Products", "Widgets"
  end

  def test_the_pointer_leaving_does_not_hide_the_focused_link
    focus_on "Products"
    trigger("Products").hover

    assert_open "Products", "Widgets"
    press :Tab
    find("#outside").hover
    wait_out_the_close_delay

    assert_equal "Widgets", focused
    assert_open "Products", "Widgets"
  end

  %w[Here Below].each do |link|
    define_method(:"test_the_mouse_leaving_after_a_click_on_#{link}_closes_the_flyout_and_does_not_scroll") do
      visit_scenario("navigation_menu/same_page")
      trigger("Products").hover
      click_link link
      page.execute_script("window.scrollBy(0, 500)")
      scrolled_to = page.evaluate_script("window.scrollY")
      page.driver.browser.mouse.move(x: 1100, y: 850)

      assert_closed "Products", link
      assert_operator scrolled_to, :>=, 500
      assert_equal scrolled_to, page.evaluate_script("window.scrollY")
    end
  end

  def test_the_mouse_leaving_does_not_hide_a_field_being_typed_in
    visit_scenario("navigation_menu/same_page")
    trigger("Products").hover
    find_field("search").click
    press "wid"
    page.driver.browser.mouse.move(x: 1100, y: 850)
    wait_out_the_close_delay
    press "g"

    assert_field "search", with: "widg"
  end

  def test_opening_one_flyout_closes_the_other
    trigger("Products").hover

    assert_open "Products", "Widgets"
    trigger("Company").hover

    assert_open "Company", "About"
    assert_equal 1, all("button[aria-expanded=true]", wait: 0).size
  end

  def test_a_flyout_closed_by_another_hands_focus_to_its_trigger
    focus_on "Products"
    press :Enter
    press :Tab
    trigger("Company").hover

    assert_open "Company", "About"
    assert_closed "Products", "Widgets"
    assert_equal "Products", focused
  end

  def test_a_tap_opens_and_the_next_tap_closes
    tap trigger("Products")
    wait_out_the_close_delay

    assert_open "Products", "Widgets"
    tap trigger("Products")

    assert_closed "Products", "Widgets"
  end

  def test_a_click_or_tap_outside_closes
    trigger("Products").click

    assert_open "Products", "Widgets"
    find("#outside").click

    assert_closed "Products", "Widgets"
    tap trigger("Products")

    assert_open "Products", "Widgets"
    tap find("#outside")

    assert_closed "Products", "Widgets"
  end

  # Closing the panel moves this page, as it can in a browser without CSS anchor positioning.
  {"the_button" => [], "a_link_in_the_panel" => [:Tab]}.each do |place, keys|
    define_method(:"test_the_first_click_below_the_open_panel_works_with_focus_on_#{place}") do
      page.execute_script("document.querySelector('#outside').addEventListener('click', ({ target }) => target.textContent = 'clicked')")
      focus_on "Products"
      press :Enter
      keys.each { |key| press key }

      assert_open "Products", "Widgets"
      find("#outside").click

      assert_button "clicked"
      assert_closed "Products", "Widgets"
    end
  end

  # A host that keeps its own copy of the component still gets the new controller.
  def test_hover_still_works_with_the_older_component
    visit_scenario("navigation_menu/older_component")
    trigger("Products").hover

    assert_open "Products", "Widgets"
    find("#outside").hover

    assert_closed "Products", "Widgets"
    assert_no_stimulus_errors
  end

  def test_an_open_flyout_is_clean_for_axe
    focus_on "Products"
    press :Enter

    assert_open "Products", "Widgets"
    assert_axe_clean
  end
end
