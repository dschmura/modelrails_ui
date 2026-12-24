# frozen_string_literal: true

require "system_test_helper"
load_component "menubar", "menubar_menu_component.rb.tt"
load_component "menubar", "menubar_component.rb.tt"

{"with_ids" => ["x", "y"], "without_ids" => []}.each do |name, (file, edit)|
  BrowserHarness.refreshing_scenario("menubar_turbo/#{name}", controllers: %w[menu menubar],
    modules: %w[overlays/top_layer keyboard/keyboard_nav]) do
    UI::MenubarComponent.new(label: "Main").render_in(ActionController::Base.new.view_context) do |bar|
      bar.with_menu(label: "File", **{id: file}.compact) { |menu| menu.with_item { "New" } }
      bar.with_menu(label: "Edit", **{id: edit}.compact) { |menu| menu.with_item { "Undo" } }
    end
  end
end

# The server sends every item of the bar out of the tab order.
class MenubarTurboSystemTest < BrowserTestCase
  def test_tab_reaches_the_menubar_after_a_refresh
    ["with_ids", "without_ids", "with_ids/guarded", "without_ids/guarded"].each do |name|
      visit_scenario("menubar_turbo/#{name}")
      refresh_page
      page.execute_script("document.querySelector('main').focus()")
      press(:Tab)

      assert_equal "File", page.evaluate_script("document.activeElement.textContent"), name
    end
  end

  def test_the_focused_item_is_the_one_tab_stop_after_a_refresh
    ["", "/guarded"].each do |guard|
      visit_scenario("menubar_turbo/with_ids#{guard}")
      find_button("File").click
      press(:Escape)
      press(:Right)
      refresh_page

      assert_equal "Edit", page.evaluate_script("document.activeElement.textContent")
      assert_selector "[role=menubar] > div > [tabindex='0']", count: 1, text: "Edit"
    end
  end

  def test_tab_reaches_the_menubar_after_a_stream_replaces_its_tab_stop
    visit_scenario("menubar_turbo/with_ids")
    stream(:replace, entry("Files"))

    assert_button "Files"
    assert_one_tab_stop "Files"

    page.execute_script("document.querySelector('main').focus()")
    press(:Tab)

    assert_equal "Files", focused_text
  end

  def test_tab_reaches_the_menubar_after_a_stream_removes_its_tab_stop
    visit_scenario("menubar_turbo/with_ids")
    stream(:remove)

    assert_no_button "File"
    assert_one_tab_stop "Edit"
  end

  def test_a_stream_leaves_the_tab_stop_on_the_item_that_has_it
    visit_scenario("menubar_turbo/with_ids")
    find_button("File").click
    press(:Escape)
    press(:Right)
    stream(:replace, entry("Files"))

    assert_button "Files"
    assert_one_tab_stop "Edit"
    assert_equal "Edit", focused_text
  end

  private

  def entry(label)
    UI::MenubarMenuComponent.new(label: label).render_in(ActionController::Base.new.view_context) do |menu|
      menu.with_item { "New" }
    end
  end

  # Turbo's stream for the first entry of the bar, as a broadcast delivers it.
  def stream(action, html = "")
    page.execute_script(<<~JS, action, html)
      const [action, html] = arguments
      document.body.insertAdjacentHTML("beforeend",
        `<turbo-stream action="${action}" targets="[role=menubar] > div:first-child"><template>${html}</template></turbo-stream>`)
    JS
  end

  def focused_text = page.evaluate_script("document.activeElement.textContent")

  def assert_one_tab_stop(label)
    assert_selector "[role=menubar] > div > [tabindex='0']", count: 1, text: label, exact_text: true
  end
end
