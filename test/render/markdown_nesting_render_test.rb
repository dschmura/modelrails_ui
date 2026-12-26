# frozen_string_literal: true

require "render_test_helper"
load_component "markdown", "markdown_component.rb.tt"

class MarkdownNestingRenderTest < ViewComponent::TestCase
  def render_text(text) = render_inline(UI::MarkdownComponent.new(text: text))

  def test_the_indent_stops_after_four_levels_and_the_levels_stay
    render_text("#{">" * 9} deep\n\n#{"- " * 9}deep")

    assert_equal [9, 4], [page.all("blockquote").size, page.all("blockquote.border-s-4.ps-4").size]
    assert_equal [9, 4, 5], [page.all("ul").size, page.all("ul.ps-6").size, page.all("ul.list-inside:not(.ps-6)").size]
  end

  def test_quotes_lists_and_tasks_share_the_four_levels
    render_text("> > - - - [ ] deep\n\n> again")

    assert_equal %w[true true true true false], page.all("blockquote, ul").first(5).map { |block| block[:class].match?(/\bps-/).to_s }
    assert_selector "ul.list-none:not(.ps-6) svg"
    assert_selector "div > blockquote.ps-4 > p", exact_text: "again"
  end

  # A number longer than its indent would be cut on the left and read as another one.
  def test_a_long_list_number_gets_the_room_it_needs
    classes = ["8. a\n9. b", "9. a\n10. b", "99. a", "99. a\n100. b", "1986. a"].map do |text|
      render_text(text).at_css("ol")["class"][/ps-\d|list-inside/]
    end

    assert_equal %w[ps-6 ps-8 ps-8 list-inside list-inside], classes
  end
end
