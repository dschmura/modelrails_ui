# frozen_string_literal: true

require "system_test_helper"
require "class_styles"
load_component "button", "button_component.rb.tt"
load_component "scroll_area", "scroll_area_component.rb.tt"
load_component "code_block", "code_block_component.rb.tt"

module CodeBlockScroll
  def self.page(code, dir: "ltr")
    block = UI::CodeBlockComponent.new(code: code, title: "long.rb", copyable: false).render_in(ActionController::Base.new.view_context)
    %(<div dir="#{dir}">#{ClassStyles.with_styles(block)}<button>After</button></div>).html_safe
  end
end

BrowserHarness.refreshing_scenario("code_block/long", controllers: []) do
  CodeBlockScroll.page("#{"word " * 600}#{BrowserHarness.server_state}")
end
BrowserHarness.scenario("code_block/long_rtl") { CodeBlockScroll.page("word " * 600, dir: "rtl") }
BrowserHarness.scenario("code_block/short") { CodeBlockScroll.page("word") }

class CodeBlockScrollSystemTest < BrowserTestCase
  def block = find("[role=group][aria-label='long.rb']")

  def scrolled = block.evaluate_script("this.scrollLeft")

  def wait_until_scrolled = Timeout.timeout(5) { sleep 0.02 until scrolled > 20 }

  def focused = page.evaluate_script("document.activeElement")

  def test_the_arrow_keys_scroll_a_long_line_and_tab_goes_on
    %w[code_block/long code_block/long_rtl].each do |scenario|
      visit_scenario(scenario)
      press(:Tab)

      assert_equal block, focused
      assert_equal 0, scrolled
      press(:Right)
      wait_until_scrolled
      press(:Tab)

      assert_equal find("button", text: "After"), focused
    end
  end

  def test_a_short_block_is_a_tab_stop_too
    visit_scenario("code_block/short")
    press(:Tab)

    assert_equal block, focused
  end

  def test_the_page_itself_does_not_scroll_sideways
    visit_scenario("code_block/long")

    assert_operator block.evaluate_script("this.scrollWidth"), :>, 2000
    assert_equal 0, page.evaluate_script("document.scrollingElement.scrollWidth - window.innerWidth")
  end

  def test_a_page_refresh_keeps_the_place_in_the_code
    %w[code_block/long code_block/long/guarded].each do |scenario|
      visit_scenario(scenario)
      block.execute_script("this.scrollLeft = 300")
      refresh_page("changed-#{scenario.size}")

      assert_text "changed-#{scenario.size}"
      assert_equal 300, scrolled
    end
  end

  def test_it_has_no_accessibility_violations
    visit_scenario("code_block/long")

    assert_axe_clean
  end
end
