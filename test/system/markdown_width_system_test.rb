# frozen_string_literal: true

require "system_test_helper"
%w[button scroll_area code_block markdown].each { |name| load_component name, "#{name}_component.rb.tt" }

module MarkdownWidth
  # What Tailwind writes for the classes that decide the width.
  CSS = <<~CSS
    * { box-sizing: border-box } body, blockquote, ul, ol, p { margin: 0 } ul, ol { padding: 0 } main { padding: 0 16px }
    .break-words { overflow-wrap: break-word } .overflow-x-auto { overflow-x: auto }
    .list-decimal { list-style-type: decimal } .list-disc { list-style-type: disc } .list-none { list-style-type: none }
    .list-inside { list-style-position: inside } .border-s-4 { border-inline-start: 4px solid }
    .ps-4 { padding-inline-start: 1rem } .ps-6 { padding-inline-start: 1.5rem } .ps-8 { padding-inline-start: 2rem }
    .size-4 { width: 1rem; height: 1rem } [class*=":-ms-6"] > li > svg { margin-inline-start: -1.5rem }
  CSS
  DEEP = {"quotes" => "#{">" * 90} deep", "bullets" => "#{"- " * 45}deep", "numbers" => "#{"99. " * 40}deep",
          "tasks" => Array.new(40) { |level| "#{"  " * level}- [ ] deep" }.join("\n"), "mixed" => "#{"> - " * 30}deep"}.freeze

  def self.page(text)
    markdown = UI::MarkdownComponent.new(text: text).render_in(ActionController::Base.new.view_context)
    "<style>#{CSS}</style>#{markdown}".html_safe
  end
end

MarkdownWidth::DEEP.each { |name, text| BrowserHarness.scenario("markdown/deep_#{name}") { MarkdownWidth.page(text) } }

class MarkdownWidthSystemTest < BrowserTestCase
  TOO_WIDE = "document.scrollingElement.scrollWidth - document.scrollingElement.clientWidth"
  # The room the deepest word has, on the line of its own block.
  ROOM = '[...document.querySelectorAll("p, li")].filter((block) => !block.querySelector("p, li")).at(-1).getBoundingClientRect().width'

  def teardown
    page.current_window.resize_to(1200, 900)
    super
  end

  [390, 320].each do |width|
    define_method(:"test_deep_text_fits_a_screen_of_#{width}") do
      page.current_window.resize_to(width, 800)
      measured = MarkdownWidth::DEEP.keys.to_h do |name|
        visit_scenario("markdown/deep_#{name}")
        [name, [page.evaluate_script(TOO_WIDE), page.evaluate_script(ROOM) >= 150]]
      end

      assert_equal MarkdownWidth::DEEP.transform_values { [0, true] }, measured
    end
  end
end
