# frozen_string_literal: true

require "render_test_helper"
load_component "button", "button_component.rb.tt"
load_component "scroll_area", "scroll_area_component.rb.tt"
load_component "code_block", "code_block_component.rb.tt"
load_component "markdown", "markdown_component.rb.tt"

class MarkdownCodeRenderTest < ViewComponent::TestCase
  def render_text(text) = render_inline(UI::MarkdownComponent.new(text: text))

  def sources = page.all("input[data-copy-target='source']", visible: :all).map { |input| input.native["value"] }

  def region_names = page.all("[role='group'][tabindex='0']").map { |region| region["aria-label"] }

  def test_fenced_code_shows_in_a_code_block
    render_text("```ruby\ndef hi\n  \"<b>\"\nend\n```")

    assert_equal [["ruby"], ["def hi\n  \"<b>\"\nend"]], [region_names, sources]
    assert_selector "pre > code > span.font-semibold", text: "def"
    assert_selector "button[aria-label='Copy code']"
  end

  def test_indented_code_shows_in_a_code_block_too
    render_text("Text\n\n    one\n\n      two\n")

    assert_equal [["Code"], ["one\n\n  two"]], [region_names, sources]
  end

  def test_other_names_of_a_language_work
    render_text("```RB\na\n```\n\n```js title=\"x\"\na\n```\n\n~~~sh\na\n~~~")

    assert_equal %w[ruby javascript bash], region_names
  end

  # The place older settings of CommonMarker write it.
  def test_a_language_on_the_code_element_works
    require "commonmarker"
    original = Commonmarker.method(:to_html)
    Kernel.silence_warnings { Commonmarker.define_singleton_method(:to_html) { |*, **| "<pre><code class='language-rb'>a</code></pre>" } }
    render_text("any")

    assert_equal %w[ruby], region_names
  ensure
    Kernel.silence_warnings { Commonmarker.define_singleton_method(:to_html, original) }
  end

  # What stands after the fence is typed by the author, so only our own word can become a name.
  def test_a_language_we_do_not_list_is_not_shown
    render_text("```\"onclick=alert(1)\na\n```\n\n```Click here to sign in\nb\n```\n\n```syzlang\nc\n```")

    assert_equal %w[Code Code Code], region_names
    refute_includes page.native.to_html, "sign in"
  end

  def test_code_without_an_end_is_still_code
    render_text("```\n<script>alert(1)</script>")

    assert_equal ["<script>alert(1)</script>"], sources
    assert_no_selector "script", visible: :all
  end

  def test_the_colors_stop_after_the_first_long_blocks
    render_text(["x = 1 # a\n" * 300, "y = 2 # b\n" * 300].map { |code| "```ruby\n#{code}```" }.join("\n\n"))

    assert_equal [300, 0], page.all("pre").map { |block| block.all("span.italic").size }
    assert_equal 2, page.all("pre").size
  end
end
