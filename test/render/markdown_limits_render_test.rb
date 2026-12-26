# frozen_string_literal: true

require "render_test_helper"
load_component "button", "button_component.rb.tt"
load_component "scroll_area", "scroll_area_component.rb.tt"
load_component "code_block", "code_block_component.rb.tt"
load_component "markdown", "markdown_component.rb.tt"

# Text made to be slow. A text over a limit shows as it was typed, with nothing lost.
class MarkdownLimitsRenderTest < ViewComponent::TestCase
  SECONDS = 5
  DEEP = {"quotes" => ">" * 20_000, "brackets" => "[" * 20_000, "stars" => "*" * 20_000,
          "list markers" => "- " * 10_000, "open links" => "[a](" * 20_000, "images" => "![" * 20_000}.freeze
  OVER = {"one long line" => "*a*" + "a" * 1_000_000, "a megabyte of lines" => "*a*\n" * 250_000,
          "a wide table" => "|a" * 5_000 + "\n" + "|-" * 5_000 + "\n" + "|b\n" * 700,
          "many cells" => "|a|b\n|-|-\n" + "|a|b\n" * 2_600, "many code blocks" => "~~~\na\n~~~\n" * 201}.freeze

  def render_text(text)
    started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    page = render_inline(UI::MarkdownComponent.new(text: text))
    [page, Process.clock_gettime(Process::CLOCK_MONOTONIC) - started]
  end

  DEEP.each do |name, text|
    define_method(:"test_20_000_#{name.tr(" ", "_")}_show_in_time") do
      page, seconds = render_text(text)

      assert_operator seconds, :<, SECONDS
      assert_operator page.to_html.size, :<, 2_000_000
    end
  end

  OVER.each do |name, text|
    define_method(:"test_#{name.tr(" ", "_")}_shows_as_typed") do
      page, seconds = render_text(text)

      assert_operator seconds, :<, SECONDS
      assert_empty page.css("em, table, pre")
      assert_equal text.delete("\n"), page.text.delete("\n")
    end
  end

  def test_text_up_to_the_limits_is_formatted
    render_text("*a* " + "|a|b\n" * 1_000 + "\n\n|a|b\n|-|-\n" + "|a|b\n" * 1_000 + "\n" + "~~~\na\n~~~\n" * 100)

    assert_equal [1, 1, 100], [page.all("em").size, page.all("table").size, page.all("pre").size]
  end
end
