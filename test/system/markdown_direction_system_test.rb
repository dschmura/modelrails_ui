# frozen_string_literal: true

require "system_test_helper"
require "class_styles"
%w[button scroll_area code_block markdown].each { |name| load_component name, "#{name}_component.rb.tt" }

module MarkdownDirection
  WORDS = {"english" => "word", "arabic" => "كلمة"}.freeze
  TEXT = <<~TEXT
    %{one}.

    # %{one}!

    1. %{one}.
       - %{two}.
    2. %{two}.

    > %{one}.
    >
    > %{two}.
    >
    > > %{one}.

    | %{one} | %{two} |
    |---|---|
    | %{two}. | %{one}. |

    ```
    %{one}
    ```
  TEXT

  def self.page(first)
    one, two = (first == "arabic") ? WORDS.values.reverse : WORDS.values
    markdown = UI::MarkdownComponent.new(text: format(TEXT, one: one, two: two))
    ClassStyles.with_styles(markdown.render_in(ActionController::Base.new.view_context))
  end
end

%w[english arabic].each { |first| BrowserHarness.scenario("markdown/#{first}_first") { MarkdownDirection.page(first) } }

class MarkdownDirectionSystemTest < BrowserTestCase
  DIRECTIONS = "[...document.querySelectorAll(arguments[0])].map((element) => getComputedStyle(element).direction)"
  # Where the full stop stands: after the word on the right in English, on the left in Arabic.
  STOPS = <<~JS
    [...document.querySelectorAll(arguments[0])].map((element) => {
      const text = [...element.childNodes].find((node) => node.nodeType == 3 && node.data.trim())
      const at = (index) => { const range = new Range(); range.setStart(text, index); range.setEnd(text, index + 1); return range.getBoundingClientRect().left }
      return at(text.data.trim().length - 1) > at(0) ? "ltr" : "rtl"
    })
  JS

  # The direction of the first words, then of the other ones.
  FIRST = {"english" => %w[ltr rtl], "arabic" => %w[rtl ltr]}.freeze

  def directions(selector) = page.evaluate_script(DIRECTIONS, selector)

  def each_order
    FIRST.each do |first, (one, two)|
      visit_scenario("markdown/#{first}_first")
      yield one, two
    end
  end

  def test_each_paragraph_and_heading_reads_in_its_own_direction
    each_order do |one, two|
      assert_equal [one, one, two, one], directions("p:not([data-copy-target])")
      assert_equal [one], directions("h2")
    end
  end

  def test_each_cell_and_list_item_reads_in_its_own_direction
    each_order do |one, two|
      assert_equal [one, two, two, one], directions("th, td")
      assert_equal [one, two, two], page.evaluate_script(STOPS, "li")
    end
  end

  # The numbers, the bar and the first column.
  def test_a_list_a_quote_and_a_table_start_on_the_side_of_their_first_words
    each_order do |one, two|
      assert_equal [one, two, one], directions("ol, ul, table")
      assert_equal [one, one], directions("blockquote")
      assert_equal ["ltr"], directions("pre")
    end
  end
end
