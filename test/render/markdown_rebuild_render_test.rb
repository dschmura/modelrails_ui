# frozen_string_literal: true

require "render_test_helper"
load_component "markdown", "markdown_component.rb.tt"

# CommonMarker is replaced by one that lets everything through, so only our own rebuild is left.
class MarkdownRebuildRenderTest < ViewComponent::TestCase
  ELEMENTS = %w[div p br em strong del blockquote ul ol li hr code].freeze
  ATTRIBUTES = %w[class dir start].freeze

  def render_html(html)
    require "commonmarker"
    original = Commonmarker.method(:to_html)
    silence_redefinition { Commonmarker.define_singleton_method(:to_html) { |*, **| html } }
    render_inline(UI::MarkdownComponent.new(text: "any"))
  ensure
    silence_redefinition { Commonmarker.define_singleton_method(:to_html, original) }
  end

  def silence_redefinition(&) = Kernel.silence_warnings(&)

  def test_only_listed_elements_and_attributes_come_out
    bad = 'id="a" name="b" class="c" style="d" target="e" data-controller="f" data-turbo-method="g" ' \
      'aria-label="h" role="alert" onclick="i" hidden is="j" slot="k" nonce="l" contenteditable tabindex="1"'
    tags = %w[p br em strong del blockquote ul ol li hr code div span b form input button textarea select iframe object
      embed base meta link svg math video audio template turbo-frame turbo-stream dialog details]
    page = render_html(tags.map { |tag| "<#{tag} #{bad}>text</#{tag}>" }.join)

    assert_empty page.css("*").map(&:name).uniq - ELEMENTS
    assert_empty page.css("*").flat_map(&:keys).uniq - ATTRIBUTES
    assert_empty page.css("*").flat_map { |element| element["class"].to_s.split } & %w[c]
  end

  def test_the_text_of_an_element_that_is_not_listed_stays
    page = render_html("<section>a <span>b <u>c</u></span></section><form>d<button>e</button></form>")

    assert_equal "a b cde", page.text
  end

  def test_scripts_and_styles_go_with_their_text
    page = render_html("<p>a<script>alert(1)</script><STYLE>p{}</STYLE>b</p><svg><script>alert(2)</script><style>q</style></svg><!-- c -->")

    assert_equal "ab", page.text
  end

  def test_text_cannot_become_an_element
    page = render_html("<p>&lt;img src=x onerror=alert(1)&gt;</p><title>&lt;b&gt;</title><textarea><i>x</i></textarea><noscript><b>y</b></noscript>")

    assert_empty page.css("img, b, i")
    assert_includes page.text, "<img src=x onerror=alert(1)>"
  end

  def test_the_first_number_of_a_list_is_a_number
    starts = ["7", "0", "-3", "1\" onclick=\"x", "9999999999", "abc", ""].map do |start|
      render_html("<ol start='#{start}'><li>x</li></ol>").at_css("ol")["start"]
    end

    assert_equal ["7", "0", nil, nil, nil, nil, nil], starts
  end

  # Nokogiri refuses the tree, so the text is shown as it was typed.
  def test_html_nested_too_deep_shows_the_text_as_typed
    page = render_html("<blockquote>" * 200 + "x")

    assert_empty page.css("blockquote")
    assert_equal "any", page.text
  end

  def test_text_nested_too_deep_shows_as_typed
    typed = "#{">" * 200} deep"
    render_inline(UI::MarkdownComponent.new(text: typed))

    assert_selector "p", exact_text: typed
  end
end
