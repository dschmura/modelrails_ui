# frozen_string_literal: true

require "render_test_helper"
load_component "label", "label_component.rb.tt"
load_component "form_field", "form_field_component.rb.tt"
load_component "separator", "separator_component.rb.tt"
load_component "fieldset", "fieldset_component.rb.tt"
load_component "field_group", "field_group_component.rb.tt"

class FieldGroupRenderTest < ViewComponent::TestCase
  def test_it_adds_no_role_or_name
    render_inline(UI::FieldGroupComponent.new) { "Fields" }

    group = page.find("[data-slot='field-group']")

    assert_equal "div", group.tag_name
    assert_equal %w[class data-slot], group.native.attributes.keys.sort
  end

  def test_fields_fieldsets_and_separators_are_all_direct_children
    render_inline(UI::FieldGroupComponent.new) { mixed_children }

    assert_equal %w[div fieldset div], page.all("[data-slot='field-group'] > *").map(&:tag_name)
  end

  def test_every_child_after_a_visible_one_gets_the_same_space
    render_inline(UI::FieldGroupComponent.new) { "Fields" }

    assert_includes classes, "[&>:where(:not([type=hidden]))~*]:mt-6"
  end

  # The form builder's checkbox renders its hint and error beside its row, unwrapped.
  def test_a_loose_hint_or_error_stays_close_to_its_control
    render_inline(UI::FieldGroupComponent.new) { "Fields" }

    assert_includes classes, "[&>*+[data-slot=description]]:mt-2"
    assert_includes classes, "[&>[data-slot=description]+[data-slot=description]]:mt-1"
  end

  def test_the_caller_can_add_classes_and_attributes
    render_inline(UI::FieldGroupComponent.new(class: "max-w-md", id: "address")) { "Fields" }

    assert_selector "div#address.max-w-md", text: "Fields"
  end

  private

  def classes = page.find("[data-slot='field-group']")[:class].split

  def mixed_children
    view = vc_test_controller.view_context
    view.safe_join([
      view.render(UI::FormFieldComponent.new(label: "Name")) { "Control" },
      view.render(UI::FieldsetComponent.new(legend: "Address")) { "Fields" },
      view.render(UI::SeparatorComponent.new)
    ])
  end
end
