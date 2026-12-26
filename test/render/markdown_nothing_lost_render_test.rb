# frozen_string_literal: true

require "render_test_helper"
load_component "button", "button_component.rb.tt"
load_component "scroll_area", "scroll_area_component.rb.tt"
load_component "code_block", "code_block_component.rb.tt"
load_component "markdown", "markdown_component.rb.tt"

class MarkdownNothingLostRenderTest < ViewComponent::TestCase
  NOTHING_TO_READ = [
    "```important words here", "~~~", "[Dana]: hello", "#", "---", "- [ ]", ">", "-", "![](https://example.com/a.png)",
    "[](/a)", "[](javascript:x)", "```\n \n```", "&#8203;"
  ].freeze

  def shown(text) = render_inline(UI::MarkdownComponent.new(text: text)).css("p").map(&:text)

  def test_a_text_that_would_leave_nothing_to_read_shows_as_typed
    NOTHING_TO_READ.each { |text| assert_equal text.lines(chomp: true).reject(&:blank?).join, shown(text).join }
  end

  def test_the_words_after_a_fence_stay_when_there_is_no_code
    assert_equal ["Before", "```important \"words\" here"], shown("Before\n\n```important \"words\" here")
    assert_equal ["```left", "after"], shown("> ```left\n\nafter")
    assert_equal ["```ruby", "after"], shown("```ruby\n  \n```\nafter")
  end

  def test_an_empty_fence_beside_other_text_leaves_nothing
    assert_equal ["Before"], shown("Before\n\n```\n```")
    assert_no_selector "pre"
  end

  def test_words_after_a_fence_are_escaped
    shown("a\n\n```<img src=x onerror=alert(1)>")

    assert_no_selector "img", visible: :all
    assert_text "```<img src=x onerror=alert(1)>"
  end
end
