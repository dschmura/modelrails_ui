# frozen_string_literal: true

require "render_test_helper"
load_component "markdown", "markdown_component.rb.tt"

class MarkdownFormattingRenderTest < ViewComponent::TestCase
  def render_text(text) = render_inline(UI::MarkdownComponent.new(text: text))

  def html(text) = render_text(text).at_css("div").inner_html.strip

  def test_paragraphs_and_emphasis
    render_text("Some *soft* and **strong** and ~~gone~~ text\nand a second line")

    assert_equal %w[em strong del br], page.all("p > *", visible: :all).map(&:tag_name)
    assert_equal %w[soft strong gone], page.all("p > *").map(&:text).reject(&:empty?)
  end

  def test_lists_keep_their_marker_their_nesting_and_their_first_number
    render_text("- one\n  - inside\n- two\n\ntext\n\n7. seven\n8. eight\n")

    assert_selector "ul.list-disc > li", count: 3
    assert_selector "ul ul > li", exact_text: "inside"
    assert_selector "ol.list-decimal[start='7'] > li", count: 2
  end

  def test_quotes_lines_and_code_in_a_sentence
    render_text("> quoted\n\n---\n\nRun `a < b && c` now")

    assert_selector "blockquote > p", exact_text: "quoted"
    assert_selector "hr"
    assert_selector "p > code.font-mono", exact_text: "a < b && c"
  end

  def test_html_somebody_typed_shows_as_text
    render_text("Use <b>bold</b>\n\n<div class=\"x\">\none\n</div>")

    assert_no_selector "b, div div"
    assert_selector "p", exact_text: "Use <b>bold</b>"
    assert_equal "&lt;div class=\"x\"&gt;<br>one<br>&lt;/div&gt;", page.all("p").last.native.inner_html
  end

  def test_html_somebody_typed_in_a_quote_or_a_list_keeps_its_lines
    render_text("> <div>\n> one\n> </div>\n\n- a\n- <div>\n  one\n  two")

    assert_equal ["&lt;div&gt;<br>one<br>&lt;/div&gt;"], page.all("blockquote > p").map { |quote| quote.native.inner_html }
    assert_equal ["&lt;div&gt;<br>one<br>two"], page.all("li > p").map { |line| line.native.inner_html }
  end

  def test_a_line_break_in_a_list_is_not_doubled
    render_text("- a\n  b\n  *c*")

    assert_equal "a<br>\nb<br>\n<em>c</em>", page.find("li").native.inner_html
  end

  def test_an_emoji_code_stays_as_typed
    assert_equal %(<p dir="auto">:smile:</p>), html(":smile:")
  end
end
