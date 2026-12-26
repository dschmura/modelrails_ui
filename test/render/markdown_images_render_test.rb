# frozen_string_literal: true

require "render_test_helper"
load_component "markdown", "markdown_component.rb.tt"

class MarkdownImagesRenderTest < ViewComponent::TestCase
  def render_text(text) = render_inline(UI::MarkdownComponent.new(text: text))

  def test_an_image_shows_its_description_and_never_loads
    html = render_text("A ![cat <b>on</b> a *mat*](https://example.com/cat.png \"title\") here").to_html

    assert_selector "p", exact_text: "A cat <b>on</b> a mat here"
    assert_no_selector "p *", visible: :all
    refute_includes html, "example.com"
  end

  def test_an_image_on_the_same_site_or_in_the_address_itself_does_not_load
    render_text("![one](/one.png) ![two](data:image/png;base64,AAAA)")

    assert_selector "p", exact_text: "one two"
    assert_no_selector "p *", visible: :all
  end

  def test_an_image_without_a_description_leaves_nothing
    assert_equal "ab", render_text("a![](https://example.com/dot.gif)b").at_css("p").inner_html
  end

  def test_an_image_in_a_link_becomes_the_text_of_the_link
    render_text("[![cat](/cat.png)](/cats)")

    assert_link "cat", href: "/cats"
  end
end
