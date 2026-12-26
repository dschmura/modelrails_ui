# frozen_string_literal: true

require "render_test_helper"
load_component "button", "button_component.rb.tt"
load_component "scroll_area", "scroll_area_component.rb.tt"
load_component "code_block", "code_block_component.rb.tt"

class CodeBlockRenderTest < ViewComponent::TestCase
  def render_code(code = "puts 1", **options) = render_inline(UI::CodeBlockComponent.new(code: code, **options))

  def region = page.find("[tabindex='0']")

  def test_a_title_and_a_language_marked_html_safe_are_escaped
    [:title, :language].each do |option|
      render_inline(UI::CodeBlockComponent.new(:code => "a", option => "<b onclick='x'>hi</b>".html_safe))

      assert_no_selector "b"
      assert_selector "[data-slot='code-block-title']", exact_text: "<b onclick='x'>hi</b>"
    end
  end

  def test_a_title_in_a_broken_or_old_encoding_does_not_raise
    ["a\xFF".b, "a".dup.force_encoding("UTF-7")].each do |title|
      render_inline(UI::CodeBlockComponent.new(code: "a", title: title, language: title))

      assert_selector "[data-slot='code-block-title']", text: "a"
    end
  end

  # The block cuts off what is drawn outside it.
  def test_the_focus_outline_is_drawn_inside_the_block
    render_inline(UI::CodeBlockComponent.new(code: "a"))

    assert_includes page.find("[tabindex='0']")[:class].split, "focus-visible:-outline-offset-2"
    assert_no_selector ".outline-none, .focus-visible\\:outline-none"
  end

  def test_the_copy_keeps_a_carriage_return_at_the_end
    ["a\r", "a\r\r", "a\r\nb\r"].each do |code|
      render_inline(UI::CodeBlockComponent.new(code: code))

      assert_equal code, page.find("input", visible: :all).native["value"]
    end
  end

  # Firefox would put the old code back into the field after a reload.
  def test_the_browser_does_not_fill_in_the_copy
    render_inline(UI::CodeBlockComponent.new(code: "a"))

    assert_selector "input[autocomplete='off']", visible: :all
  end

  def test_no_encoding_raises
    shown = Encoding.list.map { |encoding| render_inline(UI::CodeBlockComponent.new(code: "a b".b.force_encoding(encoding))).css("pre").size }

    assert_equal [1], shown.uniq
    assert_equal "a b", render_inline(UI::CodeBlockComponent.new(code: "a b".dup.force_encoding("UTF-7"))).at_css("code").text
  end

  def test_shows_the_code_as_it_was_written
    render_code("def a\n\n  \tputs 1\nend\n")

    assert_equal "def a\n\n  \tputs 1\nend\n", page.find("pre > code").native.text
  end

  def test_an_empty_first_line_stays
    render_code("\nputs 1")

    assert_equal "\nputs 1", Nokogiri::HTML5.fragment(rendered_content).at_css("code").text
  end

  def test_the_code_is_escaped
    render_code("<script>alert(1)</script>")

    assert_no_selector "script", visible: :all
    assert_selector "code", text: "<script>alert(1)</script>"
  end

  def test_code_marked_html_safe_is_escaped_too
    render_code("<b onclick='x'>hi</b>".html_safe)

    assert_no_selector "b"
    assert_selector "code", text: "<b onclick='x'>hi</b>"
  end

  def test_text_in_another_or_a_broken_encoding_does_not_raise
    render_code("caf\xE9".dup.force_encoding("ISO-8859-1"))

    assert_selector "code", text: "café"
    render_code("caf\xC3\xA9 \xFF".b)

    assert_selector "code", text: "café \uFFFD"
  end

  def test_nil_raises_and_says_what_to_pass
    error = assert_raises(ArgumentError) { render_code(nil) }

    assert_match(/code: can't be nil/, error.message)
  end

  def test_an_empty_string_shows_an_empty_block
    render_code("")

    assert_selector "[tabindex='0'][aria-label='Code'] pre > code", exact_text: ""
  end

  def test_the_name_is_the_title_then_the_language_then_a_default
    render_code(title: "config/routes.rb", language: :ruby)

    assert_equal "config/routes.rb", region["aria-label"]
    render_code(title: " ", language: :ruby)

    assert_equal "ruby", region["aria-label"]
    render_code(language: "")

    assert_equal "Code", region["aria-label"]
  end

  def test_the_default_name_can_be_translated
    I18n.backend.store_translations(:en, modelrails_ui: {code_block: {label: "Kode"}})
    render_code

    assert_equal "Kode", region["aria-label"]
  ensure
    I18n.backend.reload!
  end

  def test_the_title_or_the_language_shows_above_the_code
    render_code(title: "config/routes.rb", language: "ruby")

    assert_selector "[data-slot='code-block-title']", exact_text: "config/routes.rb"
    render_code(language: "ruby")

    assert_selector "[data-slot='code-block-title']", exact_text: "ruby"
    render_code

    assert_no_selector "[data-slot='code-block-title']"
  end

  def test_long_lines_scroll_in_a_named_group_that_takes_focus
    render_code

    assert_selector "[role='group'][tabindex='0'].focus-ring.overflow-x-auto pre"
    assert_no_selector "[role='region']"
  end

  def test_code_reads_from_left_to_right_on_any_page
    render_code

    assert_equal "ltr", region["dir"]
  end

  def test_attributes_go_to_the_outer_element
    render_code(id: "example", class: "mt-8 rounded-none", data: {controller: "mine"}, "aria-describedby": "note")

    assert_selector "div#example.mt-8.rounded-none[data-controller='mine'][aria-describedby='note'] pre"
    assert_no_selector "#example.rounded-lg"
  end
end
