# frozen_string_literal: true

require "render_test_helper"
load_component "markdown", "markdown_component.rb.tt"

class MarkdownHeadingsRenderTest < ViewComponent::TestCase
  def levels(text, **options)
    page = render_inline(UI::MarkdownComponent.new(text: text, **options))
    page.css("h1, h2, h3, h4, h5, h6").map { |heading| "#{heading.name} #{heading.text}" }
  end

  def test_the_top_heading_gets_the_level_and_the_others_follow
    text = "# a\n\n## b\n\n### c\n\n## d\n\n# e"

    assert_equal ["h2 a", "h3 b", "h4 c", "h3 d", "h2 e"], levels(text)
    assert_equal ["h4 a", "h5 b", "h6 c", "h5 d", "h4 e"], levels(text, level: 4)
  end

  def test_a_level_that_somebody_left_out_is_closed_up
    assert_equal ["h2 a", "h3 b", "h4 c", "h3 d"], levels("# a\n\n### b\n\n###### c\n\n## d")
  end

  def test_a_smaller_heading_first_does_not_push_the_others_down
    assert_equal ["h2 a", "h2 b", "h3 c"], levels("### a\n\n# b\n\n## c")
  end

  def test_no_heading_goes_below_six
    assert_equal ["h5 a", "h6 b", "h6 c", "h6 d"], levels("# a\n\n## b\n\n### c\n\n#### d", level: 5)
  end

  def test_an_empty_heading_goes
    assert_equal ["h2 b"], levels("#\n\n# &#8203;\n\n# b")
  end

  def test_headings_inside_quotes_and_lists_count_too
    assert_equal ["h2 a", "h3 b", "h4 c"], levels("# a\n\n> ## b\n\n- ### c")
  end

  def test_a_heading_keeps_its_formatting_and_has_no_id
    levels("# a *b* [c](/c)")

    assert_selector "h2.text-text-heading.font-semibold > em", exact_text: "b"
    assert_link "c", href: "/c"
    assert_no_selector "[id]"
  end

  def test_an_unknown_level_raises
    [0, 7, 2.5, nil, "two"].each do |level|
      error = assert_raises(ArgumentError) { UI::MarkdownComponent.new(text: "a", level: level) }

      assert_includes error.message, "level: must be 1 to 6"
    end
  end
end
