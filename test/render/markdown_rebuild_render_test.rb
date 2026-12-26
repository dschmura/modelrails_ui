# frozen_string_literal: true

require "render_test_helper"
load_component "scroll_area", "scroll_area_component.rb.tt"
load_component "markdown", "markdown_component.rb.tt"

# CommonMarker is replaced by one that lets everything through, so only our own rebuild is left.
class MarkdownRebuildRenderTest < ViewComponent::TestCase
  ELEMENTS = %w[div p br em strong del blockquote ul ol li hr code a h2].freeze
  ATTRIBUTES = %w[class dir start href rel data-turbo-prefetch].freeze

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
    bad = 'id="a" name="b" class="c" style="d" target="e" data-controller="f" data-turbo-method="g" data-turbo-prefetch="true" ' \
      'aria-label="h" role="alert" onclick="i" hidden is="j" slot="k" nonce="l" contenteditable tabindex="1" ' \
      'href="/ok" ping="//example.com" download formaction="/x" src="/x" srcset="/x" action="/x" xlink:href="/x"'
    tags = %w[a p h1 br em strong del blockquote ul ol li hr code div span b form input button textarea select iframe object
      embed base meta link svg math video audio template turbo-frame turbo-stream dialog details]
    page = render_html(tags.map { |tag| "<#{tag} #{bad}>text</#{tag}>" }.join)

    assert_empty page.css("*").map(&:name).uniq - ELEMENTS
    assert_empty page.css("*").flat_map(&:keys).uniq - ATTRIBUTES
    classes = page.css("*").flat_map { |element| element["class"].to_s.split }
    prefetch = page.css("[data-turbo-prefetch]").map { |element| element["data-turbo-prefetch"] }

    assert_equal [["false"], []], [prefetch, classes & %w[c]]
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

  def test_the_description_of_an_image_is_text
    page = render_html(%(<p><img src="/x" alt="&lt;img src=x onerror=alert(1)&gt;"><picture><source srcset="/x"><image alt="b"></picture></p>))

    assert_empty page.css("img, source, picture")
    assert_equal "<img src=x onerror=alert(1)>b", page.at_css("p").text
  end

  def test_the_first_number_of_a_list_is_a_number
    starts = ["7", "0", "-3", "1\" onclick=\"x", "9999999999", "abc", "", "7\nx", "x\n7", "\u0667"].map do |start|
      render_html("<ol start='#{start}'><li>x</li></ol>").at_css("ol")["start"]
    end

    assert_equal ["7", "0"] + [nil] * 8, starts
  end

  # Raw characters that CommonMarker would have encoded.
  def test_links_are_checked_without_help_from_commonmarker
    refused = ["java\tscript:x", "java\nscript:x", "\u0001javascript:x", " \u00A0javascript:x", "java\u200Bscript:x", "\u202Ejavascript:x",
      "javascript\u00AD:x", "\\\\example.com", "/\\example.com", "/\t/example.com", " //example.com", ":x"]
    page = render_html(refused.map { |address| "<p><a href='#{address}'>text</a></p>" }.join)

    assert_empty page.css("a").map { |link| link["href"] }
    assert_equal "text" * refused.size, page.text
  end

  # Each one turns harmless text into an element in a parser that reads it twice or half.
  def test_tricks_with_the_parser_leave_nothing_that_acts
    tricks = [
      "<svg><style><img src=x onerror=a></style></svg>", "<svg><a xlink:href='javascript:a' href='javascript:a'>x</a></svg>",
      "<math><mtext><table><mglyph><style><!--</style><img title='--&gt;&lt;img src=x onerror=a&gt;'></table></mtext></math>",
      "<form><math><mtext></form><form><mglyph><style></math><img src=x onerror=a>", "<template><script>a</script><img src=x></template>",
      "<noscript><p title='</noscript><img src=x onerror=a>'></noscript>", "<svg><![CDATA[<img src=x onerror=a>]]></svg>",
      "<table><a href='javascript:a'>x<tr><td><img src=x>", "<a href='/a'><a href='javascript:a'>x</a></a>",
      "<iframe><img src=x onerror=a></iframe>", "<xmp><img src=x onerror=a></xmp>", "<?php <img src=x> ?>", "<plaintext><img src=x onerror=a>"
    ]
    tricks.each do |html|
      page = render_html(html)

      assert_empty page.css("*").map(&:name).uniq - ELEMENTS - %w[table tbody tr td], html
      assert_empty page.css("*").flat_map(&:keys).uniq - ATTRIBUTES - %w[tabindex role aria-label], html
      assert_empty page.css("a").map { |link| link["href"] } - ["/a"], html
    end
  end

  # The rebuild makes up for it, so only the options can show that this first layer is gone.
  def test_commonmarker_is_asked_not_to_let_html_through
    require "commonmarker"
    original = Commonmarker.method(:to_html)
    asked = nil
    silence_redefinition { Commonmarker.define_singleton_method(:to_html) { |*, options:, **| (asked = options) && "" } }
    render_inline(UI::MarkdownComponent.new(text: "any"))

    assert_equal({unsafe: false, escape: true}, asked[:render].slice(:unsafe, :escape))
  ensure
    silence_redefinition { Commonmarker.define_singleton_method(:to_html, original) }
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
