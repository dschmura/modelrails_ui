# frozen_string_literal: true

require "render_test_helper"
require "optional_gem"
load_component "button", "button_component.rb.tt"
load_component "scroll_area", "scroll_area_component.rb.tt"
load_component "code_block", "code_block_component.rb.tt"

class CodeBlockColorsRenderTest < ViewComponent::TestCase
  include OptionalGem

  RUBY = "# Say hello\ndef hi(name) = puts(\"<b>\#{name}</b>\" * 3) if name\n"

  def render_code(code = RUBY, **options) = render_inline(UI::CodeBlockComponent.new(code: code, **options))

  def without_rouge(&) = without_gem("rouge", :Rouge, UI::CodeBlockComponent, &)

  def test_each_kind_of_word_has_its_own_style
    render_code(language: "ruby")
    styles = page.all("code span").to_h { |span| [span.native.text.strip, span[:class]] }

    assert_equal "italic text-text-muted", styles["# Say hello"]
    assert_equal "font-semibold text-interactive-hover", styles["def"]
    assert_equal %w[text-success text-accent-hover], [styles.find { |text, _style| text.include?("</b>") }.last, styles["3"]]
  end

  def test_a_diff_keeps_its_plus_and_minus
    render_code("-old\n+new\n", language: "diff")

    assert_selector "span.text-danger", text: "-old"
    assert_selector "span.text-success", text: "+new"
  end

  def test_the_text_is_the_same_with_and_without_rouge
    render_code(language: "ruby")
    with = page.find("code").native.text
    without_rouge { render_code(language: "ruby") }

    assert_equal [RUBY, RUBY], [with, page.find("code").native.text]
    assert_no_selector "code *"
  end

  def test_the_markup_around_the_code_is_the_same_with_and_without_rouge
    with, without = [render_code(language: "ruby"), without_rouge { render_code(language: "ruby") }].map do |fragment|
      fragment.at_css("code").content = ""
      fragment.to_html
    end

    assert_includes with, "<code></code>"
    assert_equal with, without
  end

  def test_the_code_is_escaped_with_rouge
    render_code("<img src=x onerror=alert(1)><script>alert(1)</script>", language: "html")

    assert_selector "code span", text: "script"
    assert_no_selector "script, img", visible: :all
  end

  # This lexer gives back text that Rouge's own formatter would not escape.
  def test_rouges_escape_language_cannot_write_html
    render_code("a <!<b>hi</b>!> z", language: "escape")

    assert_no_selector "code b"
    assert_equal "a <!<b>hi</b>!> z", page.find("code").native.text
  end

  def test_a_language_is_found_in_any_case_and_by_its_short_name
    %w[Ruby RB].each do |language|
      render_code(language: language)

      assert_selector "code span", exact_text: "def"
    end
  end

  def test_an_unknown_language_is_plain
    render_code(language: "klingon")

    assert_no_selector "code *"
    assert_selector "[aria-label='klingon'] code", text: "Say hello"
  end

  def test_a_lexer_that_fails_leaves_the_code_plain
    render_code("\"" * 200, language: "stan")

    assert_no_selector "code *"
    assert_equal "\"" * 200, page.find("code").native.text
  end

  def test_windows_line_breaks_are_highlighted_and_kept
    render_code("def a\r\nend\r\n", language: "ruby")

    assert_selector "code span", exact_text: "def"
    assert_equal "def a\r\nend\r\n", page.find("code").native.text
  end

  def test_long_code_is_plain
    longest = "a = 1 \n" * (UI::CodeBlockComponent::HIGHLIGHT_LIMIT / 7)
    render_code(longest, language: "ruby")

    assert_selector "code span"
    render_code(longest + "a = 100\n", language: "ruby")

    assert_no_selector "code *"
  end
end
