# frozen_string_literal: true

require "system_test_helper"
require "class_styles"
require "optional_gem"
%w[button scroll_area code_block markdown].each { |name| load_component name, "#{name}_component.rb.tt" }

module MarkdownPages
  extend OptionalGem

  HOSTILE = <<~'TEXT'
    <script>window.hit = 1</script><img src="/hit.png" onerror="window.hit = 1">

    <svg onload="window.hit = 1"><style>body { display: none }</style></svg><iframe src="/hit"></iframe>

    <button data-controller="copy" data-action="click->copy#copy" id="app" name="app">Copy</button>

    ![cat](/hit.png) ![dog](https://example.com/hit.png)

    [one](javascript:window.hit=1) [two](JAVA&#10;SCRIPT:window.hit=1) [three](///example.com) [four](//example.com)
    <javascript:window.hit=1> <data:text/html,x> [five](/\example.com) [six](/&#9;/example.com)

    [out](https://example.com/a) [in](/posts/1) [mail](mailto:dana@example.com)

    ```ruby" onmouseover="window.hit=1
    </code></pre><script>window.hit = 1</script>
    ```
  TEXT

  TABLE = "|#{"wide column |" * 40}\n|#{"-|" * 40}\n|#{"x|" * 40}\n"
  FULL = "# Plan\n\nSome *soft* [link](/a)\n\n- [x] done\n- [ ] open\n\n> quote\n\n1. one\n\n#{TABLE}\n```ruby\nputs 1\n```\n"

  module_function

  def page(text, **options)
    markdown = UI::MarkdownComponent.new(text: text, **options).render_in(ActionController::Base.new.view_context)
    %(<h1>Comments</h1>#{ClassStyles.with_styles(markdown)}<button>After</button>).html_safe
  end
end

BrowserHarness.scenario("markdown/hostile") { MarkdownPages.page(MarkdownPages::HOSTILE) }
BrowserHarness.scenario("markdown/hostile_plain") do
  MarkdownPages.without_gem("commonmarker", :Commonmarker, UI::MarkdownComponent) { MarkdownPages.page(MarkdownPages::HOSTILE) }
end
# Addresses that look as if they leave the site.
MarkdownPages::LOCAL = %w[/.//example.com ..//example.com ./\\example.com ?//example.com #//example.com /a//example.com /／example.com].freeze
BrowserHarness.scenario("markdown/local") { MarkdownPages.page(MarkdownPages::LOCAL.map { |address| "[x](#{address})" }.join(" ")) }
BrowserHarness.scenario("markdown/full") { MarkdownPages.page(MarkdownPages::FULL) }

class MarkdownSystemTest < BrowserTestCase
  # Every element inside the text, with the attributes that could act.
  ACTING = <<~JS
    [...document.querySelector("[dir=auto]").querySelectorAll("*")].filter((element) =>
      element.matches("script, style, img, svg:not([aria-hidden]), iframe, form, [id], [name], [style], [src]") ||
      element.getAttributeNames().some((name) => name.startsWith("on"))).map((element) => element.outerHTML)
  JS
  LINKS = '[...document.querySelectorAll("a")].map((link) => [link.textContent, link.protocol, link.host == location.host])'
  REQUESTS = 'performance.getEntriesByType("resource").map((entry) => entry.name).filter((name) => name.includes("hit"))'

  def test_nothing_typed_runs_loads_or_leaves_the_site
    %w[markdown/hostile markdown/hostile_plain].each do |scenario|
      visit_scenario(scenario)

      assert_text "onerror"
      assert_nil page.evaluate_script("window.hit")
      assert_equal [[], []], [page.evaluate_script(ACTING), page.evaluate_script(REQUESTS)]
    end
  end

  def test_only_the_harmless_links_are_links
    visit_scenario("markdown/hostile")

    assert_equal [["out", "https:", false], ["in", "http:", true], ["mail", "mailto:", false]], page.evaluate_script(LINKS)
  end

  def test_an_address_of_our_site_with_two_slashes_stays_on_it
    visit_scenario("markdown/local")

    assert_equal [["x", "http:", true]] * MarkdownPages::LOCAL.size, page.evaluate_script(LINKS)
  end

  def test_a_keyboard_reaches_the_link_the_table_and_the_code
    visit_scenario("markdown/full")
    stops = Array.new(5) do
      press(:Tab)
      page.evaluate_script('document.activeElement.getAttribute("aria-label") || document.activeElement.textContent')
    end

    assert_equal ["link", "Table", "Copy code", "ruby", "After"], stops
  end

  def test_the_arrow_keys_scroll_a_wide_table_and_not_the_page
    visit_scenario("markdown/full")
    table = find("[role=group][aria-label='Table']")
    2.times { press(:Tab) }
    press(:Right)
    Timeout.timeout(5) { sleep 0.02 until table.evaluate_script("this.scrollLeft") > 20 }

    assert_equal 0, page.evaluate_script("document.scrollingElement.scrollWidth - window.innerWidth")
  end

  def test_it_has_no_accessibility_violations
    visit_scenario("markdown/full")

    assert_axe_clean
  end
end
