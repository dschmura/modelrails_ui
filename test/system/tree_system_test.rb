# frozen_string_literal: true

require "system_test_helper"
load_component "tree", "tree_component.rb.tt"

TREE_ITEMS = lambda do |tree|
  tree.with_item(label: "Guides", expanded: true) do |guides|
    guides.with_item(label: "Install", href: "#install")
    guides.with_item(label: "Deploy", expanded: true) { |deploy| deploy.with_item(label: "Backups") }
  end
  tree.with_item(label: "Contact", href: "#contact")
  nil
end

{
  "basic" => {},
  "right_to_left" => {dir: "rtl"},
  "shared" => {data: {controller: "shop", action: "keydown->shop#count"}}
}.each do |name, options|
  BrowserHarness.scenario("tree/#{name}", controllers: %w[tree], modules: %w[keyboard/keyboard_nav]) do
    view = ActionController::Base.new.view_context
    tree = UI::TreeComponent.new(label: "Handbook", **options).render_in(view, &TREE_ITEMS)
    view.safe_join([view.tag.button("Before"), tree, view.tag.button("After"), <<~HTML.html_safe])
      <script type="module">
        import { Application, Controller } from "@hotwired/stimulus"
        window.counted = []
        Application.start().register("shop", class extends Controller {
          count({ key }) { window.counted.push(key) }
        })
      </script>
    HTML
  end
end

BrowserHarness.scenario("tree/current", controllers: %w[tree], modules: %w[keyboard/keyboard_nav]) do
  view = ActionController::Base.new.view_context
  tree = UI::TreeComponent.new(label: "Handbook").render_in(view) do |t|
    t.with_item(label: "Install", href: "#install")
    t.with_item(label: "Contact", href: "#contact", "aria-current": "page")
    nil
  end
  view.safe_join([view.tag.button("Before"), tree])
end

BrowserHarness.scenario("tree/closed", controllers: %w[tree], modules: %w[keyboard/keyboard_nav]) do
  view = ActionController::Base.new.view_context
  UI::TreeComponent.new(label: "Handbook").render_in(view) do |tree|
    tree.with_item(label: "Guides") { |guides| guides.with_item(label: "Install", "aria-current": "page") }
    tree.with_item(label: "People", expanded: true) { |people| people.with_item(label: "Teams") }
    nil
  end
end

BrowserHarness.scenario("tree/type_ahead", controllers: %w[tree], modules: %w[keyboard/keyboard_nav]) do
  view = ActionController::Base.new.view_context
  UI::TreeComponent.new(label: "Handbook").render_in(view) do |tree|
    tree.with_item(label: "Archive") { |archive| archive.with_item(label: "Mailing list") }
    %w[Minutes Meetings Members Contact].each { |label| tree.with_item(label: label) }
    ["New York", "New York Office"].each { |label| tree.with_item(label: label, href: "#new-york") }
    nil
  end
end

class TreeSystemTest < BrowserTestCase
  def focused = page.evaluate_script("document.activeElement.textContent.trim()")

  def enter(name)
    visit_scenario("tree/#{name}")

    assert_selector "[role=tree] [tabindex='0']", count: 1
    find_button("Before").execute_script("this.focus()")
    press(:Tab)
  end

  def after(*keys)
    keys.map do |key|
      press(key)
      focused
    end
  end

  def test_tab_goes_in_once_and_out_once
    enter("basic")

    assert_equal "Guides", focused
    assert_equal ["After"], after(:Tab)
    assert_no_stimulus_errors
    assert_axe_clean
  end

  def test_down_and_up_walk_the_rows_and_stop_at_the_ends
    enter("basic")

    assert_equal %w[Install Deploy Backups Contact Contact], after(:Down, :Down, :Down, :Down, :Down)
    assert_equal %w[Backups Deploy Install Guides Guides], after(:Up, :Up, :Up, :Up, :Up)
  end

  def test_home_and_end_go_to_the_first_and_last_row
    enter("basic")

    assert_equal %w[Contact Guides], after(:End, :Home)
  end

  def test_right_goes_to_the_first_item_inside_and_left_to_the_one_around
    enter("basic")

    assert_equal %w[Install Install Guides], after(:Right, :Right, :Left)
    press(:End)
    press(:Up)

    assert_equal %w[Deploy Backups], after(:Left, :Right)
  end

  def test_left_and_right_follow_the_reading_direction
    enter("right_to_left")

    assert_equal %w[Install Guides], after(:Left, :Right)
  end

  def test_tab_goes_to_the_current_page_first
    enter("current")

    assert_equal "Contact", focused
  end

  def test_tab_comes_back_to_the_row_you_left
    enter("basic")

    assert_equal %w[Install After Install], after(:Down, :Tab, [:shift, :Tab])
  end

  {Enter: "#install", Space: "#contact"}.each do |key, address|
    define_method(:"test_#{key.downcase}_follows_a_link") do
      enter("basic")
      find("[role=treeitem][href='#{address}']").execute_script("this.focus()")
      press(key)

      assert_equal address, page.evaluate_script("location.hash")
    end
  end

  def test_only_an_item_the_app_opens_starts_open
    visit_scenario("tree/closed")

    assert_no_text "Install"
    assert_equal %w[Guides People Teams], all("[role=treeitem]").map(&:text)
    assert_equal %w[false true], all("[aria-expanded]").map { |item| item["aria-expanded"] }
    assert_selector "[role=treeitem][tabindex='0']", count: 1, exact_text: "Guides"
    assert_axe_clean
  end

  def typed(*keys)
    visit_scenario("tree/type_ahead")
    find("[role=tree] [tabindex='0']").execute_script("this.focus()")
    after(*keys).last
  end

  def test_a_letter_goes_to_the_next_row_that_starts_with_it
    assert_equal "Minutes", typed("m")
  end

  def test_more_letters_narrow_it_and_stay_on_a_row_that_still_fits
    assert_equal "Meetings", typed("m", "e")
    assert_equal "Meetings", typed("m", "e", "e")
    assert_equal "Members", typed("m", "e", "m")
  end

  def test_a_space_between_words_is_one_more_letter
    assert_equal "New York Office", typed(*"new york o".chars)
    assert_empty URI(current_url).fragment.to_s
  end

  def test_a_space_that_fits_no_name_presses_the_row_at_once
    assert_equal "Archive", typed("a", :Space)
    assert_selector "[aria-expanded='true']", exact_text: "Archive"
    press(:Space)

    assert_selector "[aria-expanded='false']", exact_text: "Archive"
  end

  def test_a_space_after_an_arrow_key_presses_the_row
    assert_equal "Archive", typed("m", :Home, :Space)
    assert_selector "[aria-expanded='true']", exact_text: "Archive"
  end

  def test_it_starts_again_at_the_top
    assert_equal "Archive", typed(:End, "a")
  end

  def test_a_row_inside_a_closed_item_is_not_found
    assert_equal "Minutes", typed("m", "a")
  end

  def test_a_letter_with_a_modifier_key_is_left_to_the_browser
    assert_equal "Archive", typed([:ctrl, "m"])
  end

  def test_the_callers_own_controller_runs_beside_it
    enter("shared")

    assert_equal %w[Install], after(:Down)
    assert_equal %w[ArrowDown], page.evaluate_script("window.counted")
  end
end
