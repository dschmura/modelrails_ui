# frozen_string_literal: true

require "render_test_helper"
require "tmpdir"
require "rails/generators"
require "generators/modelrails_ui/new_component/new_component_generator"

Dir.mktmpdir do |root|
  ModelrailsUi::Generators::NewComponentGenerator.start(["price_tag", "--quiet"], destination_root: root)
  load File.join(root, "app/components/ui/price_tag_component.rb")
end

class NewComponentRenderTest < ViewComponent::TestCase
  def test_renders_its_content_in_the_heading_color
    render_inline(UI::PriceTagComponent.new) { "Example content" }

    assert_selector "div.text-text-heading", text: "Example content"
  end

  def test_a_callers_class_wins_over_the_base_class
    render_inline(UI::PriceTagComponent.new(class: "text-text-muted")) { "Example content" }

    assert_selector "div.text-text-muted", text: "Example content"
    assert_no_selector ".text-text-heading"
  end

  def test_passes_html_attributes_through
    render_inline(UI::PriceTagComponent.new(id: "sale", data: {testid: "price"}, "aria-label": "Sale price"))

    assert_selector "div#sale[data-testid='price'][aria-label='Sale price']"
  end
end
