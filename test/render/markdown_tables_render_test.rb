# frozen_string_literal: true

require "render_test_helper"
load_component "scroll_area", "scroll_area_component.rb.tt"
load_component "markdown", "markdown_component.rb.tt"

class MarkdownTablesRenderTest < ViewComponent::TestCase
  TABLE = "| Name | Paid | |\n|:--|--:|:-:|\n| *Dana* | `3` | <b>x</b> |\n| [Sam](/sam) | a\\|b |\n"

  def render_text(text) = render_inline(UI::MarkdownComponent.new(text: text))

  def test_a_table_scrolls_in_a_named_region_a_keyboard_can_reach
    render_text(TABLE)

    assert_selector "div.overflow-x-auto.focus-ring[role='group'][tabindex='0'][aria-label='Table'] > table"
    assert_selector "table > thead > tr > th[scope='col']", count: 2
    assert_selector "table > tbody > tr > td", count: 6
  end

  # A header without words would be read as a header with no name.
  def test_an_empty_header_is_a_plain_cell
    render_text(TABLE)

    assert_selector "thead td", count: 1
  end

  def test_cells_keep_their_formatting_and_escape_html
    render_text(TABLE)

    assert_equal ["Dana", "3", "<b>x</b>", "Sam", "a|b", ""], page.all("tbody td").map { |cell| cell.native.text }
    assert_selector "td > em", exact_text: "Dana"
    assert_link "Sam", href: "/sam"
  end

  def test_columns_line_up_as_typed
    render_text(TABLE)
    alignments = page.all("tbody tr:first-child td").map { |cell| cell[:class][/text-(start|center|end)/] }

    assert_equal %w[text-start text-end text-center], alignments
    assert_no_selector "[align]"
  end

  def test_an_alignment_we_do_not_know_is_ignored
    require "commonmarker"
    original = Commonmarker.method(:to_html)
    html = "<table id='a'><tr><td align='x' colspan='999' onclick='y'>a</td></tr></table>"
    Kernel.silence_warnings { Commonmarker.define_singleton_method(:to_html) { |*, **| html } }
    render_text("any")

    assert_equal %w[class dir], page.find("td").native.keys.sort
  ensure
    Kernel.silence_warnings { Commonmarker.define_singleton_method(:to_html, original) }
  end
end
