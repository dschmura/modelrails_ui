# frozen_string_literal: true

require "render_test_helper"
require "optional_gem"
load_component "markdown", "markdown_component.rb.tt"

# What an app without CommonMarker shows: the text as it was typed.
class MarkdownRenderTest < ViewComponent::TestCase
  include OptionalGem

  def render_text(text, **options)
    without_gem("commonmarker", :Commonmarker, UI::MarkdownComponent) do
      render_inline(UI::MarkdownComponent.new(text: text, **options))
    end
  end

  def paragraphs = page.all("div > p").map { |paragraph| paragraph.native.inner_html }

  def test_a_blank_line_starts_a_paragraph_and_a_line_break_stays
    render_text("One\ntwo\n \t \n\n**Three**\r\n\r\nFour\rfive\n")

    assert_equal ["One<br>two", "**Three**", "Four<br>five"], paragraphs
  end

  def test_everything_typed_is_text
    typed = "<script>alert(1)</script><img src=x onerror=alert(1)> [x](javascript:alert(1)) &amp; \"'"
    render_text(typed)

    assert_no_selector "div > p *", visible: :all
    assert_equal typed, page.find("p").native.text
  end

  def test_text_marked_html_safe_is_escaped_too
    render_text("<b onclick='x'>hi</b>\n\n<i>there</i>".html_safe)

    assert_no_selector "b, i"
    assert_selector "p", exact_text: "<b onclick='x'>hi</b>"
  end

  def test_no_text_renders_nothing
    [nil, "", " \n\t"].each { |text| assert_empty render_text(text).to_html }
  end

  def test_a_broken_encoding_does_not_raise
    render_text("caf\xC3\xA9 \xFF".b)

    assert_selector "p", exact_text: "café \uFFFD"
  end

  # Ruby can read some of these encodings but not change them into UTF-8, such as UTF-7 from an old email.
  def test_no_encoding_raises
    shown = Encoding.list.map { |encoding| render_text("a b".b.force_encoding(encoding)).css("p").size }

    assert_operator Encoding.list.size, :>, 90
    assert_equal [1], shown.uniq
    assert_equal "a b", render_text("a b".dup.force_encoding("UTF-7")).text
  end

  def test_each_paragraph_sets_its_own_reading_direction
    render_text("Hello\n\nمرحبا")

    assert_selector "div:not([dir]) > p[dir='auto']", count: 2
  end

  def test_attributes_go_to_the_outer_element
    render_text("Hi", id: "body", class: "space-y-2", data: {controller: "mine"})

    assert_selector "div#body.space-y-2[data-controller='mine'] > p"
    assert_no_selector "#body.space-y-4"
  end
end
