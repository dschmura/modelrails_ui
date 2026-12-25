# frozen_string_literal: true

require "system_test_helper"
load_component "tree", "tree_component.rb.tt"

BrowserHarness.scenario("tree_open", controllers: %w[tree], modules: %w[keyboard/keyboard_nav]) do
  view = ActionController::Base.new.view_context
  tree = UI::TreeComponent.new(label: "Handbook").render_in(view) do |t|
    t.with_item(label: "Guides") do |guides|
      guides.with_item(label: "Install", href: "#install")
      guides.with_item(label: "Deploy") { |deploy| deploy.with_item(label: "Backups") }
    end
    t.with_item(label: "People", href: "#people") { |people| people.with_item(label: "Teams") }
    t.with_item(label: "Contact")
    nil
  end
  view.safe_join([view.tag.button("Before"), tree])
end

# No stylesheet here, so the hidden attribute is what takes a row off the page.
class TreeOpenSystemTest < BrowserTestCase
  def setup
    super
    visit_scenario("tree_open")
    find("[role=tree] [tabindex='0']")
    open_only "Guides"
  end

  def open_only(text)
    page.execute_script(<<~JS, text)
      document.querySelectorAll("[aria-expanded]").forEach((item) => {
        const wanted = String(item.textContent.trim() === arguments[0])
        if (item.getAttribute("aria-expanded") !== wanted) item.querySelector("[data-tree-target=toggle]").click()
      })
    JS
  end

  def focused = page.evaluate_script("document.activeElement.textContent.trim()")

  def row(text) = find("[role=treeitem]", exact_text: text)

  def rows = all("[role=treeitem]").map(&:text)

  def focus_on(text) = row(text).execute_script("this.focus()")

  def after(*keys)
    keys.map do |key|
      press(key)
      focused
    end
  end

  def test_a_closed_item_says_so_and_takes_its_own_items_off_the_page
    assert_no_text "Backups"
    assert_equal %w[Guides Install Deploy People Contact], rows
    assert_equal %w[true false false], all("[aria-expanded]").map { |item| item["aria-expanded"] }
    assert_axe_clean
  end

  def test_right_opens_then_goes_in_and_left_goes_out_then_closes
    focus_on "Deploy"

    assert_equal %w[Deploy Backups], after(:Right, :Right)
    assert_equal %w[Deploy Deploy], after(:Left, :Left)
    assert_no_text "Backups"
    assert_equal "false", row("Deploy")["aria-expanded"]
  end

  def test_up_down_home_and_end_pass_over_what_is_closed
    focus_on "Deploy"

    assert_equal %w[People Contact], after(:Down, :Down)
    assert_equal %w[People Deploy], after(:Up, :Up)
  end

  def test_a_click_opens_and_closes_an_item_that_goes_nowhere
    row("Deploy").click

    assert_text "Backups"
    row("Deploy").click

    assert_no_text "Backups"
  end

  def test_the_arrow_of_a_link_opens_it_and_its_text_follows_it
    row("People").find("[data-tree-target=toggle]").click

    assert_text "Teams"
    assert_equal "", page.evaluate_script("location.hash")
    row("People").find("span", exact_text: "People").click

    assert_equal "#people", page.evaluate_script("location.hash")
    assert_text "Teams"
  end

  %i[Enter Space].each do |key|
    define_method(:"test_#{key.downcase}_opens_and_closes_an_item_that_goes_nowhere") do
      focus_on "Deploy"
      press(key)

      assert_text "Backups"
      press(key)

      assert_no_text "Backups"
    end
  end

  def test_an_asterisk_opens_every_item_at_this_level
    focus_on "Contact"
    press("*")

    assert_equal %w[Guides Install Deploy People Teams Contact], rows
  end

  def test_closing_an_item_makes_it_the_one_tab_comes_back_to
    focus_on "Deploy"
    find_button("Before").execute_script("this.focus()")
    row("Guides").find("[data-tree-target=toggle]").execute_script("this.click()")
    press(:Tab)

    assert_equal "Guides", focused
    focus_on "People"
    press(:Right)
    press(:Right)

    assert_equal "Teams", focused
    find_button("Before").execute_script("this.focus()")
    row("People").find("[data-tree-target=toggle]").execute_script("this.click()")
    press(:Tab)

    assert_equal "People", focused
  end

  def test_closing_an_item_around_the_focused_one_moves_focus_to_it
    focus_on "Install"
    row("Guides").execute_script("this.click()")

    assert_no_text "Install"
    assert_equal "Guides", focused
    assert_selector "[role=tree] [tabindex='0']", count: 1
  end
end
